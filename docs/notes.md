# Notes on the replication package

These notes hold the detail that README.md leaves out: how the stages run,
which outputs the paper does not use, how to add later data, data notes,
optional packages, and the record of reproduction checks.

## Running the stages

- `sh reproduce.sh` runs every step in order and writes a log of each to
  `logs/reproduce_<time>/`. On two cores, with OpenBLAS for R, the steps took this long
  in the final run: the R stages with the bootstrap 1 hour 48 minutes,
  `bootstrap_precision.ipynb` about 1 hour 35 minutes, `analysis/run_all.sh` 33 minutes,
  `run_omega_variants.ipynb` 20 minutes, and the others about 3 minutes in all.
- `run_all.R` first checks the raw inputs (`code/verify_raw.R`), then runs the
  stages in the order its header lists. It writes a log of the run to `logs/`,
  with `sessionInfo()`, a checksum for every script, and each stage's output
  and warnings.
- Each stage can also run alone from the repository root, for example
  `Rscript code/02f_new_lease_tests.R`. Its header lists what it reads and
  writes.
- `output/` is not in the repository; a full run rebuilds it.
- Run times. Without the bootstrap, the R stages take about 40 minutes on two
  cores, and stage 3g, which runs only with `ivcrtest`, about 40 minutes more.
  The bootstrap and the Monte Carlo add about 40 minutes on a six-core laptop and
  more than two hours on two cores. Most of the time in `sh analysis/run_all.sh` goes to bootstrap
  refits of the model; each repricing rate in Table 5 takes about a minute
  and a half on two cores. Stage 4d re-estimates the model under 13
  assumptions about investor purchases, which takes about five minutes.
- A faster linear-algebra library shortens the R stages that fit the model. With
  OpenBLAS on one thread instead of the reference library, the bootstrap runs about
  three times faster on Linux, and the estimates of a test chunk of 30 draws changed by
  at most 6e-8. The final run of 23 December 2026 used it
  (`verification/final_run/README.md`).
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

- Version 85 of the online appendix dropped four tables and two figures: lead correlations, the
  held-out bands at two rates (a table and a figure), window controls with outcome-specific lags,
  responses with labour controls (a figure) and draws at the bounds. "Results that version 85
  dropped" in README.md gives their scripts and files, which stay here.
- Some stages also write results that the paper does not report, such as
  `04c_inflation.R` (credit conditions and measured inflation), the
  shift-share IV and the mechanism, spline and threshold checks in `02_estimate.R`
  (`mech_*.txt`, `nlin_*.txt`, `alt_*`), `02a_migration_granularity.R`, the
  seasonal, Sydney, cash-rate and reclassification checks in `02d_sa_tables.R`
  (`sa2_S4` to `sa2_S7`), the model's state dependence in `04_model_matching.R`
  (`model_state_dependence.csv`), the four-city responses with national timing
  and exposure in `analysis/apra/common.py`, and the variants of the three-measure set in
  `analysis/apra/ext2.py` (`ext_variants.csv`).
- `03_figures.R` and `06_paper_figures.R` draw a version of the transmission
  diagram, `output/fig_transmission.pdf`. The paper's Figure A.1 is TikZ code
  in its LaTeX source. The header of `06_paper_figures.R` lists the other
  figures that the paper does not include.

## Adding later data

1. Edit `TARGET_END` in `code/00_setup.R`.
2. Save the new ABS files in `raw/`. If the file names from the ABS data API
   change, update `F_LEND` and `F_OMAD` in `code/00_setup.R`.
3. Update the cash-rate path typed into `code/01_build_panel.R`. The stage
   checks that it reaches `TARGET_END` and stops if it does not.
4. Check the column maps for each city in the spreadsheet extensions;
   `assert_tail_ok()` flags a change of layout.
5. Run `Rscript run_all.R`. Stage 01 prints the last quarter with data for
   each variable; check that each new source reaches the expected quarter.
   The visa shares end one quarter early and are missing during the border
   closures of 2020 and 2021 by design.

## The model's repricing rate

- The baseline is 14 percent a quarter: `OMEGA_BASE` in `code/00_setup.R`. It is the
  rounded midpoint of the 12.4 to 15.1 percent that tenancy data imply before the
  pandemic (Hanmer and Marquardt 2023). `02i_tenancy_repricing.R` rebuilds that range and
  stops if the baseline no longer matches it.
