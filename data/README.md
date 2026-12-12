# Data

No data files are tracked in this repository. Set the location of each input in `config/paths.yml`.

| Input | Description | Access |
|---|---|---|
| Grid snapshot (Figure 1) | One hourly grid file, used only for grid point locations in Figure 1 | Subset of the gridded product |
| Model grid | Grid-cell centres of the gridded product in UTM zone 10N (`hrrr_grid_csv`) | Provided with the gridded product |
| Hourly gridded PM2.5 | 3 km × 3 km hourly PM2.5 for California, 2018–2023; HRRR-Smoke with AQS and PurpleAir observations assimilated (GSI 3D-Var) | White et al. (2026); available from the authors on reasonable request |
| ZIP code population-weighted centroids | HUD USPS ZIP code population-weighted centroids, California subset (`hud_centroids_csv`: STD_ZIP5, LATITUDE, LONGITUDE) | U.S. Department of Housing and Urban Development (public) |
| ZIP code boundaries | Esri USA ZIP Code Areas polygons (`esri_zip_polygons`, `zip_shapefile`): define the 1,778 California ZIP codes, the geometric centroids for 233 of them, and the maps | Esri (licensed; not redistributable) |
| Air basin boundaries | California air basins | California Air Resources Board (public) |
| Maximum temperature | Daily ZIP code maximum temperature, 1999–2022 (`temperature_rdata`); the health analysis covers 2018–2022 | Benmarhnia Lab, UC San Diego |
| Specific humidity | gridMET daily specific humidity, `sph_<year>.nc` (`gridmet_dir`) | Climatology Lab, UC Merced (public) |
| ZIP code points and polygons for covariates | HUD ZIP code population-weighted centroids and Esri USA ZIP Code Areas, saved from ArcGIS Online (`zip_popweighted_centroids_geojson`, `esri_zip_geojson`) | HUD (public); Esri |
| Holidays | Computed in `code/05_health_data_prep/03-tidy_analytical-dataset.R` (New Year's Day, Memorial Day, Independence Day, Labor Day, Thanksgiving, Christmas) | — |
| Aguilera et al. daily PM2.5 | Statewide daily total PM2.5, 2006–2020 (`aguilera_csv`) | Aguilera et al. (2023); Harvard Dataverse, https://doi.org/10.7910/DVN/CICODO |
| Childs et al. daily smoke PM2.5 | Daily wildfire-attributable PM2.5, ZIP code level, 2006–2020 (`childs_csv`) | Childs et al. (2022); https://www.stanfordecholab.com/wildfire_smoke, also https://doi.org/10.7910/DVN/DJVMTV |
| Health outcomes | HCAI emergency department visits and hospitalizations, 2018–2022 (non-public extracts, `hcai_dir`) | HCAI, under a data use agreement; **confidential; never commit** |

## Expected local layout

```
data/
  raw/         original downloads (not tracked)
  processed/   intermediate files (not tracked)
outputs/       model results, figures, tables (not tracked)
```

Health outcome data and any file derived from them at the ZIP code-day level must stay inside the approved secure environment and must never be added to this repository.
