# =============================================================================
# 06b_new_lease_index_figure.R -- the new-lease rent indices beside CPI rents
#
# Draws Figure 1 of the paper (Section 3): the new-lease rent index and the CPI
# rent index for Sydney, Melbourne, Brisbane and Adelaide, 2006:Q3 to 2025:Q4.
# Each series is rebased so that its 2012 average is 100 and is plotted on a
# log scale, so equal vertical distances are equal percentage changes. The
# style follows 06_paper_figures.R: theme_minimal with base_size = 11, main
# lines 0.9 wide, 600 dpi, saved at the full 6.5-inch line.
#
# Run from the repository root after 01_build_panel.R (and 01b_new_lease_rents.R
# if the indices are rebuilt):  Rscript code/06b_new_lease_index_figure.R
#
# Reads:  output/panel_combined.csv   (01_build_panel.R; column `rents`)
#         clean_rev/new_lease_rents.csv (01b_new_lease_rents.R; column `index_sa`)
# Writes: output/fig_new_lease_indices.png and a vector copy, .pdf
#         output/new_lease_index_growth.csv (growth since 2012, by city and series)
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(readr); library(ggplot2)
})

# Namespace protection (avoid MASS/stats masking dplyr verbs)
select    <- dplyr::select;    filter    <- dplyr::filter
mutate    <- dplyr::mutate;    slice     <- dplyr::slice
recode    <- dplyr::recode;    rename    <- dplyr::rename
summarise <- dplyr::summarise; summarize <- dplyr::summarize
arrange   <- dplyr::arrange;   count     <- dplyr::count
lag       <- dplyr::lag

OUTDIR    <- "output"
CITIES    <- c("Sydney", "Melbourne", "Brisbane", "Adelaide")
FIRST     <- 2006.50   # 2006:Q3, first quarter of the panel (year + (quarter - 1) / 4)
LAST      <- 2025.75   # 2025:Q4, last estimation quarter
BASE_YEAR <- 2012      # each series averages 100 over the four quarters of 2012

LINE  <- 6.5                         # inches: a full line in the paper
DPI   <- 600
LW    <- 0.9                         # main lines
AMBER <- "#c87f0a"                   # new-lease rents, as in 06_paper_figures.R
TEAL  <- "#1b6f7a"                   # CPI rents (PAL[["Rent"]] in 06_paper_figures.R)

# Quarter as a number, year + (quarter - 1) / 4, from "2006 Q3" or "2006Q3".
qnum <- function(x) {
  m <- regmatches(x, regexec("^(\\d{4})\\s*Q([1-4])$", trimws(x)))
  vapply(m, function(v) if (length(v) == 3) as.numeric(v[2]) + (as.numeric(v[3]) - 1) / 4
         else NA_real_, numeric(1))
}

cpi <- read_csv(file.path(OUTDIR, "panel_combined.csv"), show_col_types = FALSE) |>
  filter(city %in% CITIES) |>
  transmute(city, t = qnum(as.character(quarter)), level = rents, series = "CPI rents")
nl <- read_csv(file.path("clean_rev", "new_lease_rents.csv"), show_col_types = FALSE) |>
  filter(city %in% CITIES) |>
  transmute(city, t = qnum(as.character(quarter)), level = index_sa, series = "New-lease rents")
if (anyNA(cpi$t) || anyNA(nl$t)) stop("Unrecognised quarter labels in the inputs.")

d <- bind_rows(nl, cpi) |>
  filter(t >= FIRST, t <= LAST, !is.na(level), level > 0) |>
  group_by(city, series) |>
  filter(sum(floor(t) == BASE_YEAR) == 4) |>          # needs all four quarters of 2012
  mutate(index = 100 * exp(log(level) - mean(log(level[floor(t) == BASE_YEAR])))) |>
  ungroup() |>
  mutate(city   = factor(city, levels = CITIES),
         series = factor(series, levels = c("New-lease rents", "CPI rents")))

# Growth from the 2012 average to the last quarter, for checking the text.
growth <- d |>
  group_by(city, series) |>
  summarise(first = min(t), last = max(t), growth_since_2012 = index[which.max(t)] / 100 - 1,
            .groups = "drop")
write_csv(growth, file.path(OUTDIR, "new_lease_index_growth.csv"))
print(growth, n = Inf)

brk <- c(50, 60, 70, 80, 90, 100, 125, 150, 175, 200)
g <- ggplot(d, aes(t, index, colour = series)) +
  geom_hline(yintercept = 100, linewidth = 0.3, colour = "grey60") +
  geom_line(linewidth = LW) +
  facet_wrap(~city, nrow = 2) +
  scale_y_log10(breaks = brk) +
  scale_x_continuous(breaks = seq(2008, 2024, 4)) +
  scale_colour_manual(values = c("New-lease rents" = AMBER, "CPI rents" = TEAL)) +
  labs(x = NULL, y = "Index, 2012 average = 100 (log scale)", colour = NULL) +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), legend.position = "bottom",
        panel.spacing.x = grid::unit(1.2, "lines"), legend.key.width = grid::unit(2.2, "lines"))

ggplot2::ggsave(file.path(OUTDIR, "fig_new_lease_indices.png"), g,
                width = LINE, height = 4.6, dpi = DPI, bg = "white")
ggplot2::ggsave(file.path(OUTDIR, "fig_new_lease_indices.pdf"), g,
                width = LINE, height = 4.6, bg = "white",
                device = if (isTRUE(capabilities("cairo"))) grDevices::cairo_pdf else "pdf")
cat("Wrote", file.path(OUTDIR, "fig_new_lease_indices.png"), "and a .pdf\n")
