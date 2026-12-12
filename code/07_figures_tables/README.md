# 07 Figures and tables

Exposure figures (1–5, S1–S5, S8) are drawn by `code/03_exposure_characterization/01_exposure_characterization_figures.R`.

Health figures are drawn by `05-visualize_model-results.R` (A. V. Nguyen) from the model results of `code/06_health_models`:

| Figure / table | Content |
|---|---|
| Figure 6, Table S2 | IRRs per 10 µg/m³ and per 98th percentile, by exposure metric |
| Figure S6 | The same, by air basin |
| Figure 7, Table S3 | IRRs by cumulative hours in each AQI category, with the daily AQI category IRRs |
| Figure S7 | The same, by air basin |
| Figure S9, Table S4 | Sub-daily maxima adjusted for the daily mean; qAIC comparison |

`tools/build_supplementary_data.py` assembles the source data of all figures into Supplementary Data 1–6.
