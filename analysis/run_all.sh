#!/bin/sh
# Run every script in analysis/, after the R pipeline (Rscript run_all.R --bootstrap).
# Usage, from the repository root:  sh analysis/run_all.sh [WORKERS]
# Writes to results/, over the copies the paper uses; git diff shows any change.
# Most of the run time goes to bootstrap refits of the model: about a minute and a
# half for each repricing rate on two cores. Two notebooks run at the end, if Jupyter
# is installed. The other two notebooks and the runs with more than 399 draws of the
# held-out test (Table 5, last column, and Table S2.8) are not included;
# analysis/README.md describes them.
set -e
cd "$(dirname "$0")/.."
W=${1:-4}
export OPENBLAS_NUM_THREADS=1
PY=${PYTHON:-python3}

echo "== Introduction: growth figures"
$PY analysis/intro_growth_figures.py .

echo "== Table 2 and Section 6: forecasts of CPI rent growth, also with Sydney's hedonic index"
Rscript analysis/run_rent_forecasts.R . results
Rscript analysis/run_rent_forecasts.R . results/table1_sydney_hedonic new_lease_rents_syd_hedonic.csv

echo "== Table S2.3 and Section 6: lead correlations of CPI and new-lease rent growth"
Rscript analysis/run_lead_correlations.R . results

echo "== Section 5, Section 8.4, Table 5"
$PY analysis/run_matched_validation.py . results --draws 399 --workers "$W"

echo "== Table 5, Table S2.4 and the interval for omega in Table S2.2: the held-out test at each repricing rate"
for o in est 0.35 0.29 0.25 0.16 0.14 0.10 0.07; do
  $PY analysis/run_omega_variants.py . results --omega "$o" --workers "$W"
done

echo "== Online Appendix S9.1: terminal-date check (re-estimates the 399 five-city draws twice, about 3 minutes)"
if ls output/boot_b8_*.rds >/dev/null 2>&1; then
  $PY analysis/terminal_date_check.py . results --workers "$W"
else
  echo "-- skipped: it needs the bootstrap draws (Rscript run_all.R --bootstrap)"
fi

echo "== Online Appendices S2-S3: subsets, window controls, Sydney hedonic index"
$PY analysis/run_sensitivity.py . results

# Runs a notebook in its own folder and saves the executed copy in output/, so the
# copy in analysis/ does not change.
run_notebook() {
  $PY -m nbconvert --to notebook --execute --ExecutePreprocessor.timeout=-1 \
    --output-dir output "analysis/$1.ipynb"
}
if $PY -c "import nbconvert" 2>/dev/null; then
  echo "== Table 1, Tables S3.4 and S3.5, Section 4.2: the two parts of the first-year gap (about ten minutes)"
  run_notebook first_year_split
  echo "== Figure 2 and Figure S2.2"
  run_notebook figures_2_and_S2_2
else
  echo "-- first_year_split.ipynb and figures_2_and_S2_2.ipynb skipped: they need Jupyter"
fi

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
