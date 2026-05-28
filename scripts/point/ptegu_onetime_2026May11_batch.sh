#!/bin/bash
#SBATCH --job-name=PtEguOnetime
#SBATCH --partition=kamiak
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/ptegu_onetime_2026May11_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/ptegu_onetime_2026May11_%j.err
#SBATCH --cpus-per-task=10
#SBATCH --mem=50G
#SBATCH --time=01:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
export OMP_NUM_THREADS=10
export FI_PROVIDER=tcp

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/point

echo "===== PTEGU ONETIME (May 11 2026, nonCEMS) ====="
date
tcsh ./Annual_ptegu_onetime_AIRPACT_2026May11_nonCEMS.csh
echo "[onetime exit: $?]"
date
echo "===== DONE ====="
