# 05 Health data preparation

R scripts (A. V. Nguyen). The health analysis covers 2018–2022.

**Scripts 01 and 03 read HCAI records and run only inside the approved HCAI secure environment. Nothing they write may leave it.** Run 01 and 03 in the same R session: 03 uses the visit-count tables that 01 creates.

| Script | What it does |
|---|---|
| `01-tidy_hcai-extraction.R` | Reads HCAI emergency department and hospitalization extracts, flags visits by principal diagnosis (respiratory, asthma, COPD and other outcome groups), and counts visits per patient ZIP code and date |
| `02a-tidy_zip-centroids.R` | California ZIP code polygons (Esri USA ZIP Code Areas) and one point per ZIP code: the HUD population-weighted centroid if it lies inside the ZIP code's own polygon, otherwise the polygon's geometric centroid |
| `02b-tidy_gridmet.R` | Daily specific humidity (gridMET) at each ZIP code point |
| `02c-tidy_air-basin-assignment.R` | Assigns each ZIP code to the CARB air basin covering the largest share of its area |
| `03-tidy_analytical-dataset.R` | Links visit counts to the ZIP code-day PM2.5 metrics, maximum temperature, specific humidity, a holiday indicator and the air basin; defines strata (ZIP code × year × month × day of week); writes exposure summary tables |

The PM2.5 input, `pm_daily_metrics-2018_2023.rds`, holds the ZIP code-day metrics created from the White et al. hourly gridded product by `code/01_exposure_processing` and `code/02_exposure_metrics` (the yearly `zipcode_daily_metrics_<year>_var.csv` files, combined into one table).
