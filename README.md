# Who Pays First? Tenure Choice, Lease Repricing, and the Price–Rent Disconnect in Australia

Replication package for the paper by Ainura Tursunalieva and Ratbek
Dzhumashev (December 2026 version).

The paper asks where the gap between dwelling prices and CPI rents opens after
investor loan commitments grow faster than controls predict. It builds indices
of rents on new leases from rental-bond records for Sydney, Melbourne, Brisbane
and Adelaide, and traces prices, new-lease rents and CPI rents with panel local
projections. It estimates a model of a city housing market by matching its
impulse responses, then tests the model's prediction for new-lease rents,
which the fit does not use.

## Quick start

From the repository root:

```sh
Rscript run_all.R               # every R stage except the bootstrap
Rscript run_all.R --bootstrap   # also the bootstrap and the Monte Carlo
pip install -r analysis/requirements.txt
sh analysis/run_all.sh          # every Python script, after the R stages
```

The R stages write to `output/`. The Python scripts write over the files in
`results/` that the paper uses, so `git diff` shows any change. Run times and
the run order are in [`docs/notes.md`](docs/notes.md).

## Layout

```
run_all.R      runs every R stage, in order
code/          the R stages, 00_setup.R to 06_paper_figures.R
code/extras/   download of the bond reports, two diagnostic plots
analysis/      Python scripts: four-city results and APRA instruments
raw/           input data from the ABS, the RBA and the BIS
clean_rev/     indices of rents on new leases
results/       outputs of the Python scripts, as used in the paper
manuscript/    PDFs of the paper and online appendix (December 2026);
               the LaTeX source there is the June 2026 version
docs/          notes, and guides to earlier versions of the pipeline
```

The pipeline rebuilds `clean/`, `output/` and `logs/`, which are not in the
repository.

## Where each result comes from

R scripts are in `code/` and write to `output/`. Python scripts are in
`analysis/` and write to `results/`. "Then 06" means that
`06_paper_figures.R` redraws the figure last.

### Main paper

| Result | Script | File |
|---|---|---|
| Introduction, growth figures | `intro_growth_figures.py` | printed |
| Figure 1, Section 5 | `run_matched_validation.py`, `plot_matched_validation.py` | `full_block8.csv` |
| Table 2 | `02_estimate.R` (columns 1–2), `02c_sa_additions.R` (column 3, Panel B) | `est_rent.txt`, `est_rent_mg.txt`, `sa_B_rent.txt`, `sa_B_omega.csv` |
| Table 3 | `02c_sa_additions.R` | `sa_A_price.txt` |
| Figure 2 | `02c_sa_additions.R`, then 06 | `sa_C_lp.csv`, `fig_lp_irf_adjusted.png` |
| Section 4.3, instruments | `apra/` | `instrument_search/ext_lpiv.csv`, `instrument_search/common3.csv`, `apra/common_results.csv` |
| Section 4.3, autocorrelations | `02d_sa_tables.R` | `sa2_S9_unitroot.txt` |
| Table 4, Figure 3 | `04_model_matching.R`; intervals and bands `05_bootstrap.R`, `05b_bootstrap_summary.R`; then 06 | `model_estimates.csv`, `model_fit.csv`, `boot_summary.csv`, `fig_model_fit.png` |
| Section 6.4, Table 5 | `run_matched_validation.py` | `matched_estimates.csv`, `matched_prediction.csv`, `benchmark_bootstrap.csv` |
| Figure A.1 | TikZ code in the paper's LaTeX source | not in the repository |

### Online appendix

