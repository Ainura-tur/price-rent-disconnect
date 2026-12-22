# =============================================================================
# independent_table1.R -- a second program for Table 1 of the paper
#
# The paper's Table 1 comes from analysis/first_year_split.ipynb (Python). This
# script computes the same table again from the description in Sections 4.2 and 5
# and Online Appendix S3. It shares no code with the notebook. It is in R, builds
# the regressors itself, solves the normal equations of each resample, and uses
# its own random numbers. The point estimates must agree to rounding error. The
# intervals and p-values must agree up to simulation error.
#
# Projection, for y = dwelling prices, new-lease rents and CPI rents (logs):
#   y[t+h] - y[t-1] = city effect + b * growth of investor lending in t
#                     + four lags of growth in lending, prices, new-lease rents
#                       and CPI rents + tightness[t-1] + change in cash rate[t-1]
# b is scaled by the standard deviation of lending growth in the five cities.
# Moving block bootstrap: blocks of eight origin quarters, all cities in a quarter
# kept together, the same quarters at every horizon.
#
# Usage, from the repository root, after code/01_build_panel.R:
#   Rscript verification/independent_table1.R [draws]      (default 99999)
# Reads:  clean/panel_combined.csv, clean_rev/new_lease_rents*.csv,
#         results/first_year_components.csv (for the comparison only)
# Writes: verification/independent_table1.csv
# Run time: about one minute on one core.
# =============================================================================

suppressPackageStartupMessages({ library(dplyr); library(readr) })

# Namespace protection (avoid MASS/stats masking dplyr verbs)
select    <- dplyr::select;    filter    <- dplyr::filter
mutate    <- dplyr::mutate;    slice     <- dplyr::slice
recode    <- dplyr::recode;    rename    <- dplyr::rename
summarise <- dplyr::summarise; summarize <- dplyr::summarize
arrange   <- dplyr::arrange;   count     <- dplyr::count
lag       <- dplyr::lag

arg   <- commandArgs(trailingOnly = TRUE)
DRAWS <- if (length(arg)) as.integer(arg[1]) else 99999L
BLOCK <- 8L
SEED  <- 1L                              # not the paper's seed
CITIES <- c("Sydney", "Melbourne", "Brisbane", "Adelaide")
q_index <- function(year, qtr) 4L * as.integer(year) + as.integer(qtr) - 1L     # quarters as whole numbers
END_FULL <- q_index(2025, 4); END_2019 <- q_index(2019, 4)

# ---- Data -----------------------------------------------------------------------
panel <- read_csv("clean/panel_combined.csv", show_col_types = FALSE) |>
  mutate(q = q_index(year, qtr)) |> arrange(city, q)
growth_all <- panel |> group_by(city) |> mutate(g = log(inv_commit_sa) - log(lag(inv_commit_sa))) |> ungroup()
SCALE <- sd(growth_all$g, na.rm = TRUE)  # one standard deviation of lending growth, five cities

build <- function(lease_file, hold_current) {
  leases <- read_csv(file.path("clean_rev", lease_file), show_col_types = FALSE) |>
    mutate(q = q_index(year, qtr)) |> select(city, q, index_sa)
  bind_rows(lapply(CITIES, function(cty) {
    own <- panel |> filter(city == cty)
    x <- data.frame(q = min(own$q):END_FULL) |> left_join(own, by = "q") |>
      left_join(leases |> filter(city == cty) |> select(q, index_sa), by = "q")
    level <- list(p = log(x$prop_price), n = log(x$index_sa), r = log(x$rents), i = log(x$inv_commit_sa))
    d1 <- lapply(level, function(v) v - lag(v))
    out <- data.frame(city = cty, q = x$q, shock = d1$i, tight = lag(x$tightness), cash = lag(x$cash_rate - lag(x$cash_rate)))
    for (s in names(level)) for (k in 1:4) out[[paste0("d", s, k)]] <- lag(d1[[s]], k)
    if (hold_current) for (s in c("p", "n", "r")) out[[paste0("now_", s)]] <- d1[[s]]
    for (h in c(0, 4, 8, 12)) for (s in names(level)) out[[paste0("y", s, "_", h)]] <- lead(level[[s]], h) - lag(level[[s]])
    out
  }))
}

