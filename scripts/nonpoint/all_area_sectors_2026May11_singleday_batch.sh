#!/bin/bash
#SBATCH --job-name=AreaAll_May11_2026
#SBATCH --partition=kamiak
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/area_all_2026May11_singleday_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/area_all_2026May11_singleday_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=200G
#SBATCH --time=04:00:00

# Setup
module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/nonpoint

# Run each sector sequentially. Continue to next sector even if one fails.
echo "===== STARTING ALL AREA SECTORS ====="
date

echo
echo "===== [1/5] NONPT ====="
date
tcsh ./Annual_nonpt_AIRPACT_2026May11_singleday.csh
echo "[1/5 nonpt exit: $?]"
date

echo
echo "===== [2/5] NP_OILGAS ====="
date
tcsh ./Annual_np_oilgas_AIRPACT_2026May11_singleday.csh
echo "[2/5 np_oilgas exit: $?]"
date

echo
echo "===== [3/5] NP_SOLVENTS ====="
date
tcsh ./Annual_np_solvents_AIRPACT_2026May11_singleday.csh
echo "[3/5 np_solvents exit: $?]"
date

echo
echo "===== [4/5] LIVESTOCK ====="
date
tcsh ./Monthly_livestock_AIRPACT_2026May11_singleday.csh
echo "[4/5 livestock exit: $?]"
date

echo
echo "===== [5/5] FERTILIZER ====="
date
tcsh ./Monthly_fertilizer_AIRPACT_2026May11_singleday.csh
echo "[5/5 fertilizer exit: $?]"
date

echo
echo "===== ALL AREA SECTORS COMPLETE ====="
date
