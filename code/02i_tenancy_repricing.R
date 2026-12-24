# =============================================================================
# 02i_tenancy_repricing.R -- the lease-repricing rate implied by tenancy data
#
# Section 8.4 says that tenancy data imply a quarterly lease-repricing rate of
# about 12 to 15 percent before the pandemic, around one-third in early 2023, and
# 31 to 41 percent from February 2023 to April 2025. This script rebuilds these
# figures and asks four questions:
#
#   1. Whose rent increases? The text of the 2023 article gives "around
#      one-quarter" a year before the pandemic for every property, with new or
#      existing tenants. Figure 11 gives existing tenants. Does the choice matter?
#   2. Is a reset at a change of tenant counted twice? The articles do not
#      define "existing tenants". If it means no change of tenant in that month,
#      some of them moved in earlier in the year, and turnover already counts
#      that reset. Readings 3 and 5 take those tenants out.
#   3. Do rent falls count? Equation 5 resets a repriced lease to the market
#      rent, up or down. The paper counts increases only.
#   4. Does the answer still favour slow adjustment? The script compares each
#      reading with the rates at which the band of the held-out test (Table 5,
#      399 draws) excludes zero.
#
# The rounded midpoint of the first reading is the model's baseline repricing rate,
# OMEGA_BASE in 00_setup.R. The script checks that the two agree.
#
# Method. With a constant probability in every quarter,
#   turnover  = 1 - (1 - monthly turnover)^3
#   changes   = 1 - (1 - share of rents that changed over the year)^(1/4)
#   repricing = 1 - (1 - turnover) * (1 - changes)
#
# Sources: Hanmer and Marquardt (2023), "New insights into the rental market".
#         The RBA published it in the Bulletin of June 2023. The ABS published
#         it on 24 April 2023 with the data behind Figures 5, 10 and 11:
#         https://www.abs.gov.au/statistics/detailed-methodology-information/
#         information-papers/new-insights-rental-market
#         ABS (2025), "Latest insights into the rental market", 28 May 2025,
#         extends Figures 10 and 11 to April 2025 (its tables "Annual rent
#         changes", new and existing tenants). In every month used here that both
#         articles cover, the two give the same values:
#         https://www.abs.gov.au/articles/latest-insights-rental-market
#         The values below are typed from those tables, so no data file is
#         needed. Figures 10 and 11 cover private rentals in the capital
#         cities, weighted by expenditure; turnover is national. The 2025 article
#         again puts turnover at "around 2-3 per cent" a month.
#         Question 4 reads results/matched_prediction_omega_*.csv when present.
# Writes: tenancy_repricing.csv, tenancy_repricing_monthly.csv and
#         tenancy_repricing.txt, in output/ when that folder exists and otherwise
#         in the working folder.
# Usage:  Rscript code/02i_tenancy_repricing.R      (from the repository root)
#         Rscript 02i_tenancy_repricing.R           (on its own, anywhere)
# =============================================================================

suppressPackageStartupMessages(library(dplyr))

# Namespace protection (avoid MASS/stats masking dplyr verbs)
select    <- dplyr::select;    filter    <- dplyr::filter
mutate    <- dplyr::mutate;    slice     <- dplyr::slice
recode    <- dplyr::recode;    rename    <- dplyr::rename
summarise <- dplyr::summarise; summarize <- dplyr::summarize
arrange   <- dplyr::arrange;   count     <- dplyr::count
lag       <- dplyr::lag

OUT <- if (dir.exists("output")) "output" else "."

# ---- Published inputs --------------------------------------------------------

# Figure 5: percent of properties with a change of tenant, August 2018 to
# February 2020. The text says "around 2-3 per cent" a month.
turnover <- c(2.2, 2.3, 2.4, 2.5, 2.3, 2.7, 3.2, 2.9, 2.5, 2.6, 2.5, 2.8, 2.8,
              2.5, 2.5, 2.6, 2.4, 2.8, 3.4)
m <- c(low = 2, mean = mean(turnover), high = 3) / 100

# Text: rents rose over the year for "around one-quarter" of properties before
# the pandemic and "almost three-quarters" in the year to February 2023.
text_all <- c(before = 0.25, early2023 = 0.75)

