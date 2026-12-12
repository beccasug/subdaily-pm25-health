"""
Dataset comparison: ZIP code-day mean PM2.5 from this product vs two
independently developed daily datasets (Methods).

    Aguilera et al. (2023)   total daily PM2.5
    Childs et al. (2022)     wildfire-attributable daily PM2.5; compared on the
                             ZIP code-days identified as smoke-affected in that
                             study, i.e. the ZIP code-days its files list (they
                             omit days without smoke)

Comparisons cover 2018-2020, the years the datasets share. ZIP code-days with
a value above 500 ug/m3 in either dataset are excluded as outliers. For each
comparison the script reports the number of ZIP code-days, R2 of the linear
regression of the comparison dataset on this product, the regression slope and
intercept, the mean difference (this product minus the other) and the RMSE.

Inputs (config/paths.yml)
    zip_daily_dir/zipcode_daily_metrics_<year>.csv    this product (code/02_exposure_metrics)
    aguilera_csv, childs_csv    ZIP code-day tables (one row per ZIP code and date)
    aguilera_columns, childs_columns    names of the ZIP code, date and PM2.5 columns
Output
    output_dir/dataset_comparison.csv

Usage (from the repository root)
    python code/04_dataset_comparison/01_compare_daily_datasets.py
"""

import os

import numpy as np
import pandas as pd
import yaml

YEARS = range(2018, 2021)
MAX_PM = 500.0


def load_paths(cfg="config/paths.yml"):
    if not os.path.exists(cfg):
        raise SystemExit("Copy config/paths.example.yml to config/paths.yml and run from the repository root.")
    with open(cfg) as f:
        return yaml.safe_load(f)


def zip5(series):
    return series.astype(str).str.strip().str.replace(r"\.0$", "", regex=True).str.zfill(5)


def this_product(paths):
    d = pd.concat([pd.read_csv(os.path.join(paths["zip_daily_dir"], f"zipcode_daily_metrics_{y}.csv"),
                               usecols=["zipcode", "date", "PM_daily_avg"]) for y in YEARS])
    return pd.DataFrame({"zip": zip5(d["zipcode"]), "date": pd.to_datetime(d["date"]),
                         "pm_this": d["PM_daily_avg"]})


def parse_dates(series):
    """Dates written as YYYY-MM-DD or as YYYYMMDD numbers (as in Childs et al.)."""
    s = series.astype(str).str.strip().str.replace(r"\.0$", "", regex=True)
    if s.str.fullmatch(r"\d{8}").all():
        return pd.to_datetime(s, format="%Y%m%d")
    return pd.to_datetime(s)


def other_dataset(path, cols):
    if path.endswith(".rds"):
        raise SystemExit(f"{path}: save the .rds table as .csv first (R: write.csv(readRDS(f), 'file.csv'))")
    d = pd.read_csv(path, usecols=[cols["zip"], cols["date"], cols["pm"]])
    d = pd.DataFrame({"zip": zip5(d[cols["zip"]]), "date": parse_dates(d[cols["date"]]),
                      "pm_other": pd.to_numeric(d[cols["pm"]], errors="coerce")})
    d = d[d["date"].dt.year.isin(YEARS)]
    return d.groupby(["zip", "date"], as_index=False)["pm_other"].mean()


def compare(ours, other, name):
    m = ours.merge(other, on=["zip", "date"], how="inner").dropna()
    m = m[(m["pm_this"] <= MAX_PM) & (m["pm_other"] <= MAX_PM)]
    slope, intercept = np.polyfit(m["pm_this"], m["pm_other"], 1)
    diff = m["pm_this"] - m["pm_other"]
    return {"comparison": name, "zip_code_days": len(m), "zip_codes": m["zip"].nunique(),
            "r2": np.corrcoef(m["pm_this"], m["pm_other"])[0, 1] ** 2,
            "slope": slope, "intercept": intercept,
            "mean_this": m["pm_this"].mean(), "mean_other": m["pm_other"].mean(),
            "mean_difference": diff.mean(), "rmse": float(np.sqrt((diff ** 2).mean()))}


def main():
    paths = load_paths()
    ours = this_product(paths)
    results = [
        compare(ours, other_dataset(paths["aguilera_csv"], paths["aguilera_columns"]),
                "Aguilera et al. (2023), total PM2.5"),
        compare(ours, other_dataset(paths["childs_csv"], paths["childs_columns"]),
                "Childs et al. (2022), smoke PM2.5, smoke-affected ZIP code-days"),
    ]
    out = pd.DataFrame(results)
    os.makedirs(paths["output_dir"], exist_ok=True)
    out.to_csv(os.path.join(paths["output_dir"], "dataset_comparison.csv"), index=False)
    print(out.round(3).to_string(index=False))


if __name__ == "__main__":
    main()
