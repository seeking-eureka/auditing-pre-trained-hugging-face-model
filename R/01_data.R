# Downloads the pinned artifacts and loads the tokenizer.
fetch_file <- function(file) hub_download(model_id, file, revision = REVISION)

config_path        <- fetch_file("config.json")
tokenizer_cfg_path <- fetch_file("tokenizer_config.json")
special_path       <- fetch_file("special_tokens_map.json")
vocab_path         <- fetch_file("vocab.txt")
card_path          <- fetch_file("README.md")

config        <- fromJSON(config_path)
tokenizer_cfg <- fromJSON(tokenizer_cfg_path)
special_map   <- fromJSON(special_path)
vocab         <- readLines(vocab_path)

read_card <- function(path) {
  lines <- readLines(path, encoding = "UTF-8")
  fences <- which(lines == "---")
  has_front <- length(fences) >= 2 && fences[1] == 1
  front <- if (has_front) {
    yaml::yaml.load(paste(lines[2:(fences[2] - 1)], collapse = "\n"))
  } else {
    list()
  }
  text <- paste(lines, collapse = "\n")
  list(
    front = front,
    training = str_match(text, "(?s)## Training data(.*?)\n## ")[, 2],
    copyright = str_match(text, "Copyright © ([^*\n]+)")[, 2],
    no_support = str_detect(text, "NO SUPPORT")
  )
}

card <- read_card(card_path)
card_license <- cfg_get(card$front, "license")

get_json <- function(url) {
  request(url) |> req_timeout(30) |> req_perform() |> resp_body_json()
}

fetch_hub <- function(rev) {
  base <- paste0("https://huggingface.co/api/models/", model_id)
  tryCatch(
    {
      info <- get_json(paste0(base, "/revision/", rev))
      list(
        retrieved = format(Sys.time(), "%Y-%m-%d %H:%M UTC", tz = "UTC"),
        source = "Hub API",
        sha = info$sha,
        lastModified = info$lastModified,
        tree = get_json(paste0(base, "/tree/", rev))
      )
    },
    error = function(e) {
      path <- file.path("data", paste0("hub_snapshot_", rev, ".json"))
      c(fromJSON(path, simplifyVector = FALSE), source = "Committed snapshot")
    }
  )
}

file_table <- function(hub) {
  hub$tree |>
    map(\(f) tibble(
      path = f$path,
      size = f$size,
      oid = f$oid,
      lfs = if (is.null(f$lfs)) NA_character_ else f$lfs$oid
    )) |>
    list_rbind()
}

hub <- fetch_hub(REVISION)
hub_files <- file_table(hub)

# Large files are not downloaded; the Hub publishes their SHA-256.
sha256 <- map2_chr(hub_files$path, hub_files$lfs, \(path, lfs) {
  if (!is.na(lfs)) return(lfs)
  digest::digest(file = fetch_file(path), algo = "sha256")
})

bert_id <- params$bert_id
bbu_vocab_path <- hub_download(bert_id, "vocab.txt", revision = BERT_REVISION)
bbu_json <- fromJSON(
  hub_download(bert_id, "tokenizer.json", revision = BERT_REVISION)
)

stopifnot(
  "Vocabularies differ" = identical(vocab, readLines(bbu_vocab_path)),
  "Lowercasing differs" =
    identical(bbu_json$normalizer$lowercase, tokenizer_cfg$do_lower_case),
  "Accent handling differs" =
    identical(bbu_json$normalizer$strip_accents, tokenizer_cfg$strip_accents),
  "Chinese-character handling differs" =
    identical(bbu_json$normalizer$handle_chinese_chars,
              tokenizer_cfg$tokenize_chinese_chars)
)

bert_tok <- tok::tokenizer$from_pretrained(bert_id, revision = BERT_REVISION)
n_tokens <- function(x) length(bert_tok$encode(x)$ids)  # includes [CLS] and [SEP]
pieces <- function(x) {
  vocab[bert_tok$encode(x, add_special_tokens = FALSE)$ids + 1L]
}
