# 03 Exposure characterization

**`01_exposure_characterization_figures.R`** (R) computes the exposure statistics reported in the Results and draws Figures 1–5 and Supplementary Figures S1–S5 and S8. Inputs are set in `config/paths.yml`. Run from the repository root:

```bash
Rscript code/03_exposure_characterization/01_exposure_characterization_figures.R
```

Outputs, in `output_dir`:

- `figures/`: one PNG per figure or panel
- `source_data/`: the data behind each figure (assembled into Supplementary Data 1–4 by `tools/build_supplementary_data.py`)
- `summary_statistics.csv`: every exposure number quoted in the Results
- `hours_outside_daily_category.csv`: share of hours above or below each daily AQI category

The hourly ZIP code panel is large (about 90 million ZIP code-hours); allow 32 GB or more of RAM.

| Section of the script | Manuscript |
|---|---|
| ZIP code averages, ratios and regressions of each maximum on the daily mean | Figure 3, Supplementary Figures S2 and S4, Results |
| Averages for September and March 2020 | Supplementary Figure S3 |
| Share of hours in each AQI category, by daily AQI category | Figure 4 |
| Hourly PM2.5 distributions by daily AQI category | Figure 5 |
| Share of ZIP code-days in each AQI category, by metric | Supplementary Figure S5 |
| Spearman correlations among ZIP code-day metrics | Supplementary Figure S8 |
| Time series for three ZIP codes, November 2018 | Figure 2, Supplementary Figure S1 |
| Grid-to-ZIP code illustration (synthetic values) | Figure 1 |
