# =============================================================================
# 05d_bootstrap_diagnostics.R -- checks on the estimates and intervals of Table 4
#
#   D1  Fits. Counts the bootstrap draws with a fit and stops if fewer than 95
#       percent have one, the rule of analysis/run_matched_validation.py.
#   D2  Bounds. Counts the draws in which each parameter stops at the lower or
#       upper bound of the search, and gives the 90 percent interval. Counts
#       kappa only where eta is above zero: without a tenure response, kappa has
#       no effect, and where the search leaves it depends on the computer.
#   D3  Convergence. Restarts the search from each draw's solution, with that
#       draw's targets and omega, and reports how far the distance falls. A
#       converged fit cannot improve.
#   D4  Starting values. Fits the full sample from the ten fixed starting points
#       that every bootstrap draw uses and from N_RANDOM random points within the
#       bounds. Then starts every draw from the full-sample estimates alone and
#       compares the interval for theta with Table 4's.
#
# Reads:  everything 04_model_matching.R reads (it is sourced first), and
#         output/boot_b8_*.rds (05_bootstrap.R)
# Writes: output/boot_diagnostics.csv   one row per parameter (D1 to D3)
#         output/boot_starts.csv        one row per starting point (D4)
#         output/boot_diagnostics.txt   everything this script prints
# Run time: about three minutes on two cores. Sourcing 04 redraws Figure 4 without
# its bootstrap bands, so run this stage before 05b and 06, as with 05c.
# =============================================================================

source("code/04_model_matching.R")   # model, targets (m_data, W), estimates (th), bounds, fit_ls()
suppressPackageStartupMessages(library(parallel))

# Namespace protection (avoid MASS/stats masking dplyr verbs)
select    <- dplyr::select;    filter    <- dplyr::filter
mutate    <- dplyr::mutate;    slice     <- dplyr::slice
recode    <- dplyr::recode;    rename    <- dplyr::rename
summarise <- dplyr::summarise; summarize <- dplyr::summarize
arrange   <- dplyr::arrange;   count     <- dplyr::count
lag       <- dplyr::lag

MIN_SHARE <- 0.95    # smallest share of draws that must give a fit
N_RANDOM  <- 200     # random starting points in D4
AT_BOUND  <- 1e-3    # within this share of the range counts as at the bound
SAME_FIT  <- 1e-3    # distances closer than this count as the same minimum
CORES     <- if (.Platform$OS.type == "windows") 1L else detectCores()

sink(file.path(OUTDIR, "boot_diagnostics.txt"), split = TRUE)

# ---- Bootstrap draws behind Table 4 (blocks of eight quarters) -----------------
f <- list.files(OUTDIR, pattern = "^boot_b8_\\d+_\\d+\\.rds$", full.names = TRUE)
if (!length(f)) stop("No boot_b8_*.rds in ", OUTDIR, "/. Run 05_bootstrap.R first.", call. = FALSE)
range_of <- function(x, k) as.integer(sub("^boot_b8_(\\d+)_(\\d+)\\.rds$", paste0("\\", k), basename(x)))
f <- f[order(range_of(f, 1))]
first <- range_of(f, 1); last <- range_of(f, 2)
if (first[1] != 1 || any(first[-1] != last[-length(last)] + 1))
  stop("The boot_b8 files overlap or leave a gap: ", paste(basename(f), collapse = ", "), call. = FALSE)
B <- do.call(rbind, lapply(f, readRDS))
colnames(B)[colnames(B) == "omega.dr_l1"] <- "omega"

# ---- D1. Fits --------------------------------------------------------------------
requested <- max(last); fits <- nrow(B); needed <- ceiling(MIN_SHARE * requested)
cat(sprintf("\n== D1 fits: %d of %d draws have a fit (at least %d needed) ==\n", fits, requested, needed))
if (fits < needed) stop("Too few bootstrap draws have a fit to report intervals.", call. = FALSE)

# ---- D2. Estimates at the bounds, and the intervals of Table 4 ---------------------
tol <- AT_BOUND * (hi - lo)
at_lo <- sweep(B[, pn], 2, lo + tol, "<="); at_hi <- sweep(B[, pn], 2, hi - tol, ">=")
no_effect <- at_lo[, "eta"]
at_lo[no_effect, "kappa"] <- FALSE; at_hi[no_effect, "kappa"] <- FALSE
D <- data.frame(param = pn, estimate = unname(th), lower = lo, upper = hi,
                at_lower = colSums(at_lo), at_upper = colSums(at_hi),
                lo90 = apply(B[, pn], 2, quantile, 0.05, names = FALSE),
                hi90 = apply(B[, pn], 2, quantile, 0.95, names = FALSE),
                requested = requested, fits = fits, row.names = NULL)