# ---- One row of Table 1 -----------------------------------------------------------
controls_of <- function(d) setdiff(names(d), c("city", "q", grep("^y", names(d), value = TRUE)))
sample_at <- function(d, h, end) {
  y <- paste0("y", c("p", "n", "r", "i"), "_", h)
  d[d$q + h <= end & stats::complete.cases(d[, c(controls_of(d), y)]), ]
}

draw_counts <- function(n_quarters, draws) {
  # How often each origin quarter enters each resample.
  blocks <- ceiling(n_quarters / BLOCK)
  starts <- matrix(sample.int(n_quarters - BLOCK + 1L, draws * blocks, replace = TRUE), draws)
  picked <- do.call(cbind, lapply(seq_len(blocks), function(b) outer(starts[, b], 0:(BLOCK - 1L), "+")))[, seq_len(n_quarters)]
  counts <- matrix(0, draws, n_quarters)
  for (j in seq_len(n_quarters)) { cell <- cbind(seq_len(draws), picked[, j]); counts[cell] <- counts[cell] + 1 }
  counts
}

table_row <- function(label, d, h, end, counts, origins) {
  s <- sample_at(d, h, end)
  X <- as.matrix(cbind(s[, controls_of(d)], sapply(CITIES, function(cty) as.numeric(s$city == cty))))
  Y <- as.matrix(s[, paste0("y", c("p", "n", "r"), "_", h)])
  Xs <- sweep(X, 2, sqrt(colSums(X^2)), "/")               # columns scaled to unit length
  size <- sqrt(sum(s$shock^2)); K <- ncol(Xs); at <- match(s$q, origins)
  fit <- solve(crossprod(Xs), crossprod(Xs, Y))[1, ] / size * SCALE
  # Cross-products by origin quarter, then one weighted sum and one solution for each resample.
  XX <- matrix(0, length(origins), K * K); XY <- matrix(0, length(origins), K * 3)
  for (j in unique(at)) {
    x_j <- Xs[at == j, , drop = FALSE]; y_j <- Y[at == j, , drop = FALSE]
    XX[j, ] <- crossprod(x_j); XY[j, ] <- crossprod(x_j, y_j)
  }
  B <- matrix(NA_real_, nrow(counts), 3)
  for (from in seq(1, nrow(counts), by = 5000)) {
    rows <- from:min(from + 4999, nrow(counts))
    A <- counts[rows, , drop = FALSE] %*% XX; G <- counts[rows, , drop = FALSE] %*% XY
    for (k in seq_along(rows))                             # a rank-deficient resample gives no estimate
      B[rows[k], ] <- tryCatch(solve.default(matrix(A[k, ], K), matrix(G[k, ], K))[1, ],
                               error = function(e) rep(NA_real_, 3))
  }
  B <- B[stats::complete.cases(B), , drop = FALSE] / size * SCALE
  lead_hat <- fit[[1]] - fit[[2]]; gap_hat <- fit[[2]] - fit[[3]]
  whole_hat <- lead_hat + gap_hat; diff_hat <- lead_hat - gap_hat
  L <- B[, 1] - B[, 2]; W <- B[, 1] - B[, 3]; D <- L - (B[, 2] - B[, 3])
  # Fieller: the shares s for which (lead - s * whole) is within 1.645 bootstrap standard errors of zero.
  z <- qnorm(0.95)
  qa <- whole_hat^2 - z^2 * var(W); qb <- -2 * (lead_hat * whole_hat - z^2 * cov(L, W)); qc <- lead_hat^2 - z^2 * var(L)
  root <- if (qa > 0) sort((-qb + c(-1, 1) * sqrt(qb^2 - 4 * qa * qc)) / (2 * qa)) else c(NA, NA)
  # One-sided test of a zero difference: the bootstrap differences, centred on zero, that reach the estimate.
  data.frame(row = label, quarter = h, observations = nrow(s), usable = nrow(B), whole = whole_hat,
             price_lead = lead_hat, rent_gap = gap_hat, difference = diff_hat, share = lead_hat / whole_hat,
             low = root[1], high = root[2], p_value = (1 + sum(D - diff_hat >= diff_hat)) / (nrow(B) + 1))
}

