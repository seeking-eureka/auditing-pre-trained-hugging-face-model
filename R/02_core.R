# Every result shown on the pages is computed here.
provenance <- tibble(
  File = hub_files$path,
  `Size (bytes)` = comma(hub_files$size),
  `SHA-256` = sha256
)

weights <- hub_files$path[str_detect(hub_files$path, "\\.(safetensors|bin|h5|msgpack)$")]
has_safetensors <- any(str_ends(weights, "safetensors"))

before <- file_table(fetch_hub(REVISION_AT_PUBLICATION))
after <- file_table(fetch_hub(REVISION_CURRENT))
license_at <- function(rev) {
  path <- hub_download(model_id, "README.md", revision = rev)
  cfg_get(read_card(path)$front, "license")
}

compare_file <- function(file) {
  old <- before$oid[before$path == file]
  new <- after$oid[after$path == file]
  if (identical(old, new)) "Unchanged" else "Changed"
}

stable_files <- c(
  "config.json", "tokenizer_config.json", "special_tokens_map.json", "vocab.txt"
)

changes <- bind_rows(
  tibble(
    Item = stable_files,
    `At publication` = "",
    `Pinned revision` = map_chr(stable_files, compare_file)
  ),
  tibble(
    Item = c("Model card (README.md)", "License field on model card", "Files added"),
    `At publication` = c("", license_at(REVISION_AT_PUBLICATION), ""),
    `Pinned revision` = c(
      compare_file("README.md"),
      license_at(REVISION_CURRENT),
      paste(setdiff(after$path, before$path), collapse = ", ")
    )
  )
)

arch_keys <- c(
  "Model Type" = "model_type",
  "Architectures" = "architectures",
  "Path recorded at training" = "_name_or_path",
  "Hidden Size" = "hidden_size",
  "Number of Hidden Layers" = "num_hidden_layers",
  "Attention Heads" = "num_attention_heads",
  "Intermediate (FFN) Size" = "intermediate_size",
  "Hidden Activation" = "hidden_act",
  "Max Position Embeddings" = "max_position_embeddings",
  "Token Type Vocabulary" = "type_vocab_size",
  "Vocabulary Size" = "vocab_size",
  "Hidden Dropout Probability" = "hidden_dropout_prob",
  "Attention Dropout Probability" = "attention_probs_dropout_prob"
)

param_count <- with(config, {
  h <- hidden_size
  labels <- length(id2label)
  embeddings <- (vocab_size + max_position_embeddings + type_vocab_size) * h + 2 * h
  attention <- 4 * (h * h + h) + 2 * h
  feed_forward <- (h * intermediate_size + intermediate_size) +
    (intermediate_size * h + h) + 2 * h
  pooler <- h * h + h
  head <- h * labels + labels
  embeddings + num_hidden_layers * (attention + feed_forward) + pooler + head
})

arch_params <- tibble(
  Parameter = c(names(arch_keys), "Parameter count (computed)"),
  Value = c(map_chr(arch_keys, \(k) cfg_get(config, k)), comma(param_count))
)

labels <- unlist(config$id2label)
label_df <- tibble(
  `Class index` = names(labels),
  Label = unname(labels),
  `Risk Interpretation` = case_match(
    Label,
    "positive" ~ "Annotators expected a favorable share-price effect",
    "negative" ~ "Annotators expected an adverse share-price effect",
    "neutral" ~ paste(
      "No expected share-price direction as annotated, including content judged",
      "irrelevant to price. Not the same as low risk."
    ),
    .default = "See model documentation"
  )
)

tok_row <- function(parameter, source, x, key, note) {
  tibble(
    Parameter = parameter, Value = cfg_get(x, key),
    Source = source, `Governance Note` = note
  )
}
cfg_file <- "tokenizer_config.json"
map_file <- "special_tokens_map.json"

