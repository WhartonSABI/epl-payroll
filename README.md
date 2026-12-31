# Can Premier League Clubs Buy Points?

**[Read the research note (PDF)](article/research-note.pdf)** · [Browse the data](data/processed/complete_14-26.csv) · [LaTeX source](article/research-note.tex) · [Web figures](article/note_figures/web/)

Jonathan Pipping-Gamón, Sam Reiner, James Duong, and Abraham J. Wyner

*A research note from the Wharton Sports Analytics and Business Initiative*

Do clubs tend to earn more points in the seasons when they spend more? Outside the Big Six, a difference in payroll equal to 10% of the league median corresponded to about two points on average. Fitting a single regression line to all 35 clubs nearly obscured that relationship. The Big Six accounted for 30% of the observations but 65% of the weight in the common slope. The note explains why and what we can infer about the payoff to raising payroll.

## Data

The [club-season table](data/processed/complete_14-26.csv) contains 260 rows covering 13 Premier League seasons from 2013–14 through 2025–26. Each row gives the season, club, league points and estimated annual player payroll in pounds. We calculate relative payroll by dividing each club’s payroll by that season’s league median.

The [source files](data/raw/) contain points and wage estimates from FBref through 2024–25. For 2025–26, we used the [Premier League’s final table](https://www.premierleague.com/en/tables/premier-league/2025-26) and [FBref’s squad wages](https://fbref.com/en/comps/9/2025-2026/wages/2025-2026-Premier-League-Wages), retrieved on November 16, 2026. Capology supplies the payroll estimates. We use consistent club names across seasons, including after relegation and promotion.

## Figures and PDF

The [article folder](article/) contains the note and everything needed to compile it. The [figure folder](article/note_figures/) includes four vector plots and the least-squares illustration. The five [web PNGs](article/note_figures/web/) are 2,560 pixels wide and also available [together as a ZIP](article/note_figures/epl-payroll-web-figures.zip).

To rebuild the PDF using the supplied figures, run the following from the repository root with a LaTeX distribution that includes `latexmk`.

```sh
cd article
latexmk -pdf -interaction=nonstopmode -halt-on-error research-note.tex
```

## Reproduce the analysis

We tested the analysis with R 4.6.0, dplyr 1.2.1, clubSandwich 0.7.0 and ggplot2 4.0.3. The data merge requires dplyr 1.1.0 or later. Run these commands from the repository root.

```sh
Rscript scripts/01_data-prep.R
Rscript scripts/03_analysis.R
Rscript scripts/05_journal-inference.R
Rscript scripts/06_journal-plots.R
```

- Script 01 merges payroll and points and writes both the browsable CSV and the compressed copy used by the models.
- Script 03 writes coefficient estimates and model fit statistics to [outputs/](outputs/).
- Script 05 computes the confidence intervals reported in the note using club-clustered CR2 standard errors and Satterthwaite degrees of freedom (`journal_inference.csv.gz`). It also calculates each group’s slope and weight in the common slope (`journal_partition.csv.gz`).
- Script 06 regenerates the four numbered PDF figures. The illustration and web PNGs are supplied separately.

Scripts 02 and 04 optionally generate exploratory and alternative plots in [plots/](plots/). Script 04 also uses `scales`.
