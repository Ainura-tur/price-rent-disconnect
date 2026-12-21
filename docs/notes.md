# Notes on the replication package

These notes hold the detail that README.md leaves out: how the stages run,
which outputs the paper does not use, how to add later data, data notes,
optional packages, and the record of reproduction checks.

## Running the stages

- `run_all.R` first checks the raw inputs (`code/verify_raw.R`), then runs the
  stages in the order its header lists. It writes a log of the run to `logs/`,
  with `sessionInfo()`, a checksum for every script, and each stage's output
  and warnings.
- Each stage can also run alone from the repository root, for example
  `Rscript code/02f_new_lease_tests.R`. Its header lists what it reads and
  writes.
- `output/` is not in the repository; a full run rebuilds it.
- Run times. Without the bootstrap, the R stages take about 40 minutes on two
  cores, and stage 3g, which runs only with `ivcrtest`, about 20 minutes more. The bootstrap and the Monte Carlo add about 40 minutes on a six-core
  laptop. Most of the time in `sh analysis/run_all.sh` goes to bootstrap
  refits of the model; each repricing rate in Table 5 takes about a minute
  and a half on two cores. Stage 4d re-estimates the model under 13
  assumptions about investor purchases, which takes about five minutes.
- The bootstrap saves each chunk of 30 draws as it finishes, so an
  interrupted run resumes where it stopped. Each draw sets its own seed, so
  the number of cores does not change the results. On Windows, six chunks run
  side by side, each in its own R process. On macOS and Linux, each chunk
  forks across all cores. `Rscript code/05_bootstrap.R 8 1 30` runs one chunk
  by hand.
- Stages 5, 5c, 5d and 5b run only with `--bootstrap`. Stages 5c and 5d run
  before 5b because they source `04_model_matching.R`, which redraws Figure 4
  without bands. Stage 4c reads the block-8 bootstrap draws, so it runs after them, or
  in a later run that finds a full set in `output/`. Stage 6 runs after the
  others, because earlier stages write their own versions of its figures;
  stage 6b, which draws Figure 1, follows it.
- `04e_window_matching.R` ends by running `04c_inflation.R` on two sets of
  targets. That part needs no bootstrap draws, and the paper does not use it.
- `01c` and `01d` run only when the NSW bond records are in
  `raw_rev/nsw/bonds/`, and `01b` only when `raw_rev/` exists. `01c` rewrites
  `clean_rev/new_lease_rents_syd_hedonic.csv`.

## Outputs the paper does not use

- Some stages also write results that the paper does not report, such as
  `04c_inflation.R` (credit conditions and measured inflation), the
  shift-share IV in `02_estimate.R`, and the four-city responses with national
  timing and exposure in `analysis/apra/common.py`.
- `03_figures.R` and `06_paper_figures.R` draw a version of the transmission
  diagram, `output/fig_transmission.pdf`. The paper's Figure A1 is TikZ code
  in its LaTeX source. The header of `06_paper_figures.R` lists the other
  figures that the paper does not include.

## Adding later data

1. Edit `TARGET_END` in `code/00_setup.R`.
2. Save the new ABS files in `raw/`. If the file names from the ABS data API
   change, update `F_LEND`, `F_OMAD` and `F_D2` in `code/00_setup.R`.
3. Update the cash-rate path typed into `code/01_build_panel.R`. The stage
   checks that it reaches `TARGET_END` and stops if it does not.
4. Check the column maps for each city in the spreadsheet extensions;
   `assert_tail_ok()` flags a change of layout.
5. Run `Rscript run_all.R`. Stage 01 prints the last quarter with data for
   each variable; check that each new source reaches the expected quarter.
   The visa shares end one quarter early and are missing during the border
   closures of 2020 and 2021 by design.

## Data notes

- Credit. Every estimate in the paper uses seasonally adjusted investor loan
  commitments (`inv_commit_sa`, ABS Lending Indicators). The original series
  (`inv_commit`) is kept for the checks that compare the two.
- Dating. Net migration, dwelling completions and the wage price index are
  dated by the quarter they describe. The file `raw/panel_main.csv` holds all
  three one quarter early, so `01_build_panel.R` replaces them with the ABS
  releases (3101.0, 8752.0 and 6345.0), matched by series ID.