# ---- The six rows ------------------------------------------------------------------
set.seed(SEED); t0 <- Sys.time()
base    <- build("new_lease_rents.csv", hold_current = FALSE)
hedonic <- build("new_lease_rents_syd_hedonic.csv", hold_current = FALSE)
held    <- build("new_lease_rents.csv", hold_current = TRUE)
origins <- function(d, end) sort(unique(sample_at(d, 0, end)$q))
o_full <- origins(base, END_FULL); o_2019 <- origins(base, END_2019)
stopifnot(identical(o_full, origins(hedonic, END_FULL)), identical(o_full, origins(held, END_FULL)))
c_full <- draw_counts(length(o_full), DRAWS); c_2019 <- draw_counts(length(o_2019), DRAWS)
mine <- bind_rows(
  table_row("Quarter 4", base, 4, END_FULL, c_full, o_full),
  table_row("Quarter 8", base, 8, END_FULL, c_full, o_full),
  table_row("Quarter 12", base, 12, END_FULL, c_full, o_full),
  table_row("Windows ending by 2019", base, 4, END_2019, c_2019, o_2019),
  table_row("Sydney hedonic index", hedonic, 4, END_FULL, c_full, o_full),
  table_row("Current-quarter changes held fixed", held, 4, END_FULL, c_full, o_full))
cat(sprintf("%d origin quarters in the full sample and %d in windows ending by 2019; lending innovation %.4f; %s draws; %.1f minutes\n\n",
            length(o_full), length(o_2019), SCALE, format(DRAWS, big.mark = ","), as.numeric(difftime(Sys.time(), t0, units = "mins"))))

# ---- Comparison with the paper's notebook --------------------------------------------
key <- data.frame(row = mine$row, specification = c(rep("baseline", 4), "Sydney hedonic index", "current changes held fixed"),
                  sample = c(rep("full", 3), "windows ending by 2019", "full", "full"), quarter = mine$quarter)
paper <- read_csv("results/first_year_components.csv", show_col_types = FALSE) |>
  filter(block == BLOCK, quarters_resampled != 69) |> right_join(key, by = c("specification", "sample", "quarter"))
paper <- paper[match(mine$row, paper$row), ]
both <- data.frame(row = mine$row,
  estimates_differ_by = signif(pmax(abs(mine$price_lead - paper$price_new), abs(mine$rent_gap - paper$new_cpi)), 2),
  observations = mine$observations, usable = mine$usable, usable_paper = paper$usable,
  share = round(100 * mine$share, 1), share_paper = round(100 * paper$share, 1),
  interval = ifelse(mine$quarter == 4, sprintf("[%.1f, %.1f]", 100 * mine$low, 100 * mine$high), "---"),
  interval_paper = ifelse(mine$quarter == 4, sprintf("[%.1f, %.1f]", 100 * paper$fieller_low, 100 * paper$fieller_high), "---"),
  p = round(mine$p_value, 4), p_paper = round(paper$p_centred, 4),
  simulation_error = round(sqrt(2) * sqrt(paper$p_centred * (1 - paper$p_centred) / DRAWS), 4))
options(width = 220); print(both, row.names = FALSE)
at4 <- mine$quarter == 4
ok <- c(estimates = max(both$estimates_differ_by) < 1e-10,
        intervals = all(abs(mine$low - paper$fieller_low)[at4] < 0.01, abs(mine$high - paper$fieller_high)[at4] < 0.01),
        p_values = all(abs(both$p - both$p_paper) < pmax(4 * both$simulation_error, 5e-4)))
cat(sprintf("\nPoint estimates equal to rounding error: %s. Interval limits within one percentage point: %s. p-values within four simulation errors: %s.\n",
            ok[1], ok[2], ok[3]))
write_csv(cbind(mine, paper |> transmute(paper_share = share, paper_low = fieller_low, paper_high = fieller_high, paper_p_value = p_centred, paper_usable = usable)),
          "verification/independent_table1.csv")
if (!all(ok)) stop("The two programs disagree.", call. = FALSE)
