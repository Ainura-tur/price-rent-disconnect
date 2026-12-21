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

From the repository root:

```sh
Rscript run_all.R               # every R stage except the bootstrap
Rscript run_all.R --bootstrap   # also the bootstrap and the Monte Carlo
pip install -r analysis/requirements.txt
sh analysis/run_all.sh          # every script in analysis/, after the R stages
```

The R stages write to `output/`. The scripts in `analysis/` write over the
files in `results/` that the paper uses, so `git diff` shows any change.
Without the bootstrap, the R stages take about 40 minutes on two cores.
[`docs/notes.md`](docs/notes.md) gives run times, the order of the stages and
how to add later data.

## Layout

```
run_all.R      runs every R stage, in order
code/          the R stages, 00_setup.R to 06b_new_lease_index_figure.R
code/extras/   download of the bond reports, two diagnostic plots
analysis/      Table 1, the four-city results, the held-out test and the
               APRA instruments (analysis/README.md)
raw/           input data from the ABS, the RBA and the BIS
clean_rev/     indices of rents on new leases
results/       outputs of the scripts in analysis/, as used in the paper
docs/          notes on running the stages, data and checks
```

The pipeline rebuilds `clean/`, `output/` and `logs/`, which are not in the
repository.

## Where each result comes from

R stages are in `code/` and write to `output/`. The scripts in `analysis/`
write to `results/`. "Then 06" means that `06_paper_figures.R` redraws the
figure last. Comments inside the R stages cite the section and table numbers
of an earlier draft; this map uses the paper's numbering.

### Main paper

| Result | Script | Output |
|---|---|---|
| Introduction, growth of prices, rents and wages | `analysis/intro_growth_figures.py` | printed |
| Section 3, Figure 1 | `01b_new_lease_rents.R` (the indices), `06b_new_lease_index_figure.R` | `clean_rev/new_lease_rents.csv`, `fig_new_lease_indices.png`, `new_lease_index_growth.csv` |
| Section 5, Figure 2 | `analysis/run_matched_validation.py`, `analysis/plot_matched_validation.py` | `full_block8.csv`, `pre2020_block8.csv`, `fig_common_control.pdf` |
| Section 6, Table 1 | `analysis/run_rent_forecasts.R` | `table1_panel_a.csv`, `table1_panel_b.csv`, `table1_pooled_forecasts.csv` |
| Section 6, Sydney's hedonic index | `analysis/run_rent_forecasts.R` with `new_lease_rents_syd_hedonic.csv` | `results/table1_sydney_hedonic/` |
| Section 6, lead correlations | `analysis/run_lead_correlations.R` | `lead_correlations.csv`, `lead_correlations_filtered.csv` |
| Table 3 | `02_estimate.R` (columns 1 and 2), `02c_sa_additions.R` (column 3 and Panel B) | `est_rent.txt`, `est_rent_mg.txt`, `sa_B_rent.txt`, `sa_B_omega.csv` |
| Figure 3 | `02c_sa_additions.R`, then 06 | `sa_C_lp.csv`, `fig_lp_irf_adjusted.png` |
| Table 4, Figure 4 | `04_model_matching.R`; intervals and bands `05_bootstrap.R`, `05b_bootstrap_summary.R`; then 06 | `model_estimates.csv`, `model_fit.csv`, `boot_summary.csv`, `fig_model_fit.png` |
| Section 8.1, fixed-effects bias in the rent equation | `02j_rent_equation_bias.R` | `rent_equation_bias.txt` |
| Section 8.2, terminal date | `analysis/terminal_date_check.py` | `terminal_date_check.csv`, `terminal_date_intervals.csv` |
| Section 8.4, Table 5 | `analysis/run_matched_validation.py` (estimated ω), `analysis/run_omega_variants.py` (each fixed ω) | `matched_estimates.csv`, `matched_prediction.csv`, `benchmark_bootstrap.csv`, `*_omega_*.csv`; last column: see Table S2.8 |
| Section 8.4, lease-repricing rate from tenancy data | `02i_tenancy_repricing.R` | `tenancy_repricing.txt`, `tenancy_repricing.csv` |
| Sections 8.1, 8.4 and 9, long-run pass-through | `02f_new_lease_tests.R` | `new_lease_tests.txt` (N1: instrumented; N6 and N7: fitted to the responses) |
| Figure A1 | TikZ code in the paper's LaTeX source | |

Tables 2 and B1 describe the model and the data and need no code. Section 4.2
summarises the APRA instruments of Online Appendix S5.

### Online appendix

