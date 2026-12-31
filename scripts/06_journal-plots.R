# Run from the repository root: Rscript scripts/06_journal-plots.R
source("scripts/00_common.R")
library(ggplot2)

# The note reports the club-clustered intervals from script 05 in the captions.
data <- add_payroll_features(read_complete_data())
models <- fit_article_models(data)
centered <- data |>
  group_by(team) |>
  mutate(
    payroll_centered = relative_annual_wages - mean(relative_annual_wages),
    points_centered = points - mean(points)
  ) |>
  ungroup() |>
  mutate(weight = payroll_centered^2 / sum(payroll_centered^2))

plot_dir <- "article/note_figures"
dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
navy <- "#011F5B"
neutral <- "#627F96"
colors <- c("Other" = "#25739B", "Big Six" = "#990000")

plot_theme <- theme_minimal(base_size = 12) +
  theme(
    legend.position = "none",
    panel.grid.minor = element_blank(),
    axis.title = element_text(color = navy),
    axis.title.x = element_text(margin = margin(t = 7)),
    axis.title.y = element_text(margin = margin(r = 7)),
    panel.grid.major = element_line(color = "#E2E6EB", linewidth = 0.3),
    plot.margin = margin(6, 8, 6, 6)
  )

# 1. Show all club-seasons together, without identifying the groups.
pooled_slope <- unname(coef(models$pooled)["relative_annual_wages"])
pooled_intercept <- unname(coef(models$pooled)["(Intercept)"])
pooled_range <- range(data$relative_annual_wages)
pooled <- ggplot(data, aes(relative_annual_wages, points)) +
  geom_point(color = neutral, size = 2.1, alpha = 0.56) +
  annotate(
    "segment", x = pooled_range[1], xend = pooled_range[2],
    y = pooled_intercept + pooled_slope * pooled_range[1],
    yend = pooled_intercept + pooled_slope * pooled_range[2],
    color = navy, linewidth = 1.05
  ) +
  annotate(
    "text", x = pooled_range[2], y = pooled_intercept + pooled_slope * pooled_range[2] + 7,
    label = sprintf("Slope  %+.2f", pooled_slope), hjust = 1,
    color = navy, size = 3.85, fontface = "bold"
  ) +
  scale_x_continuous(breaks = seq(0, 3.5, 0.5)) +
  scale_y_continuous(breaks = seq(0, 100, 20)) +
  labs(x = "Relative payroll (payroll / league median)", y = "League points") +
  plot_theme

# Keep each dot in the same position as the reader moves from Figures 2 to 4.
centered_axes <- ggplot(centered, aes(payroll_centered, points_centered)) +
  geom_hline(yintercept = 0, color = "#A3AFBB", linewidth = 0.45) +
  geom_vline(xintercept = 0, color = "#A3AFBB", linewidth = 0.45) +
  scale_x_continuous(limits = c(-0.88, 1.30), breaks = seq(-0.75, 1, 0.25),
                     expand = expansion(mult = 0)) +
  scale_y_continuous(limits = c(-36, 36), breaks = seq(-30, 30, 10),
                     expand = expansion(mult = 0)) +
  labs(x = "Relative payroll minus club average", y = "Points minus club average") +
  plot_theme

# 2. Compare clubs with themselves, still fitting a single slope.
within_slope <- unname(coef(models$club_fe)["relative_annual_wages"])
within_range <- range(centered$payroll_centered)
within <- centered_axes +
  geom_point(color = neutral, size = 2.1, alpha = 0.56) +
  annotate(
    "segment", x = within_range[1], xend = within_range[2],
    y = within_range[1] * within_slope, yend = within_range[2] * within_slope,
    color = navy, linewidth = 1.05
  ) +
  annotate(
    "text", x = within_range[2] + 0.035, y = within_range[2] * within_slope,
    label = sprintf("All clubs  %+.2f", within_slope), hjust = 0,
    color = navy, size = 3.85, fontface = "bold"
  )

# 3. Introduce club groups only when the text asks about different slopes.
other_slope <- unname(coef(models$interaction)["relative_annual_wages"])
big_six_slope <- other_slope +
  unname(coef(models$interaction)["relative_annual_wages:big_six"])
segments <- centered |>
  group_by(big_six_group) |>
  summarize(x = min(payroll_centered), xend = max(payroll_centered), .groups = "drop") |>
  mutate(
    slope = if_else(big_six_group == "Big Six", big_six_slope, other_slope),
    y = slope * x, yend = slope * xend,
    label = sprintf(
      "%s  %+.2f", if_else(big_six_group == "Other", "Other clubs", "Big Six"), slope
    )
  )

partition <- centered_axes +
  geom_point(aes(color = big_six_group), size = 2.1, alpha = 0.43) +
  geom_segment(
    data = segments,
    aes(x = x, y = y, xend = xend, yend = yend, color = big_six_group),
    inherit.aes = FALSE, linewidth = 1.15
  ) +
  geom_text(
    data = segments,
    aes(x = xend, y = yend, label = label, color = big_six_group),
    inherit.aes = FALSE, nudge_x = 0.035, hjust = 0, size = 3.85, fontface = "bold"
  ) +
  scale_color_manual(values = colors)

# 4. Scale area by each observation's share of the within-club payroll
# sum of squares. Show both groups' shares on the same scale.
shares <- centered |>
  group_by(big_six_group) |>
  summarize(n = n(), weight = sum(weight), .groups = "drop") |>
  mutate(
    group = if_else(big_six_group == "Other", "Other clubs", "Big Six"),
    dot_share = sprintf("%.0f%%", 100 * n / sum(n)),
    weight_share = sprintf("%.1f%%", 100 * weight),
    y = if_else(big_six_group == "Other", 25.5, 20)
  )

weights <- centered_axes +
  # Clear the grid behind the key while leaving the data layer on top.
  annotate("rect", xmin = 0.5, xmax = Inf, ymin = 17, ymax = Inf, fill = "white") +
  geom_point(
    aes(size = weight, color = big_six_group),
    shape = 16, stroke = 0, alpha = 0.60
  ) +
  scale_size_area(max_size = 5.7) +
  geom_point(
    data = filter(centered, abs(payroll_centered) > 0.5),
    aes(color = big_six_group), shape = 1, size = 6.5, stroke = 0.55
  ) +
  annotate(
    "text", x = c(0.98, 1.26), y = 31, label = c("Dots", "Weight"),
    hjust = 1, size = 3.4, color = navy
  ) +
  geom_text(
    data = shares, aes(x = 0.515, y = y, label = group, color = big_six_group),
    inherit.aes = FALSE, hjust = 0, size = 3.4, fontface = "bold"
  ) +
  geom_text(
    data = shares, aes(x = 0.98, y = y, label = dot_share, color = big_six_group),
    inherit.aes = FALSE, hjust = 1, size = 3.4, fontface = "bold"
  ) +
  geom_text(
    data = shares, aes(x = 1.26, y = y, label = weight_share, color = big_six_group),
    inherit.aes = FALSE, hjust = 1, size = 3.4, fontface = "bold"
  ) +
  scale_color_manual(values = colors)

for (name in c("pooled", "within", "partition", "weights")) {
  ggsave(
    file.path(plot_dir, paste0(name, ".pdf")), get(name),
    width = 6.5, height = 3.35, device = "pdf", bg = "white"
  )
}
message("Saved research note figures to ", plot_dir)