| Result | Script | File |
|---|---|---|
| Tables S1.1–S1.2 | `02d_sa_tables.R` | `sa2_S8_summary.txt` |
| Table S2.1, Figure S2.2, interval for ω | `run_omega_variants.py`, `plot_omega_variants.py` | `*_omega_*.csv` |
| Tables S2.2–S2.3, Figure S2.1 | `02f_new_lease_tests.R`, then 06 | `new_lease_tests.txt`, `new_lease_lp.csv`, `new_lease_boot.csv`, `fig_new_lease_lp.png` |
| Table S2.4, upper panel | `01c_sydney_bond_index.R` (needs the NSW bond records) | `sydney_bond/sydney_bond_checks.txt` |
| Table S2.4, lower panel | `run_sensitivity.py` | `own_hedonic.csv`, `common_hedonic.csv` |
| S2, postcode comparison | `01d_sydney_bond_plots.R` (needs the records) | `sydney_bond/postcode_changes.csv` |
| Table S3.1 | `run_sensitivity.py`; also `02g_pandemic_window_tests.R` | `outcome_specific_pandemic.csv`; `pandemic_tests.txt` |
| Table S3.2 | `run_sensitivity.py` (upper panel), `02h_window_tightness.R` (lower panel) | `own_window.csv`, `own_window_changes.csv`; `window_tightness_5city.csv` |
| S3, common-control paragraph | `run_matched_validation.py`, `run_sensitivity.py` | `full_block8.csv`, `full_block12.csv`, `pre2020_block8.csv`, `common_window.csv` |
| Table S3.3 | `04e_window_matching.R`, `04e_chi_check.R` | `window_matching_summary.txt`, `window_matching_comparison.csv`, `window_chi_check.csv` |
| Table S4.1 and the tests in S4 | `02_estimate.R`, `02d_sa_tables.R`, `02c_sa_additions.R` | `est_price_divergence*.txt`, `est_rent_divergence*.txt`, `sa2_S1_stacked.txt`, `sa_D_channel.txt` |
| Table S5.1 | `apra/ext.py` | `instrument_search/ext_lpiv.csv` (specification C) |
| Table S5.2 | `03f_missing_figures.R`, `03g_cr_endpoints.R`; new-lease rows `apra/lpiv.py` | `lpiv_apra.csv`, `cr_valid_ranges.csv`, `cr_mcub_endpoints.csv`; `apra/lpiv_results.csv` |
| S5, other results | `apra/` | `apra/common_results.csv`, `apra/event_results.csv`, `instrument_search/` |
| S6 | `02_estimate.R`, `02a_migration_granularity.R`, `02c_sa_additions.R`, `02d_sa_tables.R` | `sa2_S4`–`sa2_S7`, `sa_F_oo.txt`, `sa_H_presplice.txt`, `robust_*.txt`, `alt_price_spline.txt`, `mech_*.txt`, `nlin_*.txt` |
| Table S6.1 | `02d_sa_tables.R` | `sa2_S9_unitroot.txt` |
| Figure S6.1 | `02c_sa_additions.R`, then 06 | `sa_C_lp.csv`, `fig_lp_postimpact.png` |
| S7.1 | `04_model_matching.R` | `model_profile_J.csv` |
| Table S7.1 | `04d_purchase_volumes.R` | `table_purchase_volumes.tex`, `purchase_*` |
| S7.3, Figure S7.1 | `04b_identification.R`; Monte Carlo `05c_small_sample.R`; then 06 | `model_ident.txt`, `model_profile*.csv`, `fig_model_profile.png`, `model_small_sample.txt` |
| S7.4 | `04_model_matching.R` | `model_state_dependence.csv` |

Tables S5.1 and S5.2 combine R and Python results and are typeset by hand.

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
To update the data with later releases, see "Refreshing data next quarter" in
[`docs/STRUCTURE.md`](docs/STRUCTURE.md).

## Requirements

R 4.1 or later with `dplyr`, `tidyr`, `readr`, `readxl`, `zoo`, `purrr`,
`plm`, `lmtest`, `sandwich`, `car` and `ggplot2`. `03g_cr_endpoints.R` also
needs `ivcrtest` (`remotes::install_github("Ainura-tur/ivcrtest")`); without
it, `run_all.R` skips that stage. [`docs/notes.md`](docs/notes.md) lists the
other optional packages.

Python 3.10 or later with NumPy, SciPy, pandas and Matplotlib, and `pyreadr`
for `analysis/apra/pc_event.py` (`analysis/requirements.txt`).

## Checks

On 11 December 2026, a fresh clone ran the R stages and the Python scripts
without errors (R 4.3.3 and Python 3.13 on Linux) and reproduced every table
it covers, the Introduction's growth figures and every file in `results/`.
It did not run stages 1b to 1d, which need data the repository does not hold,
or the bootstrap, which a full run on 6 November 2026 reproduced.
[`docs/notes.md`](docs/notes.md) gives the details.

## Citation

Please cite the paper (citation to be added on publication) and attribute the
data sources as `raw/README.md` and `clean_rev/README.md` set out.

## Licence

Code: MIT (see [`LICENSE`](LICENSE)). Data: see [`raw/README.md`](raw/README.md)
and [`clean_rev/README.md`](clean_rev/README.md).
