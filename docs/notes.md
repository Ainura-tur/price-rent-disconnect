# Notes on the replication package

These notes hold the detail that README.md leaves out: how the stages run,
which outputs the December 2026 version does not use, data notes, optional
packages, and the record of reproduction checks.

## Running the stages

- `run_all.R` first checks the raw inputs (`code/verify_raw.R`), then runs the
  stages in the order its header lists. It writes a log of the run to `logs/`,
  with `sessionInfo()`, a checksum for every script, and each stage's output
  and warnings.
- Each stage can also run alone from the repository root, for example
  `Rscript code/02f_new_lease_tests.R`. Its header lists what it reads and
  writes.
- `output/` is not in the repository; a full run rebuilds it.
- Run times. Without the bootstrap, the R stages take about 37 minutes on two
  cores. The bootstrap and the Monte Carlo add about 40 minutes on a six-core
  laptop. The Python scripts take about five minutes on four cores. Stage 4d
  re-estimates the model under 13 assumptions about investor purchases, which
  takes about five minutes.
- The bootstrap saves each chunk of 30 draws as it finishes, so an
  interrupted run resumes where it stopped. Each draw sets its own seed, so
  the number of cores does not change the results. On Windows, six chunks run
  side by side, each in its own R process. On macOS and Linux, each chunk
  forks across all cores. `Rscript code/05_bootstrap.R 8 1 30` runs one chunk
  by hand.
- Stages 5, 5c and 5b run only with `--bootstrap`. Stage 5c runs before 5b
  because it sources `04_model_matching.R`, which redraws Figure 3 without
  bands. Stage 4c reads the block-8 bootstrap draws, so it runs after them, or
  in a later run that finds a full set in `output/`. Stage 6 runs last,
  because earlier stages write older versions of its figures.
- `04e_window_matching.R` ends by running `04c_inflation.R` on two of its
  versions. That part needs no bootstrap draws, and the paper does not use it.
- `01c` and `01d` run only when the NSW bond records are in
  `raw_rev/nsw/bonds/`, and `01b` only when `raw_rev/` exists. `01c` rewrites
  `clean_rev/new_lease_rents_syd_hedonic.csv`.

## Numbering and results the December version does not use

- Comments inside the stage scripts use the numbering of the November 2026
  version. README.md uses the December numbering.
- Several stages also write results that the November version reported and
  the December version does not, such as `04c_inflation.R` (credit conditions
  and measured inflation) and the shift-share IV in `02_estimate.R`.
- `docs/STRUCTURE.md` and `docs/PIPELINE_README.md` describe earlier versions
  of the pipeline, from before the scripts moved to `code/`. The section
  "Refreshing data next quarter" in `docs/STRUCTURE.md` still applies.
- The October 2026 pipeline drew the APRA table with `03e_cr_table_figure.R`
  (branch `revision-pipeline-oct2026`), which this pipeline does not use.
- `03_figures.R` draws an earlier version of Figure A.1,
  `output/fig_transmission.pdf`. The paper's figure is TikZ code in its LaTeX
  source.
- Until December 2026 the repository also offered a dependency-tracked
  pipeline (`_targets.R`, `R/functions.R`) for stages 01 to 04b. It was
  removed because `run_all.R` runs every stage; git history keeps it.

## Data notes

- Credit. Every estimate in the paper uses seasonally adjusted investor loan
  commitments (`inv_commit_sa`, ABS Lending Indicators). The original series
  (`inv_commit`) is kept for the checks that compare the two.
- Dating. Net migration, dwelling completions and the wage price index are
  dated by the quarter they describe. The legacy file `raw/panel_main.csv`
  held all three one quarter early. `01_build_panel.R` replaces them with the
  ABS releases (3101.0, 8752.0 and 6345.0), matched by series ID.
- Rents on new leases. `01b_new_lease_rents.R` chains quarterly changes in
  median rents of new bonds within fixed cells of dwelling type and bedrooms,
  weighted by each cell's share of new bonds. It removes each city's mean
  change by quarter of the year. For Sydney it takes those means separately
  before and from September 2017, because DCJ's rent tables, used from then,
  are far more seasonal than its earlier time series (version 7, December
  2026). Perth has no published bond medians.

## Optional packages

- `ivcrtest` for `03g_cr_endpoints.R`:
  `remotes::install_github("Ainura-tur/ivcrtest")`. Without it, `run_all.R`
  skips that stage; the endpoints it computes are already recorded in
  `03f_missing_figures.R`.
- `fixest` for the shift-share (Bartik) IV in section 5 of `02_estimate.R`.
  The paper no longer reports that IV, and the stage skips it when `fixest` is
  absent.
- `pco` for the panel cointegration checks in `02_estimate.R`. Without it,
  the stage falls back to group-mean residual ADF tests.
- `pdftools` for `01b_new_lease_rents.R` to read the DCJ report PDFs, which it
  uses only as a check on DCJ's time series.
- `ggrepel` for the labels in `01d_sydney_bond_plots.R`.
- `jsonlite` and `curl` for `code/extras/fetch_rent_reports.R`.
- The panel titles of Figure S7.1 use Greek letters, which need R in a UTF-8
  locale (Windows R 4.2 or later, and most macOS and Linux set-ups).

## Reproduction checks

- 6 November 2026. The November results came from R 4.5.2 on Windows 11. A
  full run with R 4.5.3 on Linux, bootstrap included, reproduced every table
  that the December version keeps from the November version, with one small
  exception. The data pin down κ and η only weakly (the ridge in Figure S7.1),
  so a few Monte Carlo estimates stop at different points on the ridge on
  different platforms. On Linux, 90 percent of the Monte Carlo estimates of κ
  lie between 0.02 and 0.68, against 0.03 to 0.66 in Online Appendix S7.3.
- 10 December 2026. Stages 01, 02c, 02f and 04 with R 4.3.3 on Linux, and the
  Python scripts, reproduced Tables S2.2–S2.3 and the four-city results with
  the version 7 index of rents on new leases.
- 11 December 2026. `sh analysis/run_all.sh` with Python 3.13 reproduced every
  file in `results/` to rounding error, except that 12 to 18 of the 399
  bootstrap refits of the model stop at different points on the κ–η ridge;
  the percentiles do not change.
- 11 December 2026, fresh clone. With R 4.3.3 and Python 3.13 on Linux, on two
  cores, `Rscript run_all.R`, stages 2g, 2h and both 4e scripts, and
  `sh analysis/run_all.sh` ran without errors. They reproduced Tables 2, 3,
  S1.1, S2.1, S3.1, S3.2, S3.3 and S7.1, the estimates and distances in
  Table 4, the growth figures in the Introduction, and every file in
  `results/` (`analysis/README.md` gives the details). Stages 1b to 1d and the
  bootstrap did not run; a two-draw test of `05_bootstrap.R` did.
- 11 December 2026, after the scripts moved to `code/`. `Rscript run_all.R`
  in a fresh clone ran all 17 stages without errors in 37 minutes on two
  cores. Of the 152 output files both runs wrote, 147 matched byte for byte
  and the other five differ only in the date they record. The run also wrote
  one figure that the earlier run did not, because the 04e stages now run
  before `06_paper_figures.R` (`fig_model_counterfactual_window.png`, not in
  the paper).