cat("\n== D2 draws at the bounds of the search, and 90 percent intervals ==\n")
print(D[, 1:8], digits = 3, row.names = FALSE)
tenure <- c("kappa", "eta")
cat(sprintf("Draws with any parameter at a bound: %d; with kappa or eta at one: %d\n",
            sum(rowSums(at_lo | at_hi) > 0), sum(rowSums(at_lo[, tenure] | at_hi[, tenure]) > 0)))

# ---- D3 and D4. Refit every draw from one starting point --------------------------
# fit_ls() in 04_model_matching.R matches the global m_data. Point it at the
# draw's targets and restore it on exit, as 05c_small_sample.R does.
M_FULL <- m_data
refit <- function(i, start) {
  on.exit(m_data <<- M_FULL)
  m_data <<- B[i, paste0("data", seq_along(M_FULL))]
  g <- tryCatch(fit_ls(start, J0, omega = B[i, "omega"]), error = function(e) NULL)
  if (is.null(g)) rep(NA_real_, 8) else c(g$value, g$par)
}
again <- do.call(rbind, mclapply(seq_len(fits), function(i) refit(i, B[i, pn]), mc.cores = CORES))
fall  <- B[, "objective"] - again[, 1]
cat(sprintf("\n== D3 convergence: restarting from each solution lowers the distance by at most %.1e; theta moves by at most %.1e ==\n",
            max(fall), max(abs(again[, 5] - B[, "theta"]))))
D$largest_fall <- max(fall)

single <- do.call(rbind, mclapply(seq_len(fits), function(i) refit(i, th), mc.cores = CORES))
q90 <- function(x) quantile(x, c(0.05, 0.95), names = FALSE)
cat("\n== D4 starting values ==\n")
cat(sprintf("One start per draw (the full-sample estimates): %d of %d draws reach the distance that ten starts reach; interval for theta [%.3f, %.3f] against [%.3f, %.3f]\n",
            sum(single[, 1] <= B[, "objective"] + SAME_FIT), fits,
            q90(single[, 5])[1], q90(single[, 5])[2], q90(B[, "theta"])[1], q90(B[, "theta"])[2]))

set.seed(20261221)
starts <- c(basins(th), lapply(seq_len(N_RANDOM), function(i) rand_start()))
kind   <- rep(c("fixed", "random"), c(length(basins(th)), N_RANDOM))
S <- do.call(rbind, mclapply(starts, function(s) {
  g <- tryCatch(fit_ls(s, J0), error = function(e) NULL)
  if (is.null(g)) rep(NA_real_, 8) else c(g$value, g$par)
}, mc.cores = CORES))
colnames(S) <- c("distance", pn)
S <- data.frame(kind = kind, setNames(as.data.frame(do.call(rbind, starts)), paste0("start_", pn)), S)
S$at_minimum <- !is.na(S$distance) & S$distance <= f0$value + SAME_FIT
for (k in c("fixed", "random"))
  cat(sprintf("%s starts: %d of %d reach the minimum distance of %.2f, with theta from %.4f to %.4f\n", k,
              sum(S$at_minimum[S$kind == k]), sum(S$kind == k), f0$value,
              min(S$theta[S$kind == k & S$at_minimum]), max(S$theta[S$kind == k & S$at_minimum])))
rest <- S[!S$at_minimum, ]
if (nrow(rest)) {
  rest$distance_2dp <- round(rest$distance, 2)
  cat("Where the other starts stop:\n")
  print(rest |> group_by(distance_2dp) |>
          summarise(starts = n(), theta = median(theta), rho_d = median(rho_d), kappa = median(kappa), eta = median(eta)) |>
          as.data.frame(), digits = 3, row.names = FALSE)
}
cat(sprintf("Lowest distance from any start: %.4f, against %.4f for the estimates in Table 4\n",
            min(S$distance, na.rm = TRUE), f0$value))
sink()

write_csv(D, file.path(OUTDIR, "boot_diagnostics.csv"))
write_csv(S, file.path(OUTDIR, "boot_starts.csv"))
cat("\nDone.\n")
