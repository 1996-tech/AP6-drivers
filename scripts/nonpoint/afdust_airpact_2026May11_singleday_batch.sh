#!/bin/bash
#SBATCH --job-name=AFDUST_May11_test
#SBATCH --partition=kamiak
#SBATCH --output=../../logs/afdust_2026May11_singleday_%j.log
#SBATCH --error=../../logs/afdust_2026May11_singleday_%j.err
#SBATCH --time=04:00:00
#SBATCH --nodes=1
#SBATCH --cpus-per-task=20
#SBATCH --mem=50G
module load intel/25.0
module load anaconda3
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
cd /weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/nonpoint
export OMP_NUM_THREADS=20
echo "Job started: $(date)"
echo "Processing AFDUST - May 11 2026 SINGLE DAY TEST (hybrid SRGDESC)"
./Daily_afdust_AIRPACT_2026May11_singleday.csh
echo "Job completed: $(date)"
