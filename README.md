# Sub-daily PM2.5 exposure and respiratory health in California

Code for:

> Sugrue RA, Nguyen AV, White SR, Mendelson J, Balmes J, De La Rosa R, Chow FK, Thakur N.
> **Sub-daily fine particulate matter exposure improves characterization of respiratory health risk.**
> *Journal*, year. DOI: _to be added_

Archived release: [![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.XXXXXXX.svg)](https://doi.org/10.5281/zenodo.XXXXXXX)

## Overview

The analysis has two components that share the same hourly exposure fields:

1. **Exposure characterization.** Hourly 3 km × 3 km PM2.5 estimates for California (2018–2023; White et al.) are assigned to ZIP code population-weighted centroids by inverse-distance weighting. For each ZIP code and local calendar day, daily means and 1-, 2-, 4- and 8-hour rolling maxima are computed and assigned to EPA (2024) AQI categories.
2. **Health analysis.** ZIP code-day exposures are linked to asthma- and COPD-related hospitalizations and emergency department visits (HCAI, 2018–2022) using a time-stratified case-crossover design fit with quasi-Poisson conditional regression (`gnm`).

## Repository structure

```
code/
  01_exposure_processing/       gridded PM2.5 -> hourly ZIP code PM2.5 (Python)
  02_exposure_metrics/          daily mean, 1/2/4/8-h maxima, within-day SD, AQI hour counts (Python)
  03_exposure_characterization/ statewide summaries, ratios, regressions, AQI reclassification, exposure figures (R)
  04_dataset_comparison/        comparison with Aguilera et al. and Childs et al.
  05_health_data_prep/          HCAI ZIP-day counts, covariates, air basins, case-crossover strata (R)
  06_health_models/             quasi-Poisson case-crossover models (R)
  07_figures_tables/            health figures and tables
  run_exposure_pipeline.sh      runs the exposure pipeline end to end
config/                         path configuration (copy paths.example.yml -> paths.yml)
data/                           not tracked; see data/README.md
environment/                    Python and R environment specifications
tools/                          pre-publication check; Supplementary Data builder
```

Scripts are numbered in the order they should be run. The Python scripts in `01_` and `02_` produce the hourly and daily ZIP code files that the R scripts read.

## Manuscript item → script map

| Manuscript item | Content | Script(s) |
|---|---|---|
| Methods: ZIP code conversion | Population-weighted centroids (geometric for 233 ZIP codes); inverse-distance weighting of grid cells within 3 km | `01_exposure_processing/01_build_zip_grid_map.py`, `02_grid_to_zip_hourly.py` |
| Methods: sub-daily metrics | Daily mean, 1/2/4/8-h rolling maxima within each day, hours per AQI range | `02_exposure_metrics/01_daily_metrics.py` |
| Methods: within-day SD sensitivity analysis | Within-day SD of hourly PM2.5 | `02_exposure_metrics/02_daily_variability.py` |
| Table S1 | 2024 EPA AQI breakpoints for PM2.5 | `03_exposure_characterization/01_exposure_characterization_figures.R` |
| Methods: dataset comparison | R² against Aguilera et al. and Childs et al., 2018–2020 | `04_dataset_comparison/01_compare_daily_datasets.py` |
| Figure 1 | Grid points, ZIP centroids, ZIP-level PM2.5 | `03_exposure_characterization/01_exposure_characterization_figures.R` |
| Figure 2 / Figure S1 | Hourly and daily time series, 3 ZIP codes, Nov 2018 (smoke / no smoke) | `03_exposure_characterization/01_exposure_characterization_figures.R` |
| Figure 3 / Figure S2 / Figure S4 | Maps and scatter plots of daily mean vs. sub-daily maxima; ratios and regressions | `03_exposure_characterization/01_exposure_characterization_figures.R` |
| Figure S3 | Maps for September 2020 and March 2020 | `03_exposure_characterization/01_exposure_characterization_figures.R` |
| Figure 4 | Share of hours in each AQI category, by daily AQI category | `03_exposure_characterization/01_exposure_characterization_figures.R` |
| Figure 5 | Distributions of hourly PM2.5 by daily AQI category | `03_exposure_characterization/01_exposure_characterization_figures.R` |
| Figure S5 | Share of days in each AQI category, by exposure metric | `03_exposure_characterization/01_exposure_characterization_figures.R` |
| Figure S8 | Spearman correlations among ZIP code-day metrics | `03_exposure_characterization/01_exposure_characterization_figures.R` |
| Figure 6 / Table S2 | IRRs per 10 µg/m³ and per 98th percentile, by metric | `06_health_models/04b-models_untransformed.R`, `07_figures_tables/05-visualize_model-results.R` |
| Figure S6 | IRRs by metric, stratified by air basin | `06_health_models/04b-models_untransformed.R`, `07_figures_tables/05-visualize_model-results.R` |
| Figure 7 / Table S3 | IRRs by cumulative hours in each AQI category; daily AQI category IRRs | `06_health_models/04a-models_transformed-aqi.R`, `07_figures_tables/05-visualize_model-results.R` |
| Figure S7 | Cumulative-hours IRRs, stratified by air basin | `06_health_models/04a-models_transformed-aqi.R`, `07_figures_tables/05-visualize_model-results.R` |
| Results: within-day SD interaction | Effect measure modification by within-day SD | `06_health_models/04b-models_untransformed.R` (alternative formula) |
| Figure S9 / Table S4 | Sub-daily metrics adjusted for daily mean; qAIC comparison | `06_health_models/04b-models_untransformed.R` (alternative formula), `07_figures_tables/05-visualize_model-results.R` |

## Data

No data are included in this repository. See [`data/README.md`](data/README.md) for sources and access. Health outcome data are confidential and were obtained from the California Department of Health Care Access and Information (HCAI) under a data use agreement, so the scripts in `05_health_data_prep/` and `06_health_models/` cannot be run without approved HCAI access.

## Running the code

1. Copy `config/paths.example.yml` to `config/paths.yml` and set local paths to the input data.
2. Set up the software environment (see [`environment/README.md`](environment/README.md)).
3. Run the scripts in each `code/` folder in numerical order. The exposure pipeline (Python steps for 2018–2023, then the R figures) runs with:

   ```bash
   bash code/run_exposure_pipeline.sh
   ```

   The health analysis scripts (`code/05_*` to `code/07_*`) run inside the HCAI secure environment.

## Software

- Python 3.12 for the exposure pipeline (see `environment/requirements-python.txt`)
- R 4.5.2 for the exposure figures (see `environment/R_sessionInfo_exposure.txt`) and R 4.4.3 for the health analysis; key packages: `dplyr`, `tidyr`, `purrr`, `data.table`, `sf`, `gnm`, `yaml`

## Citation

If you use this code, please cite the article above and the archived release (see `CITATION.cff`).

## License

MIT License. See [`LICENSE`](LICENSE).

## Contact

Rebecca A. Sugrue, University of California, San Francisco: rebecca.sugrue@ucsf.edu
