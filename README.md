# Sub-daily PM2.5 exposure and respiratory health in California

Code for: Sugrue RA, Nguyen AV, White SR, Mendelson J, Balmes J, De La Rosa R, Chow FK, Thakur N. *Sub-daily fine particulate matter exposure improves characterization of respiratory health risk.* Journal, year. DOI: to be added.

Archived release: https://doi.org/10.5281/zenodo.25112555

## Contents

| Folder | Description | Manuscript |
|---|---|---|
| `code/01_exposure_processing` | Hourly gridded PM2.5 to hourly ZIP code PM2.5 (Python) | Methods |
| `code/02_exposure_metrics` | ZIP code-day mean, 1-, 2-, 4-, 8-hour maxima, within-day SD, hours per AQI category (Python) | Methods |
| `code/03_exposure_characterization` | Exposure statistics and figures (R) | Figures 1–5, S1–S5, S8; Table S1 |
| `code/04_dataset_comparison` | Comparison with Aguilera et al. and Childs et al. (Python) | Methods |
| `code/05_health_data_prep` | Health outcome counts, covariates and analytical dataset (R) | Methods |
| `code/06_health_models` | Case-crossover models (R) | Figures 6, 7, S6, S7, S9; Tables S2–S4 |
| `code/07_figures_tables` | Health figures (R) | Figures 6, 7, S6, S7, S9 |
| `tools` | Builds Supplementary Data 1–6 from the figure source data | Supplementary Data |

Run the scripts in numbered order. File paths are set in `config/paths.yml` (copy `config/paths.example.yml`). `code/run_exposure_pipeline.sh` runs the exposure steps end to end.

Notes on the health analysis:

- Sensitivity analyses (within-day SD interaction; sub-daily maxima adjusted for the daily mean) and air basin-stratified models use the alternative lines written as comments in `code/06_health_models`.
- Estimates per 98th percentile use the same method as those per 10 µg/m³, with each metric scaled by its 98th percentile instead (scaling code not included).
- Model AIC (Table S4) is reported by `04b-models_untransformed.R`.
- The PM2.5 input to the health analysis is the ZIP code-day metrics from `code/02_exposure_metrics`, combined into one file (`pm_daily_metrics-2018_2023.rds`).

## Data

No data are included.

| Data | Source |
|---|---|
| Hourly 3 km PM2.5, California, 2018–2023 | White et al. (2026); available from the authors on request |
| ZIP code population-weighted centroids | U.S. Department of Housing and Urban Development |
| ZIP code boundaries | Esri USA ZIP Code Areas |
| Maximum temperature | Benmarhnia Lab, UC San Diego |
| Specific humidity | gridMET, https://www.climatologylab.org/gridmet.html |
| Air basins | California Air Resources Board |
| Daily PM2.5 (comparison) | Aguilera et al. (2023), https://doi.org/10.7910/DVN/CICODO |
| Daily smoke PM2.5 (comparison) | Childs et al. (2022), https://www.stanfordecholab.com/wildfire_smoke |
| Emergency department visits and hospitalizations, 2018–2022 | California Department of Health Care Access and Information (HCAI), under a data use agreement |

HCAI data are confidential. The health scripts (`code/05_*` to `code/07_*`) run only in the approved secure environment.

## Software

Python 3.12 (`environment/requirements-python.txt`); R 4.5.2 for the exposure figures (`environment/R_sessionInfo_exposure.txt`) and R 4.4.3 for the health analysis.

## License and contact

MIT License. Rebecca A. Sugrue, University of California, San Francisco, rebecca.sugrue@ucsf.edu
