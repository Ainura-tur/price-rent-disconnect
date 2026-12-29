# New-Lease Rent Indices and the Price–Rent Gap in Australia

Code and data for the paper by Ainura Tursunalieva and Ratbek Dzhumashev.

The paper builds indices of rents on new leases from rental bond data for
Sydney, Melbourne, Brisbane and Adelaide. With panel local projections, it
traces dwelling prices, new-lease rents and CPI rents after an innovation in
investor loan commitments. It estimates a model with slow lease repricing by
matching impulse responses, tests the model's prediction for new-lease rents,
which the fit does not use, and asks whether new-lease rents help forecast CPI
rents.

## Quick start

One command, from the repository root, repeats everything that does not need the bond
data:

```sh
pip install -r analysis/requirements.txt   # once; Requirements, below, lists the R packages
sh reproduce.sh                            # about four and a half hours on two cores with OpenBLAS
```

[`reproduce.sh`](reproduce.sh) runs every R stage with the bootstrap, every script and
notebook in `analysis/`, and a second program for Table 1. It stops at the first step that
fails; run it again to resume, because the long bootstraps save their draws.
`sh reproduce.sh --quick` leaves out the bootstrap of the five-city model and the runs with
1,999 or 99,999 draws, and takes about an hour and a half.

The R stages write to `output/`. The scripts in `analysis/` write over the files in
`results/` that the paper uses, so `git diff results` shows any change. If a folder
`manuscript/` holds the paper's two LaTeX files, the last step compares its tables with the
outputs.

To run one part alone:

```sh
Rscript run_all.R               # every R stage except the bootstrap
Rscript run_all.R --bootstrap   # also the bootstrap and the Monte Carlo
sh analysis/run_all.sh          # every script in analysis/, after the R stages
```

[`docs/notes.md`](docs/notes.md) gives run times, the order of the stages and
how to add later data.

## Layout

```
reproduce.sh   runs everything, in order
run_all.R      runs every R stage, in order
code/          the R stages, 00_setup.R to 06b_new_lease_index_figure.R
code/extras/   download of the bond reports, two diagnostic plots
analysis/      Tables 1 and 2, the four-city results, the held-out test and
               the APRA instruments (analysis/README.md), with four notebooks
raw/           input data from the ABS, the RBA (cash rate) and the BIS
clean_rev/     indices of rents on new leases
results/       outputs of the scripts in analysis/, as used in the paper
docs/          notes on running the stages, data and checks
verification/  the register of outputs, two checks of the tables, the logs of the
               final run, and the later runs for versions 84 and 85
CITATION.cff   authors and title, for citing this repository
```

The pipeline rebuilds `clean/`, `output/` and `logs/`, which are not in the
repository.

## Where each result comes from

R stages are in `code/` and write to `output/`. The scripts in `analysis/`
write to `results/`. "Then 06" means that `06_paper_figures.R` redraws the
figure last. `06_paper_figures.R` and `06b_new_lease_index_figure.R` save each
figure twice, as a `.png` and as a vector `.pdf`; the paper uses the `.pdf`, and
its online appendix the `.png`. Comments inside the R stages cite the section and table numbers
of an earlier draft; this map uses the numbering of version 85 of the paper and
of its online appendix. [`verification/register.csv`](verification/register.csv)
gives the same map by output: for each table, figure and quoted result, the script,
the file and column it comes from, the rounding, and the run that last checked it.
Files that begin with `table1_` hold Table 2, which was Table 1 until version 70.

### Main paper

