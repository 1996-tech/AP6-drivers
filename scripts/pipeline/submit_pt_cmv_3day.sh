#!/bin/bash
# Submit Phase 1b only: 5 point/CMV sectors (combined onetime+daily)
# Reuses env vars from main driver

if [ $# -ne 3 ]; then
    echo "Usage: $0 <D1> <D2> <D3>"
    exit 1
fi

D1=$1; D2=$2; D3=$3
YYYY=${D1:0:4}; MM=${D1:4:2}; DD1=${D1:6:2}; DD3=${D3:6:2}
RUN_MONTHS=$((10#$MM))

INSTALL_DIR=/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1
MRGFILE=$INSTALL_DIR/smoke5.1/scripts/smk_dates/$YYYY/smk_merge_dates_${YYYY}${MM}_3day_${DD1}to${DD3}.txt

export BASE_YEAR=$YYYY
export RUN_MONTHS=$RUN_MONTHS
export EPI_STDATE_TIME="$YYYY-$MM-$DD1 08:00:00.0"
export EPI_ENDATE_TIME="$YYYY-$MM-$DD3 23:59:00.0"
export RUN_DATE_D1=$D1 RUN_DATE_D2=$D2 RUN_DATE_D3=$D3
export MRGDATE_FILES=$MRGFILE

POINT_DIR=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/point
LOG_DIR=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs

echo "Submitting Phase 1b (5 point/CMV sectors) for $D1 - $D3"

declare -a SECTORS=(
    "ptoilgas:Annual_pt_oilgas_onetime_AIRPACT_3day.csh:Annual_pt_oilgas_daily_AIRPACT_3day.csh"
    "ptnonipm:Annual_ptnonipm_onetime_AIRPACT_3day.csh:Annual_ptnonipm_daily_AIRPACT_3day.csh"
    "ptegu:Annual_ptegu_onetime_AIRPACT_3day_nonCEMS.csh:Annual_ptegu_summer_daily_AIRPACT_3day_nonCEMS.csh"
    "cmvc1c2:Annual_cmv_c1c2_12_onetime_AIRPACT_3day.csh:Annual_cmv_c1c2_12_daily_AIRPACT_3day.csh"
    "cmvc3:Annual_cmv_c3_12_onetime_AIRPACT_3day.csh:Annual_cmv_c3_12_daily_AIRPACT_3day.csh"
)

for ENTRY in "${SECTORS[@]}"; do
    NAME=$(echo $ENTRY | cut -d: -f1)
    ONETIME=$(echo $ENTRY | cut -d: -f2)
    DAILY=$(echo $ENTRY | cut -d: -f3)
    
    WRAPPER=/tmp/run_${NAME}_3day_${D1}_$$.sh
    cat > $WRAPPER << WRAPEOF
#!/bin/bash
#SBATCH --job-name=${NAME}_${D1}
#SBATCH --partition=kamiak
#SBATCH --output=$LOG_DIR/${NAME}_3day_${D1}_%j.log
#SBATCH --error=$LOG_DIR/${NAME}_3day_${D1}_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=100G
#SBATCH --time=03:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:\$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp

export BASE_YEAR=$BASE_YEAR
export RUN_MONTHS=$RUN_MONTHS
export EPI_STDATE_TIME="$EPI_STDATE_TIME"
export EPI_ENDATE_TIME="$EPI_ENDATE_TIME"
export RUN_DATE_D1=$RUN_DATE_D1
export RUN_DATE_D2=$RUN_DATE_D2
export RUN_DATE_D3=$RUN_DATE_D3
export MRGDATE_FILES=$MRGDATE_FILES

cd $POINT_DIR

echo "===== [1/2] ${NAME^^} ONETIME (\$D1 - \$D3) ====="
date
tcsh ./$ONETIME
ONETIME_EXIT=\$?
echo "[onetime exit: \$ONETIME_EXIT]"
date

if [ \$ONETIME_EXIT -ne 0 ]; then
    echo "ERROR: Onetime failed - aborting daily"
    exit 1
fi

echo
echo "===== [2/2] ${NAME^^} DAILY ====="
date
tcsh ./$DAILY
echo "[daily exit: \$?]"
date
echo "===== DONE ====="
WRAPEOF
    chmod +x $WRAPPER
    JOBID=$(sbatch --parsable $WRAPPER)
    echo "  Submitted $NAME -> Job $JOBID"
done
