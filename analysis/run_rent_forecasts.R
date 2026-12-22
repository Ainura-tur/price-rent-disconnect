# Table 2: does annual growth in new-lease rents predict CPI rent growth a year
# ahead? Reads clean/panel_combined.csv (01_build_panel.R) and the index of
# rents on new leases, clean_rev/new_lease_rents.csv (01b_new_lease_rents.R).
# Writes table1_panel_a.csv (out-of-sample RMSE ratios, both RMSEs in percentage
# points and Clark-West p-values), table1_panel_b.csv (in-sample coefficients),
# table1_pooled_forecasts.csv (the pooled model in the table note) and
# table1_settings.csv (Panel A with at least 24 or 32 training observations
# instead of 16, and with eight Newey-West lags instead of four).
#
# From the repository root:
#   Rscript analysis/run_rent_forecasts.R . results
# The optional third argument names another index file, either a file in
# clean_rev/ or a path. Section 6 repeats the evaluation with Sydney's hedonic
# index:
#   Rscript analysis/run_rent_forecasts.R . results/table1_sydney_hedonic new_lease_rents_syd_hedonic.csv
# The script uses dplyr, zoo, sandwich and plm through their namespaces.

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
cities <- c("Sydney", "Melbourne", "Brisbane", "Adelaide")
benchmarks <- list(
  "Own past" = c("cpi_annual", "cpi_quarterly"),
  Fundamentals = c("cpi_annual", "cpi_quarterly", "tightness", "wage_annual", "employment_annual")
)

quarter_number <- function(x) {
  as.integer(round(4 * as.numeric(zoo::as.yearqtr(gsub(" ", "", x), "%YQ%q"))))
}

forecast_panel <- function(repo, index_path) {
  panel <- read.csv(file.path(repo, "clean", "panel_combined.csv"))
  leases <- read.csv(index_path)
  panel$q <- quarter_number(panel$quarter)
  leases$q <- quarter_number(leases$quarter)
  combined <- merge(panel, leases[, c("city", "q", "index_sa")], by = c("city", "q"))
  inputs <- lapply(cities, function(city) {
    city_data <- combined[combined$city == city, ]
    city_data <- city_data[order(city_data$q), ]
    if (!nrow(city_data) || anyNA(city_data$q) || any(diff(city_data$q) != 1L)) {
      stop("Expected a continuous quarterly sample for ", city)
    }
    cpi <- log(city_data$rents)
    data.frame(
      city = city, origin = city_data$q, target = city_data$q + 4L,
      cpi_ahead = dplyr::lead(cpi, 4L) - cpi,
      cpi_annual = cpi - dplyr::lag(cpi, 4L),
      cpi_quarterly = cpi - dplyr::lag(cpi),
      new_lease_annual = log(city_data$index_sa) - dplyr::lag(log(city_data$index_sa), 4L),
      wage_annual = log(city_data$wpi) - dplyr::lag(log(city_data$wpi), 4L),
      employment_annual = log(city_data$employment) - dplyr::lag(log(city_data$employment), 4L),
      tightness = city_data$tightness
    )
  })
  panel <- stats::na.omit(do.call(rbind, inputs))
  panel[panel$target <= quarter_number("2025Q4"), ]
}

forecast_errors <- function(formula, training, evaluation) {
  baseline <- stats::lm(formula, data = training)
  augmented <- stats::lm(stats::update(formula, . ~ . + new_lease_annual), data = training)
  data.frame(
    benchmark_error = evaluation$cpi_ahead - stats::predict(baseline, newdata = evaluation),
    augmented_error = evaluation$cpi_ahead - stats::predict(augmented, newdata = evaluation),
    row.names = NULL
  )
}

expanding_forecasts <- function(panel, predictors, min_training = 16L) {
  formula <- stats::reformulate(predictors, "cpi_ahead")
  evaluation <- panel[panel$target >= quarter_number("2014Q1"), ]
  by_origin <- lapply(split(evaluation, evaluation$origin), function(rows) {
    origin <- rows$origin[1L]
    # A four-quarter target enters training only after its final quarter has arrived.
    training <- panel[panel$target <= origin, ]
    eligible <- names(which(table(training$city) >= min_training))
    rows <- rows[rows$city %in% eligible, ]
    if (!nrow(rows)) return(NULL)
    by_city <- lapply(split(rows, rows$city), function(row) {
      city_data <- training[training$city == row$city[1L], ]
      cbind(row[, c("city", "target")], forecast_errors(formula, city_data, row))
    })
    pooled <- forecast_errors(stats::update(formula, . ~ . + city), training, rows)
    list(city = do.call(rbind, by_city), pooled = pooled)
  })
  list(
    city = do.call(rbind, lapply(by_origin, function(x) x$city)),
    pooled = do.call(rbind, lapply(by_origin, function(x) x$pooled))
  )
}

rmse <- function(error) 100 * sqrt(mean(error^2))   # percentage points

rmse_ratio <- function(errors) {
  sqrt(mean(errors$augmented_error^2) / mean(errors$benchmark_error^2))
}

clark_west_p <- function(errors, pooled, lags = 4L) {
  adjusted <- with(errors, benchmark_error^2 - augmented_error^2 +
                   (benchmark_error - augmented_error)^2)
  if (pooled) {
    # Average the adjusted loss differential within each target quarter.
    adjusted <- as.numeric(tapply(adjusted, errors$target, mean))
  }
  fit <- stats::lm(adjusted ~ 1)
  se <- sqrt(sandwich::NeweyWest(fit, lag = lags, prewhite = FALSE, adjust = FALSE)[1L, 1L])
  stats::pnorm(stats::coef(fit)[[1L]] / se, lower.tail = FALSE)
}