| Result | Script | Output |
|---|---|---|
| Introduction, growth of prices, rents and wages | `analysis/intro_growth_figures.py` | printed |
| Section 3, Figure 1 | `01b_new_lease_rents.R` (the indices), `06b_new_lease_index_figure.R` | `clean_rev/new_lease_rents.csv`, `fig_new_lease_indices.png`, `new_lease_index_growth.csv` |
| Section 3 and S2, the two checks of the indices | `01b_new_lease_rents.R` (needs the bond reports), `01c_sydney_bond_index.R` (needs the NSW bond records) | `clean_rev/new_lease_checks.txt`, `sydney_bond/sydney_bond_checks.txt` |
| Section 4.2, standard deviation of the innovation | `analysis/first_year_split.ipynb` | `innovation_scale.csv` |
| Section 5, Table 1 | `analysis/first_year_split.ipynb` | `first_year_components.csv` |
| Section 5, Figure 2 | `analysis/run_matched_validation.py`, `analysis/figures_2_and_S2_2.ipynb` | `full_block8.csv`, `pre2020_block8.csv`, `fig_common_control.pdf`; the open marker also uses `bootstrap_precision_gaps.csv` |
| Section 5, bands with 99,999 draws | `analysis/bootstrap_precision.ipynb` | `bootstrap_precision_gaps.csv` |
| Section 5, bands with the current-quarter changes held fixed | `analysis/first_year_split.ipynb` | `first_year_split.csv` |
| Section 6, Table 2 | `analysis/run_rent_forecasts.R` | `table1_panel_a.csv`, `table1_panel_b.csv`, `table1_pooled_forecasts.csv` |
| Section 6, Sydney's hedonic index (gains of 16 and 9 percent) | `analysis/run_rent_forecasts.R` with `new_lease_rents_syd_hedonic.csv` | `results/table1_sydney_hedonic/` |
| Section 6 and S2, other training samples and lags | `analysis/run_rent_forecasts.R` | `table1_settings.csv` |
| Section 6, lead correlations | `analysis/run_lead_correlations.R` | `lead_correlations.csv`, `lead_correlations_filtered.csv` |
| Table 3, and the test of a unit wage response in Section 8.1 | `02_estimate.R` (columns 1 and 2), `02c_sa_additions.R` (column 3 and Panel B) | `est_rent.txt`, `est_rent_mg.txt`, `sa_B_rent.txt`, `sa_B_omega.csv`; Panel B `sa_B_longrun.csv`; fit `sa_fit.csv` |
| Figure 3 | `02c_sa_additions.R`, then 06 | `sa_C_lp.csv`, `fig_lp_irf_adjusted.png` |
| Section 8, the model's baseline repricing rate of 14 percent | `00_setup.R` (`OMEGA_BASE`), checked by `02i_tenancy_repricing.R` | `tenancy_repricing.csv`, first row |
| Table 4, Figure 4 | `04_model_matching.R`; intervals and bands `05_bootstrap.R`, `05b_bootstrap_summary.R`; then 06 | `model_estimates.csv`, `model_omega.csv` (with the fit at the effective rate, in the notes), `model_fit.csv`, `boot_summary.csv`, `fig_model_fit.png` |
| Section 8, the price-adjustment rate at other repricing rates | `04b_identification.R` | `model_profile_omega.csv` |
| Section 8.1, the rent equation without the log price–rent ratio | `02c_sa_additions.R` | `sa_B_no_ratio.csv` |
| Section 8.1, fixed-effects bias in the rent equation | `02j_rent_equation_bias.R` | `rent_equation_bias.txt` |
| Section 8.4, Table 5 | `analysis/run_matched_validation.py` (estimated ω), `analysis/run_omega_variants.py` (each fixed ω) | `matched_estimates.csv`, `matched_prediction.csv`, `benchmark_bootstrap.csv`, `*_omega_*.csv`; the speed of tenure switching in the notes, and the price-adjustment rate in the four cities: `estimates_four_city_omega_*.csv`; the column with 1,999 draws and the conditional test result: see Table S2.6 |
| Sections 8, 8.4 and 9, lease-repricing rate from tenancy data | `02i_tenancy_repricing.R` | `tenancy_repricing.txt`, `tenancy_repricing.csv`; from February 2023, `tenancy_repricing_monthly.csv` |
| Sections 8.1, 8.4 and 9, long-run pass-through | `02f_new_lease_tests.R` | `new_lease_tests.txt` (N1: instrumented; N6 and N7: fitted to the responses) |
| Figure A.1 | TikZ code in the paper's LaTeX source | |
| Appendix B, the extended price series against Sydney's index | `01_build_panel.R` | printed; line 118 of `verification/final_run/log_r_stages.txt` |

Tables A.1 and B.1 describe the model and the data and need no code. Section 4.2
summarises the APRA instruments of Online Appendix S5.

### Online appendix