| Result | Script | Output |
|---|---|---|
| Tables S1.1 and S1.2 | `02d_sa_tables.R` | `sa2_S8_summary.txt` |
| Table S2.1 | `02f_new_lease_tests.R` | `new_lease_tests.txt` |
| Table S2.2 | `02f_new_lease_tests.R` (growth forms, responses); `05b_bootstrap_summary.R` (five cities); `analysis/run_omega_variants.py --omega est` (projection sample) | `new_lease_tests.txt`, `new_lease_boot.csv`, `boot_summary.csv`, `benchmark_bootstrap_omega_est.csv` |
| Table S2.3 | `analysis/run_lead_correlations.R` | `lead_correlations.csv`, `lead_correlations_filtered.csv` |
| Figure S2.1 | `02f_new_lease_tests.R`, then 06 | `new_lease_lp.csv`, `fig_new_lease_lp.png` |
| Figure S2.2, Table S2.4 | `analysis/run_omega_variants.py`, `analysis/plot_omega_variants.py` | `*_omega_est.csv`, `*_omega_0.35.csv`, `*_omega_0.16.csv`, `fig_heldout_omega.png` |
| Table S2.5, upper panel | `01c_sydney_bond_index.R` (needs the NSW bond records) | `sydney_bond/sydney_bond_checks.txt` |
| Table S2.5, lower panel | `analysis/run_sensitivity.py` | `own_hedonic.csv`, `common_hedonic.csv` |
| Table S2.6 | `02f_new_lease_tests.R` (N6 and N7) | `new_lease_tests.txt`, `new_lease_boot.csv` |
| Table S2.7 | `02i_tenancy_repricing.R` | `tenancy_repricing.txt`, `tenancy_repricing.csv` |
| Table S2.8 | `analysis/run_omega_variants.py` with `--draws 1999` and `--block 12` | not in the repository; [`analysis/README.md`](analysis/README.md) gives the commands |
| S2, postcode comparison | `01d_sydney_bond_plots.R` (needs the records) | `sydney_bond/postcode_changes.csv` |
| Table S3.1 | `analysis/run_sensitivity.py`; also `02g_pandemic_window_tests.R` | `outcome_specific_pandemic.csv`; `pandemic_tests.txt` |
| Table S3.2 | `analysis/run_sensitivity.py` (upper panel), `02h_window_tightness.R` (lower panel) | `own_window.csv`, `own_window_changes.csv`; `window_tightness_5city.csv` |
| Table S3.3 | `analysis/run_sensitivity.py` | `common_window.csv`, `common_window_changes.csv` |
| S3, common-control projections | `analysis/run_matched_validation.py` | `full_block8.csv`, `full_block12.csv`, `pre2020_block8.csv` |
| S3, the model on targets with controls over the window | `04e_window_matching.R`, `04e_chi_check.R` | `window_matching_summary.txt`, `window_matching_comparison.csv`, `window_chi_check.csv` |
| Table S4.1 and the tests in S4 | `02_estimate.R`, `02d_sa_tables.R`, `02c_sa_additions.R` | `est_price_divergence*.txt`, `est_rent_divergence*.txt`, `sa2_S1_stacked.txt`, `sa_D_channel.txt` |
| Table S5.1 | `analysis/apra/ext.py`; Anderson–Rubin sets `analysis/apra/ar_sets.py` | `apra_variants/ext_lpiv.csv`, `apra_variants/ar_sets.csv` |
| S5.1, the two gaps with three measures | `analysis/apra/common3.py` | `apra_variants/common3.csv` |
| Table S5.2 | `analysis/apra/ar_sets.py` | `apra_variants/ar_sets.csv` |
| S5.1, further checks | `analysis/apra/ext2.py`, `analysis/apra/placebo.py` | `apra_variants/ext_variants.csv`; printed |
| S5.1, event studies | `analysis/apra/event.py`, `analysis/apra/event2.py`, `analysis/apra/pc_event.py` (needs the records) | `apra/event_results.csv`, `apra_variants/event_signed.csv`, `apra_variants/postcode_event.csv` |
| Table S5.3 | `03f_apra_instruments.R`, `03g_cr_endpoints.R`; new-lease rows `analysis/apra/lpiv.py` | `lpiv_apra.csv`, `cr_valid_ranges.csv`, `cr_mcub_endpoints.csv`; `apra/lpiv_results.csv` |
| S6 | `02_estimate.R`, `02a_migration_granularity.R`, `02c_sa_additions.R`, `02d_sa_tables.R` | `sa2_S4`–`sa2_S7`, `sa_F_oo.txt`, `sa_H_presplice.txt`, `robust_*.txt`, `alt_price_spline.txt`, `mech_*.txt`, `nlin_*.txt` |
| S6, fixed-effects bias in the rent equation | `02j_rent_equation_bias.R` | `rent_equation_bias.txt` |
| Table S6.1, and the unit-root tests in Section 4.2 | `02d_sa_tables.R` | `sa2_S9_unitroot.txt` |
| Figure S6.1 | `02c_sa_additions.R`, then 06 | `sa_C_lp.csv`, `fig_lp_postimpact.png` |
| Table S7.1 | `02c_sa_additions.R` | `sa_A_price.txt` |
| S9.1 | `04_model_matching.R` | `model_profile_J.csv` |
| S9.2 | `04d_purchase_volumes.R` | `purchase_sensitivity.csv`, `purchase_paths.csv`, `purchase_volumes.txt` |
| S9.3, Figure S9.1 | `04b_identification.R`; Monte Carlo `05c_small_sample.R`; then 06 | `model_ident.txt`, `model_profile*.csv`, `fig_model_profile.png`, `model_small_sample.txt` |
| S9.4 | `04_model_matching.R` | `model_state_dependence.csv` |

Online Appendix S8 holds derivations and needs no code. Tables S5.1 to S5.3
combine results from several scripts and are typeset by hand.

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
for `analysis/terminal_date_check.py` and `analysis/apra/pc_event.py`
(`analysis/requirements.txt`).

## Checks

In fresh clones on Linux (R 4.3.3, Python 3.13), every R stage and every
script in `analysis/` ran without errors and reproduced the files in
`results/` to rounding error. Bootstrap refits of the model can stop at
different points on the κ–η ridge on different machines; the reported
percentiles do not change. Stages 1c and 1d need the NSW bond records, which
the repository does not hold, and 1b rebuilds the index from the committed
file when the bond reports are absent. [`docs/notes.md`](docs/notes.md)
records each check and the tables it compared with the paper.

## Citation

Please cite the paper (citation to be added on publication) and attribute the
data sources as `raw/README.md` and `clean_rev/README.md` set out.

## Licence

Code: MIT (see [`LICENSE`](LICENSE)). Data: see [`raw/README.md`](raw/README.md)
and [`clean_rev/README.md`](clean_rev/README.md).
