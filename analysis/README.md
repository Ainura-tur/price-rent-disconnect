# Four-city analysis (Python)

These scripts produce the four-city results of the December 2026 version of
the paper: Figure 1 and Section 5, the held-out test in Section 6.4 and
Table 5, and parts of Online Appendices S2 and S3. They read the analysis
panel, the index of rents on new leases and outputs of the R stages, so run
the R pipeline first, at least stages 01, 02c, 02f and 04.

Requirements: Python 3 with NumPy, SciPy, pandas and Matplotlib.

From the repository root:

```sh
OPENBLAS_NUM_THREADS=1 python analysis/run_matched_validation.py . results --draws 399 --workers 7
OPENBLAS_NUM_THREADS=1 python analysis/run_sensitivity.py . results
python analysis/plot_matched_validation.py results/full_block8.csv output/fig_common_control.pdf
```

`results/` holds the files these commands write, as used in the paper. The
first command takes hours on a few cores, because it refits the model on 399
bootstrap draws; the other two take about a minute.

## What the scripts do

`run_matched_validation.py` first checks the archive. It recomputes the
outcome-specific projections and compares them with `output/new_lease_lp.csv`
from `02f`, all 39 estimates and their Driscoll–Kraay standard errors. It also
recomputes the model's fitted paths and the minimum distance of 11.394698 from
`output/model_estimates.csv`, `output/model_fit.csv`, `output/sa_B_omega.csv`
and `output/sa_C_lp.csv`. The minimum-distance solver uses the model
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
objective. The shared controls include lagged new-lease growth. The
lease-repricing rate (ω) comes from the dynamic CPI-rent equation on the
horizon-zero origins. Each of the 399 paired resamples uses the same origin
quarters for the fitted model and the observed new-lease response, with the
full-sample inverse-variance weights held fixed. The estimate of ω is
constrained to (0, 1] and reaches one in 16 draws.

`run_sensitivity.py` re-estimates the outcome-specific projections on
subsets of the lending innovations, adds controls for tightness, migration
and the cash rate over the projection window in both designs, and repeats
the projections with Sydney's hedonic index of new-lease rents.

`plot_matched_validation.py` draws Figure 1 from `results/full_block8.csv`.

## Where the results appear in the paper

| File in `results/` | Paper |
|---|---|
| `full_block8.csv` | Figure 1, Section 5, and the common-control paragraph of Online Appendix S3 |
| `full_block12.csv` | Online Appendix S3, bands with twelve-quarter blocks |
| `pre2020_block8.csv` | Online Appendix S3, windows ending by 2019 |
| `matched_estimates.csv`, `matched_prediction.csv`, `benchmark_bootstrap.csv` | Section 6.4, Table 5, and the estimated-ω row of Table S2.1 |
| `outcome_specific_pandemic.csv` | Table S3.1 |
| `own_window.csv`, `own_window_changes.csv` | Table S3.2, upper panel, and the text of Online Appendix S3 |
| `common_window.csv`, `common_window_changes.csv` | Online Appendix S3, common-control paragraph |
| `own_hedonic.csv`, `common_hedonic.csv` | Table S2.4, lower panel, and Section 4.1 |

## Checks

On 10 December 2026, with the repository's panel and index of rents on new
leases (`01b` version 7), R 4.3.3 and Python 3.13 on Linux, these scripts
reproduced every file in `results/` to within 1e-15, except three groups:
- `benchmark_bootstrap.csv` and the bootstrap columns of
  `matched_estimates.csv` and `matched_prediction.csv`, which were not rerun.
  The point estimates and the prediction matched to within 1e-9.
- `own_hedonic.csv` and `common_hedonic.csv`, whose input is not in the
  repository (see below).

## Not yet in the repository

- `clean_rev/new_lease_rents_syd_hedonic.csv`, Sydney's hedonic index of
  rents on new bonds, and the code that builds it from NSW Fair Trading's
  rental bond lodgement records. Without the file, `run_sensitivity.py` skips
  the hedonic check. The upper panel of Table S2.4 and the postcode comparison
  in Online Appendix S2 also come from those records.
- The held-out test with ω held at 0.35 and 0.16 (the other rows of
  Table S2.1, and Figure S2.2).
- The five-city projections with controls over the window and the model
  re-estimated on them (the lower panel of Table S3.2, and Table S3.3).
