# =============================================================================
# run_lead_correlations.R -- Online Appendix S2 (Table S2.3 until version 84): how far CPI rent growth lags
# new-lease rent growth
#
# For each city, correlates annual growth in CPI rents in quarter t with annual
# growth in new-lease rents in quarter t - L, for L = 0 to 8. The sample is the
# CPI rent quarters to 2025:Q4 with all nine lags available, and the subset
# before 2020:Q1. The best lag is the L with the highest correlation. Its
# 90 percent range runs from the 5th to the 95th percentile of the best lag
# across 999 moving-block bootstrap draws of those quarters, with blocks of
# eight (also four and twelve, as a check).
#
# The script then filters each city's new-lease index through the repricing
# rule, r_t = (1 - omega) r_{t-1} + omega r*_t, and repeats the exercise with
# the filtered series in place of CPI rents. The best lag of the filtered
# series shows which repricing rates match the observed lags (Online
# Appendix S2).
#
# From the repository root, after 01_build_panel.R:
#   Rscript analysis/run_lead_correlations.R . results
# The optional third argument names another index file, either a file in
# clean_rev/ or a path.
# Reads:  clean/panel_combined.csv (01_build_panel.R)
#         clean_rev/new_lease_rents.csv (01b_new_lease_rents.R)
# Writes: lead_correlations.csv (correlations, best lag and ranges) and
#         lead_correlations_filtered.csv (best lag of the filtered series)
# =============================================================================

suppressPackageStartupMessages({ library(dplyr) })

# Namespace protection (avoid MASS/stats masking dplyr verbs)
select    <- dplyr::select;    filter    <- dplyr::filter
mutate    <- dplyr::mutate;    slice     <- dplyr::slice
recode    <- dplyr::recode;    rename    <- dplyr::rename
summarise <- dplyr::summarise; summarize <- dplyr::summarize
arrange   <- dplyr::arrange;   count     <- dplyr::count
lag       <- dplyr::lag

args <- commandArgs(trailingOnly = TRUE)
repo <- if (length(args) >= 1L) args[[1L]] else "."
output <- if (length(args) >= 2L) args[[2L]] else file.path(repo, "results")
index_file <- if (length(args) >= 3L) args[[3L]] else "new_lease_rents.csv"
index_path <- if (file.exists(index_file)) index_file else file.path(repo, "clean_rev", index_file)

CITIES <- c("Sydney", "Melbourne", "Brisbane", "Adelaide")
LAGS   <- 0:8
DRAWS  <- 999L
BLOCKS <- c(8L, 4L, 12L)                   # the first is the one the paper reports
OMEGAS <- c(0.07, 0.10, 0.14, 0.16, 0.25, 0.35)  # repricing rates for the filtered series; 0.14 is the baseline
set.seed(20261221)

# Quarter number from "2006 Q3" or "2006Q3"
qnum <- function(x) {
  x <- gsub(" ", "", x)
  as.integer(substr(x, 1L, 4L)) * 4L + as.integer(substr(x, 6L, 6L)) - 1L
}
LAST  <- qnum("2025Q4")
SPLIT <- qnum("2020Q1")

panel  <- read.csv(file.path(repo, "clean", "panel_combined.csv")) |>
  filter(city %in% CITIES, !is.na(rents)) |> mutate(q = qnum(quarter))
leases <- read.csv(index_path) |>
  filter(city %in% CITIES, !is.na(index_sa)) |> mutate(q = qnum(quarter))

# Annual log change of a named log-level vector at quarters `at`
annual <- function(v, at) unname(v[as.character(at)] - v[as.character(at - 4L)])

# Log level of the new-lease index filtered through the repricing rule
repriced <- function(ln, omega) {
  r <- ln
  for (i in seq_along(r)[-1L]) r[i] <- (1 - omega) * r[i - 1L] + omega * ln[i]
  r
}

# One row per CPI rent quarter: annual growth of `target`, then annual
# new-lease growth at lags 0 to 8; only quarters with all of them
lead_rows <- function(city_name, before, omega = NULL) {
  p  <- panel[panel$city == city_name, ]
  n  <- arrange(leases[leases$city == city_name, ], q)
  if (any(diff(n$q) != 1L)) stop("The new-lease index for ", city_name, " has a gap")
  ln <- setNames(log(n$index_sa), n$q)
  target <- if (is.null(omega)) setNames(log(p$rents), p$q) else repriced(ln, omega)
  at <- p$q[p$q <= LAST & (!before | p$q < SPLIT)]
  y  <- annual(target, at)
  X  <- sapply(LAGS, function(L) annual(ln, at - L))
  keep <- !is.na(y) & stats::complete.cases(X)
  cbind(y[keep], X[keep, , drop = FALSE])
}

profile  <- function(M) apply(M[, -1L, drop = FALSE], 2L, function(x) stats::cor(M[, 1L], x))
best_lag <- function(M) LAGS[which.max(profile(M))]

# 5th and 95th percentiles of the best lag over moving-block bootstrap draws
boot_range <- function(M, block) {
  n_rows <- nrow(M); k <- ceiling(n_rows / block)
  draws <- replicate(DRAWS, {
    starts <- sample.int(n_rows - block + 1L, k, replace = TRUE)
    rows <- as.vector(outer(seq_len(block) - 1L, starts, "+"))[seq_len(n_rows)]
    best_lag(M[rows, , drop = FALSE])
  })
  stats::quantile(draws, c(0.05, 0.95), type = 1, names = FALSE)
}

samples <- c(Full = FALSE, "Before 2020" = TRUE)

observed <- do.call(rbind, lapply(names(samples), function(s) {
  do.call(rbind, lapply(CITIES, function(city_name) {
    M <- lead_rows(city_name, samples[[s]])
    ranges <- unlist(lapply(BLOCKS, function(b) {
      r <- boot_range(M, b); setNames(r, paste0(c("lo_block", "hi_block"), b))
    }))
    data.frame(sample = s, city = city_name, quarters = nrow(M),
               t(setNames(profile(M), paste0("lag", LAGS))),
               best_lag = best_lag(M), t(ranges), check.names = FALSE)
  }))
}))

filtered <- do.call(rbind, lapply(OMEGAS, function(om) {
  do.call(rbind, lapply(names(samples), function(s) {
    data.frame(omega = om, sample = s, t(sapply(CITIES, function(city_name) {
      best_lag(lead_rows(city_name, samples[[s]], omega = om))
    })), check.names = FALSE)
  }))
}))

dir.create(output, recursive = TRUE, showWarnings = FALSE)
utils::write.csv(observed, file.path(output, "lead_correlations.csv"), row.names = FALSE)
utils::write.csv(filtered, file.path(output, "lead_correlations_filtered.csv"), row.names = FALSE)

cat("Correlation of annual CPI rent growth with annual new-lease growth L quarters earlier\n")
print(observed |> mutate(across(starts_with("lag"), ~ round(.x, 2))), row.names = FALSE)
cat("\nBest lag of the new-lease index filtered through the repricing rule\n")
print(filtered, row.names = FALSE)
