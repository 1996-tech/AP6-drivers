#!/bin/bash
#SBATCH --job-name=Nonroad_May11_test
#SBATCH --partition=kamiak
#SBATCH --output=../../logs/nonroad_2026May11_singleday_%j.log
#SBATCH --error=../../logs/nonroad_2026May11_singleday_%j.err
#SBATCH --time=04:00:00
#SBATCH --nodes=1
#SBATCH --cpus-per-task=64
#SBATCH --mem=200G
module load intel/25.0
module load anaconda3
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
cd /weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/nonpoint
export OMP_NUM_THREADS=20
echo "Job started: $(date)"
echo "Processing nonroad - May 11 2026 SINGLE DAY TEST"
./Annual_nonroad_AIRPACT_2026May11_singleday.csh
echo "Job completed: $(date)"
