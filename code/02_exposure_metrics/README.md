# 02 Exposure metrics

Builds the ZIP code-day exposure metrics used by the exposure characterization (R) and the health analysis. Python; paths come from `config/paths.yml`.

Days are local calendar days in California (`day_utils.py`). The hourly files carry the model time stamps (UTC), so each year also reads the first hours of the next year's file; days on the daylight-saving changes have 23 or 25 hours.

| Script | What it does | Output |
|---|---|---|
| `01_daily_metrics.py --year YYYY` | For each ZIP code and day: number of hours, daily mean, hours > 35 µg/m³, 1-hour maximum, maximum 2-, 4- and 8-hour rolling means within the day (and when they occur), and hours in each AQI range. | `zipcode_daily_metrics_<year>.csv` |
| `02_daily_variability.py --year YYYY` | Adds the within-day standard deviation, variance and range of hourly values (sensitivity analysis), after checking that the recomputed daily mean matches. | `zipcode_daily_metrics_<year>_var.csv` |

Column definitions

| Column | Definition |
|---|---|
| `available_hours` | Hourly values for the ZIP code-day |
| `PM_daily_avg` | Mean of available hours (µg/m³) |
| `max_exceedance_hours` | Hours with PM2.5 > 35 µg/m³ |
| `PM_max_1hr` | Highest hourly value |
| `PM_max_2hr`, `PM_max_4hr`, `PM_max_8hr` | Highest 2-, 4-, 8-hour rolling mean over consecutive available hours within the day; missing hours are not filled |
| `PM_max_*hr_time` | Local time of the last hour of that window |
| `AQI_good_hours` | Hours < 9.0 µg/m³ |
| `AQI_mod_hours` | Hours ≥ 9.0 and < 35.4 |
| `AQI_unh_hours` | Hours ≥ 35.4 and < 55.4 (Unhealthy for Sensitive Groups) |
| `AQI_unhs_hours` | Hours ≥ 55.4 and < 125.4 (Unhealthy) |
| `AQI_vunh_hours` | Hours ≥ 125.4 and < 225.4 |
| `AQI_haz_hours` | Hours ≥ 225.4 |
| `PM_daily_sd`, `PM_daily_var`, `PM_daily_range` | Sample SD and variance (ddof = 1) and range of hourly values (`_var` file only) |

Note that `AQI_unh_hours` holds the Unhealthy for Sensitive Groups range and `AQI_unhs_hours` the Unhealthy range.