| Result | Script | Output |
|---|---|---|
| Tables S1.1 and S1.2 | `02d_sa_tables.R` | `sa2_S8_city_means.csv` (S1.1), `sa2_S8_summary.txt` |
| Table S2.1, upper panel | `01c_sydney_bond_index.R` (needs the NSW bond records) | `sydney_bond/sydney_bond_checks.txt` |
| Table S2.1, lower panel | `analysis/run_sensitivity.py` | `own_hedonic.csv`, `common_hedonic.csv` |
| Table S2.2 | `02f_new_lease_tests.R` | `new_lease_tests.txt` |
| Table S2.3 | `02f_new_lease_tests.R` (growth forms, responses); `05b_bootstrap_summary.R` (five cities); `analysis/run_omega_variants.py --omega est` (projection sample) | `new_lease_tests.txt`, `new_lease_boot.csv`, `boot_summary.csv`, `benchmark_bootstrap_omega_est.csv` |
| Figure S2.1 | `02f_new_lease_tests.R`, then 06 | `new_lease_lp.csv`, `fig_new_lease_lp.png` |
| S2, best lags of CPI rents and the rates they imply | `analysis/run_lead_correlations.R` | `lead_correlations.csv`, `lead_correlations_filtered.csv` |
| S2, the four-city fit at the baseline rate | `analysis/run_omega_variants.py` | `fit_four_city_omega_0.14.csv`, `estimates_four_city_omega_*.csv` |
| Table S2.4 | `02f_new_lease_tests.R` (N6 and N7) | `new_lease_tests.txt`, `new_lease_boot.csv` |
| Table S2.5, and the 31 to 41 percent in S2 | `02i_tenancy_repricing.R` | `tenancy_repricing.txt`, `tenancy_repricing.csv`, `tenancy_repricing_monthly.csv` |
| Table S2.6, the other seeds included | `analysis/bootstrap_precision.ipynb`; also `analysis/run_omega_variants.py` for the columns with 399 and 1,999 draws ([`analysis/README.md`](analysis/README.md) gives the commands) | `bootstrap_precision_heldout.csv`, `bootstrap_precision_seeds.csv` |
| S2, postcode comparison | `01d_sydney_bond_plots.R` (needs the records) | `sydney_bond/postcode_summary.txt`, `sydney_bond/postcode_changes.csv` |
| Table S3.1 | `analysis/run_sensitivity.py`; also `02g_pandemic_window_tests.R` | `outcome_specific_pandemic.csv`; `pandemic_tests.txt` |
| S3, five-city responses with tightness over the window | `02h_window_tightness.R` | `window_tightness_5city.csv` |
| Table S3.2 | `analysis/run_sensitivity.py` | `common_window.csv`, `common_window_changes.csv` |
| Table S3.3 | `analysis/first_year_split.ipynb` | `first_year_split_paths.csv`, `first_year_split.csv` |
| Table S3.4, and the share of the first-year gap in S3 | `analysis/first_year_split.ipynb` | `first_year_components.csv`; percentile intervals `first_year_split.csv` |
| S3, windows ending by 2019 against the full sample | `analysis/run_sensitivity.py` | `pre2020_comparison.csv` |
| S3, common-control projections | `analysis/run_matched_validation.py`; other seeds and 99,999 draws `analysis/bootstrap_precision.ipynb` | `full_block8.csv`, `full_block12.csv`, `pre2020_block8.csv`; `bootstrap_precision_gaps.csv` |
| S3, the model on targets with controls over the window | `04e_window_matching.R`, `04e_chi_check.R` | `window_matching_summary.txt`, `window_matching_comparison.csv`, `window_chi_check.csv` |
| Table S4.1 and the tests in S4 | `02_estimate.R`, `02d_sa_tables.R`, `02c_sa_additions.R` | `est_price_divergence*.txt`, `est_rent_divergence*.txt`, `sa2_S1_stacked.txt`, `sa2_S3_granger.txt`, `sa_D_channel.txt` |
| S4, sums of the coefficients on lagged price growth | `02c_sa_additions.R` | `sa_D_lag_sums.csv` |
| Table S5.1 | `analysis/apra/ext.py`; Anderson–Rubin sets `analysis/apra/ar_sets.py` | `apra_variants/ext_lpiv.csv`, `apra_variants/ar_sets.csv` |
| S5.1, the two gaps with three measures | `analysis/apra/common3.py` | `apra_variants/common3.csv` |
| Table S5.2 | `analysis/apra/ar_sets.py` | `apra_variants/ar_sets.csv` |
| S5.1, further checks | `analysis/apra/placebo.py`; the cities' investor shares `analysis/apra/ext2.py` | printed; `apra_variants/investor_share_2014.csv` |
| Table S5.3 | `03f_apra_instruments.R`, `03g_cr_endpoints.R`; new-lease rows `analysis/apra/lpiv.py` | `lpiv_apra.csv`, `cr_mcub_intervals.csv`, `cr_valid_ranges.csv`, `cr_mcub_endpoints.csv`; `apra/lpiv_results.csv` |
| S6, owner-occupier credit, rent-measurement indicators and the price splice | `02c_sa_additions.R` | `sa_F_oo.txt`; `sa_B_rent.txt` (indicators); `sa_H_presplice.txt` and `sa_C_lp.csv` (to 2021:Q4) |
| S6, other measures of tightness and numbers of lags | `02_estimate.R` | `robust_tightness.txt`, `robust_lp_lags.txt` |
| S6, fixed-effects bias in the rent equation | `02j_rent_equation_bias.R` | `rent_equation_bias.txt` |
| Table S6.1, and the unit-root tests in Section 4.2 | `02d_sa_tables.R` | `sa2_S9_unitroot.txt` |
| S6, responses with labour controls and after impact | `02c_sa_additions.R` | `sa_C_lp.csv` |
| Table S7.1 | `02c_sa_additions.R` | `sa_A_price.txt`; fit `sa_fit.csv` |
| S9.1, construction lag and decay of the rental stock | `04_model_matching.R`, `04b_identification.R` | `model_profile_J.csv`, `model_decay.csv` |
| S9.1, terminal date | `analysis/terminal_date_check.py` | `terminal_date_check.csv`, `terminal_date_intervals.csv` |
| S9.2 | `04d_purchase_volumes.R` | `purchase_sensitivity.csv`, `purchase_paths.csv`, `purchase_volumes.txt` |
| S9.3, Figure S9.1 | `04b_identification.R`; Monte Carlo `05c_small_sample.R`; then 06 | `model_ident.txt`, `model_profile*.csv`, `fig_model_profile.png`, `model_small_sample.txt` |
| S9.3, draws that stop at a bound, and the starting values | `05d_bootstrap_diagnostics.R` | `boot_diagnostics.txt`, `boot_diagnostics.csv`, `boot_starts.csv` |

