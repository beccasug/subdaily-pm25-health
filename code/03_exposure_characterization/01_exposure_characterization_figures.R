## =============================================================================
## Sub-daily PM2.5 exposure characterization: statistics, figures, source data
##
## Sugrue RA, Nguyen AV, White SR, Mendelson J, Balmes J, De La Rosa R, Chow FK,
## Thakur N. "Sub-daily fine particulate matter exposure improves
## characterization of respiratory health risk."
##
## Produces
##   Figure 1          Grid-to-ZIP code method illustration (synthetic values)
##   Figure 2, S1      Hourly and daily time series, 3 ZIP codes, November 2018
##   Figure 3          Maps: daily mean, 1-h max, 1-h max : daily mean ratio
##   Figure S2, S4     ZIP code-level scatter plots and regressions
##   Figure S3         Maps for September 2020 and March 2020
##   Figure 4          Share of hours in each AQI category, by daily AQI category
##   Figure 5          Hourly PM2.5 distributions by daily AQI category
##   Figure S5         Share of ZIP code-days in each AQI category, by metric
##   Figure S8         Spearman correlations among ZIP code-day metrics
##   summary_statistics.csv   values quoted in the Results text
##   source_data/             Supplementary Data files for the figures above
##
## Inputs (set in config/paths.yml; run from the repository root)
##   zip_hourly_dir      zipcode_pm_averages_<year>.csv   (zipcode, datetime, PM)
##   zip_daily_dir       zipcode_daily_metrics_<year>.csv (zipcode, date,
##                       PM_daily_avg, PM_max_1hr, PM_max_2hr, PM_max_4hr,
##                       PM_max_8hr, available_hours, ...)
##                       Both are produced by the Python scripts in
##                       code/01_exposure_processing and code/02_exposure_metrics.
##   zip_shapefile       California ZIP code polygons (field ZIP_CODE)
##   zip_centroids_file  ZIP code centroids (STD_ZIP5, LONGITUDE, LATITUDE); Figure 1
##   grid_example_file   One hourly grid snapshot with WKT 'geometry'; Figure 1
##   output_dir          Where figures, source data and statistics are written
##
## Hourly files hold the model time stamps (UTC). They are converted to local
## California time, the same day definition as the daily metrics files
## (code/02_exposure_metrics). All dates, clock times and figure axes below are
## local time.
##
## R 4.5.2; packages listed in Section 0.
## =============================================================================


## ---- 0. Setup ---------------------------------------------------------------

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(purrr)
  library(ggplot2)
  library(lubridate)
  library(sf)
  library(broom)
  library(data.table)
  library(yaml)
})

cfg_file <- "config/paths.yml"
if (!file.exists(cfg_file)) {
  stop("Copy config/paths.example.yml to config/paths.yml, set the paths, ",
       "and run this script from the repository root.")
}
paths <- read_yaml(cfg_file)
DAY_TZ <- "America/Los_Angeles"

years   <- 2018:2023
fig_dir <- file.path(paths$output_dir, "figures")
src_dir <- file.path(paths$output_dir, "source_data")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(src_dir, recursive = TRUE, showWarnings = FALSE)

set.seed(20181108)  # Figure 1 uses random illustrative values

# 2024 EPA AQI breakpoints for PM2.5 (Table S1). A value equal to an upper
# bound belongs to the lower category (e.g. 9.0 = Good, 35.4 = Moderate).
aqi_levels <- c("Good", "Moderate", "Unhealthy for Sensitive Groups",
                "Unhealthy", "Very Unhealthy", "Hazardous")
aqi_upper  <- setNames(c(9.0, 35.4, 55.4, 125.4, 225.4, Inf), aqi_levels)
aqi_lower  <- setNames(c(-Inf, head(aqi_upper, -1)), aqi_levels)
aqi_colors <- setNames(c("#00e400", "#ffff00", "#ff7e00",
                         "#ff0000", "#8f3f97", "#7e0023"), aqi_levels)
# Shorter display labels (Figures 4 and 5)
aqi_short  <- setNames(replace(aqi_levels, 3, "Unhealthy for SG"), aqi_levels)

