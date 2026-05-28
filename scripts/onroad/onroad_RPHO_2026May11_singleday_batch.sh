#!/bin/bash
#SBATCH --job-name=RPHO_May11_2026
#SBATCH --partition=kamiak
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/onroad_RPHO_2026May11_singleday_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/onroad_RPHO_2026May11_singleday_%j.err
#SBATCH --time=04:00:00
#SBATCH --nodes=1
#SBATCH --cpus-per-task=20
#SBATCH --mem=200G

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/onroad

echo "Started: $(date)"
tcsh ./Monthly_onroad_RPHO_AIRPACT_2026May11_singleday.csh
echo "Completed: $(date)"
