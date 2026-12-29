# Scripts in `analysis/`

These scripts produce Table 1, Figure 2 and the four-city results of
Section 5, Table 2 and Section 6, the terminal-date check of Online Appendix S9.1, the
held-out test of Section 8.4 and Table 5, parts of Online Appendices S2 and
S3, the APRA instruments of Online Appendix S5, and the growth figures in the
Introduction. They read the analysis panel, the indices of rents on new leases
and outputs of the R stages, so run the R pipeline first: at least stages 01,
02c, 02f and 04, and the bootstrap for the terminal-date check.

Requirements: R with `dplyr`, `zoo`, `sandwich` and `plm` for
`run_rent_forecasts.R` and `run_lead_correlations.R`;
Python 3.10 or later with NumPy, SciPy, pandas and Matplotlib, and `pyreadr`
for `terminal_date_check.py`
(`pip install -r analysis/requirements.txt`). The four notebooks also need Jupyter,
and `bootstrap_precision.ipynb` needs Numba.

`sh reproduce.sh`, from the repository root, runs everything: the R stages, every script
below and the four notebooks. `sh analysis/run_all.sh` runs the scripts and two of the
notebooks, after the R stages. It writes over the files in `results/`, so `git diff` shows
any change. To run the main scripts one at a time, from the repository root:

```sh
OPENBLAS_NUM_THREADS=1 python analysis/run_matched_validation.py . results --draws 399 --workers 4
OPENBLAS_NUM_THREADS=1 python analysis/run_sensitivity.py . results
```

The first command refits the model on 399 bootstrap draws and takes a few
minutes; the second takes about a minute.

## Table 1: the two parts of the first-year gap

`first_year_split.ipynb` makes Table 1 and Tables S3.3 and S3.4. Run it from
this folder after stage 01. It splits the gap between dwelling prices and CPI
rents into the price lead over new-lease rents and the rent gap between new-lease
and CPI rents. It gives Fieller's and the percentile interval for the price
lead's share, and a direct test of whether the price lead is the larger part, for
our Sydney index and the hedonic one, for windows ending by 2019, with the
current-quarter changes held fixed, and for blocks of four, eight and twelve
quarters (`first_year_components.csv`). It also gives the standard deviation of
the innovation in Section 4.2 (`innovation_scale.csv`). With no added controls it
reproduces `full_block8.csv`, `full_block12.csv` and `pre2020_block8.csv`. It takes
about ten minutes on two cores.

## Figure 2, and a figure that version 85 dropped

`figures_2_and_S2_2.ipynb` draws Figure 2 and the former Figure S2.2, which the paper has not included since version 85, from saved results and writes them
to `output/`. In Figure 2, filled markers show the quarters at which the band
excludes zero in every run of `bootstrap_precision_gaps.csv` as well. An open marker
shows a quarter at which some of those runs include zero.

## Table 2: forecasts of CPI rent growth

The files keep the prefix `table1_` from an earlier numbering of the tables. After
stage 01 has written `clean/panel_combined.csv`, run

```sh
Rscript analysis/run_rent_forecasts.R . results
Rscript analysis/run_rent_forecasts.R . results/table1_sydney_hedonic new_lease_rents_syd_hedonic.csv
```

The first command reads `clean_rev/new_lease_rents.csv`. The second repeats
the evaluation with Sydney's hedonic index, the check in Section 6. Training
observations enter the expanding sample only after their four-quarter targets
have been realised.
`table1_panel_a.csv` gives the out-of-sample RMSE ratios, both RMSEs in
percentage points (`rmse_benchmark`, `rmse_new_lease`) and one-sided
Clark–West p-values. The four-city p-value averages the adjusted loss
differential within each target quarter before it applies the four-lag
Newey–West covariance. `table1_panel_b.csv` gives the in-sample coefficients
and t-statistics, with four-lag Newey–West or Driscoll–Kraay HC0 standard
errors. `table1_pooled_forecasts.csv` gives the pooled model in the table note.
`table1_settings.csv` repeats Panel A with at least 24 or 32 training observations
instead of 16, and with eight Newey–West lags instead of four (Section 6 and Online
Appendix S2). The training window expands, so a higher minimum only drops each
city's earliest forecasts.

## Lead correlations (S2 and Section 6)

```sh
Rscript analysis/run_lead_correlations.R . results
```

For each city, the script correlates annual CPI rent growth with annual
new-lease growth 0 to 8 quarters earlier, over the CPI rent quarters to 2025:Q4
with all nine lags available and over those before 2020:Q1. It reports the best
lag and the 5th and 95th percentiles of the best lag across 999 moving-block
bootstrap draws, with blocks of eight quarters and, as a check, four and
twelve (`lead_correlations.csv`). It then filters each city's new-lease index
through the repricing rule at ω = 0.07, 0.10, 0.14, 0.16, 0.25 and 0.35 and gives the
best lag of the filtered series (`lead_correlations_filtered.csv`), which maps
lags to repricing rates in Online Appendix S2 and Section 6. Version 85 gives the best lags in the text
of S2; the full table was Table S2.3 until version 84.

