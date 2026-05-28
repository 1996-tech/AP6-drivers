#!/bin/bash
#SBATCH --job-name=PtFireWild_May11
#SBATCH --partition=kamiak
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/ptfire_wild_2026May11_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/ptfire_wild_2026May11_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=100G
#SBATCH --time=02:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/point

echo "===== [1/2] PTFIRE WILD ONETIME ====="
date
tcsh ./Annual_ptfire_wild_onetime_AIRPACT_2026May11.csh
echo "[1/2 onetime exit: $?]"
date

echo
echo "===== [2/2] PTFIRE WILD DAILY ====="
date
tcsh ./Annual_ptfire_wild_daily_AIRPACT_2026May11.csh
echo "[2/2 daily exit: $?]"
date

echo
echo "===== DONE ====="
date
