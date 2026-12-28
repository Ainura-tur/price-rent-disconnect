# The runs for version 84, 28 December 2026

Version 84 of the paper changes words and drops some results. The code changed in four ways, which the
main README lists under "Update for version 84". These runs check that no earlier result moved, and they
give the new outputs.

## What ran

| Step | Command | Result |
|---|---|---|
| R stages, code of the tag `submission-1` | `Rscript run_all.R` | 19 stages, no error |
| R stages, code of version 84 | `Rscript run_all.R` in a fresh copy (`log_r_stages.txt`) | 19 stages, no error |
| Every script in `analysis/`, with the notebooks for Table 1 and for Figures 2 and S2.2 | `sh analysis/run_all.sh 2` (`log_analysis.txt`) | no error |
| Table 1, second program | `Rscript verification/independent_table1.R` | agrees with the paper's table |
| Printed tables against the outputs | `verification/check_tables.ipynb` | all 573 numbers match |

Both R runs used the same computer, with R 4.3.3, the same package versions as the final run of 23 December, and
OpenBLAS on one thread. Python was 3.13.18 with NumPy 2.5.3, pandas 3.0.5, SciPy 1.18.1 and Matplotlib 3.11.2.

## What did not run

- The bootstrap of the five-city model (stages 05, 05b, 05c, 05d and 04c), the runs with 1,999 and 99,999 draws of the
  held-out test (`bootstrap_precision.ipynb`), `run_omega_variants.ipynb`, and the terminal-date check, which needs the
  bootstrap draws. The code that makes these estimates did not change, so the results of 23 December stand. The notebook
  `run_omega_variants.ipynb` has a new line that saves the four-city parameters; that line ran only in a short test with 20 draws.
- Stage 03g, because the package `ivcrtest` was not installed. Its code and its inputs did not change.
- Stages 01b, 01c and 01d, which need the bond data.

## What the runs showed

- **R outputs.** Of the files that both versions write to `output/`, 152 are identical byte for byte. The others differ only
  in the date of the run (13 vector figures and four text files), in the RBA columns that `panel_combined.csv` no longer
  holds, or in the added row for a stock decay of 0.6 percent (`model_decay.csv`, `model_ident.txt`). All the columns that
  `panel_combined.csv` keeps are identical.
- **`results/`.** Every file came back within 0.000002 of the committed copy, except the draws in
  `benchmark_bootstrap*.csv`. There, 30 to 37 of the 399 refits stop at another point on the ridge between κ and η, as in
  earlier reruns, and no band or interval in the paper changes. The committed files of 23 December stay.
- **New files.** `results/estimates_four_city_omega_*.csv` hold point estimates from this run. Their intervals are the 5th
  and 95th percentiles of the committed draws in `benchmark_bootstrap*.csv`. With the draws of this run, the lower limit for
  κ differs by at most 0.002 at rates from 0.10 up, and is 0.0285 in both at 0.14.

`table_sources/` holds the new outputs of the R stages: `sa_D_lag_sums.csv` (S4), `sa_B_no_ratio.csv` (Section 8.1) and
`model_decay.csv` (S9.1).

## The archive of the release `submission-2`

The archive of `submission-1` holds the folder `output/` of the final run, with the bootstrap draws. For `submission-2`, that
folder lost its six files `robust_national_credit_*.txt`, `robust_switchflow_*.txt` and `robust_credit_share*.txt`, which came
from the RBA series. `Rscript run_all.R` then ran over it on 28 December, with the code of version 84 and the R packages of the
final run. All 20 stages ended without an error; stage 04c ran too, because it found the saved draws.

Of the 426 files that the folder kept, 403 are identical byte for byte. The other 23 differ only in the date of the run (16
vector figures and four text files), in the RBA columns that `panel_combined.csv` no longer holds, or in the added row for a
stock decay of 0.6 percent (`model_decay.csv`, `model_ident.txt`). Two files are new: `sa_B_no_ratio.csv` and
`sa_D_lag_sums.csv`. The folder `logs/` holds the logs of the final run and of this one.

The paper cites `submission-2`. `check_tables.ipynb` ran again with that text of the paper and these outputs, and all 573
numbers match.
