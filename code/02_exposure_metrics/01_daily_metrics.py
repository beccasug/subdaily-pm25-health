"""
Exposure metrics, step 1: hourly ZIP code PM2.5 -> ZIP code-day metrics.

For each ZIP code and local calendar day (see day_utils.py):
    available_hours        number of hourly rows
    PM_daily_avg           mean of available hours
    max_exceedance_hours   hours with PM2.5 > 35 ug/m3
    PM_max_1hr             maximum hourly value
    PM_max_{2,4,8}hr       maximum 2-, 4- and 8-hour rolling mean within the day,
                           computed over consecutive hourly rows (a window needs
                           2, 4 or 8 rows; a missing hour is not filled, so a
                           window can span it)
    PM_max_{2,4,8}hr_time  local time of the last hour of that window
    AQI_*_hours            hours in each PM2.5 AQI range (see AQI_RANGES below)

Input   zip_hourly_dir/zipcode_pm_averages_<year>.csv and <year+1>.csv   (step 2 of 01_exposure_processing)
Output  zip_daily_dir/zipcode_daily_metrics_<year>.csv

Usage (from the repository root)
    python code/02_exposure_metrics/01_daily_metrics.py --year 2018
"""

import argparse
import os

import pandas as pd
import yaml

from day_utils import load_hourly_year

EXCEEDANCE_THRESHOLD = 35  # ug/m3, 24-hour PM2.5 NAAQS

# Hour counts per AQI range, as computed for the analysis. Column names are
# kept from the original files. Note the two middle names: AQI_unh_hours holds
# the 35.4-55.4 range (Unhealthy for Sensitive Groups) and AQI_unhs_hours holds
# the 55.4-125.4 range (Unhealthy).
#   column            range (ug/m3)             EPA 2024 category
AQI_RANGES = [
    ("AQI_good_hours", None, 9.0),          # Good
    ("AQI_mod_hours", 9.0, 35.4),           # Moderate
    ("AQI_unh_hours", 35.4, 55.4),          # Unhealthy for Sensitive Groups
    ("AQI_unhs_hours", 55.4, 125.4),        # Unhealthy
    ("AQI_vunh_hours", 125.4, 225.4),       # Very Unhealthy
    ("AQI_haz_hours", 225.4, None),         # Hazardous
]   # lower bound inclusive (>=), upper bound exclusive (<)


def load_paths(cfg="config/paths.yml"):
    if not os.path.exists(cfg):
        raise SystemExit("Copy config/paths.example.yml to config/paths.yml and run from the repository root.")
    with open(cfg) as f:
        return yaml.safe_load(f)


def rolling_max(hourly, window):
    """Daily maximum of the `window`-hour rolling mean and the time it ends."""
    col = f"PM_{window}hr_roll"
    hourly[col] = (hourly.groupby(["zipcode", "date"])["PM"]
                   .rolling(window=window, min_periods=window).mean()
                   .reset_index(level=[0, 1], drop=True))
    valid = hourly.dropna(subset=[col])
    best = valid.loc[valid.groupby(["zipcode", "date"])[col].idxmax()].set_index(["zipcode", "date"])
    return (best[[col]].rename(columns={col: f"PM_max_{window}hr"}),
            best[["datetime"]].rename(columns={"datetime": f"PM_max_{window}hr_time"}))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--year", type=int, required=True)
    year = ap.parse_args().year
    paths = load_paths()

    out_dir = paths["zip_daily_dir"]
    os.makedirs(out_dir, exist_ok=True)
    out_file = os.path.join(out_dir, f"zipcode_daily_metrics_{year}.csv")

    hourly = load_hourly_year(paths["zip_hourly_dir"], year)
    hourly["zipcode"] = hourly["zipcode"].astype(str)
    hourly = hourly.sort_values(["zipcode", "date", "datetime_utc"])
    print(f"{year}: {len(hourly):,} hourly rows")

    keys = ["zipcode", "date"]
    grouped = hourly.groupby(keys)

    def count_hours(mask, name):
        return mask.groupby([hourly["zipcode"], hourly["date"]]).sum().rename(name)

    pm = hourly["PM"]
    parts = [
        grouped["PM"].size().rename("available_hours"),
        grouped["PM"].mean().rename("PM_daily_avg"),
        count_hours(pm > EXCEEDANCE_THRESHOLD, "max_exceedance_hours"),
        grouped["PM"].max().rename("PM_max_1hr"),
    ]
    for window in (2, 4, 8):
        parts.extend(rolling_max(hourly, window))
    for name, lo, hi in AQI_RANGES:
        mask = pd.Series(True, index=pm.index)
        if lo is not None:
            mask &= pm >= lo
        if hi is not None:
            mask &= pm < hi
        parts.append(count_hours(mask, name))

    daily = pd.concat(parts, axis=1).reset_index()
    daily.to_csv(out_file, index=False)
    print(f"Wrote {len(daily):,} ZIP code-days to {out_file}")


if __name__ == "__main__":
    main()