tok_params <- bind_rows(
  tok_row("Tokenizer Class", cfg_file, tokenizer_cfg, "tokenizer_class",
          "Missing, so the loading library chooses a default. Record what runs."),
  tok_row("Padding Side", cfg_file, tokenizer_cfg, "padding_side",
          "Missing, so the runtime default applies."),
  tok_row("Model Max Length", cfg_file, tokenizer_cfg, "model_max_length",
          "Architectural limit in tokens, not the length used in training."),
  tok_row("Do Lower Case", cfg_file, tokenizer_cfg, "do_lower_case",
          "Input is lowercased."),
  tok_row("Strip Accents", cfg_file, tokenizer_cfg, "strip_accents",
          "Unset; with lowercasing on, accents are stripped (Société becomes societe)."),
  tok_row("Tokenize Chinese Characters", cfg_file, tokenizer_cfg,
          "tokenize_chinese_chars", "Each Chinese character is split off."),
  tok_row("Name or Path", cfg_file, tokenizer_cfg, "name_or_path",
          "Tokenizer origin."),
  tok_row("Special Token: CLS", map_file, special_map, "cls_token",
          "Prepended to every input."),
  tok_row("Special Token: SEP", map_file, special_map, "sep_token",
          "Appended after every segment."),
  tok_row("Special Token: PAD", map_file, special_map, "pad_token",
          "Pads shorter inputs in a batch."),
  tok_row("Special Token: UNK", map_file, special_map, "unk_token",
          "Used when a word cannot be built from vocabulary pieces."),
  tok_row("Special Token: MASK", map_file, special_map, "mask_token",
          "Used in masked-language pre-training.")
)

control_tokens <- unname(unlist(special_map))
total_tokens <- length(vocab)

vocab_df <- tibble(token = vocab) |>
  mutate(
    type = case_when(
      token %in% control_tokens ~ "Control token",
      str_detect(token, "^\\[unused\\d+\\]$") ~ "Unused placeholder",
      str_starts(token, "##") ~ "Subword (continuation)",
      str_detect(token, "^[0-9]+$") ~ "Numeric",
      str_detect(token, "^\\d+(st|nd|rd|th|s)$") ~ "Ordinal / decade",
      str_detect(token, "^[a-z]+$") ~ "Lowercase word",
      str_detect(token, "[^[:ascii:]]") ~ "Non-ASCII / multilingual",
      str_detect(token, "^(\\p{P}|\\p{S})+$") ~ "Punctuation / symbol",
      .default = "Other"
    )
  )

numeric_tokens <- as.numeric(vocab_df$token[vocab_df$type == "Numeric"])
year_like <- sum(numeric_tokens >= 1000 & numeric_tokens <= 2030)

vocab_summary <- vocab_df |>
  count(type, name = "count") |>
  mutate(
    pct = round(count / total_tokens * 100, 1),
    `Governance Implication` = case_match(
      type,
      "Control token" ~ "Reserved markers; screen them out of user input",
      "Unused placeholder" ~ "Empty slots with no learned meaning from text",
      "Subword (continuation)" ~ "Stock BERT pieces; says nothing specific about FinBERT",
      "Numeric" ~ glue("{year_like} of these look like years (1000 to 2030)"),
      "Lowercase word" ~ "Core vocabulary",
      "Non-ASCII / multilingual" ~ "Model is documented as English only",
      .default = ""
    )
  ) |>
  arrange(desc(count))

share <- function(x) vocab_summary$pct[vocab_summary$type == x]

terms <- c(
  "CET1", "LIBOR", "SOFR", "DSCR", "EBITDA", "CECL", "ESG", "nonperforming",
  "covenant-lite", "Basel III", "Tier 1", "LTV", "AOCI", "HQLA", "NSFR",
  "charge-off", "impairment", "liquidity", "deleveraging", "securitization",
  "counterparty", "delinquency", "forbearance", "subordinated", "solvency",
  "provisioning", "collateral", "default", "downgrade", "write-down"
)

fragmentation <- tibble(Term = terms) |>
  mutate(
    split = map(Term, pieces),
    `WordPiece pieces` = map_chr(split, paste, collapse = " "),
    Pieces = lengths(split)
  ) |>
  select(-split) |>
  arrange(desc(Pieces), Term)

decisive <- paste(
  "The Company has filed for bankruptcy protection and expects losses to",
  "wipe out shareholder equity."
)
filler <- paste(
  "The Company reports its results in accordance with generally accepted",
  "accounting principles and files quarterly reports with the Commission."
)

