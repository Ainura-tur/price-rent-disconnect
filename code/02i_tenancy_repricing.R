# =============================================================================
# 02i_tenancy_repricing.R -- the lease-repricing rate implied by tenancy data
#
# Section 8.4 says that tenancy data imply a quarterly lease-repricing rate of
# about 12 to 15 percent before the pandemic and around one-third in early 2023.
# This script rebuilds both figures and asks four questions:
#
#   1. Whose rent increases? The article's text gives "around one-quarter" a
#      year before the pandemic for every property, with new or existing
#      tenants. Figure 11 gives existing tenants. Does the choice matter?
#   2. Is a reset at a change of tenant counted twice? The article does not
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
# Source: Hanmer and Marquardt (2023), "New insights into the rental market".
#         The RBA published it in the Bulletin of June 2023. The ABS published
#         it on 24 April 2023 with the data behind Figures 5, 10 and 11:
#         https://www.abs.gov.au/statistics/detailed-methodology-information/
#         information-papers/new-insights-rental-market
#         The values below are typed from those tables, so no data file is
#         needed. Figures 10 and 11 cover private rentals in the capital
#         cities, weighted by expenditure; turnover is national.
#         Question 4 reads results/matched_prediction_omega_*.csv when present.
# Writes: tenancy_repricing.csv and tenancy_repricing.txt, in output/ when that
#         folder exists and otherwise in the working folder.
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

# Existing tenants in February 2023. For tenants who moved in earlier in that
# year, the mean of Figure 10 over March 2022 to January 2023.
nw23 <- data.frame(
  none = c(14.3, 21.1, 11.3, 10.6, 10.0, 7.5, 11.0, 6.8, 6.3, 4.7, 5.7),
  rise = c(75.7, 70.7, 81.4, 83.9, 84.7, 87.4, 84.7, 89.5, 90.8, 92.7, 92.2))
early2023 <- list(ex_fall = 0.016, ex_none = 0.268, ex_rise = 0.716,
                  nw_none = mean(nw23$none) / 100, nw_rise = mean(nw23$rise) / 100)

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

rows <- function(period, x, all_share) {
  one <- function(reading, share, note) {
    r <- repricing(m, share)
    data.frame(period, reading, share = share[["mean"]], rate_low = r[["low"]],
               rate_mean = r[["mean"]], rate_high = r[["high"]], note)
  }
  same <- function(s) c(low = s, mean = s, high = s)
  bind_rows(
    one("1. Rises, every property (article's text)", same(all_share),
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
                 rows("Early 2023", early2023, text_all[["early2023"]]))
b <- tab |> filter(period == "Before the pandemic")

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
cat("02i_tenancy_repricing.R: quarterly lease-repricing rate implied by Hanmer and Marquardt (2023)\n\n")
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
cat(sprintf(paste0("  5. Early 2023: %s for every property and %s for\n",
                   "     existing tenants, the paper's \"around one-third\".\n"),
            pick(1, "Early 2023"), pick(2, "Early 2023")))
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
  # The two groups should average to the text's "around one-quarter".
  abs(m[["mean"]] * before$nw_rise + (1 - m[["mean"]]) * before$ex_rise - text_all[["before"]]) < 0.03)

write.csv(tab, file.path(OUT, "tenancy_repricing.csv"), row.names = FALSE)
cat("\nWrote", file.path(OUT, "tenancy_repricing.txt"), "and tenancy_repricing.csv\n")