- Every stage that fits the model reads `OMEGA_BASE`: 04, 04b, 04d, 04e, 05, 05c and
  05d. To try another rate, change that one line and delete the saved draws
  (`output/boot_b*.rds` and `output/mc_small_*.rds`), which a new run would reuse. 02i
  then reports an error, as it should; the other stages still run.
- `04_model_matching.R` also fits the model at the faster effective rate from the dynamic
  rent equation, 0.353 (`output/sa_B_omega.csv`), and writes both fits to
  `output/model_omega.csv`. The bootstrap keeps the rate from the rent equation in each
  draw (`omega_rent_equation`), for its interval in Table S2.3 and the notes to Table 4.
- Until version 77 of the paper the baseline was 0.353, and each bootstrap draw
  re-estimated it.

## Data notes

- Credit. Every estimate in the paper uses seasonally adjusted investor loan
  commitments (`inv_commit_sa`, ABS Lending Indicators). The original series
  (`inv_commit`) is kept for the checks that compare the two.
- Scale of the innovation. The four-city projections use 0.1013, the standard
  deviation of lending growth over all 385 city-quarters of the five-city panel. The
  five-city projections and the model use 0.1006, over the 370 city-quarters of the
  estimation sample. The paper prints both as 0.101.
- Dating. Net migration, dwelling completions and the wage price index are
  dated by the quarter they describe. The file `raw/panel_main.csv` holds all
  three one quarter early, so `01_build_panel.R` replaces them with the ABS
  releases (3101.0, 8752.0 and 6345.0), matched by series ID.
- Cash rate. To 2024:Q3 it is the quarterly mean of the RBA's monthly averages of the
  cash-rate target (table F1.1). `01_build_panel.R` holds the later quarters as typed
  values. For 2025:Q1 to Q3 these are the targets at the end of the quarter (4.10, 3.85
  and 3.60), not the averages (4.23, 3.99 and 3.72). A test on 23 December 2026 used the
  averages instead. Tables 1 to 3 stay the same. So do the predictions in Table 5 and,
  with 1,999 draws, the quarters at which the simultaneous band excludes zero, the
  baseline rate of 0.14 included. In Table 4, θ goes from 0.229 to 0.228, η from 0.601 to
  0.600, the distance from 10.82 to 10.83 and the distance with θ = 1 from 94.16 to 94.35;
  the other estimates keep their printed values. The test did not
  recompute the intervals in Table 4, most of the runs with 399 draws behind Table 5, or
  most tables of the online appendix. Appendix B of the paper says how the rate is
  measured. The next update of the data should take every quarter from F1.1.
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

Each entry uses the table numbers of its date. Version 71 of the paper added a new
Table 1 (the two parts of the first-year gap), so the forecasts of CPI rents, which
were Table 1 until version 70, are now Table 2.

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
- 22 December 2026, version 71 of the paper: the rerun. In a fresh clone with R 4.3.3
  on Linux, `Rscript run_all.R` ran the 20 stages that need neither the bootstrap nor
  the bond data without errors, in 76 minutes on two cores (44 of them in 03g). In a
  new Python environment built from `analysis/requirements.txt` (Python 3.13, NumPy
  2.5.5, SciPy 1.18.1, pandas 3.1.2), `sh analysis/run_all.sh` then ran every script
  and two notebooks in 23 minutes, except the terminal-date check, which needs the
  bootstrap draws, and `pc_event.py`, which needs the bond records. Every file in
  `results/` came back to rounding error. In the bootstrap files of the held-out test,
  15 to 18 of the 399 refits stopped at another point on the κ–η ridge; θ moved by at
  most 0.0002, and the bands exclude zero at the same quarters. Every number that the
  paper takes from these files is the same.
  After the last changes to 02c, 02d, 04b, 06, `run_sensitivity.py`, `ext2.py` and
  `intro_growth_figures.py`, those stages and 06b ran again. Apart from the new files,
  the new lines of `model_ident.txt` and the redrawn figures, their outputs did not
  change. The R figures match those in the paper byte for byte, except Figure 4, whose
  error bars need the bootstrap draws. `verification/register.csv` calls these runs
  `R-2026-12-22` and `A-2026-12-22`.
  `B-2026-12-21` stands for the runs of 21 December that were not repeated: the
  bootstrap (05, 05b, 05c, 05d), `bootstrap_precision.ipynb` and
  `run_omega_variants.ipynb`. The final run (last entry) replaces these runs.