## Table 5: the held-out test at each repricing rate

`run_matched_validation.py` gives the row with ω estimated, and
`run_omega_variants.py` gives every row:

```sh
export OPENBLAS_NUM_THREADS=1
for omega in est 0.35 0.29 0.25 0.16 0.14 0.10 0.07; do
  python analysis/run_omega_variants.py . results --omega "$omega" --draws 399 --workers 4
done
```

0.14 is the model's baseline, from tenancy data (`OMEGA_BASE` in `code/00_setup.R`).
`est` re-estimates ω from the dynamic CPI rent equation in each draw and gives
the 0.63 row. For each rate, `matched_prediction_omega_*.csv` gives
`new_predicted` at each horizon. The `error_lo` and `error_hi` columns give the
pointwise band, and `simultaneous_lo` and `simultaneous_hi` the simultaneous
band across horizons. The script also writes `fit_four_city_omega_*.csv` and
`benchmark_bootstrap_omega_*.csv`. The files for 0.14 and `est` gave Table S2.4 of version 84, and
with 0.35 its Figure S2.2 (`figures_2_and_S2_2.ipynb`); version 85 reports neither. Those for `est` also give the
bootstrap interval for ω in Table S2.3. It imports `run_matched_validation.py` and reuses its
bootstrap seed, so the resampled quarters match.

Tables 5 and S2.6 repeat the test with 1,999 draws, and
Table S2.6 also with twelve-quarter blocks and at a rate of 0.19. Write these runs
to folders of their own, because `results/` holds 399 draws of eight-quarter
blocks:

```sh
for omega in 0.07 0.10 0.14 0.16 0.19 0.25 0.29 0.35 est; do
  python analysis/run_omega_variants.py . output/draws1999 --omega "$omega" --draws 1999 --workers 4
  python analysis/run_omega_variants.py . output/draws1999_block12 --omega "$omega" --draws 1999 --block 12 --workers 4
done
python analysis/run_omega_variants.py . output/draws399 --omega 0.19 --workers 4
python analysis/run_matched_validation.py . output/draws1999 --draws 1999 --workers 4
```

The last command repeats the common-control bands with 1,999 draws. The paper takes
those from `bootstrap_precision_gaps.csv`, which uses another part of the random sequence. A run with 1,999 draws takes about five times as
long as one with 399.

Two notebooks go further. Run them from this folder, after the R stages.

- `run_omega_variants.ipynb` does the same work as `run_omega_variants.py`, one step at
  a time. It also counts the fits and the estimates that stop at a bound of the search
  (`omega_fit_counts.csv`, the four-city columns of Table S9.1 in version 84, which version 85 dropped).
- `bootstrap_precision.ipynb` measures how far the verdicts near the edge depend on the
  random draws. It compiles the model and the search with Numba, checks both against
  `run_matched_validation.py`, and then repeats the test at every rate with 1,999 and
  99,999 draws of eight- and twelve-quarter blocks (`bootstrap_precision_heldout.csv`,
  Table S2.6). It repeats 1,999 draws with 12 other seeds at five rates
  (`bootstrap_precision_seeds.csv`, the last column of each panel of Table S2.6) and gives the bands for the two gaps of Section 5
  (`bootstrap_precision_gaps.csv`). It takes about an hour on two cores.

In every script and notebook, an interval or a band needs at least 95 percent of its
draws (`MIN_SHARE`); the run stops if fewer give an estimate.

## What the main scripts do

`run_matched_validation.py` first checks the R outputs. It recomputes the
outcome-specific projections and compares them with `output/new_lease_lp.csv`
from `02f`, all 39 estimates and their Driscoll–Kraay standard errors. It also
recomputes the model's fitted paths and the minimum distance of 10.819314 at the
baseline repricing rate from `output/model_estimates.csv`, `output/model_fit.csv`,
`output/model_omega.csv` and `output/sa_C_lp.csv`. The minimum-distance solver uses the model
equations, calibration, parameter bounds and inverse-variance weights of
`04_model_matching.R`, a bounded least-squares optimiser with multiple starts,
and a fast linear-system solution that it checks against a dense solve.