aqi_category <- function(pm) {
  cut(pm, breaks = c(-Inf, aqi_upper), labels = aqi_levels, right = TRUE)
}

metric_labels <- c(PM_max_1hr   = "1-h max",
                   PM_max_2hr   = "2-h max",
                   PM_max_4hr   = "4-h max",
                   PM_max_8hr   = "8-h max",
                   PM_daily_avg = "24-h mean")

zip5 <- function(x) sprintf("%05d", as.integer(x))

# Axis labels as plotmath so the subscript and micro sign render on any device
pm_label   <- expression(PM[2.5]~"("*mu*g~m^-3*")")
lab_daily  <- expression("Daily average"~PM[2.5]~"("*mu*g~m^-3*")")
lab_1hr    <- expression("1-hour maximum"~PM[2.5]~"("*mu*g~m^-3*")")
lab_max    <- expression("Maximum"~PM[2.5]~"("*mu*g~m^-3*")")
lab_hourly <- expression("Hourly"~PM[2.5]~"("*mu*g~m^-3*")")

save_fig <- function(plot, name, width, height) {
  ggsave(file.path(fig_dir, name), plot, width = width, height = height,
         dpi = 300, bg = "white")
}

# Collects every number quoted in the Results text
stats <- list()
add_stat <- function(statistic, value, manuscript = "") {
  if (length(value) == 0) value <- NA_real_   # category absent from the data
  stats[[length(stats) + 1]] <<- tibble(statistic = statistic,
                                        value = value,
                                        manuscript = manuscript)
}


## ---- 1. Load data -----------------------------------------------------------

hourly <- map(years, \(y) read_csv(
    file.path(paths$zip_hourly_dir, sprintf("zipcode_pm_averages_%d.csv", y)),
    col_select = c(zipcode, datetime, PM), show_col_types = FALSE)) |>
  bind_rows() |>
  mutate(datetime = with_tz(force_tz(datetime, "UTC"), DAY_TZ),   # file times are UTC
         date     = as_date(datetime, tz = DAY_TZ)) |>
  filter(year(date) %in% years)    # drops the hours that fall on 2017-12-31 locally

daily <- map(years, \(y) read_csv(
    file.path(paths$zip_daily_dir, sprintf("zipcode_daily_metrics_%d.csv", y)),
    show_col_types = FALSE)) |>
  bind_rows() |>
  mutate(date = as.Date(date))

zip_sf <- st_read(paths$zip_shapefile, quiet = TRUE) |>
  mutate(ZIP_CODE = zip5(ZIP_CODE))

add_stat("ZIP codes", n_distinct(daily$zipcode), "Methods: 1,778")
add_stat("ZIP code-days", nrow(daily), "Statistics and Reproducibility: 3,858,260")
add_stat("ZIP code-hours", nrow(hourly))
add_stat("ZIP code-hours with missing PM2.5", sum(is.na(hourly$PM)))


## ---- 2. Figure 2 and Figure S1: time series ---------------------------------
## Hourly (solid) and daily (dashed) PM2.5 for three ZIP codes; AQI bands shaded.

ts_zips <- c("90021", "94539", "93657")
ts_titles <- c(
  "90021" = "(a) Los Angeles (ZIP 90021): Urban Industrial",
  "94539" = "(b) San Francisco Bay Area (ZIP 94539): Suburban",
  "93657" = "(c) San Joaquin Valley (ZIP 93657): Rural Agricultural")

# Both end dates are inclusive
ts_periods <- list(
  Figure2  = list(start = "2018-11-08", end = "2018-11-15", ymax = 300),  # Camp & Woolsey Fires
  FigureS1 = list(start = "2018-11-22", end = "2018-11-29", ymax = 90))   # no smoke; peak hour 82 ug/m3

aqi_bands <- tibble(
  AQI_category = factor(aqi_levels, levels = aqi_levels),
  ymin = c(0, head(aqi_upper, -1)),
  ymax = aqi_upper)                       # Hazardous band extends to the panel top