# Figures 10 and 11: percent of properties by change in rent over the year.
# ex: existing tenants (Figure 11); nw: new tenants (Figure 10).
g <- data.frame(
  month   = c("2019-06", "2019-07", "2019-08", "2019-09", "2019-10", "2019-11",
              "2019-12", "2020-01", "2020-02"),
  ex_fall = c(11.2, 12.0, 12.6, 12.8, 13.4, 13.5, 12.9, 12.8, 13.1),
  ex_none = c(61.3, 60.8, 60.7, 60.3, 59.9, 60.3, 61.1, 61.2, 61.1),
  ex_rise = c(27.5, 27.2, 26.7, 26.9, 26.7, 26.2, 26.0, 26.0, 25.8),
  nw_fall = c(36.9, 37.8, 35.9, 36.7, 36.6, 35.1, 32.7, 32.8, 25.2),
  nw_none = c(29.9, 29.6, 29.4, 28.1, 27.3, 27.5, 30.2, 27.7, 30.8),
  nw_rise = c(33.2, 32.6, 34.7, 35.2, 36.1, 37.4, 37.1, 39.5, 44.0))
before <- as.list(colMeans(g[, -1]) / 100)

# Existing tenants, February 2023 to April 2025 (ABS 2025).
later <- data.frame(
  month   = format(seq(as.Date("2023-02-01"), as.Date("2025-04-01"), by = "month"), "%Y-%m"),
  ex_fall = c(1.6, 1.3, 1.2, 1.2, 1.1, 0.9, 0.9, 0.9, 1.0, 0.9, 0.9, 1.0, 1.0, 1.1,
              1.2, 1.2, 1.2, 1.3, 1.3, 1.3, 1.4, 1.5, 1.6, 1.8, 2.0, 2.3, 2.5),
  ex_none = c(26.8, 24.8, 22.7, 21.0, 20.0, 18.9, 18.5, 17.7, 17.0, 16.7, 17.1, 17.3, 17.2, 17.4,
              17.4, 17.4, 17.8, 18.1, 18.5, 18.9, 19.0, 19.4, 20.0, 21.1, 22.1, 23.4, 24.9),
  ex_rise = c(71.6, 73.8, 76.1, 77.9, 78.9, 80.1, 80.5, 81.4, 82.1, 82.3, 82.0, 81.7, 81.7, 81.5,
              81.4, 81.4, 80.9, 80.6, 80.3, 79.8, 79.5, 79.2, 78.4, 77.1, 75.9, 74.3, 72.6))

# New tenants in the 11 months before February 2023 and before April 2025. Their
# means stand for tenants who moved in earlier in the year.
nw23 <- data.frame(                                     # March 2022 to January 2023
  fall = c(9.9, 8.2, 7.3, 5.6, 5.3, 5.1, 4.3, 3.7, 2.9, 2.6, 2.1),
  none = c(14.3, 21.1, 11.3, 10.6, 10.0, 7.5, 11.0, 6.8, 6.3, 4.7, 5.7),
  rise = c(75.7, 70.7, 81.4, 83.9, 84.7, 87.4, 84.7, 89.5, 90.8, 92.7, 92.2))
nw25 <- data.frame(                                     # May 2024 to March 2025
  fall = c(3.3, 3.8, 4.0, 4.6, 4.8, 5.6, 6.1, 7.5, 6.4, 6.0, 6.4),
  none = c(6.5, 7.2, 7.9, 7.0, 6.8, 7.8, 9.2, 10.1, 10.4, 10.7, 9.9),
  rise = c(90.2, 88.9, 88.0, 88.4, 88.4, 86.6, 84.7, 82.5, 83.2, 83.3, 83.7))
one_month <- function(when, movers) c(as.list(later[later$month == when, -1] / 100),
                                      nw_none = mean(movers$none) / 100, nw_rise = mean(movers$rise) / 100)

# ---- Rates -------------------------------------------------------------------

quarterly_turnover <- function(m) 1 - (1 - m)^3
quarterly_change   <- function(share) 1 - (1 - share)^(1 / 4)
repricing <- function(m, share) 1 - (1 - quarterly_turnover(m)) * (1 - quarterly_change(share))

# Share of rents that changed among tenants who stayed all year. Of the existing
# tenants in a month, 1 - (1 - m)^11 moved in during the previous 11 months. Give
# them the changes of new tenants and take them out of the average.
stayers <- function(share_existing, share_new, m) {
  moved <- 1 - (1 - m)^11
  (share_existing - moved * share_new) / (1 - moved)
}

