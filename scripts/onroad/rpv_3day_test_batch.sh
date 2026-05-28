#!/bin/bash
#SBATCH --job-name=onroad_RPV_test
#SBATCH --partition=meng
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/onroad_RPV_3day_test_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/onroad_RPV_3day_test_%j.err
#SBATCH --cpus-per-task=64
#SBATCH --mem=400G
#SBATCH --time=03:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
export OMP_NUM_THREADS=64
export FI_PROVIDER=tcp

# TARGET YEAR 2026 (onroad processes natively)
export BASE_YEAR=2026
export RUN_MONTHS=5
export EPI_STDATE_TIME="2026-05-11 08:00:00.0"
export EPI_ENDATE_TIME="2026-05-13 23:59:00.0"
export RUN_DATE_D1=20260511
export RUN_DATE_D2=20260512
export RUN_DATE_D3=20260513
export MRGDATE_FILES=/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/smoke5.1/scripts/smk_dates/2026/smk_merge_dates_202605_3day_11to13.txt
export METMOVES_FILE=/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/ge_dat/onroad/SMOKE_DAILY_2026_AIRPACT_04km_2026131-2026133.ncf

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/onroad

echo "===== ONROAD RPV 3-DAY TEST (2026-05-11 to 13) ====="
date
tcsh ./Monthly_onroad_RPV_v3_AIRPACT_3day.csh
echo "[exit: $?]"
date
echo "===== DONE ====="