plot_timeseries <- function(df_h, df_d, ymax) {
  bands <- mutate(aqi_bands, xmin = min(df_h$datetime), xmax = max(df_h$datetime))
  ggplot() +
    geom_rect(data = bands, inherit.aes = FALSE,
              aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax,
                  fill = AQI_category), alpha = 0.2) +
    geom_line(data = df_h, aes(x = datetime, y = PM, linetype = "Hourly"),
              color = "gray30", linewidth = 0.6, alpha = 0.8) +
    geom_line(data = df_d, aes(x = datetime, y = PM_daily_avg, linetype = "Daily"),
              color = "gray30", linewidth = 0.8) +
    facet_wrap(~ zipcode, ncol = 1, scales = "free_x",
               labeller = as_labeller(ts_titles)) +
    coord_cartesian(ylim = c(0, ymax)) +
    scale_fill_manual(values = aqi_colors, drop = FALSE) +
    scale_linetype_manual(values = c(Hourly = "solid", Daily = "dashed")) +
    scale_x_datetime(
      timezone     = DAY_TZ,
      breaks       = \(l) seq(floor_date(l[1], "day"), ceiling_date(l[2], "day"), by = "1 day"),
      minor_breaks = \(l) seq(floor_date(l[1], "day"), ceiling_date(l[2], "day"), by = "6 hours"),
      date_labels  = "%b %d") +
    labs(x = "Date", y = pm_label, fill = "AQI category", linetype = NULL) +
    theme_minimal() +
    theme(strip.text  = element_text(size = 10, face = "bold"),
          axis.text.x = element_text(angle = 45, hjust = 1))
}

for (fig in names(ts_periods)) {
  p     <- ts_periods[[fig]]
  start <- as.POSIXct(p$start, tz = DAY_TZ)
  stop_ <- as.POSIXct(p$end,   tz = DAY_TZ) + days(1)   # include the whole end day

  df_h <- hourly |>
    filter(zip5(zipcode) %in% ts_zips, datetime >= start, datetime < stop_) |>
    mutate(zipcode = factor(zip5(zipcode), levels = ts_zips))

  df_d <- daily |>
    filter(zip5(zipcode) %in% ts_zips) |>
    mutate(datetime = force_tz(as.POSIXct(date), DAY_TZ) + hours(12),  # plot at local noon
           zipcode  = factor(zip5(zipcode), levels = ts_zips)) |>
    filter(datetime >= start, datetime < stop_) |>
    select(zipcode, date, datetime, PM_daily_avg)

  if (max(df_h$PM, na.rm = TRUE) > p$ymax)
    warning(sprintf("%s: hourly peak %.0f is above the y-axis limit %s and will be cut off",
                    fig, max(df_h$PM, na.rm = TRUE), p$ymax))
  save_fig(plot_timeseries(df_h, df_d, p$ymax), paste0(fig, ".png"), 7, 7)
  clock <- \(d) mutate(d, datetime = format(datetime, "%Y-%m-%d %H:%M:%S"))  # local clock time (DAY_TZ)
  write_csv(clock(df_h), file.path(src_dir, paste0(fig, "_hourly.csv")))
  write_csv(clock(df_d), file.path(src_dir, paste0(fig, "_daily.csv")))
}

# Peak hourly value in ZIP 93657 during the smoke period (Results: ~280 ug/m3)
add_stat("Max hourly PM2.5, ZIP 93657, 8-15 Nov 2018",
         hourly |>
           filter(zip5(zipcode) == "93657",
                  datetime >= as.POSIXct("2018-11-08", tz = DAY_TZ),
                  datetime <  as.POSIXct("2018-11-16", tz = DAY_TZ)) |>
           pull(PM) |> max(na.rm = TRUE),
         "Results: approximately 290")


## ---- 3. Figure 3, S2, S3, S4: ZIP code-level averages -----------------------

