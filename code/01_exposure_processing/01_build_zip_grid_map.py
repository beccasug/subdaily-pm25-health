"""
Exposure pipeline, step 1: ZIP code centroids and the ZIP code -> grid map.

1. ZIP code centroids
   HUD population-weighted ZIP code centroids (California subset) are used
   wherever they exist. For every other California polygon in the Esri USA
   ZIP Code Areas layer, the polygon's geometric centroid is used instead
   (233 of 1,778 ZIP codes).

2. ZIP code -> grid map
   For each centroid, every 3 km grid-cell centre lying within 3 km of the
   centroid (Euclidean distance in UTM zone 10N, EPSG:32610) is recorded with
   its distance. Each ZIP code is matched to 2-4 grid cells. Step 2 averages
   those cells with inverse-distance weights.

Inputs (config/paths.yml)
    hud_centroids_csv   HUD ZIP code population-weighted centroids for California
                        (STD_ZIP5, LATITUDE, LONGITUDE). Rebuild from the national
                        HUD layer with --hud-shapefile if needed.
    esri_zip_polygons   Esri USA ZIP Code Areas polygons (fields ZIP_CODE, STATE)
    hrrr_grid_csv       Grid-cell centres of the gridded PM2.5 product in UTM
                        (columns model_utmx, model_utmy; first line is a comment).
                        Row order = order of the flattened PM2_5_DRY field.

Outputs
    zip_centroids_file        STD_ZIP5, LATITUDE, LONGITUDE (WGS84)
    geometric_only_zips_file  ZIP codes that use a geometric centroid
    zip_grid_map_file         zipcode, grid_index, distance_m

Usage (from the repository root)
    python code/01_exposure_processing/01_build_zip_grid_map.py
    python code/01_exposure_processing/01_build_zip_grid_map.py --hud-shapefile /path/to/hud_centroids/
"""

import argparse
import os

import geopandas as gpd
import numpy as np
import pandas as pd
import yaml
from pyproj import Transformer

GRID_DX_M = 3000  # grid spacing; cells whose centres are < 3 km from the centroid are used


def load_paths(cfg="config/paths.yml"):
    if not os.path.exists(cfg):
        raise SystemExit("Copy config/paths.example.yml to config/paths.yml and run from the repository root.")
    with open(cfg) as f:
        return yaml.safe_load(f)


def hud_california_centroids(hud_shapefile, out_csv):
    """Extract California rows from the national HUD population-weighted centroid layer."""
    hud = gpd.read_file(hud_shapefile)
    ca = hud[hud["USPS_ZIP_1"] == "CA"]  # USPS preferred state (field name truncated in the shapefile)
    ca[["STD_ZIP5", "LATITUDE", "LONGITUDE"]].to_csv(out_csv, index=False)
    print(f"Wrote {len(ca)} California HUD centroids to {out_csv}")