- 22 December 2026, version 71: tracing the numbers. The numbers in the text and tables
  of the paper and its online appendix were looked up in the files their scripts write,
  except those that need the bond records or the bootstrap draws.
  `verification/register.csv` gives the file and column for each result. Nothing wrote
  the following numbers, so scripts now do:
  - Table 3, last row, and the test of a unit wage response (`sa_B_longrun.csv`); the
    fit in Tables 3 and S7.1 (`sa_fit.csv`); Table S1.1 at full precision
    (`sa2_S8_city_means.csv`);
  - S3, windows ending by 2019 against the full sample (`pre2020_comparison.csv`). The
    paper had intervals from 399 draws and now has them from 99,999; the p-values, 0.06
    and 0.07, are the same;
  - S9.1, a slower decay of the rental stock (`model_decay.csv`), and S5.1, the exposure
    instrument without Sydney and the investor shares (`ext_variants.csv`,
    `investor_share_2014.csv`). They confirm the text;
  - the gap between the two price-to-rent ratios in the Introduction, 25.6 percent
    (`intro_growth_figures.py`), and the postcode numbers in S2 (`01d`).
  Three numbers in the paper changed. Long-run pass-through is 0.63, not 0.62: 0.6253
  had been rounded twice. With controls over the window, the price-adjustment rate in S3
  is 0.20 to 0.25, not 0.22 to 0.24, which held the supply response at zero for one set
  of targets only. In S3, 12 of 1,999 draws are rank deficient, not 17, which came from
  another random sequence.
- 22 December 2026, version 74 of the paper: the final check of the tables against the
  outputs, in fresh clones of this branch on Linux.
  - **Table 1.** Every cell matches `first_year_components.csv`; the p-values now have three
    decimals. All six rows use 99,999 draws of eight-quarter blocks, of which 99,998 are usable
    in the full sample and 99,203 in windows ending by 2019. The four rows at quarter four have
    the same share, interval and p-value as in Table S3.5. `first_year_split.ipynb` prints the
    table as the paper does. It ran again, and its results changed by at most 2e-8.
  - **Table 4.** The bootstrap of the model ran again, with 399 draws of eight-quarter blocks and
    120 each of four- and twelve-quarter blocks. To save time, `solve_path()` in
    `05_bootstrap.R` was replaced by the same algebra in C, which is not in the repository. Over
    300 random sets of parameters the two agree to 2e-15. The first 60 draws also ran with the
    script unchanged: θ agrees to 3e-8, and in one draw κ and η stop at another point on their
    ridge. Every interval in Table 4 and every count in the five-city column of Table S9.1 is the
    same. The bounds in the table are those in 04 and 05. `05d_bootstrap_diagnostics.R` ran
    unchanged and `05c_small_sample.R` with the same replacement (unchanged for its first 25
    samples, to 1e-9); both confirm S9.3.
  - **Table 5.** The conditional test result follows from every run in Table S2.8. The
    simultaneous band excludes zero in 22 of 29 runs at 0.07, 26 of 29 at 0.25, all 29 at 0.29,
    all 5 at 0.35 and at the estimated rate, and none of 5 at 0.10 and 0.16. The runs with 1,999
    draws, the 12 other seeds included, ran again from the code of `bootstrap_precision.ipynb`
    and exclude zero at the same quarters. The runs with 99,999 draws are those of 21 December.
  - **Terminal date.** `terminal_date_check.py` ran again on the new draws. From 200 to 400
    quarters, no bound in Table 4 moves by more than 0.0005, except the lower bound for κ, which
    moves from 0.029 to 0.026. The R search gives 0.025, and the earlier file had 0.027 and
    0.028. In 22 of the 399 draws η is close to zero. κ then has little or no effect, and where
    the search leaves it depends on the computer. `terminal_date_check.csv` and
    `terminal_date_intervals.csv` hold the new run.
  - **Figure 2.** `figures_2_and_S2_2.ipynb` fills the markers at quarters zero to four and leaves
    the one at quarter nine open, because there the band includes zero in 5 of the 14 runs in
    `bootstrap_precision_gaps.csv`.
  - **What changed in the paper.** The note to Table 4 and S9.3 say that the interval for ρ_d ends
    at its upper bound, which 23 of the 399 draws reach. S9.1 describes the lower bound for κ as
    above. Table S2.8 shows the 12 other seeds, without which 0.25 looked rejected in every
    setting. Three p-values that rounded to 0.05 have three decimals: 0.048 in Table 1, 0.051 in
    S2 and 0.046 in Table S5.1. S5.1 says that Hansen's test rejects for new-lease rents at eight
    and twelve quarters.
  The final run below replaces the runs of this entry.