summarise_zip <- function(d) {
  d |>
    mutate(ratio_1hr = if_else(PM_daily_avg > 0, PM_max_1hr / PM_daily_avg, NA_real_),
           ratio_2hr = if_else(PM_daily_avg > 0, PM_max_2hr / PM_daily_avg, NA_real_),
           ratio_4hr = if_else(PM_daily_avg > 0, PM_max_4hr / PM_daily_avg, NA_real_),
           ratio_8hr = if_else(PM_daily_avg > 0, PM_max_8hr / PM_daily_avg, NA_real_)) |>
    group_by(zipcode) |>
    summarise(
      n_days                 = n(),
      average_daily_average  = mean(PM_daily_avg, na.rm = TRUE),
      average_1hrmax_average = mean(PM_max_1hr,   na.rm = TRUE),
      average_2hrmax_average = mean(PM_max_2hr,   na.rm = TRUE),
      average_4hrmax_average = mean(PM_max_4hr,   na.rm = TRUE),
      average_8hrmax_average = mean(PM_max_8hr,   na.rm = TRUE),
      ratio_1hr_to_daily     = mean(ratio_1hr, na.rm = TRUE),  # mean of daily ratios
      ratio_2hr_to_daily     = mean(ratio_2hr, na.rm = TRUE),
      ratio_4hr_to_daily     = mean(ratio_4hr, na.rm = TRUE),
      ratio_8hr_to_daily     = mean(ratio_8hr, na.rm = TRUE),
      .groups = "drop") |>
    mutate(zipcode = zip5(zipcode))
}

add_stat("ZIP code-days with daily mean = 0 (excluded from ratios)",
         sum(daily$PM_daily_avg == 0, na.rm = TRUE))

zip_all <- summarise_zip(daily)
zip_sep <- summarise_zip(filter(daily, year(date) == 2020, month(date) == 9))
zip_mar <- summarise_zip(filter(daily, year(date) == 2020, month(date) == 3))

write_csv(zip_all, file.path(src_dir, "Figure3_FigureS2_FigureS4.csv"))
write_csv(zip_sep, file.path(src_dir, "FigureS3_Sep2020.csv"))
write_csv(zip_mar, file.path(src_dir, "FigureS3_March2020.csv"))

join_map <- function(z) left_join(zip_sf, z, by = c("ZIP_CODE" = "zipcode"))
map_all <- join_map(zip_all)
map_sep <- join_map(zip_sep)
map_mar <- join_map(zip_mar)

map_panel <- function(sf_data, var, title, legend, limits, option = "C") {
  ggplot(sf_data) +
    geom_sf(aes(fill = .data[[var]]), color = NA) +
    scale_fill_viridis_c(option = option, limits = limits, oob = scales::squish) +
    labs(title = title, fill = legend) +
    theme_minimal()
}

# Figure 3
save_fig(map_panel(map_all, "average_daily_average",  "Average Daily",  "PM2.5", c(0, 40)),
         "Figure3a_daily_mean.png", 4, 6)
save_fig(map_panel(map_all, "average_1hrmax_average", "Average 1hr Max", "PM2.5", c(0, 40)),
         "Figure3b_1hr_max.png", 4, 6)
save_fig(map_panel(map_all, "ratio_1hr_to_daily", "Ratio 1 hr Max:Daily Avg", "Ratio",
                   c(0, 4), option = "B"),
         "Figure3c_ratio.png", 4, 6)

# Figure S3
save_fig(map_panel(map_sep, "average_daily_average",  "Average Daily",   "PM2.5", c(0, 200)),
         "FigureS3a_Sep2020_daily_mean.png", 4, 6)
save_fig(map_panel(map_sep, "average_1hrmax_average", "Average 1hr Max", "PM2.5", c(0, 200)),
         "FigureS3b_Sep2020_1hr_max.png", 4, 6)
save_fig(map_panel(map_mar, "average_daily_average",  "Average Daily",   "PM2.5", c(0, 20)),
         "FigureS3c_Mar2020_daily_mean.png", 4, 6)
save_fig(map_panel(map_mar, "average_1hrmax_average", "Average 1hr Max", "PM2.5", c(0, 20)),
         "FigureS3d_Mar2020_1hr_max.png", 4, 6)

