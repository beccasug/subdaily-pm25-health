"""
Exposure pipeline, step 2: hourly gridded PM2.5 -> hourly ZIP code PM2.5.

For each hourly file of the assimilated gridded product (White et al.), the
surface PM2.5 field (PM2_5_DRY, lowest model level) is averaged over the grid
cells matched to each ZIP code in step 1, weighting each cell by the inverse
of its distance to the ZIP code centroid:

    PM_zip = sum(w_i * PM_i) / sum(w_i),   w_i = 1 / distance_i

Timestamps are taken from the file names (wrf_inout_..._YYYYMMDDHH) as they
are; no time-zone conversion is applied. Hours with no model file have no rows.

Inputs (config/paths.yml)
    gridded_pm25_dir   folder with one sub-folder per year of wrf_inout* NetCDF files
    zip_grid_map_file  output of step 1
Output
    zip_hourly_dir/zipcode_pm_averages_<year>.csv   (zipcode, PM, datetime)

Usage (from the repository root)
    python code/01_exposure_processing/02_grid_to_zip_hourly.py --year 2018
"""

import argparse
import os

import numpy as np
import pandas as pd
import xarray as xr
import yaml
from scipy.sparse import csr_matrix


def load_paths(cfg="config/paths.yml"):
    if not os.path.exists(cfg):
        raise SystemExit("Copy config/paths.example.yml to config/paths.yml and run from the repository root.")
    with open(cfg) as f:
        return yaml.safe_load(f)


def idw_matrix(grid_map, n_grid):
    """Sparse (ZIP code x grid cell) matrix of normalised inverse-distance weights."""
    zips = list(dict.fromkeys(grid_map["zipcode"]))          # keep file order
    row = grid_map["zipcode"].map({z: i for i, z in enumerate(zips)}).values
    w = 1.0 / grid_map["distance_m"].values
    w = w / pd.Series(w).groupby(row).transform("sum").values
    return zips, csr_matrix((w, (row, grid_map["grid_index"].values)), shape=(len(zips), n_grid))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--year", type=int, required=True)
    year = ap.parse_args().year
    paths = load_paths()

    nc_dir = os.path.join(paths["gridded_pm25_dir"], str(year))
    out_dir = paths["zip_hourly_dir"]
    os.makedirs(out_dir, exist_ok=True)
    out_file = os.path.join(out_dir, f"zipcode_pm_averages_{year}.csv")

    grid_map = pd.read_csv(paths["zip_grid_map_file"], dtype={"zipcode": str})
    files = sorted(f for f in os.listdir(nc_dir) if f.startswith("wrf_inout"))
    print(f"{year}: {len(files)} model files, {grid_map['zipcode'].nunique()} ZIP codes")

    zips, W = None, None
    results, skipped = [], []
    for fname in files:
        dt = pd.to_datetime(fname.split("_")[-1].split(".")[0], format="%Y%m%d%H")
        if dt.year != year:
            continue
        try:
            with xr.open_dataset(os.path.join(nc_dir, fname)) as ds:
                pm = ds["PM2_5_DRY"].isel(bottom_top=0).isel(Time=0).values.ravel()
        except Exception as e:  # unreadable file: skipped, as in the original run
            skipped.append(fname)
            print(f"Error reading {fname}: {e}")
            continue
        if W is None:
            zips, W = idw_matrix(grid_map, pm.size)
        results.append(pd.DataFrame({"zipcode": zips, "PM": W @ pm, "datetime": dt}))

    out = pd.concat(results, ignore_index=True)
    out.to_csv(out_file, index=False)
    print(f"Wrote {len(out):,} rows ({len(results)} hours) to {out_file}; {len(skipped)} files skipped")


if __name__ == "__main__":
    main()
