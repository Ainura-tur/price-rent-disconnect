# Rents on new leases

This folder holds the indices of rents on new leases that Sections 3, 5, 6
and 8.4 and Online Appendices S2, S3 and S5 use:

- `new_lease_rents.csv`, the index described in Section 3. `01b_new_lease_rents.R`
  builds it from the bond reports of four state agencies, and
  `02f_new_lease_tests.R`, `06b_new_lease_index_figure.R` and the scripts in
  `analysis/` read it.
- `new_lease_rents_syd_hedonic.csv`, the same layout with Sydney's hedonic
  index (see below).
- `new_lease_rents_table1.csv`, the index that Table 1 uses (see below).

All three files are in the repository, so the results run without the
reports. The reports themselves (about 180 MB) are not. The main README.md
says where to download them; running `01b` on them rebuilds
`new_lease_rents.csv`, together with `new_lease_cells.csv` and
`new_lease_checks.txt`.

## Contents

`new_lease_rents.csv` has one row per city and quarter: Sydney 1990Q1 to
2026Q1, Melbourne 1999Q2 to 2026Q2, Brisbane 2012Q1 to 2026Q3 and Adelaide
2008Q2 to 2026Q2. Perth has no published bond medians.

| Column | Meaning |
|---|---|
| `city`, `quarter`, `year`, `qtr` | City and quarter |
| `dlog` | Quarterly change in log rents on new leases: the change in each cell's median rent of new bonds, weighted by the cell's share of new bonds over the whole sample. Missing when the cells with a change hold less than half of the weight. |
| `dlog_sa` | `dlog` less its mean for that quarter of the year, plus its overall mean. For Sydney both means are taken separately over the changes to 2017Q2 and those from 2017Q3, when DCJ's more seasonal rent tables take over. |
| `index`, `index_sa` | Index levels that cumulate `dlog` and `dlog_sa`, 2011–12 = 100 |
| `cover` | Share of the weight held by the cells with a change in that quarter |
| `n_cells` | Number of cells with a change in that quarter |

The cells are bedrooms for Sydney, dwelling type by bedrooms for Melbourne
and Adelaide, and dwelling type by bedrooms by local government area for
Brisbane. The header of `01b_new_lease_rents.R` gives the details.

`new_lease_rents_syd_hedonic.csv` has the same layout. It replaces Sydney's
quarterly changes from 2016Q2 to 2025Q4 with a hedonic index that
`01c_sydney_bond_index.R` builds from NSW Fair Trading's individual rental
bond lodgement records, and recomputes Sydney's seasonal adjustment. The
other three cities are as in `new_lease_rents.csv`. `analysis/run_sensitivity.py`
reads it for the lower panel of Table S2.5, and `analysis/run_rent_forecasts.R`
for the check with Sydney's hedonic index in Section 6. The records are not
in the repository; the main README.md says where to get them.

`new_lease_rents_table1.csv` holds `city`, `quarter` and `index_sa` from
2006Q3 (Brisbane 2012Q1, Adelaide 2008Q2) to 2025Q4. For Melbourne, Brisbane
and Adelaide it equals `new_lease_rents.csv` over those quarters. For Sydney
it removes one set of quarter-of-year means over the whole sample, instead of
separate means before and from 2017Q3. Table 1 uses this file. With
`new_lease_rents.csv` instead, the four-city RMSE ratios in Panel A for
2014–2025 are 0.85 and 0.91, against 0.84 and 0.90 in the table.

## Sources, licences and attribution

The indices are the authors' calculation from the medians and bond counts
that the agencies publish and, for the hedonic file, from individual bond
records. They are not the agencies' data as published, and the agencies do
not endorse them. Each agency publishes its data under a Creative Commons
Attribution licence and disclaims responsibility for their accuracy and for
any use made of them.

| City | Source | Licence | Attribution |
|---|---|---|---|
| Sydney | NSW Department of Communities and Justice, [Rent and Sales Report](https://dcj.nsw.gov.au/about-us/families-and-communities-statistics/housing-rent-and-sales/rent-and-sales-report.html): rent tables for June 2017 to March 2026, and the time series "Rents, Trend March 1990 - June 2017, Metropolitan LGAs" | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | © State of New South Wales (Department of Communities and Justice). [Copyright and disclaimer](https://dcj.nsw.gov.au/statements/copyright-and-disclaimer.html) |
| Sydney, hedonic file only | NSW Fair Trading, rental bond lodgement records. From 2021: the annual files on [Rental bond data](https://www.nsw.gov.au/housing-and-construction/rental-forms-surveys-and-data/rental-bond-data) ([Data.NSW](https://data.nsw.gov.au/data/dataset/rental-bond-lodgement)). 2016 to 2020: released to the authors under the Government Information (Public Access) Act 2009, application 26/52455 | Creative Commons Attribution (from 2021, as listed on Data.NSW); GIPA release (2016 to 2020) | NSW Fair Trading |
| Melbourne | Homes Victoria, [Rental Report - Quarterly: Quarterly Median Rents by LGA](https://discover.data.vic.gov.au/dataset/rental-report-quarterly-quarterly-median-rents-by-lga) (DataVic) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Homes Victoria |
| Brisbane | Queensland Residential Tenancies Authority, [median rents quarterly data](https://www.rta.qld.gov.au/forms-resources/rta-quarterly-data/median-rents-quarterly-data) | [CC BY 3.0 AU](https://creativecommons.org/licenses/by/3.0/au/) | © The State of Queensland Residential Tenancies Authority 2011. [Copyright](https://www.rta.qld.gov.au/copyright) and [disclaimer](https://www.rta.qld.gov.au/disclaimer) |
| Adelaide | South Australian Housing Trust, [Private Rent Report](https://data.sa.gov.au/data/dataset/private-rent-report) (data.sa.gov.au) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | South Australian Housing Trust |

The attribution column uses the wording that DCJ and the RTA ask for on their
copyright pages. The repository's MIT licence covers the code, not these
files.