- 22 December 2026, version 75 of the paper: the final run. Version 75 corrects a cross-reference in Table A1 and says in
  the notes of Table S2.2 why 2SLS has four city-quarters fewer than OLS. No estimate changed.
  `02f_new_lease_tests.R` now also prints the size of the unrestricted 2SLS sample and names those four city-quarters:
  lagged tightness starts in 2007:Q3, so Sydney and Melbourne lose 2007:Q1 and 2007:Q2.
  After that change (commit `979c87e`), all the code that does not need the bond data ran in a fresh clone, with R 4.3.3
  and the Python versions of `analysis/requirements.txt`: `Rscript run_all.R --bootstrap` with every script unchanged,
  `sh analysis/run_all.sh 2`, `bootstrap_precision.ipynb` and `run_omega_variants.ipynb`. Every stage ended without an
  error, and 155 files in `output/` equal those of the morning's run byte for byte.
  `verification/final_run/README.md` gives the times and the comparison with the paper. `verification/register.csv` calls
  this run `F-2026-12-22`; `earlier` marks the parts that need the bond data.
  New in `verification/`: `check_tables.ipynb` compares the printed tables with the outputs, `independent_table1.R`
  computes Table 1 with a second program, and `final_run/` holds the logs, the software versions and the R outputs behind
  Tables 3 and 4. `terminal_date_check.csv` and `terminal_date_intervals.csv` now come from the draws of the unchanged
  `05_bootstrap.R`.
- 22 December 2026, version 77 of the paper, after the final run. No estimate changed. Versions 76 and 77 set the paper up
  for the Journal of Housing Economics, number the tables and figures of its appendices A.1 and B.1, and say that prices
  outside Sydney follow the mean dwelling price of the state after 2021:Q4. Appendix B now quotes the check that
  `01_build_panel.R` prints for Sydney: 1.76 percent on average and 5.76 percent at most
  (`verification/final_run/log_r_stages.txt`, line 118).
  `06_paper_figures.R` and `06b_new_lease_index_figure.R` now also save each figure as a vector file (.pdf), which the
  journal asks for. Run on the outputs of the final run, they give the same six .png files as before, byte for byte.
  `check_tables.ipynb` ran again on version 77, with the outputs of the final run: all 391 cells match.
- 23 December 2026, version 78 of the paper: a new baseline for the model, and a new final run. The authors set the
  baseline repricing rate at 14 percent a quarter, from tenancy data, in place of the 35.3 percent from the dynamic rent
  equation (see "The model's repricing rate" above). Stages 04, 04b, 04d, 04e, 05, 05b, 05c and 05d now read the rate from
  `00_setup.R`, 02i checks it, and the scripts and notebooks in `analysis/` add it to their rates.
  All the code that does not need the bond data then ran from commit `36981f2` in a fresh clone
  (`verification/final_run/README.md`). `verification/register.csv` calls this run `F-2026-12-23`.
  - **What changed with the rate.** Table 4: θ from 0.233 to 0.229, with an interval of [0.123, 0.383] instead of
    [0.124, 0.383]; κ from 0.219 to one, its upper bound; the distance from 11.39 to 10.82, and with θ = 1 from 93.53 to
    94.16. The notes to Table 4 keep the fit at 0.353. Figure 4, S9 with Table S9.1 and Figure S9.1, and the re-estimates in
    S3 with controls over the window follow. Tables 5 and S2.8 gain a row at 0.14, and Table S2.4 and Figure S2.2 now show
    that rate.
  - **What did not change.** Every result that leaves the model out is the same as on 22 December to rounding error, apart from
    two wild-bootstrap p-values that the paper does not report. So is the held-out prediction at every rate that both runs cover.
  - **The faster library.** OpenBLAS replaced the reference BLAS for the R stages. The scripts are the same. The model's
    results with a solver in C, computed before the run, agree to 1e-7, apart from draws on the κ–η ridge.
  - `check_tables.ipynb` now also covers Tables S2.4, S2.7 and S9.1, the last two rows of Table S2.2 and the notes to
    Table 4.
