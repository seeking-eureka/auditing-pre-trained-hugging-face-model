# Writes the offline fallback used by index.qmd when the Hub API is unreachable.
# Usage: Rscript tools/make_hub_snapshot.R
library(httr2)

params <- yaml::read_yaml("params.yaml")
revisions <- c(params$revision_current, params$revision_at_publication)

get_json <- function(url) {
  request(url) |> req_timeout(30) |> req_perform() |> resp_body_json()
}

for (rev in revisions) {
  base <- "https://huggingface.co/api/models/ProsusAI/finbert"
  info <- get_json(paste0(base, "/revision/", rev))
  snapshot <- list(
    retrieved    = format(Sys.time(), "%Y-%m-%d %H:%M UTC", tz = "UTC"),
    sha          = info$sha,
    lastModified = info$lastModified,
    tree         = get_json(paste0(base, "/tree/", rev))
  )
  jsonlite::write_json(
    snapshot, file.path("data", paste0("hub_snapshot_", rev, ".json")),
    auto_unbox = TRUE, pretty = TRUE
  )
}