# The 2025 article gives no share for every property, so April 2025 has no first reading.
rows <- function(period, x, all_share = NULL) {
  one <- function(reading, share, note) {
    r <- repricing(m, share)
    data.frame(period, reading, share = share[["mean"]], rate_low = r[["low"]],
               rate_mean = r[["mean"]], rate_high = r[["high"]], note)
  }
  same <- function(s) c(low = s, mean = s, high = s)
  bind_rows(
    if (!is.null(all_share)) one("1. Rises, every property (article's text)", same(all_share),
                                 "the paper's figures"),
    one("2. Rises, existing tenants (Figure 11)", same(x$ex_rise),
        "\"continuing tenants\""),
    one("3. Rises, tenants who stayed all year", stayers(x$ex_rise, x$nw_rise, m),
        "each reset counted once"),
    one("4. Rises and falls, existing tenants", same(1 - x$ex_none),
        "counts falls as well"),
    one("5. Rises and falls, tenants who stayed all year",
        stayers(1 - x$ex_none, 1 - x$nw_none, m),
        "falls too, each reset once"))
}
tab <- bind_rows(rows("Before the pandemic", before, text_all[["before"]]),
                 rows("February 2023", one_month("2023-02", nw23), text_all[["early2023"]]),
                 rows("April 2025", one_month("2025-04", nw25)))
b <- tab |> filter(period == "Before the pandemic")

# Reading 2 in every month from February 2023 to April 2025
monthly <- later |> mutate(share = ex_rise / 100, rate_low = repricing(m[["low"]], share),
                           rate_high = repricing(m[["high"]], share)) |>
  select(month, share, rate_low, rate_high)
peak <- monthly |> slice(which.max(share))

# ---- The held-out test (Table 5) ---------------------------------------------

files <- list.files("results", "^matched_prediction_omega_[0-9.]+[.]csv$", full.names = TRUE)
test <- bind_rows(lapply(files, function(f) {
  x <- read.csv(f)
  data.frame(omega = as.numeric(sub(".*omega_([0-9.]+)[.]csv$", "\\1", f)),
             rejected = any(x$simultaneous_lo > 0 | x$simultaneous_hi < 0))
}))

# ---- Report ------------------------------------------------------------------

pct <- function(v, d = 1) sprintf(paste0("%.", d, "f"), 100 * v)
pick <- function(k, p = "Before the pandemic") {
  r <- tab |> filter(period == p, startsWith(reading, as.character(k)))
  sprintf("%s to %s percent", pct(r$rate_low), pct(r$rate_high))
}

sink(file.path(OUT, "tenancy_repricing.txt"), split = TRUE)
cat("02i_tenancy_repricing.R: quarterly lease-repricing rate implied by Hanmer and Marquardt (2023) and ABS (2025)\n\n")
cat(sprintf(paste0("Turnover of %s to %s percent a month is %s to %s percent a quarter. The mean before the\n",
                   "pandemic, %s percent a month, is %s percent a quarter.\n\n"),
            pct(m[["low"]], 0), pct(m[["high"]], 0), pct(quarterly_turnover(m[["low"]])),
            pct(quarterly_turnover(m[["high"]])), pct(m[["mean"]]), pct(quarterly_turnover(m[["mean"]]))))
for (p in unique(tab$period)) {
  cat(p, "\n", sep = "")
  cat(sprintf("  %-48s %-11s %-15s %s\n", "", "Changed in", "Repriced in", "At mean"))
  cat(sprintf("  %-48s %-11s %-15s %-9s %s\n", "Reading", "the year", "a quarter", "turnover", "Note"))
  d <- tab |> filter(period == p)
  for (i in seq_len(nrow(d))) {
    cat(sprintf("  %-48s %-11s %-15s %-9s %s\n", d$reading[i], pct(d$share[i]),
                paste(pct(d$rate_low[i]), "to", pct(d$rate_high[i])), pct(d$rate_mean[i]), d$note[i]))
  }
  cat("\n")
}

cat("Answers (before the pandemic unless stated)\n")
cat(sprintf(paste0("  1. Whose increases: %s percent of existing tenants had a rise, against one-quarter of\n",
                   "     every property. The rate is %s against %s, so the\n",
                   "     choice hardly matters. The paper's 12 to 15 percent matches the figure for every property.\n"),
            pct(before$ex_rise), pick(2), pick(1)))
