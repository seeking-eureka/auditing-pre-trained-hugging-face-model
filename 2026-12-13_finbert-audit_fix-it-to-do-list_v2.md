# Fix-It To-Do (v2): FinBERT Model Audit

Repository: https://github.com/seeking-eureka/auditing-pre-trained-hugging-face-model (base commit `c44d9d7`)
Finding IDs (F1–F16) refer to `2026-12-13_finbert-audit_critical-analysis_v2.md`.

## Ground rules

1. Work in a local clone. Do not commit or push unless the owner asks. No co-author or attribution trailers.
2. Ask before deleting tracked files (tasks 0.1, 7.4).
3. Edit `index.qmd` first, then sync the other files (section 7).
4. Keep the render R-only. Python is used once, offline (task 3.4); commit the script and CSV, don't run it at render time.
5. Every factual claim is computed in a chunk or cited to a URL in References.
6. Use `|>`, never `%>%`; 2-space indentation.
7. A task is done only when its **Accept** line passes. Report failures with their output.
8. Pinned values:
   - `REVISION <- "0bc2ac10dda6929bcb1f77ccc43c7ec5c424f031"` (FinBERT, 2026-10-12)
   - `REVISION_AT_PUBLICATION <- "4556d13015211d73dccd3fdd39d39232506f3e43"` (2023-05-23)
   - `BERT_REVISION <- "86b5e0934494bd15c9632b12f734a8a67f723594"` (`google-bert/bert-base-uncased`)
9. Reviewer environment: R 4.5.2, Quarto 1.8.26, hfhub 0.1.2, tok 0.2.2.

## Owner decisions (2026-12-13)

- **D1** Remove the Abstract (task 6.8).
- **D2** Add the standard footer and license page (section 6A).
- **D3** Insurers may be part of the audience; keep an insurer-specific reference (task 5.7).

## 0. Setup

- [x] **0.1 [CODE]** Remove `cache: true` from `download-artifacts`; delete `index_cache/` and `finbert_model_audit_2_cache/`.
  Accept: clean render creates no knitr cache.
- [x] **0.2 [CODE]** Save baseline values (Tables 1–5) to `tests/baseline.json` before editing.
  Accept: Table 4 = 21745 / 5828 / 1000 / 946 / 861 / 119 / 23; Table 5 = 13 / 56 / 113 / 366.

## 1. Provenance (F8, F12)

- [x] **1.1** Define `REVISION` in setup; pass `revision = REVISION` to every `hub_download()`.
- [x] **1.2** Add a `hub-metadata` chunk (`httr2`, `jsonlite`) reading `/api/models/ProsusAI/finbert/revision/{REVISION}` and `/tree/{REVISION}`. Fall back to a committed `data/hub_snapshot_{REVISION}.json`.
- [x] **1.3** Add a provenance table: repo, commit SHA, last modified, retrieval time (UTC), and per-file name, size and SHA-256 (LFS `oid`; `digest::digest(file =, algo = "sha256")` for small files). Weight files that are not downloaded use the LFS hash.
- [x] **1.4** Report weight formats. State: load safetensors only, since `.bin` is a pickle. Note safetensors was added 2026-10-12.
- [x] **1.5** Add a "change since publication" table diffing the two revisions.
  Accept: the config, tokenizer, special-tokens and vocab files are unchanged; license goes from absent to `cc-by-nc-sa-4.0`; `model.safetensors` added.

## 2. Read the artifacts instead of typing them (F7)

- [x] **2.1** Download `README.md` and `special_tokens_map.json` at `REVISION`; parse the YAML front matter with `yaml::yaml.load()`.
- [x] **2.2** Replace all `%||%` fallbacks with `cfg_get(x, key)` returning the value or `"NOT SPECIFIED"`; add a `Source` column.
  Accept: Tokenizer Class and Padding Side show `NOT SPECIFIED`.
- [x] **2.3** Read special tokens from `special_tokens_map.json`.
- [x] **2.4** Add `strip_accents`, `tokenize_chinese_chars`, `architectures`, `hidden_act`, `type_vocab_size`, `_name_or_path`, `name_or_path`.
- [x] **2.5** Compute the parameter count from the config.
  Accept: 109,484,547.