- 24 December 2026, versions 79 to 83 of the paper. No model result changed.
  - `02i_tenancy_repricing.R` now covers February 2023 to April 2025, from the tables of the ABS article of 28 May 2025.
    In every month used here that both articles cover, the two give the same values. The script ran again alone after the
    final run: its ten earlier rows are unchanged, apart from the name of the second period, now "February 2023". It also
    writes `tenancy_repricing_monthly.csv`. No other stage reads these files. `verification/register.csv` calls this run
    `S-2026-12-24`.
  - Table S2.7 gains April 2025, and Tables 5 and S2.4 call the response of new-lease rents "estimated", not
    "observed". `check_tables.ipynb` reads both.
  - `reproduce.sh` is new. It runs every step of the final run with one command. Its test started from a fresh clone of commit
    `f1aa4c3`. To save time, the outputs of the R stages and the saved draws of `bootstrap_precision.ipynb` came from the
    final run; every other step ran in full. The command ended without an error, and all 561 numbers in the tables matched.
    Of the 68 files in `results/`, 61 came back identical and seven within 2e-13.
  - From an unpacked copy of the archive for the release, stages 01, 04 and 05b and the second program for Table 1 gave the
    files of the final run again, byte for byte.
  - Versions 82 and 83 change words only. Section 9.1 says that the authors chose the 14 percent rate after they had run the
    held-out test at other rates, and the text states the condition of complete pass-through wherever it reads that test.
    Section 9 says that the forecasting gains are historical and concentrated in 2020–2025.
- 28 December 2026, version 84 of the paper. Version 84 changes words and drops results; no estimate changed. Limitations
  is now Section 9, and Discussion and Conclusion is Section 10.
  - **Added.** Three results in version 84 had no saved output, so scripts now write them: the sums of the lagged price
    coefficients in S4 (`sa_D_lag_sums.csv`), the rent equation without the log price–rent ratio for Section 8.1
    (`sa_B_no_ratio.csv`), and the four-city parameters with their intervals for the notes to Table 5
    (`results/estimates_four_city_omega_*.csv`). `04b_identification.R` also fits a stock decay of 0.6 percent.
  - **Removed.** The event studies (`event.py`, `event2.py`, `pc_event.py` and their three result files), and the RBA's
    national credit series (`raw/d02hist.xlsx`, its columns in `panel_combined.csv`, and the checks in Sections 5, 7.6 and 7.7
    of `02_estimate.R` that used it). The paper no longer reports either. The investor share of new lending stays, because an
    instrument in S5 uses it.
  - `check_tables.ipynb` now also covers the results above, except the rent equation without the ratio, for which the paper
    prints no number, and the gains of 16 and 9 percent in Section 6.
  - **Bond records.** `verification/version_84/table_sources/sydney_bond/` holds two outputs of an earlier run of `01c` and
    `01d`. `check_tables.ipynb` compares them with the upper panel of Table S2.5 and with the text of Section 3 and S2.
    One number in S2 changed: the fitted rise across postcodes is 0.23, from a line weighted by bonds, not 0.22.
  - `verification/version_84/README.md` gives the runs. `verification/register.csv` calls them `U-2026-12-28`.
  - Version 84 of the paper cites a tag `submission-2`, which was planned but not made (see version 85 below). Its archive was to hold the outputs of the final
    run, over which the R stages of version 84 ran again.
- 29 December 2026, version 85 of the paper. Version 85 shortens the online appendix and changes words; no estimate changed.
  - **Table numbers.** From version 84 to 85: S2.5 to S2.1, S2.1 to S2.2, S2.2 to S2.3, S2.6 to S2.4, S2.7 to S2.5, S2.8 to
    S2.6, S3.3 to S3.2, S3.4 to S3.3 and S3.5 to S3.4. The other tables and figures keep their numbers. README.md,
    `analysis/README.md`, the register and the comments in the scripts use the new ones.
  - **Dropped from the paper, kept here.** Tables S2.3, S2.4, S3.2 and S9.1 and Figures S2.2 and S6.1 of version 84
    ("Results that version 85 dropped" in README.md).
  - **Bond records.** Stages 01c and 01d ran again on the authors' copy of the NSW bond records and confirm the upper panel of
    Table S2.1 and the postcode comparison in S2. `verification/register.csv` calls this run `V-2026-12-29`.
  - `check_tables.ipynb` no longer reads the dropped tables. It now also covers Table S3.3 and the shares of draws at a bound in S9.3.
  - **No release.** The paper cites this repository instead of a release `submission-2`, which the authors planned for
    version 84 and did not make. README.md says where the bootstrap draws are.
  - **Postcodes.** S2 and the notes to Table S2.1 give 261, the number of postcodes with records, not 326, the number
    of codes in the range.
  - `verification/version_85/README.md` gives the details.