cat(sprintf("  2. Counted twice: taking out tenants who moved in during the year gives %s.\n", pick(3)))
cat(sprintf(paste0("  3. Falls: %s percent of existing tenants had a fall. Counting falls gives %s,\n",
                   "     or %s once movers are taken out.\n"),
            pct(before$ex_fall), pick(4), pick(5)))
cat(sprintf("     Across all five readings the rate runs from %s to %s percent.\n",
            pct(min(b$rate_low)), pct(max(b$rate_high))))
if (nrow(test)) {
  words <- function(w) { v <- pct(sort(w), 0); if (length(v) > 1) paste(paste(head(v, -1), collapse = ", "), "and", tail(v, 1)) else v }
  top <- max(test$omega[!test$rejected])
  low <- min(test$omega[test$rejected & test$omega > top])
  above <- which(round(b$rate_high, 3) > top)
  cat(sprintf(paste0("  4. Slow adjustment: with the 399 draws of Table 5, the simultaneous band includes zero at\n",
                     "     %s percent and excludes it at %s percent. Every reading lies below\n",
                     "     %s percent%s. Table S2.8 adds a rate of 19\n",
                     "     percent and runs with more draws.\n"),
              words(test$omega[!test$rejected]), words(test$omega[test$rejected]), pct(low, 0),
              if (length(above)) sprintf("; reading %s lies above %s percent", paste(above, collapse = " and "), pct(top, 0))
              else ""))
  if (max(b$rate_high) >= low) warning("A reading reaches a rejected rate: check the text of Section 8.4.")
} else cat("  4. Slow adjustment: results/ not found here, so the comparison with Table 5 was skipped.\n")
cat(sprintf(paste0("  5. February 2023: %s for every property and %s for\n",
                   "     existing tenants, the paper's \"around one-third\".\n"),
            pick(1, "February 2023"), pick(2, "February 2023")))
cat(sprintf(paste0("     February 2023 to April 2025, existing tenants with a rise: %s to %s percent of tenants, or\n",
                   "     %s to %s percent of leases a quarter. The share is highest in %s, at %s percent,\n",
                   "     which gives %s to %s percent. April 2025 gives %s.\n"),
            pct(min(monthly$share)), pct(max(monthly$share)), pct(min(monthly$rate_low)), pct(max(monthly$rate_high)),
            peak$month, pct(peak$share), pct(peak$rate_low), pct(peak$rate_high), pick(2, "April 2025")))
mid <- mean(c(b$rate_low[1], b$rate_high[1]))
cat(sprintf(paste0("  6. The model's baseline: the midpoint of the first reading is %s percent, which rounds to\n",
                   "     %s percent (OMEGA_BASE in 00_setup.R).\n"), pct(mid), pct(round(mid, 2), 0)))
sink()

# The baseline in 00_setup.R must be this rounded midpoint.
if (file.exists(file.path("code", "00_setup.R"))) {
  setup <- new.env()
  source(file.path("code", "00_setup.R"), local = setup)
  if (abs(round(mid, 2) - setup$OMEGA_BASE) > 1e-9)
    stop(sprintf("OMEGA_BASE in 00_setup.R is %.2f, but the midpoint of the first reading rounds to %.2f",
                 setup$OMEGA_BASE, round(mid, 2)), call. = FALSE)
}

# Checks on the typed values. They stop the script if an edit breaks them.
stopifnot(
  abs(g$ex_fall + g$ex_none + g$ex_rise - 100) < 0.25,
  abs(g$nw_fall + g$nw_none + g$nw_rise - 100) < 0.25,
  nrow(later) == 27, abs(later$ex_fall + later$ex_none + later$ex_rise - 100) < 0.25,
  nrow(nw23) == 11, abs(nw23$fall + nw23$none + nw23$rise - 100) < 0.25,
  nrow(nw25) == 11, abs(nw25$fall + nw25$none + nw25$rise - 100) < 0.25,
  # The two groups should average to the text's "around one-quarter".
  abs(m[["mean"]] * before$nw_rise + (1 - m[["mean"]]) * before$ex_rise - text_all[["before"]]) < 0.03)

write.csv(tab, file.path(OUT, "tenancy_repricing.csv"), row.names = FALSE)
write.csv(monthly, file.path(OUT, "tenancy_repricing_monthly.csv"), row.names = FALSE)
cat("\nWrote", file.path(OUT, "tenancy_repricing.txt"), "tenancy_repricing.csv and tenancy_repricing_monthly.csv\n")