- Provisional values. Net overseas migration for 2025:Q4 is a chained value,
  because no source has published it yet; the next ABS release of quarterly
  migration replaces it. The visa shares (`nom_temp_share`,
  `nom_student_share`) end one quarter before the panel and are missing over
  2020 and 2021, so any specification that uses them drops those quarters.
- Rents on new leases. `01b_new_lease_rents.R` chains quarterly changes in
  median rents of new bonds within fixed cells of dwelling type and bedrooms,
  weighted by each cell's share of new bonds. It removes each city's mean
  change by quarter of the year. For Sydney it takes those means separately
  before and from September 2017, because DCJ's rent tables, used from then,
  are far more seasonal than its earlier time series. Perth has no published
  bond medians. `clean_rev/README.md` describes the files.

## Optional packages

- `ivcrtest` for `03g_cr_endpoints.R`:
  `remotes::install_github("Ainura-tur/ivcrtest")`. Without it, `run_all.R`
  skips that stage; the endpoints it computes are already recorded in
  `03f_apra_instruments.R`.
- `fixest` for the shift-share (Bartik) IV in section 5 of `02_estimate.R`.
  The paper does not report that IV, and the stage skips it when `fixest` is
  absent.
- `pco` for the panel cointegration checks in `02_estimate.R`. Without it,
  the stage falls back to group-mean residual ADF tests.
- `pdftools` for `01b_new_lease_rents.R` to read the DCJ report PDFs, which it
  uses only as a check on DCJ's time series.
- `ggrepel` for the labels in `01d_sydney_bond_plots.R`.
- `jsonlite` and `curl` for `code/extras/fetch_rent_reports.R`.
- The panel titles of Figure S9.1 use Greek letters, which need R in a UTF-8
  locale (Windows R 4.2 or later, and most macOS and Linux set-ups).

## Reproduction checks

- 6 November 2026. A full run with R 4.5.3 on Linux, bootstrap included,
  reproduced the results first computed with R 4.5.2 on Windows 11, with one
  small exception. The data pin down κ and η only weakly (the ridge in
  Figure S9.1), so a few Monte Carlo estimates stop at different points on the
  ridge on different platforms. On Linux, 90 percent of the Monte Carlo
  estimates of κ lie between 0.02 and 0.68, against 0.03 to 0.66 in Online
  Appendix S9.3.
- 10 December 2026. Stages 01, 02c, 02f and 04 with R 4.3.3 on Linux, and the
  Python scripts, reproduced Tables S2.1 and S2.2 and the four-city results
  with the index of rents on new leases in `clean_rev/new_lease_rents.csv`.
- 11 December 2026, fresh clone. With R 4.3.3 and Python 3.13 on Linux, on two
  cores, `Rscript run_all.R`, stages 2g, 2h and both 4e scripts, and
  `sh analysis/run_all.sh` ran without errors. They reproduced Tables 3, 4
  (estimates and distances), S1.1, S2.4, S3.1, S3.2 and S7.1, the window
  re-estimates in Online Appendix S3, the purchase-volume scenarios in Online
  Appendix S9.2, the growth figures in the Introduction, and every file in
  `results/` to rounding error. In each bootstrap file of the held-out test,
  55 to 66 of the 399 refits stopped at different points on the κ–η ridge;
  percentiles moved by at most 0.0015 (κ), and no number reported in the
  paper changed. Stages 1b to 1d and the bootstrap did not run; a two-draw
  test of `05_bootstrap.R` did.
- 11 December 2026, the same day, with the stages in `code/`. `Rscript
  run_all.R` in a fresh clone ran all 17 stages without errors in 37 minutes
  on two cores. Of the 152 output files that both runs wrote, 147 matched
  byte for byte, and the other five differ only in the date they record.
- 21 December 2026, after the two authors' repositories were merged. On Linux
  with R 4.3.3 and Python 3.13 (NumPy 2.5.3, SciPy 1.18.1, pandas 3.0.5),
  stages 01, 01b (without the bond reports), 02c, 02f, 03f, 04, 06 and 06b,
  `analysis/run_rent_forecasts.R`, `analysis/run_omega_variants.py` at every
  rate in Table 5, and every script in `analysis/apra/` ran without errors.
  01b rebuilt `clean_rev/new_lease_rents.csv` to 1e-12. 02f reproduced
  Table S2.2's growth-form and response estimates, and 03f Table S5.3. The
  APRA scripts reproduced their files in `results/` to 1e-12, and the Table 1
  script reproduced its files exactly. The held-out test reproduced every row
  of Table 5, including the horizons at which the bands exclude zero; at
  ω = 0.16, 66 of the 399 refits stopped at different points on the κ–η ridge.
  Stage 06b and `analysis/intro_growth_figures.py` gave the growth figures in
  the Introduction: since 2012, new-lease rents rose 73 percent and CPI rents
  38 percent in the four cities. The bootstrap, the terminal-date check and
  stage 03g (which needs `ivcrtest`) did not run.