test_texts <- list(
  "Short headline" =
    "Federal Reserve raises rates by 25 basis points amid persistent inflation.",

  "Earnings call excerpt" =
    paste(
      "Our credit loss provisions increased 14% year-over-year, reflecting",
      "deteriorating macroeconomic conditions in our consumer lending portfolio.",
      "Net charge-off rates rose to 2.3%, up from 1.8% in the prior year period.",
      "We continue to monitor our commercial real estate exposure closely,",
      "particularly in the office sector, where vacancy rates remain elevated."
    ),

  "Regulatory disclosure (moderate)" =
    paste(
      "The Company is subject to various regulatory capital requirements administered",
      "by federal banking agencies. Failure to meet minimum capital requirements can",
      "initiate certain mandatory and possibly additional discretionary actions by",
      "regulators that, if undertaken, could have a direct material effect on the",
      "Company's financial statements. Under capital adequacy guidelines and the",
      "regulatory framework for prompt corrective action, the Company must meet",
      "specific capital guidelines that involve quantitative measures of the Company's",
      "assets, liabilities, and certain off-balance-sheet items as calculated under",
      "regulatory accounting practices. The Company's capital amounts and",
      "classification are also subject to qualitative judgments by regulators about",
      "components, risk weightings, and other factors."
    ),

  "Risk-factor paragraph, repeated" =
    paste(rep(paste(
      "The Company faces significant credit risk in its lending portfolio.",
      "Adverse changes in economic conditions, including rising interest rates,",
      "increased unemployment, or declining real estate values, could result in",
      "higher levels of nonperforming assets and credit losses. The Company's",
      "allowance for credit losses may prove to be insufficient to cover actual",
      "credit losses, which could have a material adverse effect on the Company's",
      "financial condition and results of operations."
    ), 5), collapse = " "),

  "Long disclosure (constructed)" = paste(c(rep(filler, 30), decisive), collapse = " ")
)

content_limit <- config$max_position_embeddings - params$special_tokens_per_input
training_length <- params$training_length

decisive_start <- function(text) {
  at <- str_locate(text, fixed(decisive))[1, "start"]
  if (is.na(at)) return(NA_integer_)
  length(pieces(str_sub(text, 1, at - 1))) + 1L
}

context_results <- imap(test_texts, function(text, label) {
  tokens <- n_tokens(text)
  start <- decisive_start(text)
  tibble(
    `Text Type` = label,
    Words = str_count(text, "\\S+"),
    Tokens = tokens,
    `% of 512` = round(tokens / 512 * 100, 1),
    `Over 64?` = if_else(tokens > training_length, "YES", "No"),
    `Over 512?` = if_else(tokens > 512, "YES", "No"),
    `Tokens dropped` = max(0L, tokens - 512L),
    `Decisive sentence dropped?` = case_when(
      is.na(start) ~ "n/a",
      tokens > 512 & start > content_limit ~ "YES",
      .default = "No"
    )
  )
}) |>
  list_rbind()

long_text <- test_texts[["Long disclosure (constructed)"]]
long_start <- decisive_start(long_text)
long_content <- n_tokens(long_text) - 2L

# Token-to-word ratio on the four non-constructed-for-truncation samples
ratios <- context_results |>
  slice(1:4) |>
  mutate(ratio = (Tokens - 2) / Words) |>
  pull(ratio)

demo_path <- "data/truncation_demo.csv"
demo <- read_csv(demo_path, comment = "#", show_col_types = FALSE)

link <- function(text, url) glue('<a href="{url}">{text}</a>')
src_card <- link("Model card", "https://huggingface.co/ProsusAI/finbert")
src_code <- link("Code repository", "https://github.com/ProsusAI/finBERT")
src_paper <- link("Araci 2019", "https://arxiv.org/abs/1908.10063")
src_pb <- link("PhraseBank", "https://huggingface.co/datasets/takala/financial_phrasebank")
src_sr <- link("SR 26-2", "https://www.federalreserve.gov/supervisionreg/srletters/SR2602a1.pdf")
src_ny <- link("NYDFS CL 7", "https://www.dfs.ny.gov/industry-guidance/circular-letters/cl2024-07")

licensed <- card_license != NOT_SPECIFIED
license_finding <- if (licensed) {
  glue("Weights: {card_license} (model card at this revision)")
} else {
  "Not specified on model card"
}
license_limit <- if (str_detect(card_license, "-nc")) {
  "Commercial use restricted; obtain legal review"
} else if (!licensed) {
  "Weights license unstated; fine-tuning data is non-commercial. Obtain legal review"
} else {
  "Confirm the stated terms with legal"
}
copyright_holder <- if (is.na(card$copyright)) NOT_SPECIFIED else str_trim(card$copyright)
training_on_card <- if (is.na(card$training)) {
  "No training-data section on this card. "
} else {
  ""
}
card_row <- function(group, dimension, finding, basis, source) {
  tibble(
    Group = group, Dimension = dimension, Finding = as.character(finding),
    Basis = basis, Source = as.character(source)
  )
}

