#!/bin/bash
#SBATCH --job-name=Merge_May11
#SBATCH --partition=kamiak
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/merge_2026May11_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/merge_2026May11_%j.err
#SBATCH --cpus-per-task=10
#SBATCH --mem=100G
#SBATCH --time=01:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/merge

echo "===== MERGE 2026 May 11 (15 gridded sectors) ====="
date
python3 merge_2026May11.py
echo "[merge exit: $?]"
date
echo "===== DONE ====="