- 21 December 2026, later. Table 1 and Table S2.3 now use
  `clean_rev/new_lease_rents.csv`, the index described in Section 3. Both had
  used an earlier file that removed one set of seasonal means from Sydney's
  index and started in 2006:Q3. `analysis/run_lead_correlations.R` is new;
  given that earlier file, it reproduces the correlations of the earlier
  Table S2.3 exactly. Two runs of each script gave identical files.
- 21 December 2026, later. `02i_tenancy_repricing.R` is new. It needs only the
  published figures typed at its top and runs in under a second. `02f` now also
  prints the long-run pass-through, its fitted value at given rates, and its
  bootstrap interval. On Linux with R 4.3.3, everything `02f` printed before is
  unchanged, and so are the earlier columns of `new_lease_boot.csv`.
- 21 December 2026, later. `02j_rent_equation_bias.R` is new and runs in a few
  seconds; its starting estimate of ω matches `output/sa_B_omega.csv`.
  `run_rent_forecasts.R` now also writes both RMSEs, so the two
  `table1_panel_a.csv` files in `results/` gain two columns. Their earlier
  columns are unchanged. `run_omega_variants.py` takes `--block`; with the
  default settings it reproduced its file for ω = 0.16 to 2e-8. The bands with
  1,999 draws in Section 5 come from `run_matched_validation.py`. The held-out
  runs behind the last column of Table 5 and Table S2.8 used the same steps with
  the model solver rewritten in C, to save time. That version matched the
  committed files for ω = 0.07 and 0.25 (399 draws) and a run of
  `run_omega_variants.py` with twelve-quarter blocks (60 draws) to 1e-7.
- 21 December 2026, later. On Linux with R 4.3.3 and Python 3.13, stages 01, 02c,
  02f, 02g, 02h, 02j, 04, 05 (399 draws), 05b and 05c ran without errors. They
  reproduced Table 4 with its intervals, and the results of Online Appendices S2,
  S3, S6 and S9.3 that they feed. Two numbers for κ, which the data identify only
  weakly, differ: its lower limit in Table 4 is 0.026 against 0.025, and its Monte
  Carlo range starts at 0.02 against 0.03.
- 21 December 2026, later. `05d_bootstrap_diagnostics.R` and the two notebooks in
  `analysis/` are new. `run_omega_variants.ipynb` matched the committed held-out
  files to 5e-8. `bootstrap_precision.ipynb` compiles the model and the search. Its
  model matched `run_matched_validation.py` to 2e-15, and it reproduced the columns
  of Table S2.8 with 1,999 draws. It saves each result in
  `output/bootstrap_precision/`, so an interrupted run resumes.
  `run_rent_forecasts.R` also writes `table1_settings.csv`; its other files did not
  change.
- 21 December 2026, later. Every bootstrap now stops if fewer than 95 percent of its
  draws give an estimate: `check_draws()` in `00_setup.R` for the R stages, and
  `MIN_SHARE` in `run_matched_validation.py` for the Python scripts. No result
  changed. The lowest share was 395 of 399, in windows that end by 2019.
- 21 December 2026, later. `03g_cr_endpoints.R` now also writes the MCUB rows of
  Table S5.3 (`output/cr_mcub_intervals.csv`), which no script had written. With
  `ivcrtest` 0.2.3, every interval bound and level is within about 0.02 of the
  table, and every conclusion is the same. The stage now takes about 20 minutes on
  two cores.
- 22 December 2026. `analysis/first_year_split.ipynb` is new (Section 5, S3 and
  Table S3.4). Without the added controls it reproduced `full_block8.csv`,
  `full_block12.csv` and `pre2020_block8.csv` to 2e-15, and its intervals for the
  share equal those from `bootstrap_precision.ipynb`. With the current-quarter
  changes held fixed, 394 of 399 draws are usable in windows that end by 2019, the
  lowest share in the paper (98.7 percent).