add_stat("Sep 2020 statewide mean of ZIP daily means",  mean(zip_sep$average_daily_average,  na.rm = TRUE), "Results: Figure S3")
add_stat("Sep 2020 statewide mean of ZIP 1-h maxima",   mean(zip_sep$average_1hrmax_average, na.rm = TRUE), "Results: Figure S3")
add_stat("Mar 2020 statewide mean of ZIP daily means",  mean(zip_mar$average_daily_average,  na.rm = TRUE), "Results: Figure S3")
add_stat("Mar 2020 statewide mean of ZIP 1-h maxima",   mean(zip_mar$average_1hrmax_average, na.rm = TRUE), "Results: Figure S3")

# Statewide ratios, two definitions (Results text quotes 1.9x and 1.8x)
for (w in c("1hr", "2hr", "4hr", "8hr")) {
  add_stat(sprintf("Mean of ZIP-level mean daily ratios, %s max : daily", w),
           mean(zip_all[[sprintf("ratio_%s_to_daily", w)]], na.rm = TRUE),
           "Results: 1.9x (1-h), 1.3x (8-h)")
  add_stat(sprintf("Ratio of statewide means, %s max : daily", w),
           mean(zip_all[[sprintf("average_%smax_average", w)]], na.rm = TRUE) /
             mean(zip_all$average_daily_average, na.rm = TRUE))
}

# Figure S2: 1-h max vs. daily mean by ZIP code
fit_s2 <- lm(average_1hrmax_average ~ average_daily_average, data = zip_all)
add_stat("Figure S2 slope (1-h max ~ daily mean)", coef(fit_s2)[[2]], "Results: 1.7")
add_stat("Figure S2 intercept",                   coef(fit_s2)[[1]])
add_stat("Figure S2 R-squared",                   summary(fit_s2)$r.squared, "Results: 0.75")

fig_s2 <- ggplot(zip_all, aes(average_daily_average, average_1hrmax_average)) +
  geom_point(alpha = 0.6, color = "darkblue") +
  geom_abline(intercept = 0, slope = 1, color = "black", linetype = "dashed", linewidth = 1) +
  geom_smooth(method = "lm", formula = y ~ x, se = TRUE, color = "darkred", linewidth = 1) +
  coord_cartesian(xlim = c(0, 40), ylim = c(0, 40)) +
  scale_x_continuous(breaks = seq(0, 40, 10)) +
  scale_y_continuous(breaks = seq(0, 40, 10)) +
  labs(x = lab_daily, y = lab_1hr) +
  theme_minimal()
save_fig(fig_s2, "FigureS2.png", 4, 4)

# Figure S4: all sub-daily maxima vs. daily mean by ZIP code
zip_long <- zip_all |>
  pivot_longer(c(average_1hrmax_average, average_2hrmax_average,
                 average_4hrmax_average, average_8hrmax_average),
               names_to = "type", values_to = "PM_value") |>
  mutate(type = recode(type,
                       average_1hrmax_average = "1-hour Max",
                       average_2hrmax_average = "2-hour Max",
                       average_4hrmax_average = "4-hour Max",
                       average_8hrmax_average = "8-hour Max"))

fits_s4 <- zip_long |>
  group_by(type) |>
  group_modify(\(d, k) {
    m <- lm(PM_value ~ average_daily_average, data = d)
    tibble(slope = coef(m)[[2]], intercept = coef(m)[[1]],
           r_squared = summary(m)$r.squared)
  }) |>
  ungroup() |>
  mutate(eq_label = sprintf("%s, y = %.2f x + %.2f", type, slope, intercept))

for (i in seq_len(nrow(fits_s4))) {
  add_stat(sprintf("Figure S4 slope, %s", fits_s4$type[i]),     fits_s4$slope[i])
  add_stat(sprintf("Figure S4 R-squared, %s", fits_s4$type[i]), fits_s4$r_squared[i])
}

fig_s4 <- ggplot(zip_long, aes(average_daily_average, PM_value, color = type)) +
  geom_point(alpha = 0.5) +
  geom_smooth(method = "lm", formula = y ~ x, se = FALSE, linewidth = 1) +
  geom_abline(intercept = 0, slope = 1, color = "black", linetype = "dashed") +
  scale_color_brewer(palette = "Set1",
                     labels = setNames(fits_s4$eq_label, fits_s4$type)) +
  coord_cartesian(xlim = c(0, 40), ylim = c(0, 40)) +
  labs(x = lab_daily, y = lab_max,
       color = "Averaging period\n(regression equations)") +
  theme_minimal(base_size = 13)
