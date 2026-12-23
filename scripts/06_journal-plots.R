source("scripts/00_common.R")

required <- c("ggplot2", "scales")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) {
  stop("Missing packages: ", paste(missing, collapse = ", "), call. = FALSE)
}
library(ggplot2)

# These figures show point estimates. Cluster-adjusted confidence intervals
# are reported in the draft's results table and split-plot caption (script 05).
data <- add_payroll_features(read_complete_data())
models <- fit_article_models(data)
centered <- data |>
  group_by(team) |>
  mutate(
    payroll_centered = relative_annual_wages - mean(relative_annual_wages),
    points_centered = points - mean(points)
  ) |>
  ungroup()

plot_dir <- "article/journal_figures"
dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
blue <- "#011F5B"
colors <- c("Other" = "#6297B8", "Big Six" = "#990000")

plot_theme <- theme_minimal(base_size = 12) +
  theme(
    legend.position = "top", legend.title = element_blank(),
    legend.justification = "left", panel.grid.minor = element_blank(),
    axis.title = element_text(color = blue),
    panel.grid.major = element_line(color = "#E6E8EB", linewidth = 0.3),
    plot.margin = margin(8, 12, 8, 8)
  )

pooled <- ggplot(data, aes(relative_annual_wages, points)) +
  geom_point(aes(color = big_six_group), size = 2.2, alpha = 0.75) +
  geom_abline(
    intercept = unname(coef(models$pooled)["(Intercept)"]),
    slope = unname(coef(models$pooled)["relative_annual_wages"]),
    color = blue, linewidth = 0.9
  ) +
  scale_color_manual(values = colors, labels = c("Non-Big Six", "Big Six")) +
  labs(x = "Payroll / season-median payroll", y = "League points") +
  plot_theme

within_base <- ggplot(centered, aes(payroll_centered, points_centered)) +
  geom_hline(yintercept = 0, color = "#9AA0A6", linewidth = 0.5) +
  geom_vline(xintercept = 0, color = "#9AA0A6", linewidth = 0.5) +
  geom_point(aes(color = big_six_group), size = 2.2, alpha = 0.75) +
  scale_color_manual(values = colors, labels = c("Non-Big Six", "Big Six")) +
  labs(
    x = "Relative payroll minus club average",
    y = "League points minus club average"
  ) +
  plot_theme

within <- within_base +
  geom_abline(
    intercept = 0,
    slope = unname(coef(models$club_fe)["relative_annual_wages"]),
    color = blue, linewidth = 0.9
  )

other_slope <- unname(coef(models$interaction)["relative_annual_wages"])
big_six_slope <- other_slope +
  unname(coef(models$interaction)["relative_annual_wages:big_six"])
segments <- centered |>
  group_by(big_six_group) |>
  summarize(x = min(payroll_centered), xend = max(payroll_centered), .groups = "drop") |>
  mutate(
    slope = if_else(big_six_group == "Big Six", big_six_slope, other_slope),
    y = slope * x, yend = slope * xend
  )

label_x <- max(segments$xend[segments$big_six_group == "Other"]) + 0.04
line_labels <- data.frame(
  big_six_group = factor(c("Other", "Big Six"), levels = c("Other", "Big Six")),
  x = label_x,
  y = c(
    max(segments$yend[segments$big_six_group == "Other"]) + 3,
    min(segments$yend[segments$big_six_group == "Big Six"]) - 4
  ),
  label = c(
    sprintf("Non-Big Six: %+.1f", other_slope),
    sprintf("Big Six: %+.1f", big_six_slope)
  )
)

partition <- ggplot(centered, aes(payroll_centered, points_centered)) +
  geom_hline(yintercept = 0, color = "#B6BDC5", linewidth = 0.45) +
  geom_vline(xintercept = 0, color = "#B6BDC5", linewidth = 0.45) +
  geom_point(aes(color = big_six_group), size = 1.65, alpha = 0.28) +
  geom_segment(
    data = segments,
    aes(x = x, y = y, xend = xend, yend = yend, color = big_six_group),
    inherit.aes = FALSE, linewidth = 1.25
  ) +
  geom_text(
    data = line_labels,
    aes(x = x, y = y, label = label, color = big_six_group),
    inherit.aes = FALSE, hjust = 0, size = 4, fontface = "bold"
  ) +
  scale_color_manual(values = c("Other" = "#367B9C", "Big Six" = "#990000")) +
  scale_x_continuous(
    limits = c(min(centered$payroll_centered) - 0.05, label_x + 0.65),
    breaks = c(-0.5, 0, 0.5, 1)
  ) +
  labs(
    x = "Relative payroll minus club average",
    y = "Points minus club average"
  ) +
  plot_theme +
  theme(legend.position = "none", plot.margin = margin(8, 12, 8, 8))

for (name in c("pooled", "within", "partition")) {
  ggsave(
    file.path(plot_dir, paste0(name, ".pdf")), get(name),
    width = if (name == "partition") 6.5 else 7,
    height = 3.8, device = "pdf", bg = "white"
  )
}

# The first two stages: pooled and common within-club regressions.
# The Big Six split appears separately in the full-width partition plot.
note_theme <- theme(
  text = element_text(size = 10),
  axis.title = element_text(size = 10),
  axis.text = element_text(size = 9),
  legend.position = "bottom",
  legend.justification = "center",
  legend.text = element_text(size = 9),
  legend.key.width = grid::unit(0.8, "lines"),
  plot.title = element_text(size = 11, face = "bold"),
  plot.margin = margin(5, 5, 5, 5)
)
note_pooled <- pooled +
  labs(title = "Across the league", x = "Payroll / season median") +
  note_theme
note_within <- within +
  labs(
    title = "Within clubs",
    x = "Relative payroll minus club average",
    y = "Points minus club average"
  ) +
  note_theme

grDevices::pdf(file.path(plot_dir, "note-comparison.pdf"), width = 6.5, height = 3.3)
grid::grid.newpage()
grid::pushViewport(grid::viewport(layout = grid::grid.layout(1, 2)))
print(note_pooled, newpage = FALSE,
      vp = grid::viewport(layout.pos.row = 1, layout.pos.col = 1))
print(note_within, newpage = FALSE,
      vp = grid::viewport(layout.pos.row = 1, layout.pos.col = 2))
grDevices::dev.off()
message("Saved journal figures to ", plot_dir)
