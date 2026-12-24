# The final run, 23 December 2026

All the code that does not need the bond data ran from commit `36981f2`, in a fresh clone on Linux with
two cores. It is the first full run with the model's repricing rate at 14 percent, the baseline of the submitted
paper. It finished on 24 December.

One script ran again later. `02i_tenancy_repricing.R` turns published tenancy data into repricing rates. It now also covers
February 2023 to April 2025, for the last columns of Table S2.7. It ran alone on 24 December, from a fresh clone of commit
`5497fec` (`log_02i_2026-12-24.txt`). Its ten earlier rows are the same, and no other stage reads its output. No other script
that makes an estimate and no input data changed after the run. To list every change to the code and the data:

```sh
git diff --stat 36981f2 submission-1 -- run_all.R code analysis raw clean_rev
```

## What ran

| Step | Command | Time |
|---|---|---|
| Every R stage, with the bootstrap and the Monte Carlo | `Rscript run_all.R --bootstrap` | 1 h 48 min |
| Table S2.8: 1,999 and 99,999 draws, 12 other seeds; the bands with 99,999 draws | `analysis/bootstrap_precision.ipynb` | about 1 h 35 min |
| Table S2.8: 399 draws at a rate of 0.19 | `python analysis/run_omega_variants.py . output/draws399 --omega 0.19 --workers 2` | 2 minutes |
| Every script in `analysis/`, and the notebooks for Table 1 and for Figures 2 and S2.2 | `sh analysis/run_all.sh 2` | 33 minutes |
| Table S9.1, four cities | `analysis/run_omega_variants.ipynb` | 20 minutes |
| Table 1, second program | `Rscript verification/independent_table1.R` | 1 minute |
| Printed tables against the outputs | `verification/check_tables.ipynb` | seconds |

`sh reproduce.sh` now runs these steps with one command.

For the R stages, OpenBLAS on one thread replaced R's reference library for linear algebra, to save time. The scripts are the
same. `bootstrap_precision.ipynb` saves each result as it finishes, and it ran in three parts.

Four scripts need bond data that the repository does not hold, so they did not run: `01b_new_lease_rents.R`
(the bond reports), and `01c_sydney_bond_index.R`, `01d_sydney_bond_plots.R` and `analysis/apra/pc_event.py` (the
NSW bond records). They build the new-lease rent indices, which the repository holds, and give the checks of the
indices in Section 3 and S2, the upper panel of Table S2.5, and the postcode results in S2 and S5.

## What it showed

- **Every stage and script finished without an error.** `run_all.R` reports 25 stages as OK, and every other step ended
  with exit status 0.
- **The printed tables match.** `check_tables.ipynb` compares 561 numbers in the submitted paper and its online appendix
  with the outputs: Tables 1 to 5, S2.4, S2.7, S2.8, S3.5 and S9.1, the last two rows of Table S2.2 and the notes to Table 4.
  All of them match at the printed precision.
- **Table 1.** The second program gives the same estimates to rounding error. Where the paper reports an interval, its limits
  differ by at most 0.2 percentage points, and the p-values by at most 0.002, which is simulation error
  (`verification/independent_table1.csv`).
- **Table 4.** All 399 draws give an estimate. A second search from each solution lowers the distance by at most 9e-9. The same
  draws estimated again in Python give the same intervals to 2e-6, except for the lower limit of κ, which is 0.047 instead of
  0.048 (`terminal_date_check.csv`). That limit rests partly on draws in which κ has no effect, and Online Appendix S9.1 says
  how much it moves.
- **Against the final run of 22 December.** That run used the earlier baseline rate of 35.3 percent. No result that leaves the
  model out moved by more than 2e-7, apart from two wild-bootstrap p-values that the paper does not report, which moved by
  0.0005. The held-out test gives the same prediction at every rate that both runs cover. At the rates of 0.29 and 0.35, 22
  and 15 of the 399 refits stop at another point on the ridge between κ and η, which changes no number in the paper.

## Files

| File | Contents |
|---|---|
| `log_r_stages.txt` | log of `run_all.R`: software, checksums of the scripts, the output and time of each stage |
| `log_analysis.txt`, `log_notebooks.txt` | what the scripts and notebooks in `analysis/` printed, with start and end times |
| `log_02i_2026-12-24.txt` | the later run of `02i_tenancy_repricing.R` |
| `environment.txt` | computer, R packages and Python packages |
| `table_sources/` | copies of the files in `output/` behind Tables 3, 4 and S2.7, the sample sizes in Table S2.2, the row for 0.19 in Table S2.8, the five-city column of Table S9.1, the lines of Figures 3 and 4, and the growth since 2012 in the Introduction |
| `SHA256SUMS.txt` | hash of every file that the run wrote to `output/`, `logs/` and `results/`, with the later files of `02i` |

The sources of Tables 1, 2, 5 and S2.4 are in `results/`, as this run wrote them. The archive in the release for the tag
`submission-1` holds this repository with the folders `output/` and `logs/` of the run. To check the 507 files that the run
wrote, unpack the archive and run `sha256sum -c verification/final_run/SHA256SUMS.txt` in its folder.
