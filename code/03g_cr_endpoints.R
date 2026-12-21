# =============================================================================
# 03g_cr_endpoints.R -- the MCUB rows of Table S5.3 and valid-range endpoints
#
# Uses the ivcrtest package (github.com/Ainura-tur/ivcrtest) with the
# moving-block bootstrap covariance of the three correlations (blocks of eight
# quarters, cities kept together), as in Table S5.3.
#
#   output/cr_mcub_intervals.csv  For each outcome, instrument and horizon of
#       Table S5.3: the 95 percent MCUB interval for the correlation of the
#       instrument with the error, when credit's correlation with the error lies
#       in [0, 0.8], and the smallest level at which zero leaves it (p_adm).
#   output/cr_mcub_endpoints.csv  For the national-timing instrument and prices,
#       the upper end of the valid range at h = 4, 8, 12 and the lower end at
#       h = 4, 8, 12, which the text does not state.
#
# Run time: about 20 minutes on two cores, most of it for p_adm.
# =============================================================================

src <- readLines("code/03f_apra_instruments.R")
eval(parse(text = src[1:grep("^grid <- seq", src)]))   # data, prep(), cfgs, cors()
suppressPackageStartupMessages({ library(ivcrtest); library(parallel) })

# Namespace protection (avoid MASS/stats masking dplyr verbs)
select    <- dplyr::select;    filter    <- dplyr::filter
mutate    <- dplyr::mutate;    slice     <- dplyr::slice
recode    <- dplyr::recode;    rename    <- dplyr::rename
summarise <- dplyr::summarise; summarize <- dplyr::summarize
arrange   <- dplyr::arrange;   count     <- dplyr::count
lag       <- dplyr::lag

CORES <- if (.Platform$OS.type == "windows") 1L else detectCores()   # Windows cannot fork

# The covariance that boot_cov() in 03f gives, from the same random draws. It adds
# up sums by quarter instead of stacking the resampled rows, which is faster.
boot_cov <- function(df, B = 1999, bl = 8) {
  qs <- sort(unique(df$qid)); n <- length(qs); nb <- ceiling(n / bl); starts <- 1:(n - bl + 1)
  by_quarter <- rowsum(with(df, cbind(1, x, y, z, x * x, y * y, z * z, x * y, z * x, z * y)),
                       factor(df$qid, levels = qs))
  cov(t(replicate(B, {
    idx <- unlist(lapply(sample(starts, nb, replace = TRUE), function(a) a:(a + bl - 1)))[1:n]
    m <- colSums(by_quarter[idx, ]); m <- m / m[1]
    v <- m[5:7] - m[2:4]^2                                # variances of x, y and z
    c(xy = unname(m[8]  - m[2] * m[3]) / sqrt(v[[1]] * v[[2]]),
      zx = unname(m[9]  - m[4] * m[2]) / sqrt(v[[3]] * v[[1]]),
      zy = unname(m[10] - m[4] * m[3]) / sqrt(v[[3]] * v[[2]]))
  })))
}

cell <- function(cf, h) {
  o <- prep(cf$y, cf$own, cf$z, h, cf$tw)
  rs <- function(v) as.numeric(residuals(plm(as.formula(paste(v, "~", paste(o$ctrl, collapse = "+"))),
                                             o$P, model = "within", effect = o$eff)))
  df <- data.frame(qid = as.integer(as.character(o$P$qid)), y = rs("Y"), x = rs("X"), z = rs(cf$z))
  if (cor(df$z, df$x) < 0) df$z <- -df$z
  set.seed(1000 + h); Vb <- boot_cov(df)
  list(df = df, S = Vb[c("xy", "zx", "zy"), c("xy", "zx", "zy")])   # order (xy, xz, yz)
}
hs <- c(4, 8, 12)

# ---- The MCUB rows of Table S5.3 -----------------------------------------------
A <- cr_Amat(seq(0, 0.8, length.out = 80))               # 80 values of credit's correlation
grid_cells <- expand.grid(h = hs, cf = seq_along(cfgs))
intervals <- dplyr::bind_rows(mclapply(seq_len(nrow(grid_cells)), function(i) {
  cf <- cfgs[[grid_cells$cf[i]]]; h <- grid_cells$h[i]; cc <- cell(cf, h)
  rho   <- with(cc$df, c(cor(x, y), cor(x, z), cor(y, z)))
  delta <- cr_delta(rho); omega <- cr_omega_delta(rho, cc$S)
  ci <- CIhybrid(delta, omega, A, A, alpha = 0.05, alphac = 0.04, eta = 0.001, B = 500L, Blarge = 5000L,
                 tol = 1e-3, tol_r = 1e-3, index = NULL, g = cr_grid_map(A), seed = 1L)$CI_h
  p  <- pvalue_mcub_zero(delta, omega, A, A, cr_grid_map(A))
  data.frame(outcome = cf$out, instrument = cf$ins, h = h, lo = ci[1], hi = ci[2],
             valid = ci[1] <= 0 & ci[2] >= 0, p_adm = p$p_adm, p_label = p$label)
}, mc.cores = CORES))
cat("== MCUB rows of Table S5.3, ivcrtest", format(packageVersion("ivcrtest")), "==\n")
print(intervals, digits = 2)
write_csv(intervals, file.path(OUTDIR, "cr_mcub_intervals.csv"))

# ---- Ends of the valid range, national timing and prices ------------------------
cells <- lapply(hs, function(h) cell(cfgs[[1]], h))
tasks <- list(list(c = 1, dir = "below", br = c(0.70, 0.799)),
              list(c = 2, dir = "below", br = c(0.70, 0.799)),
              list(c = 3, dir = "below", br = c(0.70, 0.799)),
              list(c = 1, dir = "above", br = NULL),
              list(c = 2, dir = "above", br = NULL),
              list(c = 3, dir = "above", br = c(0.05, 0.30)))
run <- function(t) {
  tk <- tasks[[t]]; cc <- cells[[tk$c]]
  sp <- try(cr_switch_point(cc$df, direction = tk$dir, bracket = tk$br, Sigma_rho = cc$S,
                            steps = 6, scan_grid = c(0.005, 0.01, 0.02, 0.05, 0.10)), silent = TRUE)
  if (inherits(sp, "try-error"))
    return(data.frame(h = hs[tk$c], direction = tk$dir, tau = NA, status = conditionMessage(attr(sp, "condition"))))
  data.frame(h = hs[tk$c], direction = tk$dir, tau = sp$tau, status = sp$status,
             bracket_lo = sp$bracket[1], bracket_hi = sp$bracket[2])
}
out <- dplyr::bind_rows(mclapply(seq_along(tasks), run, mc.cores = min(6L, CORES)))
print(out)
write_csv(out, file.path(OUTDIR, "cr_mcub_endpoints.csv"))
