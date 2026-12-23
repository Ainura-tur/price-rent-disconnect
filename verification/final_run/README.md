# The final run, 22 December 2026

All the code that does not need the bond data ran from commit `979c87e`, in a fresh clone on Linux with
two cores. Later commits change no estimate and no input data. This command lists the four files that they change in the
code and data folders. The two figure scripts now also save vector files, `analysis/requirements.txt` sets upper limits on
the package versions, and `raw/README.md` says more about the sources.

```sh
git diff --stat 979c87e submission-1 -- run_all.R code analysis raw clean_rev
```

## What ran

| Step | Command | Time |
|---|---|---|
| Every R stage, with the bootstrap and the Monte Carlo | `Rscript run_all.R --bootstrap` | 5 h 55 min |
| Every script in `analysis/`, and two notebooks | `sh analysis/run_all.sh 2` | 1 h 21 min |
| Table 1 and Table S3.5 | `analysis/first_year_split.ipynb` | 10 minutes |
| Table S2.8: 1,999 and 99,999 draws, 12 other seeds | `analysis/bootstrap_precision.ipynb` | 2 h 41 min |
| Table S2.8: 399 draws at a rate of 0.19 | `python analysis/run_omega_variants.py . output/draws399 --omega 0.19 --workers 2` | 6 minutes |
| Table S9.1, four cities | `analysis/run_omega_variants.ipynb` | 39 minutes |
| Table 1, second program | `Rscript verification/independent_table1.R` | 1 minute |
| Printed tables against the outputs | `verification/check_tables.ipynb` | seconds |

The other steps ran beside the R stages on the same two cores, so each took longer than it would alone. For example, 30
bootstrap draws took 4.4 minutes alone and about 11 minutes beside a notebook. `run_all.sh` started while the last chunks of
the bootstrap were running; the 399 draws that it reads were complete.

A two-hour limit on background jobs stopped `bootstrap_precision.ipynb` once. The notebook saves each result as it
finishes. Its own functions computed the missing results, and the notebook then ran from the first cell to the last.

Four scripts need bond data that the repository does not hold, so they did not run: `01b_new_lease_rents.R`
(the bond reports), and `01c_sydney_bond_index.R`, `01d_sydney_bond_plots.R` and `analysis/apra/pc_event.py` (the
NSW bond records). They build the new-lease rent indices, which the repository holds, and give the checks of the
indices in Section 3 and S2, the upper panel of Table S2.5, and the postcode results in S2 and S5.
Without the reports, `01b` rebuilds the indices from the quarterly changes in the committed file. Run on its own, it
gave the committed file back to 1e-12.

## What it showed

- **Every stage and script finished without an error.** `run_all.R` reports 25 stages as OK, and every other step ended
  with exit status 0.
- **The printed tables match.** `check_tables.ipynb` compared 391 cells: Tables 1 to 5, S2.8 and S3.5 of version 75, and
  the sample sizes in Table S2.2. All equal the outputs of this run at the printed precision, and so do
  those of version 77.
- **Table 1.** The run with 99,999 draws moved no saved number by more than 3e-8. The second program gives the same
  estimates to rounding error. Its interval limits differ by at most 0.2 percentage points and its p-values by at most
  0.002, which is simulation error (`verification/independent_table1.csv`).
- **Table 4.** The bootstrap ran with its script unchanged. All 399 draws converge, and every interval is the same at the
  printed precision.
- **Tables 5 and S2.8.** In all 128 runs with 1,999 or 99,999 draws, the simultaneous band excludes zero at the same
  quarters as in the paper. No margin moved by more than 7e-8 log points.
- **Files in `results/`.** Apart from three places, no number moved by more than 3e-6:
  - In the files `benchmark_bootstrap*.csv`, 28 to 40 of the 399 refits stop at another point on the ridge between κ and η.
    No band or interval that the paper reports changes at the printed precision.
  - One count in Table S9.1 differs by one for that reason. At a rate of 0.16, η reaches its upper bound in 171 draws in
    this run and in 172 in the table. One draw stops at 0.99896 instead of 0.99903, and the count starts at 0.999.
  - The lower bound for κ in `terminal_date_check.csv` and `terminal_date_intervals.csv` is 0.0253 instead of 0.0247, because
    the committed files came from the faster solver of the earlier check. The committed files now hold this run. Both
    values print as 0.025, and Online Appendix S9.1 says that the bound varies between 0.025 and 0.029.

## Files

| File | Contents |
|---|---|
| `log_r_stages.txt` | log of `run_all.R`: software, checksums of the scripts, the output and time of each stage |
| `log_analysis.txt`, `log_notebooks.txt` | what the scripts and notebooks in `analysis/` printed, with start and end times |
| `environment.txt` | computer, R packages and Python packages |
| `table_sources/` | copies of the files in `output/` behind Tables 3 and 4, the sample sizes in Table S2.2, the row for 0.19 in Table S2.8, the five-city column of Table S9.1, the lines of Figures 3 and 4, and the growth since 2012 in the Introduction |
| `SHA256SUMS.txt` | hash of every file that the run wrote to `output/`, `logs/` and `results/` |

The sources of Tables 1, 2 and 5 are in `results/`. The release for the tag `submission-1` holds one archive
with everything the run wrote. To check it, unpack it in an empty folder and run
`sha256sum -c SHA256SUMS.txt`. Its folder `results/` is the copy that this run wrote; the committed files
differ from it only as described above.
