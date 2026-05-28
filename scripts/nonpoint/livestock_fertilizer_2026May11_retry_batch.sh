#!/bin/bash
#SBATCH --job-name=LiveFert_Retry
#SBATCH --partition=kamiak
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/livestock_fertilizer_2026May11_retry_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/livestock_fertilizer_2026May11_retry_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=200G
#SBATCH --time=02:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/nonpoint

echo "===== [1/2] LIVESTOCK ====="
date
tcsh ./Monthly_livestock_AIRPACT_2026May11_singleday.csh
echo "[1/2 livestock exit: $?]"
date

echo
echo "===== [2/2] FERTILIZER ====="
date
tcsh ./Monthly_fertilizer_AIRPACT_2026May11_singleday.csh
echo "[2/2 fertilizer exit: $?]"
date

echo
echo "===== RETRY COMPLETE ====="
date