save_fig(fig_s4, "FigureS4.png", 6, 4)


## ---- 4. Figure 4: hourly AQI categories within daily AQI categories --------
## The daily mean here is computed from the hourly file (mean of available hours).

hourly_dt <- as.data.table(hourly)
hourly_dt[, daily_PM := mean(PM, na.rm = TRUE), by = .(zipcode, date)]
hourly_dt[, `:=`(daily_aqi  = aqi_category(daily_PM),
                 hourly_aqi = aqi_category(PM))]
hourly_valid <- hourly_dt[!is.na(PM) & !is.na(daily_aqi)]

fig4_data <- hourly_valid[, .(count = .N), by = .(daily_aqi, hourly_aqi)]
fig4_data[, percent := 100 * count / sum(count), by = daily_aqi]
setorder(fig4_data, daily_aqi, hourly_aqi)
write_csv(fig4_data, file.path(src_dir, "Figure4_barplot.csv"))

for (cat in aqi_levels) {
  add_stat(sprintf("Figure 4: %% of hours in own category, daily = %s", cat),
           fig4_data[daily_aqi == cat & hourly_aqi == cat, sum(percent)],
           "Results: Good 95%, USG 46%, Very Unhealthy 43%")
}

fig4 <- ggplot(fig4_data, aes(daily_aqi, percent, fill = hourly_aqi)) +
  geom_col() +
  scale_x_discrete(labels = aqi_short) +
  scale_fill_manual(values = aqi_colors, labels = aqi_short, drop = FALSE) +
  coord_flip() +
  labs(x = "Daily AQI category", y = "Percentage of hours",
       fill = "Hourly AQI category") +
  theme_minimal(base_size = 16) +
  theme(axis.text    = element_text(size = 14),
        axis.title   = element_text(size = 16, face = "bold"),
        legend.text  = element_text(size = 13),
        legend.title = element_text(size = 14))
save_fig(fig4, "Figure4.png", 10, 7)


## ---- 5. Figure 5: hourly PM2.5 distributions by daily AQI category ---------

pct_outside <- hourly_valid[, .(
  n_hours         = .N,
  pct_above_upper = 100 * mean(PM >  aqi_upper[as.character(daily_aqi)]),
  pct_below_lower = 100 * mean(PM <= aqi_lower[as.character(daily_aqi)])),
  by = daily_aqi]
setorder(pct_outside, daily_aqi)
write_csv(pct_outside, file.path(paths$output_dir, "hours_outside_daily_category.csv"))

add_stat("% of hours > 55.4 on USG days",
         pct_outside[daily_aqi == "Unhealthy for Sensitive Groups", pct_above_upper],
         "Results: 19%")
add_stat("% of hours <= 225.4 on Hazardous days",
         pct_outside[daily_aqi == "Hazardous", pct_below_lower],
         "Results: 44%")

dens_data  <- hourly_valid[PM >= 1]                # log scale: hours below 1 ug/m3 omitted
aqi_vlines <- tibble(daily_aqi = factor(aqi_levels[1:5], levels = aqi_levels),
                     x = aqi_upper[1:5])

fig5a <- ggplot(dens_data, aes(PM, fill = daily_aqi, color = daily_aqi)) +
  geom_density(alpha = 0.2) +
  geom_vline(data = aqi_vlines, aes(xintercept = x, color = daily_aqi),
             linetype = "dashed", show.legend = FALSE) +
  scale_x_log10() +
  scale_fill_manual(values = aqi_colors, limits = aqi_levels, labels = aqi_short) +
  scale_color_manual(values = aqi_colors, limits = aqi_levels, labels = aqi_short) +
  labs(x = lab_hourly, y = "Density",
       fill = "Daily AQI", color = "Daily AQI") +
  theme_minimal()
save_fig(fig5a, "Figure5a.png", 5, 5)

