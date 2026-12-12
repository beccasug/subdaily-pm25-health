# 06 Health models

R scripts (A. V. Nguyen). Both expect the analytical dataset from `05_health_data_prep/03-tidy_analytical-dataset.R` to be loaded as `data`. **They run only inside the approved HCAI secure environment; only aggregate estimates may leave it.**

Time-stratified case-crossover design fit as conditional quasi-Poisson regression (`gnm`, strata eliminated), adjusted for maximum temperature, a holiday indicator and specific humidity. Outcome: daily ZIP code counts of asthma- and COPD-related visits (`all_resp`), 2018–2022.

| Script | Models | Manuscript |
|---|---|---|
| `04a-models_transformed-aqi.R` | Hours per day in each AQI category (IRRs per 1–24 hours) and daily AQI category indicators | Figure 7, Table S3; Figure S7 with the air-basin lines enabled |
| `04b-models_untransformed.R` | 24-hour mean and 1-, 2-, 4-, 8-hour maxima, per 10 µg/m³ | Figure 6, Table S2; Figure S6 with the air-basin filter enabled |

Sensitivity analyses use the alternative model formulas written as comments in `04b-models_untransformed.R`:

- within-day variability: interaction of the exposure with the within-day SD (`PM_daily_sd`, from `code/02_exposure_metrics/02_daily_variability.py`)
- sub-daily maxima adjusted for the daily mean (Figure S9, Table S4)

Air basin-stratified models (Figures S6 and S7) use the `Air_Basin` lines written as comments in each script.

Not included here:

- Per-98th-percentile estimates use the same method as the per-10 µg/m³ estimates in `04b-models_untransformed.R`, with each metric scaled by its 98th percentile instead of 10 µg/m³.
- The qAIC comparison (Table S4) was computed separately from these scripts.