It then estimates the four-city projections in the common-control design:
the same city-quarters at each horizon, four lagged growth rates of each of
the three outcomes, and the credit, cash-rate and tightness controls of the
five-city projections. Lending is scaled by its standard deviation over the
five-city panel, 0.101295988 log points. The two gaps, prices minus new-lease
rents and new-lease rents minus CPI rents, are differences of response
coefficients, and the joint 90 percent sup-t band covers all 26 gap-by-horizon
contrasts. The eight-quarter and twelve-quarter bootstrap sequences are
distinct, and each has 399 successful draws. Four of the 399 pre-2020
resamples are rank deficient, so the pre-2020 bands use the other 395.

The held-out test fits the model to the common-control responses of prices,
CPI rents and commitments, and leaves the new-lease response out of the
objective. The shared controls include lagged new-lease growth. In this script
the effective rate ω comes from the dynamic CPI rent equation on the
horizon-zero origins; `run_omega_variants.py` fixes it at each rate of Table 5.
Each of the 399 paired resamples uses the same origin quarters for the fitted
model and the observed new-lease response, with the full-sample
inverse-variance weights held fixed. The estimate of ω is constrained to (0, 1]
and reaches one in 16 draws.

`run_sensitivity.py` re-estimates the outcome-specific projections on
subsets of the lending innovations, adds controls for tightness, migration
and the cash rate over the projection window in both designs, and repeats
the projections with Sydney's hedonic index of new-lease rents. It also
re-estimates windows ending by 2019 and the full sample on the same 99,999
draws, which gives intervals for the earlier responses and for the difference
between the two (`pre2020_comparison.csv`).

`intro_growth_figures.py` prints the growth of dwelling prices, CPI rents,
wages and new-lease rents quoted in the Introduction, from
`output/panel_combined.csv` and `clean_rev/new_lease_rents.csv`.

## Where the results appear in the paper

This table uses the numbering of version 85.

| File in `results/` | Paper |
|---|---|
| `first_year_components.csv` | Table 1, Section 5, Table S3.4 and the text of Online Appendix S3 |
| `innovation_scale.csv` | Section 4.2, the standard deviation of the innovation |
| `table1_panel_a.csv`, `table1_panel_b.csv`, `table1_pooled_forecasts.csv` | Table 2 and Section 6 |
| `table1_settings.csv` | Section 6 and Online Appendix S2, other training samples and lags |
| `table1_sydney_hedonic/` | Section 6, Sydney's hedonic index |
| `lead_correlations.csv`, `lead_correlations_filtered.csv` | Online Appendix S2, the best lags and the rates they imply, and Section 6; the full table is not reported in version 85 |
| `full_block8.csv` | Figure 2, Section 5, and the common-control projections in Online Appendix S3 |
| `full_block12.csv` | Online Appendix S3, bands with twelve-quarter blocks |
| `pre2020_block8.csv` | Section 5 and Online Appendix S3, windows ending by 2019 |
| `matched_estimates.csv`, `matched_prediction.csv`, `benchmark_bootstrap.csv` | Section 8.4 and the estimated-ω row of Table 5 |
| `estimates_four_city_omega_*.csv` | The four-city parameters with 90 percent bootstrap intervals: the speed of tenure switching in the notes to Table 5 |
| other `*_omega_*.csv` | Table 5; for 0.14 also the fit described in Online Appendix S2; for `est` Table S2.3. The table and the figure of the bands (S2.4 and S2.2 in version 84) are not reported in version 85 |
| `omega_fit_counts.csv` | Not reported in version 85 (Table S9.1 in version 84, four-city columns) |
| `bootstrap_precision_heldout.csv`, `bootstrap_precision_seeds.csv` | Table S2.6 and the text around it, Section 8.4, and the conditional test result in Table 5 |
| `bootstrap_precision_gaps.csv` | Section 5 and Online Appendix S3, bands with other seeds and 99,999 draws; the open marker in Figure 2 |
| `first_year_split.csv`, `first_year_split_paths.csv` | Table S3.3, the percentile intervals of Table S3.4, and the bands with the current-quarter changes held fixed in Section 5 and Online Appendix S3 |
| `terminal_date_check.csv`, `terminal_date_intervals.csv` | Online Appendix S9.1, terminal date |
| `outcome_specific_pandemic.csv` | Table S3.1 |
| `pre2020_comparison.csv` | Online Appendix S3, windows ending by 2019 against the full sample |
| `own_window.csv`, `own_window_changes.csv` | The text of Online Appendix S3 on earlier rent responses; the full table is not reported in version 85 (Table S3.2 in version 84, upper panel) |
| `common_window.csv`, `common_window_changes.csv` | Table S3.2 and Section 5, controls over the window with common controls |
| `own_hedonic.csv`, `common_hedonic.csv` | Table S2.1, lower panel |
| `apra/`, `apra_variants/` | Online Appendix S5 (next section) |

## APRA instruments: `apra/`