Online Appendices S8 and S9.4 hold derivations and need no code. Tables S5.1 to S5.3
combine results from several scripts and are typeset by hand.

### Results that version 85 dropped

Version 85 of the online appendix leaves out four tables and two figures. The code and the
results stay in the repository, and `run_all.R`, `analysis/run_all.sh` and `reproduce.sh` still
make them. The first column uses the numbers of version 84.

| In version 84 | Script | Output | What version 85 still reports |
|---|---|---|---|
| Table S2.3, lead correlations | `analysis/run_lead_correlations.R` | `lead_correlations.csv` | the best lags, in the text of S2, and what they imply, in Section 6 |
| Table S2.4, held-out prediction and bands at two rates | `analysis/run_omega_variants.py` | `*_omega_0.14.csv`, `*_omega_est.csv` | the predictions at quarters 4, 8 and 12 and the quarters outside the bands, in Table 5 |
| Figure S2.2, four-city fit and held-out prediction | `analysis/figures_2_and_S2_2.ipynb` | `*_omega_0.14.csv`, `*_omega_0.35.csv`, `*_omega_est.csv`, `fig_heldout_omega.png` | how close the fit is, in the text of S2 |
| Table S3.2, controls over the window with outcome-specific lags | `analysis/run_sensitivity.py` (upper panel), `02h_window_tightness.R` (lower panel) | `own_window.csv`, `own_window_changes.csv`; `window_tightness_5city.csv` | the five-city responses at quarter 12, in the text of S3 |
| Figure S6.1, responses with labour controls and after impact | `02c_sa_additions.R`, then 06 | `sa_C_lp.csv`, `fig_lp_postimpact.png` | the responses at quarter 12, in the text of S6 |
| Table S9.1, draws at the bounds | `05d_bootstrap_diagnostics.R` (five cities), `analysis/run_omega_variants.ipynb` (four cities) | `boot_diagnostics.csv`, `omega_fit_counts.csv` | the shares of five-city draws at a bound, in the text of S9.3 |