fig5b <- ggplot(dens_data, aes(PM, fill = daily_aqi, color = daily_aqi)) +
  geom_density(alpha = 0.2) +
  facet_wrap(~ daily_aqi, ncol = 1, labeller = as_labeller(aqi_short)) +
  scale_x_log10() +
  coord_cartesian(ylim = c(0, 3)) +
  scale_fill_manual(values = aqi_colors, limits = aqi_levels, labels = aqi_short) +
  scale_color_manual(values = aqi_colors, limits = aqi_levels, labels = aqi_short) +
  labs(x = lab_hourly, y = "Density",
       fill = "Daily AQI", color = "Daily AQI") +
  theme_minimal()
save_fig(fig5b, "Figure5b.png", 5, 5)

# Source data: the plotted density curves (the full ZIP code-hour data are too large)
fig5_src <- layer_data(fig5a, 1) |>
  transmute(daily_aqi = names(aqi_colors)[match(tolower(fill), tolower(aqi_colors))],
            log10_PM = x, PM = 10^x, density)
write_csv(fig5_src, file.path(src_dir, "Figure5_density.csv"))

rm(hourly_dt, hourly_valid, dens_data); invisible(gc())


## ---- 6. Figure S5: share of ZIP code-days in each AQI category, by metric --
## Denominator = all potential ZIP code-days (ZIP codes x dates), as in the
## submitted figure; the share of observed ZIP code-days is also saved.

daily_long <- daily |>
  pivot_longer(any_of(names(metric_labels)),
               names_to = "PM_metric", values_to = "PM_value") |>
  mutate(AQI_category = aqi_category(PM_value)) |>
  filter(!is.na(zipcode), !is.na(date), !is.na(AQI_category))

potential_zip_days <- n_distinct(daily_long$zipcode) * n_distinct(daily_long$date)
add_stat("Potential ZIP code-days (ZIP codes x dates)", potential_zip_days)

figS5_data <- daily_long |>
  count(PM_metric, AQI_category, name = "count_days") |>
  group_by(PM_metric) |>
  mutate(pct_potential_days = 100 * count_days / potential_zip_days,
         pct_observed_days  = 100 * count_days / sum(count_days)) |>
  ungroup() |>
  mutate(PM_metric = factor(PM_metric, levels = names(metric_labels)))
write_csv(figS5_data, file.path(src_dir, "FigureS5_barplot.csv"))

for (m in c("PM_max_1hr", "PM_max_8hr", "PM_daily_avg")) {
  add_stat(sprintf("%% of ZIP code-days Very Unhealthy, %s", metric_labels[[m]]),
           figS5_data |> filter(PM_metric == m, AQI_category == "Very Unhealthy") |>
             pull(pct_potential_days) |> sum(),
           "Results: 0.4% (1-h), 0.3% (8-h), 0.1% (24-h)")
}

figS5 <- ggplot(figS5_data, aes(PM_metric, pct_potential_days / 100, fill = AQI_category)) +
  geom_col() +
  facet_wrap(~ AQI_category, ncol = 1, scales = "free_y", drop = FALSE) +
  scale_x_discrete(labels = metric_labels) +
  scale_y_continuous(labels = scales::percent) +
  scale_fill_manual(values = aqi_colors) +
  labs(x = "Exposure metric", y = "% of ZIP code-days") +
  theme_minimal() +
  theme(legend.position = "none")
save_fig(figS5, "FigureS5.png", 4, 7)


## ---- 7. Figure S8: Spearman correlations among ZIP code-day metrics --------

corr_cols <- c("PM_daily_avg", "PM_max_1hr", "PM_max_2hr", "PM_max_4hr", "PM_max_8hr")
corr_labs <- metric_labels[corr_cols]

corr_mat <- as.data.table(daily)[available_hours >= 1, ..corr_cols] |>
  cor(method = "spearman", use = "pairwise.complete.obs")
dimnames(corr_mat) <- list(corr_labs, corr_labs)
write.csv(corr_mat, file.path(src_dir, "FigureS8_spearman.csv"))