The scripts in `apra/` instrument investor credit with the APRA measures. The
projections have city fixed effects, four lags of lending growth and of the
outcome's growth, lagged tightness and the lagged change in the cash rate, and
Driscoll–Kraay errors with four lags. `data.py` builds the panel from
`output/panel_combined.csv`, `raw/ABS_LEND_HOUSING*.csv` and
`clean_rev/new_lease_rents.csv`; `est.py` and `est2.py` hold the estimators;
`paths.py` sets the repository root and the output folders.

| Script | Writes | Use in the paper |
|---|---|---|
| `lpiv.py` | `results/apra/lpiv_results.csv` | Reproduces `output/lpiv_apra.csv` from `03f_apra_instruments.R` and adds new-lease rents (Table S5.3) |
| `ext.py` | `results/apra_variants/ext_lpiv.csv` | The three measures as separate instruments (Table S5.1); national timing and exposure × interest-only cap (Table S5.3, Panels A and B); and the exploratory exposure pairings cited in S5 |
| `ext2.py` | `results/apra_variants/investor_share_2014.csv`, `ext_variants.csv` | Each city's investor share in 2014, cited in S5. The second file holds checks that the paper does not report: the three-measure set without the 2021 buffer, without Sydney and with the buffer alone, and the exposure instrument without Sydney |
| `common3.py` | `results/apra_variants/common3.csv` | The three measures on the four-city common-control rows, with Hansen's J: the two gaps in S5.1 |
| `ar_sets.py` | `results/apra_variants/ar_sets.csv` | Anderson–Rubin sets: Table S5.2, its notes, and the notes to Table S5.1 |
| `placebo.py` | printed | Do changes in the measures predict lending and price growth over the previous year? |
| `common.py` | `results/apra/common_results.csv` | Four-city common-control responses with national timing and exposure; not tabulated |

`ar_sets.py` inverts the Anderson–Rubin test on a grid from −1 to 1 in steps
of 0.001, or from −1.5 to 1.5 with all three measures. A value enters the
90 percent set when the Driscoll–Kraay Wald test of the instruments does not
reject at the 10 percent level. Its first-stage F-statistics and IV responses
match `common3.py` and `ext.py`.

`ext.py` also runs three exploratory exposure pairings: the 2014 investor
share interacted with the summed index of all three measures, with the three
measures as separate instruments, and with the summed 2015–18 measures
(benchmark plus interest-only cap). No table reports them. Online Appendix S5
cites their first-stage F and price responses when it explains why exposure is
paired with the interest-only cap. For prices, F is 1.8–7.6 at h0 and h4 (19.8
for the separate measures at h4) and 11.7–20.8 at h12, against 11.6–50.5 with
the cap. The price IVs are 0.32–0.72 at h4–h12, against OLS of 0.17–0.25.

## Terminal-date check (Online Appendix S9.1)

`terminal_date_check.py` solves the model to quarter 400 instead of 200 and
reports three things. First, at each point estimate the paper reports, it gives
the largest change in the price, CPI rent and lending responses (and the market
rent for the four-city fits) over horizons 0–12, as a share of each response's
peak, and the held-out prediction at eight quarters under both dates. Second,
it gives the same change in each of the 399 five-city bootstrap draws in
`output/boot_b8_*.rds`. Third, it re-estimates all 399 draws with each terminal
date and compares the 5th and 95th percentiles, the intervals of Table 4.
`--skip-refit` runs the first two parts only, in about ten seconds.

The results: at the reported point estimates, the largest change is
0.31 percent of a response's peak (the four-city fit with ω = 0.16). At the baseline
rate, the held-out prediction at eight quarters is 0.02414 at quarter 200 and 0.02409 at
quarter 400. The change exceeds 1 percent in 19 percent of the bootstrap draws, 91
percent of them with ρ_d of 0.98 or more. Re-estimation moves no interval bound by more
than 0.0007, except the lower bound of κ (0.0474 to 0.0504): in draws where η is zero, κ
has no effect, and the search can stop at any value. With the terminal date at 200, the
Python refits match the R intervals of Table 4 to 2e-6, except the lower bound of κ
(0.0474 against 0.0478).

## Checks

`docs/notes.md` records each reproduction check. In short: from a fresh clone
on Linux with R 4.3.3 and Python 3.13, `sh analysis/run_all.sh` reproduced
every file in `results/` to rounding error, except that some bootstrap refits
of the model stop at different points on the κ–η ridge; no number reported in
the paper changed. The upper panel of Table S2.1
(`01c_sydney_bond_index.R`) and the postcode comparison in Online Appendix S2
(`01d_sydney_bond_plots.R`) need the NSW bond records, which are not in the
repository. Both ran again on 29 December 2026 from the authors' copy of the records;
`verification/version_84/` and `verification/version_85/` hold their outputs.