## Data

The raw inputs in `raw/` come from the Australian Bureau of Statistics (ABS),
the Reserve Bank of Australia (RBA) and the Bank for International Settlements
(BIS). All three permit reproduction with attribution, so the files are
included under their sources' terms. [`raw/README.md`](raw/README.md) gives
each file's source, series IDs and licence.

The indices of rents on new leases in `clean_rev/` are the authors'
calculation from bond data that four state agencies publish under Creative
Commons Attribution licences: CC BY 4.0, except CC BY 3.0 Australia for the
Queensland RTA. [`clean_rev/README.md`](clean_rev/README.md) gives their
sources and attribution. The bond reports themselves (about 180 MB) are not in
the repository. To rebuild the indices with `01b_new_lease_rents.R`, save them
under `raw_rev/` with the names they download with:

| Folder | Source |
|---|---|
| `raw_rev/nsw/dcj_xlsx/` | NSW Department of Communities and Justice, [Rent and Sales Report](https://dcj.nsw.gov.au/about-us/families-and-communities-statistics/housing-rent-and-sales/rent-and-sales-report.html) and [previous reports](https://dcj.nsw.gov.au/about-us/families-and-communities-statistics/housing-rent-and-sales/previous-rent-and-sales-reports.html): the rent tables from June 2017 (issue 120) on, and the time series "Rents, Trend March 1990 - June 2017, Metropolitan LGAs" |
| `raw_rev/nsw/dcj_pdf/` | Optional: the DCJ report PDFs for March 2008 to March 2017, a check on the time series (`Rscript code/extras/fetch_rent_reports.R nsw`) |
| `raw_rev/vic/` | Homes Victoria, [Rental Report - Quarterly: Quarterly Median Rents by LGA](https://discover.data.vic.gov.au/dataset/rental-report-quarterly-quarterly-median-rents-by-lga) (DataVic); optionally the Rental Report tables with the Metropolitan Rent Index, as a check |
| `raw_rev/qld/` | Queensland Residential Tenancies Authority, [median rents quarterly data](https://www.rta.qld.gov.au/forms-resources/rta-quarterly-data/median-rents-quarterly-data) |
| `raw_rev/sa/` | South Australian Housing Trust, [Private Rent Report](https://data.sa.gov.au/data/dataset/private-rent-report), one workbook per quarter (`Rscript code/extras/fetch_rent_reports.R sa`) |

The check of Sydney's index in Online Appendix S2 uses individual rental bond
lodgement records from NSW Fair Trading, which are not in the repository.
Those from 2021 onward are published under a Creative Commons Attribution
licence on NSW Fair Trading's [Rental bond data](https://www.nsw.gov.au/housing-and-construction/rental-forms-surveys-and-data/rental-bond-data)
page; those for 2016 to 2020 were released to the authors under the
Government Information (Public Access) Act 2009 (application 26/52455) and
are available from NSW Fair Trading. To rebuild the hedonic index, save the
records in `raw_rev/nsw/bonds/` as `RentalBond_Lodgements_Year_YYYY.xlsx`.

## Requirements

R 4.1 or later with `dplyr`, `tidyr`, `readr`, `readxl`, `zoo`, `purrr`,
`plm`, `lmtest`, `sandwich`, `car` and `ggplot2`. `03g_cr_endpoints.R` also
needs `ivcrtest` (`remotes::install_github("Ainura-tur/ivcrtest")`); without
it, `run_all.R` skips that stage. [`docs/notes.md`](docs/notes.md) lists the
other optional packages.

Python 3.10 or later with NumPy, SciPy, pandas and Matplotlib, and `pyreadr`
for `analysis/terminal_date_check.py` (`analysis/requirements.txt`). The four notebooks in `analysis/` also need
Jupyter, and `bootstrap_precision.ipynb` needs Numba.

## Reproducibility record

This section records what produced the numbers in the paper.

**Version.** This record describes version 85 of the paper and of the online
appendix. The manuscript is not in the repository. The hashes below identify its
source files (`sha256sum FILE`, or `certutil -hashfile FILE SHA256` on Windows), so
this README ties the code to the manuscript. If a file changes before
submission, update its hash here.

| Manuscript file | SHA-256 |
|---|---|
| `Rental_disconnect85.tex` | `5c5f1b8ca5d3ca632845046185ea3cc49a2c86750643e72b7b58e74ccdeac3d6` |
| `Rental_disconnect85_online.tex` | `f2c8dfc6e6734767387e8ecc9ec6338f6abf6f992c92f04c7bbf5dd6c8c514cd` |
| `rent_disconnect_references.bib` | `5a205586348368f6d3a0e0288ef03a55b588ce508a665e97a16020f6ff471c85` |
| `main_crossrefs.tex` | `6a16f7d1038fb49b93f41a523086a59bba1130501564d670d03f0ef3ae3281ff` |
| `online_crossrefs.tex` | `938fc9edf10528022bc1df0dead068d449082ec96a8b1ec4a90f4f69e0598fa5` |

**Final run.** On 23 December 2026, all the code that does not need the bond data
ran from commit `36981f2` in a fresh clone.
[`verification/final_run/`](verification/final_run/README.md) holds the logs, the
software versions and the R outputs behind Tables 3 and 4. Every number in Tables 1
to 5, S2.5, S2.6 and S3.4, and in three tables that version 85 dropped, matches the outputs
([`verification/check_tables.ipynb`](verification/check_tables.ipynb)).

One script ran again soon after the final run. `02i_tenancy_repricing.R`, which turns published
tenancy data into repricing rates, now also covers February 2023 to April 2025 and gives the
last columns of Table S2.5. It ran alone on 24 December. Its earlier results are the same,
and no other stage reads its output. `reproduce.sh` is newer than the final run too, but it
only calls the same scripts and notebooks with the same settings.

**Update for version 84.** On 28 December 2026, the code changed as follows. No earlier
estimate changed.

- `02c_sa_additions.R` also writes the sums of the lagged price coefficients in S4 and the
  rent equation without the log price–rent ratio (Section 8.1).
- `analysis/run_omega_variants.py` and its notebook also save the four-city parameters with
  their bootstrap intervals (notes to Table 5).
- `04b_identification.R` also fits the model with a stock decay of 0.6 percent (S9.1).
- The event studies and the RBA's national credit series (table D2) are gone, because the
  paper no longer reports them.

The R stages and the scripts in `analysis/` then ran again, without the bootstrap of the
five-city model. [`verification/version_84/`](verification/version_84/README.md) says what ran
and how the results compare with those of the code at the tag `submission-1`. It also
holds two saved outputs of the checks that use the NSW bond records.

**Update for version 85.** On 29 December 2026, the package followed version 85 of the paper, which
shortens the online appendix and renumbers its tables. No code that makes an estimate changed, and no
estimate changed. The table map, the register and the hashes above now describe version 85, and
"Results that version 85 dropped" lists what the paper no longer reports.

The check of Sydney's index against the NSW bond records (stages 01c and 01d) also ran again, on the
authors' copy of the records. [`verification/version_85/`](verification/version_85/README.md) gives the
result. It confirms the upper panel of Table S2.1 and the postcode comparison in S2, the
0.23 log points included.

**The version of the code.** The paper cites this repository, not a release or a tag. The main branch holds
the data and code for the submitted version of the paper, version 85, and should stay as it is while the
paper is under review. The hashes above identify that version of the paper.

**Earlier release and the bootstrap draws.** The [release `submission-1`](https://github.com/Ainura-tur/price-rent-disconnect/releases/tag/submission-1)
holds the code for version 83 in one archive, `price-rent-disconnect_submission-1.zip`. The archive also contains the two
folders that Git leaves out, `output/` and `logs/`, as the final run wrote them. It is the only place that holds the saved
bootstrap draws:

- `output/boot_b*.rds`, the draws of the five-city model behind the intervals in Table 4 and the bands in Figure 4;
- `output/bootstrap_precision/`, the runs with 1,999 and 99,999 draws behind Table S2.6 and the bands in Section 5 and S3.

These draws still belong to version 85: since the final run, neither the code that makes them nor the data they use has
changed. With the code of this repository, `05b_bootstrap_summary.R` turns the saved draws into the intervals of Table 4
in version 85 ([`verification/version_85/`](verification/version_85/README.md)). This repository holds the intervals and the other summaries, in
`verification/final_run/table_sources/` and `results/`.

To use the draws, unpack the archive and copy its folder `output/` into the root of this repository. `sh reproduce.sh` then
reuses them. Without the archive, `sh reproduce.sh` computes them again from the seeds below. To check the archive, run
in its folder:

```sh
sha256sum -c --quiet SHA256SUMS.txt                         # every file
sha256sum -c --quiet verification/final_run/SHA256SUMS.txt  # the files that the final run wrote
```

To see what changed since that release:

```sh
git diff --stat 36981f2 submission-1                  # from the final run to the release
git diff --stat submission-1                          # from the release to version 85
```

**Software.** The files in `results/` and in the archive of `submission-1` come from the final
run, on Ubuntu 24.04 with the versions below. The exceptions are the
`results/estimates_four_city_omega_*.csv`, which were added for version 84. [`verification/final_run/environment.txt`](verification/final_run/environment.txt)
lists every package.

| | Versions in the final run |
|---|---|
| R | 4.3.3, with OpenBLAS 0.3.26 on one thread |
| R packages | dplyr 1.1.4, tidyr 1.3.1, readr 2.1.5, readxl 1.4.3, zoo 1.8.12, purrr 1.0.2, plm 2.6.3, lmtest 0.9.40, sandwich 3.1.0, car 3.1.2, ggplot2 3.4.4, ivcrtest 0.2.3 |
| Python | 3.13.18, with NumPy 2.5.5, SciPy 1.18.1, pandas 3.1.2, Matplotlib 3.11.2, pyreadr 0.5.9 and Numba 0.68.1 |

Earlier runs also used R 4.5.2 on Windows 11, R 4.5.3 on Linux, and Python with NumPy 2.5.3
and pandas 3.0.5. Where they cover the same results, the printed numbers agree, apart from a
few that depend on κ, which the data identify only weakly. Those runs used the model's
earlier baseline rate, so they do not cover the present Table 4.
[`docs/notes.md`](docs/notes.md) says what each check covered.

**Seeds and draws.** Each script sets its own seed.

| Script | Results | Draws | Seed |
|---|---|---|---|
| `05_bootstrap.R` | Table 4, Figure 4 | 399 with blocks of eight quarters; 120 with blocks of 4 and 12 | 100000 + 1000 × block length + number of the draw |
| `05d_bootstrap_diagnostics.R` | starting values in S9.3 | 200 random starting points | 20261221 |
| `04_model_matching.R` | Table 4, starting points of the search | – | 20261030 |
| `04d_purchase_volumes.R` | S9.2, check of its solver | – | 20261109 |
| `02f_new_lease_tests.R` | Tables S2.3 and S2.4 | 399 | 20261105 |
| `02g_pandemic_window_tests.R`, `02h_window_tightness.R` | S3 | 399 | 20261208 |
| `02j_rent_equation_bias.R` | S6, fixed-effects bias | 5,000 simulated samples | 20261221 |
| `03g_cr_endpoints.R` | Table S5.3, MCUB rows | 1,999 | 1000 + horizon |
| `03f_apra_instruments.R` | S5.2, check of those rows (`CR_CHECK=1`) | 1,999 | 20261031 |
| `analysis/run_matched_validation.py`, `analysis/run_omega_variants.py` (and `.ipynb`) | Figure 2, Tables 5 and S2.6, S3; dropped Tables S2.4 and S9.1 (four cities) and Figure S2.2 of version 84 | 399 and 1,999 | 20261209 |
| `analysis/bootstrap_precision.ipynb` | Table S2.6, S2 and S3 | 1,999 and 99,999 | 20261209; other seeds 1 to 12 |
| `analysis/first_year_split.ipynb` | Table 1, Section 5, S3 and Tables S3.3 and S3.4 | 399, 1,999 and 99,999, with blocks of 4, 8 and 12 quarters | 20261209 |
| `analysis/run_sensitivity.py` | Tables S2.1, S3.1 and S3.2; dropped Table S3.2 of version 84 | 399 | 54187 (subsets), 62158 (controls, hedonic index) |
| `analysis/run_sensitivity.py` | S3, windows ending by 2019 against the full sample | 99,999 | 20261209 |
| `analysis/run_lead_correlations.R` | S2, best lags; dropped Table S2.3 of version 84 | 999 | 20261221 |

**Optimiser and bootstrap checks.** An interval or a band needs at least 95
percent of its draws, and the scripts stop if fewer give an estimate.

| Results | Draws that give an estimate | File |
|---|---|---|
| Table 4 | 399 of 399. A second search from each solution lowers the distance by at most 9e-9. All ten fixed starting points and 146 of 200 random ones reach the minimum of 10.82; the others stop at 12.76 | `output/boot_diagnostics.txt`, `output/boot_starts.csv` |
| Table 5, 399 draws | 399 of 399 at every rate | `results/omega_fit_counts.csv` |
| Tables 5 and S2.6, 1,999 draws | 1,999 at every rate and block length; at least 1,998 with the 12 other seeds | `results/bootstrap_precision_heldout.csv`, `results/bootstrap_precision_seeds.csv` |
| Table S2.6, 99,999 draws | at least 99,991 at every rate and block length | `results/bootstrap_precision_heldout.csv` |
| Section 5 and S3, windows ending by 2019 | 395 of 399; 99,203 of 99,999 | `results/pre2020_block8.csv`, `results/bootstrap_precision_gaps.csv` |
| Tables 1, S3.3 and S3.4, windows ending by 2019 | 394 of 399; at least 99,184 of 99,999 | `results/first_year_split.csv`, `results/first_year_components.csv` |
| Tables 1 and S3.4, full sample | at least 99,993 of 99,999 | `results/first_year_components.csv` |
| S3, windows ending by 2019 against the full sample | at least 97,886 of 99,999, the lowest share in the paper | `results/pre2020_comparison.csv` |
| Every other bootstrap | at least 398 of 399 | column `draws` or `successful_draws`, or the printed output |

**Final outputs.** The tables above under "Where each result comes from" name
the file behind each table and figure. The files in `results/` and `clean_rev/`
are the final versions. A rerun on another computer can differ in
the last digits, so compare reruns with `git diff`, not by hash.

## Checks

The final run (see above) covered every R stage, script and notebook that does not
need the bond data, with the model's bootstrap and the runs with 99,999 draws in full.
Every number in Tables 1 to 5, S2.5, S2.6 and S3.4, in Tables S2.4 and S9.1 of version 84, in the
last two rows of Table S2.3 and in the notes to Table 4 came back at the printed precision. The runs for
version 84 (see above) covered the R stages and scripts that changed, but not the bootstrap.

A rerun on another computer can still give slightly different results for the model.
Bootstrap refits can stop at different points on the κ–η ridge, which moves a few
draws. The lower bound of the interval for κ rests partly on draws in which κ has no
effect, so it can change in the third decimal (Online Appendix S9.1). The other bounds in
Table 4 stay the same.

Stages 1c and 1d need the NSW bond records, which the repository does not hold. They ran on
29 December from the authors' copy (`verification/version_85/`). `check_tables.ipynb` compares their saved
outputs with the paper. Without the bond reports, 1b rebuilds the index from the quarterly changes in the
committed file. It then skips two checks, for which the package holds no output: the correlation of 0.98 with
Homes Victoria's rent index (Section 3 and S2) and the equal weights for Sydney (S2).

Two checks can be repeated in a few minutes:

- [`verification/check_tables.ipynb`](verification/check_tables.ipynb) reads the
  LaTeX files of the paper and compares every number in Tables 1 to 5, S2.1, S2.5, S2.6,
  S3.3 and S3.4, the main results that only the text quotes, and the numbers
  that Section 3 and S2 take from the NSW bond records, with the outputs. It also lists the files in `results/` that a rerun has changed.
- [`verification/independent_table1.R`](verification/independent_table1.R) computes
  Table 1 a second time. It shares no code with the notebook that makes the table, and
  it draws its own resamples. `verification/independent_table1.csv` holds its results.

[`docs/notes.md`](docs/notes.md) records each earlier check and the tables it
compared with the paper.

## Citation

Please cite the paper (citation to be added on publication) and this repository
([`CITATION.cff`](CITATION.cff)), and attribute the data sources as `raw/README.md`
and `clean_rev/README.md` set out.

## Licence

Code: MIT (see [`LICENSE`](LICENSE)). Data: see [`raw/README.md`](raw/README.md)
and [`clean_rev/README.md`](clean_rev/README.md).
