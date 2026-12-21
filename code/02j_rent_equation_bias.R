# =============================================================================
# 02j_rent_equation_bias.R -- does fixed-effects bias change the estimated
# effective rent-adjustment rate?
#
# Table 3, column 3, regresses CPI rent growth on its own lag with city fixed
# effects, and the paper reads one minus the coefficient on the lag as the
# effective rent-adjustment rate omega. With fixed effects and a finite number
# of quarters, that coefficient is biased towards zero (Nickell 1981), so omega
# is biased upwards. This script corrects it in three ways, which Section 8.1
# and Online Appendix S6 report:
#
#   1. The approximation in Nickell (1981): with T quarters per city, the bias
#      of a persistence coefficient rho is about -(1 + rho) / (T - 1).
#   2. The half-panel jackknife (Dhaene and Jochmans 2015): twice the estimate
#      from all quarters, minus the mean of the estimates from the first and
#      second half. It assumes one coefficient in both halves.
#   3. Simulation: the rho at which the fixed-effects estimator returns, on
#      average, the estimate found in the data. The other coefficients are
#      re-estimated at each rho, the regressors stay fixed, and the errors are
#      resampled by quarter, cities kept together.
#
# Reads:  clean/panel_combined.rds (01_build_panel.R)
#         output/sa_B_omega.csv (02c_sa_additions.R), to check the estimate
# Writes: output/rent_equation_bias.txt
# Usage:  Rscript code/02j_rent_equation_bias.R     (from the repository root)
# =============================================================================

source("code/00_setup.R")
suppressPackageStartupMessages({
  library(dplyr); library(zoo)
})

# Namespace protection (avoid MASS/stats masking dplyr verbs)
select    <- dplyr::select;    filter    <- dplyr::filter
mutate    <- dplyr::mutate;    slice     <- dplyr::slice
recode    <- dplyr::recode;    rename    <- dplyr::rename
summarise <- dplyr::summarise; summarize <- dplyr::summarize
arrange   <- dplyr::arrange;   count     <- dplyr::count
lag       <- dplyr::lag

DRAWS <- 5000
SEED  <- 20261221

# ---- The estimation sample of Table 3 ----------------------------------------

d <- readRDS(file.path(CLEAN, "panel_combined.rds")) |>
  arrange(city, quarter) |> group_by(city) |>
  mutate(dr = log(rents) - lag(log(rents)), dp = log(prop_price) - lag(log(prop_price)),
         dw = log(wpi) - lag(log(wpi)), dn = log(employment) - lag(log(employment)),
         di = log(inv_commit_sa) - lag(log(inv_commit_sa)),
         dr_l1 = lag(dr), gap_l1 = lag(log(price_rent)), tight_l1 = lag(tightness)) |>
  ungroup() |>
  filter(is.finite(tight_l1), is.finite(dr), is.finite(dp), is.finite(dw), is.finite(di)) |>
  arrange(city, quarter)
others <- c("gap_l1", "tight_l1", "dw", "dn")

# Persistence coefficient with city fixed effects
fe_rho <- function(x) {
  X <- cbind(x$dr_l1, as.matrix(x[, others]), model.matrix(~ 0 + factor(x$city)))
  qr.coef(qr(X), x$dr)[[1]]
}
rho  <- fe_rho(d)
n_t  <- unique(as.integer(table(d$city)))
file <- file.path(OUTDIR, "sa_B_omega.csv")
stopifnot(length(n_t) == 1L)
if (file.exists(file)) stopifnot(abs(1 - rho - read.csv(file)$omega[1]) < 1e-8)

# ---- 1. Nickell's approximation ----------------------------------------------

nickell <- rho + (1 + rho) / (n_t - 1)

# ---- 2. Half-panel jackknife -------------------------------------------------

q  <- sort(unique(d$quarter))
h1 <- fe_rho(d[d$quarter %in% q[seq_len(n_t / 2)], ])
h2 <- fe_rho(d[d$quarter %in% q[(n_t / 2 + 1):n_t], ])
jackknife <- 2 * rho - (h1 + h2) / 2

# ---- 3. Simulation -----------------------------------------------------------

Z    <- cbind(as.matrix(d[, others]), model.matrix(~ 0 + factor(d$city)))
qz   <- qr(Z)
city <- as.integer(factor(d$city)); when <- match(d$quarter, q)
set.seed(SEED)
pick <- matrix(sample.int(n_t, n_t * DRAWS, replace = TRUE), n_t)   # the same draws at every rho

mean_estimate <- function(r) {
  y0  <- d$dr - r * d$dr_l1
  fit <- qr.fitted(qz, y0); u <- y0 - fit
  Y <- L <- matrix(NA_real_, nrow(d), DRAWS)
  for (j in unique(city)) {
    i <- which(city == j)[order(when[city == j])]
    prev <- rep(d$dr_l1[i[1]], DRAWS)
    for (t in seq_along(i)) {
      L[i[t], ] <- prev
      prev <- r * prev + fit[i[t]] + u[i[pick[t, ]]]
      Y[i[t], ] <- prev
    }
  }
  # Within each draw, the coefficient on the lag after the other regressors are partialled out
  LM <- qr.resid(qz, L)
  mean(colSums(LM * Y) / colSums(LM * L))
}
simulated <- uniroot(function(r) mean_estimate(r) - rho, c(rho, 0.95), tol = 1e-4)$root

# ---- Report ------------------------------------------------------------------

sink(file.path(OUTDIR, "rent_equation_bias.txt"), split = TRUE)
cat("02j_rent_equation_bias.R: bias in the dynamic rent equation (Table 3, column 3)\n\n")
cat(sprintf("%d cities, %d quarters each, %d observations\n\n", length(unique(city)), n_t, nrow(d)))
line <- function(name, r) cat(sprintf("  %-44s %.3f   %.3f\n", name, r, 1 - r))
cat(sprintf("  %-44s %-7s %s\n", "", "rho", "omega"))
line("Fixed effects (the paper's estimate)", rho)
line("Nickell's approximation", nickell)
line("Simulation", simulated)
line("Half-panel jackknife", jackknife)
cat(sprintf("\nThe jackknife uses estimates of %.3f for %s to %s and %.3f for %s to %s.\n", h1,
            format(q[1]), format(q[n_t / 2]), h2, format(q[n_t / 2 + 1]), format(q[n_t])))
cat("They differ, so it also reflects a change in persistence and is the least reliable of the three.\n")
cat(sprintf("Corrected omega: %.2f to %.2f, against %.2f.\n", 1 - max(nickell, simulated, jackknife),
            1 - min(nickell, simulated, jackknife), 1 - rho))
sink()
