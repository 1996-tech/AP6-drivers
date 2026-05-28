#!/bin/bash
#SBATCH --job-name=Nonpt_2022_TEST
#SBATCH --partition=kamiak
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/nonpt_2022May11_test_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/nonpt_2022May11_test_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=100G
#SBATCH --time=01:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/nonpoint

echo "===== NONPT 2022-05-11 TEST (process natively at 2022) ====="
date
tcsh ./Annual_nonpt_AIRPACT_2022May11_singleday.csh
echo "[exit: $?]"
date
echo "===== DONE ====="