def build_centroids(hud_csv, esri_shp):
    """HUD population-weighted centroid where available, else the polygon's geometric centroid."""
    hud = pd.read_csv(hud_csv)
    hud["STD_ZIP5"] = hud["STD_ZIP5"].astype(str).str.zfill(5)
    hud = hud[["STD_ZIP5", "LATITUDE", "LONGITUDE"]].dropna()

    polys = gpd.read_file(esri_shp)
    polys = polys[polys["STATE"] == "CA"].copy()
    if polys.empty:
        raise ValueError("No California polygons after STATE filter; check esri_zip_polygons.")
    if polys.crs is None:
        raise ValueError(f"Missing CRS in {esri_shp}")
    polys["STD_ZIP5"] = polys["ZIP_CODE"].astype(str).str.zfill(5)

    # Geometric centroid of every California polygon, computed in the layer's own CRS
    geo = polys[["STD_ZIP5", "geometry"]].copy()
    geo["geometry"] = geo.geometry.centroid
    geo = geo.to_crs(epsg=4326)
    geo["LATITUDE"] = geo.geometry.y
    geo["LONGITUDE"] = geo.geometry.x
    geo = pd.DataFrame(geo[["STD_ZIP5", "LATITUDE", "LONGITUDE"]]).dropna()

    merged = geo.merge(
        hud.rename(columns={"LATITUDE": "_lat_hud", "LONGITUDE": "_lon_hud"}),
        on="STD_ZIP5", how="left")
    geometric_only = sorted(merged.loc[merged["_lat_hud"].isna(), "STD_ZIP5"])
    merged["LATITUDE"] = merged["_lat_hud"].fillna(merged["LATITUDE"])
    merged["LONGITUDE"] = merged["_lon_hud"].fillna(merged["LONGITUDE"])
    centroids = merged[["STD_ZIP5", "LATITUDE", "LONGITUDE"]].sort_values("STD_ZIP5")

    if centroids["STD_ZIP5"].nunique() != len(polys):
        raise ValueError("Expected one centroid per California polygon.")
    hud_only = sorted(set(hud["STD_ZIP5"]) - set(geo["STD_ZIP5"]))
    if hud_only:
        print(f"Note: {len(hud_only)} HUD ZIP codes are not in the Esri California layer "
              f"and are not used: {hud_only}")
    print(f"{len(centroids)} ZIP codes: {len(centroids) - len(geometric_only)} population-weighted, "
          f"{len(geometric_only)} geometric centroids")
    return centroids, geometric_only


def map_centroids_to_grid(centroids, hrrr_grid_csv):
    """All grid-cell centres within GRID_DX_M of each centroid, with distances (m)."""
    to_utm = Transformer.from_crs(4326, 32610)  # EPSG:4326 axis order is (lat, lon)
    cx, cy = to_utm.transform(centroids["LATITUDE"].values, centroids["LONGITUDE"].values)

    grid = pd.read_csv(hrrr_grid_csv, header=1)
    gx = grid["model_utmx"].values
    gy = grid["model_utmy"].values

    rows = []
    for zipcode, x, y in zip(centroids["STD_ZIP5"], cx, cy):
        d2 = (x - gx) ** 2 + (y - gy) ** 2
        idx = np.flatnonzero(d2 < GRID_DX_M ** 2)
        if idx.size == 0:
            raise ValueError(f"No grid cell within {GRID_DX_M} m of ZIP code {zipcode}")
        for i in idx:
            rows.append((zipcode, int(i), float(np.sqrt(d2[i]))))

    out = pd.DataFrame(rows, columns=["zipcode", "grid_index", "distance_m"])
    if (out["distance_m"] == 0).any():
        raise ValueError("A centroid coincides with a grid-cell centre; inverse-distance weight undefined.")
    counts = out.groupby("zipcode").size().value_counts().sort_index()
    print("Grid cells per ZIP code:", dict(counts))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--hud-shapefile", help="national HUD centroid layer; rebuilds hud_centroids_csv first")
    args = ap.parse_args()
    paths = load_paths()

    if args.hud_shapefile:
        hud_california_centroids(args.hud_shapefile, paths["hud_centroids_csv"])

    centroids, geometric_only = build_centroids(paths["hud_centroids_csv"], paths["esri_zip_polygons"])
    for key in ("zip_centroids_file", "geometric_only_zips_file", "zip_grid_map_file"):
        os.makedirs(os.path.dirname(paths[key]) or ".", exist_ok=True)
    centroids.to_csv(paths["zip_centroids_file"], index=False)
    pd.Series(geometric_only, name="STD_ZIP5").to_csv(paths["geometric_only_zips_file"], index=False)

    grid_map = map_centroids_to_grid(centroids, paths["hrrr_grid_csv"])
    grid_map.to_csv(paths["zip_grid_map_file"], index=False)
    print(f"Wrote {paths['zip_centroids_file']}, {paths['geometric_only_zips_file']}, {paths['zip_grid_map_file']}")


if __name__ == "__main__":
    main()
