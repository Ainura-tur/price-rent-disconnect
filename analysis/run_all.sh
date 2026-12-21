#!/bin/sh
# Run every script in analysis/, after the R pipeline (Rscript run_all.R --bootstrap).
# Usage, from the repository root:  sh analysis/run_all.sh [WORKERS]
# Writes to results/, over the copies the paper uses; git diff shows any change.
# Most of the run time goes to bootstrap refits of the model: about a minute and a
# half for each repricing rate on two cores. The two notebooks and the runs with more
# than 399 draws (Table 5, last column, and Table S2.8) are not included;
# analysis/README.md describes both.
set -e
cd "$(dirname "$0")/.."
W=${1:-4}
export OPENBLAS_NUM_THREADS=1
PY=${PYTHON:-python3}

echo "== Introduction: growth figures"
$PY analysis/intro_growth_figures.py .

echo "== Table 1 and Section 6: forecasts of CPI rent growth, also with Sydney's hedonic index"
Rscript analysis/run_rent_forecasts.R . results
Rscript analysis/run_rent_forecasts.R . results/table1_sydney_hedonic new_lease_rents_syd_hedonic.csv

echo "== Table S2.3 and Section 6: lead correlations of CPI and new-lease rent growth"
Rscript analysis/run_lead_correlations.R . results

echo "== Figure 2, Section 5, Section 8.4, Table 5"
$PY analysis/run_matched_validation.py . results --draws 399 --workers "$W"
$PY analysis/plot_matched_validation.py results/full_block8.csv output/fig_common_control.pdf

echo "== Table 5, Table S2.4, Figure S2.2 and the interval for omega in Table S2.2: the held-out test at each repricing rate"
for o in est 0.35 0.29 0.25 0.16 0.10 0.07; do
  $PY analysis/run_omega_variants.py . results --omega "$o" --workers "$W"
done
$PY analysis/plot_omega_variants.py results output/fig_heldout_omega.png

echo "== Section 8.2: terminal-date check (re-estimates the 399 five-city draws twice, about 3 minutes)"
$PY analysis/terminal_date_check.py . results --workers "$W"

echo "== Online Appendices S2-S3: subsets, window controls, Sydney hedonic index"
$PY analysis/run_sensitivity.py . results

echo "== Section 4.2, Online Appendix S5: APRA instruments and event studies"
cd analysis/apra
for s in lpiv common event ext ext2 common3 ar_sets event2 placebo; do
  echo "-- $s"; $PY "$s.py"
done
if [ -f ../../output/sydney_bond/bonds_clean.rds ]; then
  echo "-- pc_event"; $PY pc_event.py
else
  echo "-- pc_event skipped: output/sydney_bond/bonds_clean.rds not found (01c_sydney_bond_index.R needs the NSW bond records)"
fi
