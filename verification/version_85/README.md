# The checks for version 85, 29 December 2026

Version 85 of the paper shortens the online appendix, drops four of its tables and two of its figures, and
renumbers the rest. No code that makes an estimate changed, so the R stages, the scripts in `analysis/` and the
bootstrap did not run again. The runs of 23 and 28 December stand (`../final_run/`, `../version_84/`; both use the table
numbers of their versions).

## What ran

| Step | Command | Result |
|---|---|---|
| Printed tables and quoted results against the outputs | `verification/check_tables.ipynb` | all 600 numbers match |
| Sydney indices from the bond records | `Rscript code/01c_sydney_bond_index.R` | the upper panel of Table S2.1 |
| Postcode comparison | `Rscript code/01d_sydney_bond_plots.R` | the numbers in the text of S2 |
| Intervals of Table 4 from the saved bootstrap draws | `Rscript code/05b_bootstrap_summary.R`, with `output/` from the archive of `submission-1` | `boot_summary.csv` equals the saved file, byte for byte |

The two bond steps need the ten annual files of NSW bond lodgements (2016 to 2025), which the repository does not
hold. They ran on the authors' copy, with R 4.3.3 on Linux. Their outputs are
`../version_84/table_sources/sydney_bond/` (`sydney_bond_checks.txt`, `postcode_changes.csv`) and
`table_sources/sydney_bond/postcode_summary.txt`.

## What the bond records show

- `sydney_bond_checks.txt` equals the file saved for version 84, apart from the run time and the order of the
  file names. It gives every number in the upper panel of Table S2.1.
- `postcode_summary.txt` gives the postcode comparison in S2: correlations of 0.82 and -0.90, 232 postcodes with
  enough bonds, a mean rise of 0.259 log points, and a fitted rise of 0.228 where rents had not changed. Version 85 prints
  the last two as 0.26 and 0.23. Earlier versions printed 0.22 for the fitted rise. Without the weights by bonds, the
  fit gives 0.221, which may be where that number came from.
- The 2.23 million cleaned records cover 261 postcodes, which `postcode_summary.txt` prints. S2 and the notes to Table S2.1
  now give this count. Versions up to 84 gave 326, the number of codes in the approximate range for Greater Sydney
  (`GSYD_APPROX` in `01c`), of which 65 have no records.
- The rebuilt `clean_rev/new_lease_rents_syd_hedonic.csv` has the same quarterly changes as the committed file, to
  rounding error. Its column `index_sa` for Sydney is 1.07 percent higher in every quarter, a different base that no result
  depends on, because every script uses changes in the log index. The committed file stays.

## What did not run

Stage 01b, which needs the state bond reports. Its check of the Melbourne index and the check with equal
weights for Sydney (Section 3 and S2) therefore rest on the earlier run.
