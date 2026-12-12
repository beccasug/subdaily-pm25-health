# 01 Exposure processing

Converts the hourly 3 km gridded PM2.5 product (White et al.) to hourly ZIP code-level PM2.5. Python; paths come from `config/paths.yml`. Run from the repository root, or run everything with `bash code/run_exposure_pipeline.sh`.

| Script | What it does | Output |
|---|---|---|
| `01_build_zip_grid_map.py` | Builds one centroid per California ZIP code: the HUD population-weighted centroid where available, otherwise the geometric centroid of the Esri ZIP code polygon (233 of 1,778 ZIP codes). Then lists every grid-cell centre within 3 km of each centroid (2–4 cells per ZIP code) and its distance. | `zip_centroids_file`, `geometric_only_zips_file`, `zip_grid_map_file` |
| `02_grid_to_zip_hourly.py --year YYYY` | For each hourly model file, averages surface PM2.5 (`PM2_5_DRY`, lowest level) over each ZIP code's matched cells with inverse-distance weights (w = 1/distance). | `zipcode_pm_averages_<year>.csv` (zipcode, PM, datetime) |

Notes
- Timestamps are taken from the model file names as they are; no time-zone conversion is applied.
- Hours without a model file have no rows (in 2018, 7,835 of 8,760 hours are present; hour 00 is absent).
- An unreadable model file is reported and skipped.

Checked against the original scripts: identical centroids (all 1,778) and geometric-centroid list (233) from the real inputs; identical ZIP code-to-grid map and hourly values (to 1e-15) on test grids and test model files.
