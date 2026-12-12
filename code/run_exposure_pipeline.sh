#!/usr/bin/env bash
# Exposure pipeline, 2018-2023: gridded PM2.5 -> ZIP code-day metrics -> figures.
# Run from the repository root after creating config/paths.yml:
#     bash code/run_exposure_pipeline.sh
# or submit to a SLURM cluster (edit the account and partition first):
#     sbatch code/run_exposure_pipeline.sh
# The analysis was run on the Savio cluster (UC Berkeley) as one job per year
# for steps 2-4; each year takes a few hours.
#
#SBATCH --job-name=subdaily_exposure
#SBATCH --account=YOUR_ACCOUNT
#SBATCH --partition=YOUR_PARTITION
#SBATCH --nodes=1
#SBATCH --cpus-per-task=10
#SBATCH --time=48:00:00

set -euo pipefail

YEARS=(2018 2019 2020 2021 2022 2023)

echo "Step 1: ZIP code centroids and ZIP code -> grid map"
python -u code/01_exposure_processing/01_build_zip_grid_map.py

for YEAR in "${YEARS[@]}"; do
    echo "Year ${YEAR}"
    python -u code/01_exposure_processing/02_grid_to_zip_hourly.py --year "${YEAR}"  # hourly ZIP code PM2.5
    python -u code/02_exposure_metrics/01_daily_metrics.py --year "${YEAR}"           # ZIP code-day metrics
    python -u code/02_exposure_metrics/02_daily_variability.py --year "${YEAR}"       # within-day SD
done

echo "Exposure characterization statistics and figures"
Rscript code/03_exposure_characterization/01_exposure_characterization_figures.R
