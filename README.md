# EPL Payroll and Points

This repository supports an article for Wharton Sports Analytics and Business Initiative on the relationship between Premier League wage spending and league points from 2013-14 through 2025-26. The analysis covers 260 club-seasons across 13 completed seasons.

The main result is that payroll and points are strongly related in pooled league data, but the average within-club relationship weakens once club identity is controlled for. The clearest split is in the interaction model: payroll is strongly associated with points for non-Big-Six clubs, while the Big Six slope is statistically unclear.

## Data Sources

The raw files keep the historical FBref data through 2024-25. For 2025-26, the points are from the [Premier League's final table](https://www.premierleague.com/en/tables/premier-league/2025-26), and the wages are the annual squad wages in pounds from [FBref's Squad Wages table](https://fbref.com/en/comps/9/2025-2026/wages/2025-2026-Premier-League-Wages), supplied by Capology. The 2025-26 data were retrieved on November 16, 2026. Club names follow the historical files so a returning club keeps the same identity. The wage figures are estimates and can differ from actual club wage spending.

## Repository Structure

- `data/raw/`: source wage and points CSVs.
- `data/processed/`: merged club-season dataset used by the models.
- `scripts/`: reproducible R pipeline.
- `outputs/`: model estimates and fit statistics.
- `article/`: LaTeX article, publication figures, and compiled PDF.
- `plots/`: exploratory plot output.

## Requirements

The analysis uses R with these packages:

- `dplyr` (1.1.0 or later)
- `ggplot2`
- `scales`

To build the PDF, install a LaTeX distribution with `latexmk`.

## Reproduce The Pipeline

Run these commands from the repository root:

```sh
Rscript scripts/01_data-prep.R
Rscript scripts/02_eda.R
Rscript scripts/03_analysis.R
Rscript scripts/04_article-plots.R
```

Then compile the article:

```sh
cd article
latexmk -pdf -interaction=nonstopmode main.tex
```

## Key Outputs

- `outputs/model_estimates.csv.gz`: coefficient estimates used in the article.
- `outputs/model_fit.csv.gz`: adjusted R-squared, residual standard error, and sample size by model.
- `article/01_overall_relationship.png`: pooled payroll-points relationship.
- `article/02_team_effects.png`: within-club demeaned relationship.
- `article/03_big_six_interaction.png`: Big Six vs non-Big-Six interaction slopes.
- `article/main.pdf`: compiled article draft.

## Clustered inference

After the main pipeline, run the following commands from the repository root.
The inference script requires `clubSandwich` (tested with version 0.7.0).

```sh
Rscript scripts/05_journal-inference.R
Rscript scripts/06_journal-plots.R
```

The first script writes club-clustered CR2 standard errors, Satterthwaite
tests and confidence intervals to `outputs/journal_inference.csv.gz`.
The group slopes and their weights in the common within-club slope are in
`outputs/journal_partition.csv.gz`. The second script generates comparison
and slope figures locally in `article/journal_figures/`.
