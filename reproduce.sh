#!/bin/sh
# =============================================================================
# reproduce.sh  --  one command for every result that does not need the bond data
#
# Usage, from the repository root:
#   sh reproduce.sh            everything: about four and a half hours on two cores
#   sh reproduce.sh --quick    without the bootstrap of the five-city model and the
#                              runs with 1,999 or 99,999 draws of the held-out test:
#                              about an hour and a half
#
# The steps, in the order they run. The script stops at the first one that fails.
#   r_stages             run_all.R: every R stage; with --bootstrap unless --quick
#   bootstrap_precision  Table S2.6 and the bands with 99,999 draws (not with --quick)
#   heldout_019          Table S2.6, 399 draws at a rate of 0.19 (not with --quick)
#   analysis             analysis/run_all.sh: every script in analysis/, with the
#                        notebooks for Table 1 and for Figure 2
#   omega_fit_counts     four-city fits and draws at a bound; not reported since
#                        version 85 (not with --quick)
#   independent_table1   Table 1, computed a second time by another program
#   check_tables         compares the paper's tables with the outputs; runs if
#                        manuscript/ holds the paper's two LaTeX files
#
# Outputs go to output/ and results/, and the log of each step to logs/. The two long
# bootstraps save their draws in output/, so the same command resumes a stopped run.
# Delete output/ first to start from nothing.
#
# It needs R and Python with the packages in README.md (Requirements). On Windows, run
# it in Git Bash with Rscript on the PATH. PYTHON names another Python (default
# python3), and WORKERS sets the number of processes (default: the number of cores).
# =============================================================================
cd "$(dirname "$0")" || exit 1

MODE=full
case "${1:-}" in
  "") ;;
  --quick) MODE=quick ;;
  *) echo "Usage: sh reproduce.sh [--quick]"; exit 2 ;;
esac

PYTHON=${PYTHON:-python3}
WORKERS=${WORKERS:-$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)}
export PYTHON OPENBLAS_NUM_THREADS=1

# ---- packages: stop now rather than hours into the run ------------------------
Rscript -e 'need <- c("dplyr", "tidyr", "readr", "readxl", "zoo", "purrr", "plm", "lmtest", "sandwich", "car", "ggplot2")
            miss <- need[!vapply(need, requireNamespace, logical(1), quietly = TRUE)]
            if (length(miss)) { cat("Install these R packages first:", miss, "\n"); quit(status = 1) }
            if (!requireNamespace("ivcrtest", quietly = TRUE))
              cat("ivcrtest is not installed, so stage 03g (MCUB rows of Table S5.3) will not run.\n")' || exit 1
$PYTHON -c 'import importlib.util, sys
need = ["numpy", "scipy", "pandas", "matplotlib", "pyreadr", "numba", "nbconvert", "ipykernel"]
miss = [m for m in need if importlib.util.find_spec(m) is None]
if miss: sys.exit("Install these Python packages first: " + " ".join(miss) + "  (pip install -r analysis/requirements.txt)")' || exit 1

# ---- helpers --------------------------------------------------------------------
LOGS=logs/reproduce_$(date '+%Y%m%d_%H%M%S')
mkdir -p "$LOGS" output
n=0

step() {        # step NAME COMMAND...: run one command, keep its log, stop if it fails
  n=$((n + 1)); name=$1; shift
  log=$LOGS/${n}_$name.txt; start=$(date +%s)
  printf '%s  %-20s ' "$(date '+%H:%M')" "$name"
  if "$@" > "$log" 2>&1; then
    echo "done in $((($(date +%s) - start + 59) / 60)) min"
  else
    echo "FAILED; see $log"; exit 1
  fi
}

notebook() {    # run a notebook in its own folder and save the executed copy in output/
  $PYTHON -m nbconvert --to notebook --execute --ExecutePreprocessor.timeout=-1 --output-dir output "$1"
}

# ---- the run --------------------------------------------------------------------
echo "Mode: $MODE; $WORKERS processes; logs in $LOGS/"
if [ "$MODE" = full ]; then
  step r_stages Rscript run_all.R --bootstrap
  step bootstrap_precision notebook analysis/bootstrap_precision.ipynb
  step heldout_019 $PYTHON analysis/run_omega_variants.py . output/draws399 --omega 0.19 --workers "$WORKERS"
else
  step r_stages Rscript run_all.R
fi
step analysis sh analysis/run_all.sh "$WORKERS"
if [ "$MODE" = full ]; then
  step omega_fit_counts notebook analysis/run_omega_variants.ipynb
fi
step independent_table1 Rscript verification/independent_table1.R

if ls "${MANUSCRIPT:-manuscript}"/Rental_disconnect*_online.tex >/dev/null 2>&1; then
  step check_tables notebook verification/check_tables.ipynb
  $PYTHON - <<'E'
import json
for cell in json.load(open('output/check_tables.ipynb', encoding='utf-8'))['cells']:
    for out in cell.get('outputs', []):
        for line in ''.join(out.get('text', '')).splitlines():
            if 'printed cells' in line or 'identical' in line or 'differ by at most' in line:
                print('       ' + line)
E
else
  echo "       check_tables skipped: manuscript/ does not hold the paper's two LaTeX files"
fi
echo "$(date '+%H:%M')  finished"
