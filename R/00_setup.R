# Packages, settings and shared helpers.
library(dplyr)
library(forcats)
library(ggplot2)
library(glue)
library(hfhub)
library(httr2)
library(jsonlite)
library(kableExtra)
library(knitr)
library(purrr)
library(readr)
library(scales)
library(sessioninfo)
library(stringr)
library(tibble)
library(tok)

brand_secondary <- "#16213E"
brand_accent    <- "#0F3460"
brand_highlight <- "#E94560"
brand_text      <- "#1A1A2E"

params <- yaml::read_yaml("params.yaml")
model_id <- params$model_id
REVISION_CURRENT        <- params$revision_current
REVISION_AT_PUBLICATION <- params$revision_at_publication
BERT_REVISION           <- params$bert_revision
# The environment variable lets tests audit another revision without edits.
REVISION <- Sys.getenv("FINBERT_REVISION", REVISION_CURRENT)

NOT_SPECIFIED <- "NOT SPECIFIED"
cfg_get <- function(x, key) {
  value <- x[[key]]
  if (is.null(value)) NOT_SPECIFIED else paste(unlist(value), collapse = ", ")
}

style_table <- function(x, ...) {
  kable_styling(
    x,
    bootstrap_options = c("striped", "hover", "condensed"),
    position = "left",
    font_size = 13,
    ...
  )
}
