#!/bin/bash
#SBATCH --job-name=cmvc1c2_retry
#SBATCH --partition=kamiak
#SBATCH --output=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/cmvc1c2_3day_retry_%j.log
#SBATCH --error=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs/cmvc1c2_3day_retry_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=100G
#SBATCH --time=03:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp

export BASE_YEAR=2022
export RUN_MONTHS=5
export EPI_STDATE_TIME="2022-05-11 08:00:00.0"
export EPI_ENDATE_TIME="2022-05-13 23:59:00.0"
export RUN_DATE_D1=20220511
export RUN_DATE_D2=20220512
export RUN_DATE_D3=20220513
export MRGDATE_FILES=/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/smoke5.1/scripts/smk_dates/2022/smk_merge_dates_202205_3day_11to13.txt

cd /data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/point

echo "===== [1/2] CMVC1C2 ONETIME ====="
date
tcsh ./Annual_cmv_c1c2_12_onetime_AIRPACT_3day.csh
ONETIME_EXIT=$?
echo "[onetime exit: $ONETIME_EXIT]"
date

if [ $ONETIME_EXIT -ne 0 ]; then
    echo "ERROR: onetime failed, aborting"
    exit 1
fi

echo
echo "===== [2/2] CMVC1C2 DAILY ====="
date
tcsh ./Annual_cmv_c1c2_12_daily_AIRPACT_3day.csh
echo "[daily exit: $?]"
date
echo "===== DONE ====="