gov_card <- bind_rows(
  card_row("Model Identity", "Model identifier", model_id, "Artifact", src_card),
  card_row("Model Identity", "Revision (commit SHA)", hub$sha, "Artifact", src_card),
  card_row("Model Identity", "Copyright holder", copyright_holder, "Model card", src_card),
  card_row("Model Identity", "Architecture",
    glue("{cfg_get(config, 'architectures')}; {config$num_hidden_layers} layers, ",
         "{config$hidden_size} hidden, {config$num_attention_heads} heads"),
    "Artifact", "config.json"),
  card_row("Model Identity", "Parameters", comma(param_count), "Artifact", "config.json"),
  card_row("Model Identity", "Weight formats", paste(weights, collapse = ", "),
    "Artifact", "Repository file list"),

  card_row("Licensing", "Weights license", license_finding, "Model card", src_card),
  card_row("Licensing", "Code and data licenses",
    "Training code: Apache-2.0. Financial PhraseBank: CC BY-NC-SA 3.0",
    "Literature", paste(src_code, src_pb, sep = ", ")),

  card_row("Intended Use and Outputs", "Intended use",
    "Sentiment of financial text: positive, negative or neutral", "Model card", src_card),
  card_row("Intended Use and Outputs", "Output classes",
    paste(glue("{names(labels)} = {labels}"), collapse = ", "), "Artifact", "config.json"),
  card_row("Intended Use and Outputs", "Language", cfg_get(card$front, "language"),
    "Model card", src_card),

  card_row("Development Data", "Fine-tuning data",
    glue("{training_on_card}Financial PhraseBank: 4,840 sentences (the paper says 4,845) ",
         "from English news on OMX Helsinki companies, retrieved from LexisNexis; ",
         "16 annotators (3 researchers, 13 Aalto master's students), ",
         "5 to 8 per sentence"),
    "Literature", paste(src_pb, src_paper, sep = ", ")),
  card_row("Development Data", "Further pre-training",
    "Subset of Reuters TRC2 (news from 2008 to 2010)", "Literature", src_paper),

  card_row("Technical Constraints", "Max input length",
    glue("{config$max_position_embeddings} tokens"), "Artifact", "config.json"),
  card_row("Technical Constraints", "Vocabulary",
    glue("{comma(total_tokens)} tokens, uncased"), "Artifact", "vocab.txt"),

  card_row("Known Limitations", "Licensing", license_limit, "Reviewer judgment",
    paste(src_card, src_pb, sep = ", ")),
  card_row("Known Limitations", "Training length",
    paste("Fine-tuned at up to 64 tokens in the paper; longer inputs are untested by",
          "that setup. Released weights' settings unconfirmed"),
    "Literature", src_paper),
  card_row("Known Limitations", "Over-length input",
    paste("Fails by default in the tested pipeline; with truncation on, labels",
          "partial text without a flag"),
    "Reviewer judgment", link("Truncation test", "input-length.html#tbl-truncation")),
  card_row("Known Limitations", "Domain shift",
    "Performance on internal memos and filings is unvalidated", "Reviewer judgment",
    src_pb),
  card_row("Known Limitations", "Temporal",
    paste("Pre-training news is from 2008 to 2010 and PhraseBank was published in 2014;",
          "both predate the post-2022 rate cycle"),
    "Literature", paste(src_paper, src_pb, sep = ", ")),
  card_row("Known Limitations", "Label agreement and bias",
    paste("Sentences by annotator agreement: at least 50%: 4,846; 66%: 4,217;",
          "75%: 3,453; 100%: 2,264. These are agreement shares, not a chance-corrected",
          "statistic. Which subset trained the released weights is unconfirmed"),
    "Literature", src_pb),

  card_row("Risk and Compliance", "Recommended validation",
    paste("Test on firm text, by input length and sentence type, before use;",
          "chunk long documents by sentence; log token counts; monitor outcomes"),
    "Reviewer judgment", src_sr),
  card_row("Risk and Compliance", "Model status under SR 26-2 (banks)",
    "Third-party model; in scope as non-generative AI; rigor set by materiality",
    "Reviewer judgment", src_sr),
  card_row("Risk and Compliance", "Insurer considerations",
    paste("For New York-authorized insurers, CL 7 applies if the model or its output",
          "is used in underwriting or pricing; vendor tools remain the insurer's",
          "responsibility. CL 7 does not by itself reach other uses, such as investment",
          "or market monitoring"),
    "Reviewer judgment", src_ny)
)