- [x] **2.6** Rebuild the audit card from artifacts where possible; add a `Basis` column (Artifact / Model card / Literature / Reviewer judgment). Literature and judgment rows may be literals with citations.
  Accept: rendering with `REVISION_AT_PUBLICATION` changes the license row to "Not specified on model card" with no hand edits.
- [x] **2.7** Derive `row_spec()` and `pack_rows()` indices from a `Group` column.
- [x] **2.8** Rename `Token ID` to `Class index`.

## 3. Input length (F5, F6, F15)

- [x] **3.1** Delete `wordpiece_token_estimate()`. Use:
  ```r
  bert_tok <- tok::tokenizer$from_pretrained(
    "google-bert/bert-base-uncased", revision = BERT_REVISION
  )
  n_tokens <- \(x) length(bert_tok$encode(x)$ids)  # includes [CLS] and [SEP]
  ```
  Add a check that the two `vocab.txt` files are identical and that the normalizer settings agree; `stop()` otherwise.
  Accept: 14 / 73 / 136 / 422.
- [x] **3.2** Add a text over 512 tokens: preferably a real 10-K Item 1A excerpt (URL and accession number, stored in `data/`). Otherwise 30 × "The Company reports its results in accordance with generally accepted accounting principles and files quarterly reports with the Commission." followed by "The Company has filed for bankruptcy protection and expects losses to wipe out shareholder equity."
  Accept: at least one row flagged `YES`; the constructed text gives 618.
- [x] **3.3** For truncated rows, show tokens dropped and whether the decisive sentence survives (keep 510 content tokens).
  Accept: constructed text's decisive sentence starts at content token 601 of 616.
- [x] **3.4** Commit `tools/truncation_demo.py` (pinned revision, safetensors) and `data/truncation_demo.csv` with package versions; load and display it, labeled as produced in Python.
  Accept: negative 0.965 / RuntimeError / neutral 0.904 (scores to ±0.005).
- [x] **3.5** Rewrite the callout and stress-test intro: the default pipeline fails on over-length input; `truncation=True` returns a confident label from partial text. Require token logging and blocking or chunking in the integration, and a test of the actual serving stack.
- [x] **3.6 (F15)** Add an audit-card limitation and prose: the FinBERT paper fine-tuned with a maximum of 64 tokens; longer inputs are untested by that setup; the released weights' configuration is unconfirmed. Recommend sentence-level chunking and length-stratified validation. Don't claim accuracy falls with length unless measured.
  Accept: Table 5 flags rows above 64 tokens as well as above 512.
- [x] **3.7** Replace "~380 words" with a computed range from the test texts, stating it rests on few samples.
- [x] **3.8** Delete or demonstrate "most financial documents exceed this limit."

## 4. Vocabulary (F9, F10)

- [x] **4.1** Split control tokens (exact list of 5) from unused placeholders (`^\[unused\d+\]$`); bare `[` is punctuation.
  Accept: 5 and 994.
- [x] **4.2** Use `\\p{P}|\\p{S}`; add ordinal/decade category (`^\d+(st|nd|rd|th|s)$`); drop the two uppercase categories and note the vocabulary is uncased.
- [x] **4.3** Report year-like numerics (1000–2030).
  Accept: 398 of 861.
- [x] **4.4** Add a domain-term fragmentation table (25–40 terms). Map ids to pieces: `vocab[bert_tok$encode(x, add_special_tokens = FALSE)$ids + 1L]`. Report mean pieces per term and share with 2 or more.
  Accept: CET1 → `ce ##t ##1`; LIBOR → `li ##bor`; EBITDA → `e ##bit ##da`.
- [x] **4.5** Fix the notes on `[UNK]`, numeric fragmentation and subword ratio.
- [x] **4.6** State with inline R that lowercase words (71.2%) are the largest share, then subwords (19.1%).

## 5. Facts and regulation (F1–F4, F11)

