# Run from the repository root: Rscript scripts/05_journal-inference.R
# Adds journal inference and the regression partition identity without changing
# the existing models or article outputs. Requires clubSandwich (tested: 0.7.0).
source("scripts/00_common.R")

if (!requireNamespace("clubSandwich", quietly = TRUE)) {
  stop(
    "Missing required R package: clubSandwich. Install it before running this script.",
    call. = FALSE
  )
}

data <- add_payroll_features(read_complete_data())
models <- fit_article_models(data)

# Club clustering allows errors to be correlated across seasons within a club.
# CR2 adjusts the covariance estimate for small-sample bias; Satterthwaite
# degrees of freedom are coefficient-specific, rather than simply clubs - 1.
# This does not accommodate dependence between different clubs or identify
# causal effects. In particular, only six clubs inform the Big Six slope.
inference_row <- function(model, term, model_name, coefficient_name) {
  covariance <- clubSandwich::vcovCR(model, cluster = data$team, type = "CR2")
  coefficient_test <- clubSandwich::coef_test(
    model,
    vcov = covariance,
    test = "Satterthwaite",
    coefs = term
  )
  interval <- clubSandwich::conf_int(
    model,
    vcov = covariance,
    level = 0.95,
    test = "Satterthwaite",
    coefs = term
  )

  data.frame(
    model = model_name,
    coefficient = coefficient_name,
    term = term,
    estimate = coefficient_test$beta,
    std_error = coefficient_test$SE,
    degrees_freedom = coefficient_test$df_Satt,
    p_value = coefficient_test$p_Satt,
    conf_low = interval$CI_L,
    conf_high = interval$CI_U,
    conf_level = 0.95,
    covariance = "CR2",
    test = "Satterthwaite",
    cluster_variable = "team",
    n = nobs(model),
    n_clusters = length(unique(data$team)),
    clubSandwich_version = as.character(utils::packageVersion("clubSandwich")),
    stringsAsFactors = FALSE
  )
}

journal_inference <- bind_rows(
  inference_row(
    models$pooled, "relative_annual_wages",
    "Pooled linear", "Relative wage bill"
  ),
  inference_row(
    models$club_fe, "relative_annual_wages",
    "Club fixed effects", "Common within-club wage slope"
  ),
  inference_row(
    models$interaction, "relative_annual_wages",
    "Interaction model", "Non-Big-Six wage slope"
  ),
  # The equivalent reparameterization estimates the Big Six slope directly,
  # retaining its covariance and coefficient-specific Satterthwaite correction.
  inference_row(
    models$interaction_big_six_base, "relative_annual_wages",
    "Interaction model", "Big Six wage slope"
  ),
  inference_row(
    models$interaction, "relative_annual_wages:big_six",
    "Interaction model", "Big Six minus non-Big-Six wage slope"
  )
)

# After removing club means, the common slope is a weighted average of the two
# group slopes. The weights are payroll sums of squares, not observation shares.
club_centered <- data |>
  group_by(team) |>
  mutate(
    payroll_centered = relative_annual_wages - mean(relative_annual_wages),
    points_centered = points - mean(points)
  ) |>
  ungroup()

journal_partition <- club_centered |>
  group_by(big_six_group) |>
  summarize(
    n = n(),
    n_clubs = n_distinct(team),
    payroll_sum_squares = sum(payroll_centered^2),
    payroll_points_cross_product = sum(payroll_centered * points_centered),
    .groups = "drop"
  ) |>
  mutate(
    within_club_slope = payroll_points_cross_product / payroll_sum_squares,
    slope_weight = payroll_sum_squares / sum(payroll_sum_squares),
    weighted_slope_contribution = slope_weight * within_club_slope
  )

dir.create("outputs", showWarnings = FALSE)
write.csv(journal_inference, gzfile("outputs/journal_inference.csv.gz"), row.names = FALSE)
write.csv(journal_partition, gzfile("outputs/journal_partition.csv.gz"), row.names = FALSE)

print(journal_inference)
print(journal_partition)
message("Wrote outputs/journal_inference.csv.gz and outputs/journal_partition.csv.gz")
