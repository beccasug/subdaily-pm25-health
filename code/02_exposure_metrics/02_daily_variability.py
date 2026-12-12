"""
Exposure metrics, step 2: within-day variability of hourly PM2.5.

Adds three columns after PM_daily_avg in the daily metrics file:
    PM_daily_sd     sample standard deviation of the day's hourly values (ddof = 1)
    PM_daily_var    sample variance (ddof = 1)
    PM_daily_range  maximum minus minimum hourly value
PM_daily_sd is the effect modifier in the within-day variability sensitivity
analysis. Days are defined exactly as in 01_daily_metrics.py (day_utils.py), and the script
stops if the recomputed daily mean does not match PM_daily_avg.

Inputs   zip_hourly_dir/zipcode_pm_averages_<year>.csv
         zip_daily_dir/zipcode_daily_metrics_<year>.csv
Output   zip_daily_dir/zipcode_daily_metrics_<year>_var.csv   (originals are not modified)

Usage (from the repository root)
    python code/02_exposure_metrics/02_daily_variability.py --year 2018
"""

import argparse
import os

import pandas as pd
import yaml

from day_utils import load_hourly_year


def load_paths(cfg="config/paths.yml"):
    if not os.path.exists(cfg):
        raise SystemExit("Copy config/paths.example.yml to config/paths.yml and run from the repository root.")
    with open(cfg) as f:
        return yaml.safe_load(f)


def zip_key(series):
    """Match ZIP codes across files whether or not leading zeros were kept."""
    return series.astype(str).str.strip().str.replace(r"\.0$", "", regex=True).str.zfill(5)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--year", type=int, required=True)
    year = ap.parse_args().year
    paths = load_paths()

    daily_file = os.path.join(paths["zip_daily_dir"], f"zipcode_daily_metrics_{year}.csv")
    out_file = os.path.join(paths["zip_daily_dir"], f"zipcode_daily_metrics_{year}_var.csv")

    hourly = load_hourly_year(paths["zip_hourly_dir"], year)
    hourly["date"] = hourly["datetime"].dt.strftime("%Y-%m-%d")

    var = (hourly.groupby(["zipcode", "date"], sort=False)["PM"]
           .agg(PM_daily_avg_check="mean", PM_daily_sd="std", PM_daily_var="var",
                PM_min="min", PM_max="max")
           .reset_index())
    var["PM_daily_range"] = var["PM_max"] - var["PM_min"]
    var["_zip"] = zip_key(var["zipcode"])
    var["_date"] = var["date"].astype(str)

    daily = pd.read_csv(daily_file)
    daily["_zip"] = zip_key(daily["zipcode"])
    daily["_date"] = pd.to_datetime(daily["date"]).dt.strftime("%Y-%m-%d")

    new_cols = ["PM_daily_sd", "PM_daily_var", "PM_daily_range"]
    merged = daily.merge(var[["_zip", "_date", "PM_daily_avg_check"] + new_cols],
                         on=["_zip", "_date"], how="left", validate="one_to_one")

    unmatched = int(merged["PM_daily_avg_check"].isna().sum())
    if unmatched:
        raise SystemExit(f"{unmatched} daily rows have no matching hourly data")
    max_diff = float((merged["PM_daily_avg"] - merged["PM_daily_avg_check"]).abs().max())
    if max_diff > 1e-6:
        raise SystemExit(f"Recomputed daily mean differs from PM_daily_avg (max difference {max_diff:.3g})")
    print(f"{year}: daily means match (max difference {max_diff:.2g}); "
          f"{int(merged['PM_daily_sd'].isna().sum())} days with a single hour (SD undefined)")

    cols = list(daily.columns.drop(["_zip", "_date"]))
    at = cols.index("PM_daily_avg") + 1
    merged[cols[:at] + new_cols + cols[at:]].to_csv(out_file, index=False)
    print(f"Wrote {len(merged):,} rows to {out_file}")


if __name__ == "__main__":
    main()