corr_long <- as.data.table(as.table(corr_mat))
setnames(corr_long, c("row", "col", "r"))
corr_long <- corr_long[as.integer(factor(row, levels = corr_labs)) >
                       as.integer(factor(col, levels = corr_labs))]   # lower triangle
corr_long[, `:=`(row = factor(row, levels = rev(corr_labs)),
                 col = factor(col, levels = corr_labs))]

figS8 <- ggplot(corr_long, aes(col, row, fill = r)) +
  geom_tile(colour = "white") +
  geom_text(aes(label = sprintf("%.2f", r)), size = 3) +
  scale_fill_gradient(low = "white", high = "#B63B3B",
                      limits = c(0.9, 1), breaks = seq(0.9, 1, 0.02),
                      oob = scales::squish, name = "Spearman r") +
  coord_fixed() +
  labs(x = NULL, y = NULL) +
  theme_minimal(base_size = 10) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        panel.grid  = element_blank())
save_fig(figS8, "FigureS8.png", 4, 3)


## ---- 8. Figure 1: grid-to-ZIP code method illustration ---------------------
## Illustration only: grid point VALUES are synthetic (an east-west gradient plus
## noise), and each ZIP code is shown with its nearest grid point's value. The
## analysis itself uses inverse-distance weighting of the grid cells within 3 km
## of each ZIP code centroid (code/01_exposure_processing).

bay_bbox <- c(xmin = -123.0, xmax = -121.5, ymin = 37.0, ymax = 38.6)

zip_sf_ll <- st_transform(zip_sf, 4326)

centroids_sf <- read_csv(paths$zip_centroids_file, show_col_types = FALSE) |>
  st_as_sf(coords = c("LONGITUDE", "LATITUDE"), crs = 4326)

grid_sf <- read_csv(paths$grid_example_file, show_col_types = FALSE) |>
  st_as_sf(wkt = "geometry", crs = 4326)

grid_sf <- grid_sf |>
  mutate(lon   = st_coordinates(geometry)[, 1],
         score = lon^2 + rnorm(n(), 0, 0.1),
         value = scales::rescale(score, to = c(0, 100),
                                 from = range(bay_bbox[c("xmin", "xmax")]^2)) |>
                 pmin(100) |> pmax(0))

fig1a <- ggplot() +
  geom_sf(data = zip_sf_ll, fill = NA, color = "navy") +
  geom_sf(data = grid_sf, aes(color = value), size = 0.3, alpha = 0.6) +
  geom_sf(data = centroids_sf, shape = 21, fill = "salmon", size = 1.5, alpha = 0.8) +
  scale_color_viridis_c(option = "plasma", name = "PM2.5") +
  coord_sf(xlim = bay_bbox[c("xmin", "xmax")], ylim = bay_bbox[c("ymin", "ymax")]) +
  ggtitle("A. Inputs: ZIP codes, centroids, PM2.5 grid") +
  theme_void()
save_fig(fig1a, "Figure1a.png", 4, 7)

zip_pm_example <- centroids_sf |>
  mutate(PM25 = grid_sf$value[st_nearest_feature(geometry, grid_sf)]) |>
  st_drop_geometry() |>
  transmute(ZIP_CODE = zip5(STD_ZIP5), PM25)

fig1b <- ggplot(left_join(zip_sf_ll, zip_pm_example, by = "ZIP_CODE")) +
  geom_sf(aes(fill = PM25)) +
  scale_fill_viridis_c(option = "plasma", name = "PM2.5", limits = c(0, 100)) +
  coord_sf(xlim = bay_bbox[c("xmin", "xmax")], ylim = bay_bbox[c("ymin", "ymax")]) +
  ggtitle("B. Output: ZIP codes assigned PM2.5") +
  theme_void()
save_fig(fig1b, "Figure1b.png", 4, 7)


## ---- 9. Summary statistics and session information -------------------------

bind_rows(stats) |>
  write_csv(file.path(paths$output_dir, "summary_statistics.csv"))

writeLines(capture.output(sessionInfo()),
           file.path(paths$output_dir, "sessionInfo_exposure_characterization.txt"))

message("Done. Outputs written to ", normalizePath(paths$output_dir))