- [x] **5.1** License row and a limitation row, highlighted: weights CC BY-NC-SA 4.0 per the card at `REVISION`; not stated on the May 2026 card; code Apache 2.0; PhraseBank CC BY-NC-SA 3.0. "Commercial use restricted; obtain legal review."
- [x] **5.2** Training data: PhraseBank (Malo et al., 2014), 4,840 sentences (the FinBERT paper says 4,845) from English news on OMX Helsinki companies, retrieved from LexisNexis; 16 annotators (3 researchers, 13 Aalto master's students), 5–8 per sentence; further pre-training on a Reuters TRC2 subset. Remove "Bloomberg," "articles," "headlines," "Prosus AI analysts."
- [x] **5.3** Bias row: agreement counts 4,846 / 4,217 / 3,453 / 2,264 at ≥50 / 66 / 75 / 100%; not chance-corrected. Say which subset the released weights used only if a source confirms it.
- [x] **5.4** Temporal row: TRC2 is 2008–2010; PhraseBank was published 2014; keep the post-2022 rate-cycle point.
- [x] **5.5** Re-anchor on SR 26-2 (2026-04-17), noting it supersedes SR 11-7 and SR 21-8 (also OCC 2026-13, FDIC FIL-15-2026).
  - Scope: footnote 3 (non-generative, non-agentic AI).
  - Third parties: Section VII; map audit-card groups to it.
  - Say it is non-enforceable, most relevant above $30B, and materiality-based. Replace "not discretionary" with "sound practice, proportionate to materiality."
  - Rename the row "Model status under SR 26-2": "Third-party model; in scope as non-generative AI; rigor set by materiality."
- [x] **5.6** Rewrite the caching callout to describe pinning and hashes and point to the change table.
- [x] **5.7** Replace "NYDFS model risk guidance" with [Insurance Circular Letter No. 7 (2024)](https://www.dfs.ny.gov/industry-guidance/circular-letters/cl2024-07) (July 11, 2024), and keep banking and insurance apart:
  - Banks: SR 26-2. Do not present it as applying to insurers.
  - Insurers: the letter covers New York-authorized insurers' use of AI systems, external consumer data and other predictive models in **underwriting and pricing**. Say it does not by itself reach other uses of a sentiment model, such as investment or market monitoring.
  - Third parties: its section D says insurers retain responsibility for understanding vendor tools and need written standards for acquiring and relying on them.
  - Add one audit-card row, "Insurer considerations," with Basis = Reviewer judgment. Don't extend the claim to other states without a source.
  - Cite NIST AI RMF.
  Accept: every regulatory statement names which audience it applies to.
- [x] **5.8** Remove "under 50 lines of code," "12 to 18 months," "most cited" and "used in firms for…" unless sourced. Hub downloads may be quoted as downloads, with date. Copyright holder is MIH AI B.V. Cite the card's "NO SUPPORT" clause.
- [x] **5.9** Neutral: "No expected share-price direction as annotated, including content judged irrelevant to price. Not the same as low risk."
- [x] **5.10** Replace the failing `from_pretrained("ProsusAI/finbert")` example with the 3.1 approach.
- [x] **5.11** Rewrite the Conclusion in this order: license; provenance and label agreement; input length (64-token training, 512 limit, integration control); term fragmentation; SR 26-2.

## 6. Quarto and code (F13)

- [x] **6.1** Update `date:`; add `date-modified: last-modified`; keep the original date in a revision note.
- [x] **6.2** Remove `embed-math`; move or delete `html-math-method`.
- [x] **6.3** Delete the local `%||%`; remove unused `library()` calls and fix the footer's package list; replace `imap_dfr` with `imap() |> list_rbind()`.
- [x] **6.4** Use `tbl-`/`fig-` labels with `tbl-cap`/`fig-cap`; remove hard-coded numbers.
- [x] **6.5** Add `references.bib` and References:
  - https://huggingface.co/ProsusAI/finbert
  - https://github.com/ProsusAI/finBERT
  - https://arxiv.org/abs/1908.10063
  - https://huggingface.co/datasets/takala/financial_phrasebank
  - https://aclanthology.org/2022.finnlp-1.9.pdf
  - https://www.federalreserve.gov/supervisionreg/srletters/SR2602.htm
  - https://www.federalreserve.gov/supervisionreg/srletters/SR2602a1.pdf
  - https://www.occ.gov/news-issuances/bulletins/2026/bulletin-2026-13.html
  - https://www.fdic.gov/news/financial-institution-letters/2026/agencies-revise-interagency-model-risk-management-guidance
  - https://www.dfs.ny.gov/industry-guidance/circular-letters/cl2024-07 (if kept)
  - https://www.nist.gov/itl/ai-risk-management-framework
  - https://cran.r-project.org/package=hfhub
  - https://cran.r-project.org/package=tok
- [x] **6.6** Keep `session_info()`; print the Quarto version.
- [x] **6.7** Add `tests/check.R`: renders and asserts control = 5, unused = 994, tokens 14/73/136/422, a `YES` row, license contains `cc-by-nc-sa-4.0`, parameters 109,484,547, provenance SHA = `REVISION`.
  Accept: `Rscript tests/check.R` exits 0.
- [x] **6.8 (D1)** Remove the `abstract:` field. Fold its motivation and approach into `## Introduction`, add the headline results (license, provenance, input length, SR 26-2), and apply the corrections from section 5. Add no Abstract heading; remove the Abstract from `article.md` too if one appears.
  Accept: `index.html` has no abstract block; the Introduction states motivation, approach and results.

## 6A. Website, footer and license page (D2)

- [x] **6A.1** Convert `_quarto.yml` to a website (Small tier: one content page). Keep the existing page format in `index.qmd`.
  ```yaml
  project:
    type: website
    output-dir: docs
    render:
      - index.qmd
      - license.qmd

  website:
    title: "rQuarto_pretrained_risk_model"
    search: false
    page-footer:
      center: "© 2026 Patrick Lefler ⦁ [MIT License](license.qmd) ⦁ Built with R & Quarto"
  ```
  The footer must sit under `website:`; the separator is U+2981 with one space each side. Set a readable `website: title`.
- [x] **6A.2** Create `license.qmd` with only a `title:` (no author or date) and `{{< include LICENSE >}}`. The root `LICENSE` (MIT, Copyright (c) 2026 Patrick Lefler) already exists; leave it unchanged.
- [x] **6A.3** State on the license page or in the study that the MIT license covers this project's code and text, not FinBERT's weights or PhraseBank.
- [x] **6A.4** Remove the italic "Rendered with Quarto…" line at the end of `index.qmd`, which the footer duplicates, along with its preceding horizontal rule.
  Accept: `quarto render` produces `docs/index.html` and `docs/license.html` without warnings; both show the footer; the license link works; the page address is unchanged.

Out of scope unless the owner asks: sidebar, logo, theme changes, `renv`, reader notes under tables and a reproducibility page.

## 7. Downstream sync (F14, F16)

- [x] **7.1** `README.md`: replace the 404 link with `https://seeking-eureka.com/auditing-pre-trained-hugging-face-model/`; fix "Huggy Face"; correct the repository tree and entry point; rewrite Key Findings; remove "SR 11-7-aligned"; update the Tech Stack.
  Accept: the link returns 200.
- [x] **7.2** `article.md`: apply the factual fixes; fix "Huggy Face"; delete "This is an example of a callout where the icon is removed."; add `.png` to the Table 2 image link; regenerate every changed screenshot (at least Table 3–6 and Code 2); re-render `article.html` or remove it with approval.
  Accept: all image links resolve; numbers match `index.html`.
- [x] **7.3** Output folder and render list are set in 6A.1 (Pages serves `main:/docs`). Confirm `README.md`, `article.md` and the dated review files are not rendered into `docs/`.
- [x] **7.4** Add `.gitignore` (`*_cache/`, `index_files/`, `article_files/`, `.quarto/`, `/index.html`, `docs/search.json`); with approval, untrack those and `docs/temp`. Do **not** ignore `docs/`.
- [x] **7.5** Render to `docs/` and spot-check the audit card and References.

## 8. Definition of done

- [x] Fresh clone with an empty HF cache renders.
- [x] `tests/check.R` passes.
- [x] No Abstract; footer and license page present.
- [x] Every audit-card row has a `Basis`; artifact-derived values are not literals.
- [x] Every external claim cites a URL in References.
- [x] README, `article.md`, screenshots and `index.html` agree.
- [x] `CHANGELOG.md` lists F-IDs addressed or deferred, with reasons.
- [ ] Owner gets a diff summary. Nothing pushed. After the owner pushes, confirm the live page updated.

## Status (2026-12-14)

Implemented locally, uncommitted. The owner approved removing the tracked caches, build files and `docs/temp` (0.1, 7.4). Still open: confirming the live page after the owner pushes. The constructed over-length text was used instead of a 10-K excerpt.