summarise_forecasts <- function(errors, benchmark, lags = 4L) {
  before <- errors$target < quarter_number("2020Q1")
  periods <- list(
    "2014-2025" = errors, "2014-2019" = errors[before, ], "2020-2025" = errors[!before, ]
  )
  do.call(rbind, lapply(names(periods), function(period) {
    sample <- periods[[period]]
    do.call(rbind, lapply(c(cities, "Four cities"), function(city) {
      pooled <- city == "Four cities"
      rows <- if (pooled) sample else sample[sample$city == city, ]
      display <- nrow(rows) >= 12L   # Brisbane has 5 targets in 2014-2019
      data.frame(
        period = period, benchmark = benchmark, city = city, observations = nrow(rows),
        rmse_ratio = if (display) rmse_ratio(rows) else NA_real_,
        rmse_benchmark = if (display) rmse(rows$benchmark_error) else NA_real_,
        rmse_new_lease = if (display) rmse(rows$augmented_error) else NA_real_,
        clark_west_p = if (display) clark_west_p(rows, pooled, lags) else NA_real_
      )
    }))
  }))
}

summarise_in_sample <- function(panel, benchmark, predictors) {
  formula <- stats::reformulate(c(predictors, "new_lease_annual"), "cpi_ahead")
  periods <- list(
    "Before 2020" = panel[panel$target < quarter_number("2020Q1"), ], "All targets" = panel
  )
  do.call(rbind, lapply(names(periods), function(period) {
    sample <- periods[[period]]
    do.call(rbind, lapply(c(cities, "Four cities"), function(city) {
      if (city == "Four cities") {
        rows <- sample
        fit <- plm::plm(formula, data = rows, index = c("city", "target"), model = "within")
        covariance <- plm::vcovSCC(fit, type = "HC0", maxlag = 4L)
      } else {
        rows <- sample[sample$city == city, ]
        fit <- stats::lm(formula, data = rows)
        covariance <- sandwich::NeweyWest(fit, lag = 4L, prewhite = FALSE, adjust = FALSE)
      }
      coefficient <- stats::coef(fit)[["new_lease_annual"]]
      se <- sqrt(covariance["new_lease_annual", "new_lease_annual"])
      data.frame(
        period = period, benchmark = benchmark, city = city, observations = nrow(rows),
        coefficient = coefficient, t_statistic = coefficient / se
      )
    }))
  }))
}

panel <- forecast_panel(repo, index_path)
forecasts <- lapply(benchmarks, function(predictors) expanding_forecasts(panel, predictors))
panel_a <- do.call(rbind, lapply(names(benchmarks), function(benchmark) {
  summarise_forecasts(forecasts[[benchmark]]$city, benchmark)
}))
panel_b <- do.call(rbind, lapply(names(benchmarks), function(benchmark) {
  summarise_in_sample(panel, benchmark, benchmarks[[benchmark]])
}))
pooled <- data.frame(
  benchmark = names(benchmarks),
  rmse_ratio = unname(vapply(forecasts, function(result) rmse_ratio(result$pooled), numeric(1L)))
)

# Settings. The training window expands, so each forecast uses the same data at any
# minimum. A higher minimum only drops the earliest forecasts of each city.
settings <- do.call(rbind, lapply(c(16L, 24L, 32L), function(min_training) {
  do.call(rbind, lapply(names(benchmarks), function(benchmark) {
    errors <- expanding_forecasts(panel, benchmarks[[benchmark]], min_training)$city
    do.call(rbind, lapply(c(4L, 8L), function(lags) {
      cbind(min_training = min_training, lags = lags, summarise_forecasts(errors, benchmark, lags))
    }))
  }))
}))

dir.create(output, recursive = TRUE, showWarnings = FALSE)
utils::write.csv(panel_a, file.path(output, "table1_panel_a.csv"), row.names = FALSE, na = "")
utils::write.csv(panel_b, file.path(output, "table1_panel_b.csv"), row.names = FALSE)
utils::write.csv(pooled, file.path(output, "table1_pooled_forecasts.csv"), row.names = FALSE)
utils::write.csv(settings, file.path(output, "table1_settings.csv"), row.names = FALSE, na = "")

cat("Index of rents on new leases:", index_path, "\n")
cat("\nTable 2, Panel A: RMSE with new-lease growth relative to the benchmark, both RMSEs in percentage points,\n")
cat("and one-sided Clark-West p-values\n")
print(transform(panel_a, rmse_ratio = round(rmse_ratio, 3), rmse_benchmark = round(rmse_benchmark, 2),
                rmse_new_lease = round(rmse_new_lease, 2), clark_west_p = round(clark_west_p, 3)), row.names = FALSE)
cat("\nTable 2, Panel B: coefficient on annual new-lease growth and its t-statistic\n")
print(transform(panel_b, coefficient = round(coefficient, 3), t_statistic = round(t_statistic, 2)), row.names = FALSE)
cat("\nTable 2 note: pooled model with city fixed effects, 2014-2025\n")
print(transform(pooled, rmse_ratio = round(rmse_ratio, 3)), row.names = FALSE)
cat("\nPanel A for 2014-2025 with other minimum training samples and Newey-West lags\n")
print(transform(settings[settings$period == "2014-2025",
                         c("min_training", "lags", "benchmark", "city", "observations", "rmse_ratio", "clark_west_p")],
                rmse_ratio = round(rmse_ratio, 3), clark_west_p = round(clark_west_p, 3)), row.names = FALSE)
cat("\nWrote table1_panel_a.csv, table1_panel_b.csv, table1_pooled_forecasts.csv and table1_settings.csv to", output, "\n")
