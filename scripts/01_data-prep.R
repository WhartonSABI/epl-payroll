required_packages <- c("dplyr")
missing_packages <- required_packages[!vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)]

if (length(missing_packages) > 0) {
  stop(
    "Missing required R packages: ",
    paste(missing_packages, collapse = ", "),
    ". Install them before running the pipeline.",
    call. = FALSE
  )
}

library(dplyr)

wages <- read.csv("data/raw/wages_14-26.csv.gz", stringsAsFactors = FALSE)
points <- read.csv("data/raw/points_14-26.csv.gz", stringsAsFactors = FALSE)
keys <- c("season", "team")

for (input in list(points, wages)) {
  if (anyNA(input[keys]) || anyDuplicated(input[keys]) || any(table(input$season) != 20L)) {
    stop("Each input must have 20 distinct clubs per season and no missing club-season keys.", call. = FALSE)
  }
}

if (any(!is.finite(points$points) | points$points < 0) ||
    any(!is.finite(wages$annual_wages_gbp) | wages$annual_wages_gbp <= 0)) {
  stop("Expected nonnegative points and positive annual wages for all club-seasons.", call. = FALSE)
}

complete <- points |>
  inner_join(wages, by = keys, unmatched = "error") |>
  select(season, team, points, annual_wages_gbp)

dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
# GitHub displays the plain CSV as a table. The analysis reads the gzip copy.
csv_path <- "data/processed/complete_14-26.csv"
for (destination in list(csv_path, gzfile(paste0(csv_path, ".gz")))) {
  write.csv(complete, destination, quote = FALSE, row.names = FALSE)
}

message("Wrote ", csv_path, " and its gzip copy (", nrow(complete), " rows)")
