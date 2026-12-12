# 04 Dataset comparison

**`01_compare_daily_datasets.py`** (Python) compares ZIP code-day mean PM2.5 from this product with two independently developed daily datasets (Methods):

| Comparison | ZIP code-days compared |
|---|---|
| Aguilera et al. (2023), total daily PM2.5 | All shared ZIP code-days, 2018–2020 |
| Childs et al. (2022), wildfire-attributable daily PM2.5 | ZIP code-days identified as smoke-affected in that study (the days its files list), 2018–2020 |

ZIP code-days above 500 µg/m³ in either dataset are excluded as outliers. For each comparison the script reports R² of the linear regression, the slope and intercept, the mean difference and the RMSE, written to `output_dir/dataset_comparison.csv`.

Both comparison datasets are read as ZIP code-day tables (`aguilera_csv`, `childs_csv` in `config/paths.yml`); set the names of their ZIP code, date and PM2.5 columns in `aguilera_columns` and `childs_columns`.

Where to get the comparison data (public, not included here):

- Aguilera et al. (2023): Harvard Dataverse, https://doi.org/10.7910/DVN/CICODO
- Childs et al. (2022): ZIP code-level daily estimates, https://www.stanfordecholab.com/wildfire_smoke (version 1, also on Harvard Dataverse, https://doi.org/10.7910/DVN/DJVMTV)

```bash
python code/04_dataset_comparison/01_compare_daily_datasets.py
```
