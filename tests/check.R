# Renders the study in a temporary copy and checks the key numbers.
# Usage (from the project root): Rscript tests/check.R
library(xml2)

work <- tempfile("check-")
dir.create(work)
items <- c(list.files(pattern = "\\.qmd$"), "LICENSE", "_quarto.yml", "_brand.yml",
           "params.yaml", "theme.scss", "references.bib", "data", "R", "assets")
# The copy has no .Rprofile, so hand the child process this session's library.
Sys.setenv(R_LIBS = paste(.libPaths(), collapse = .Platform$path.sep))
stopifnot(all(file.copy(items, work, recursive = TRUE)))

params <- yaml::read_yaml("params.yaml")
pinned <- params$revision_current
publication <- params$revision_at_publication

render <- function(revision, pages) {
  Sys.setenv(FINBERT_REVISION = revision)
  owd <- setwd(work)
  on.exit(setwd(owd))
  lapply(setNames(pages, pages), \(name) {
    status <- system2("quarto", c("render", paste0(name, ".qmd"), "--quiet"))
    if (status != 0) stop("Render failed: ", name, " at ", revision)
    read_html(file.path(work, "docs", paste0(name, ".html")))
  })
}

# Table cells as a character matrix-like list of rows, found by the Quarto label.
rows_of <- function(page, id) {
  rows <- xml_find_all(page, sprintf("//*[@id='%s']//tbody/tr", id))
  lapply(rows, \(r) trimws(xml_text(xml_find_all(r, "./td"))))
}
value_of <- function(page, id, key, column = 2) {
  hit <- Filter(\(r) length(r) >= column && r[1] == key, rows_of(page, id))
  if (!length(hit)) stop("No row '", key, "' in ", id)
  hit[[1]][column]
}

pages <- render(pinned, c("index", "model-files", "input-length", "governance"))
files <- pages[["model-files"]]
lengths_page <- pages[["input-length"]]
card <- pages[["governance"]]

stopifnot(
  value_of(files, "tbl-vocab", "Control token") == "5",
  value_of(files, "tbl-vocab", "Unused placeholder") == "994",
  identical(
    vapply(rows_of(lengths_page, "tbl-context"), \(r) r[3], "")[1:4],
    c("14", "73", "136", "422")
  ),
  any(vapply(rows_of(lengths_page, "tbl-context"), \(r) r[6] == "YES", TRUE)),
  grepl("cc-by-nc-sa-4.0", value_of(card, "tbl-audit-card", "Weights license"),
        fixed = TRUE),
  value_of(card, "tbl-audit-card", "Parameters") == "109,484,547",
  value_of(card, "tbl-audit-card", "Revision (commit SHA)") == pinned,
  value_of(files, "tbl-tokenizer-config", "Tokenizer Class") == "NOT SPECIFIED",
  value_of(files, "tbl-tokenizer-config", "Padding Side") == "NOT SPECIFIED",
  grepl(pinned, xml_text(xml_find_first(files, "//*[@id='tbl-provenance']")),
        fixed = TRUE),
  length(xml_find_all(pages[["index"]], "//*[@class='abstract']")) == 0
)

demo <- read.csv("data/truncation_demo.csv", comment.char = "#")
stopifnot(
  identical(demo$result, c("negative", "RuntimeError", "neutral")),
  abs(demo$score[1] - 0.965) < 0.005,
  abs(demo$score[3] - 0.904) < 0.005
)

old_page <- render(publication, "governance")[[1]]
stopifnot(
  value_of(old_page, "tbl-audit-card", "Weights license") ==
    "Not specified on model card"
)

cat("All checks passed.\n")
