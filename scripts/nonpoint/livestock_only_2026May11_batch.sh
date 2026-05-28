#!/bin/bash
#SBATCH --job-name=LivestockOnly
#SBATCH --partition=kamiak
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/livestock_only_2026May11_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/livestock_only_2026May11_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=200G
#SBATCH --time=01:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/nonpoint

echo "===== LIVESTOCK MAY 11 2026 (with yr2026 daily CSVs) ====="
date
tcsh ./Monthly_livestock_AIRPACT_2026May11_singleday.csh
echo "[livestock exit: $?]"
date
echo "===== DONE ====="
