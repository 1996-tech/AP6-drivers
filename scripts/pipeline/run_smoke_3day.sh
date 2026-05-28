#!/bin/bash
#
# run_smoke_3day.sh — Operational 3-day SMOKE processing driver
#
# Usage: ./run_smoke_3day.sh <D1> <D2> <D3>
# Example: ./run_smoke_3day.sh 20220511 20220512 20220513
#
# PHASE 1: Submits 9 non-met sectors processed at 2022 dates (parallel)
#   - nonpt, np_oilgas, np_solvents, rwc, nonroad, afdust (annual area)
#   - livestock, fertilizer (monthly area)
#   - airports (point sector)
#
# OUTPUT: 3 daily NCFs per sector, dated at the input dates (2022xxxxx)
#
# PHASE 2 (separate script): TFLAG-relabel 2022 → target year
# PHASE 3 (separate script): Merge

set -e

if [ $# -ne 3 ]; then
    echo "Usage: $0 <D1> <D2> <D3>"
    echo "Example: $0 20220511 20220512 20220513"
    exit 1
fi

D1=$1
D2=$2
D3=$3

# Validate format
for D in $D1 $D2 $D3; do
    if ! [[ "$D" =~ ^[0-9]{8}$ ]]; then
        echo "ERROR: Invalid date format: $D (expected YYYYMMDD)"
        exit 1
    fi
done

# Validate contiguous
EXPECTED_D2=$(date -d "${D1:0:4}-${D1:4:2}-${D1:6:2} + 1 day" +%Y%m%d)
EXPECTED_D3=$(date -d "${D1:0:4}-${D1:4:2}-${D1:6:2} + 2 days" +%Y%m%d)
if [ "$D2" != "$EXPECTED_D2" ] || [ "$D3" != "$EXPECTED_D3" ]; then
    echo "ERROR: Dates must be 3 contiguous days"
    echo "  Got: $D1 $D2 $D3"
    echo "  Expected after $D1: $EXPECTED_D2 $EXPECTED_D3"
    exit 1
fi

# Validate same month
if [ "${D1:0:6}" != "${D3:0:6}" ]; then
    echo "ERROR: All 3 dates must be in the same month"
    exit 1
fi

# Parse
YYYY=${D1:0:4}
MM=${D1:4:2}
DD1=${D1:6:2}
DD3=${D3:6:2}
RUN_MONTHS=$((10#$MM))

# Auto-generate MRGDATE file
INSTALL_DIR=/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1
MRGDATES_DIR=$INSTALL_DIR/smoke5.1/scripts/smk_dates/$YYYY
mkdir -p $MRGDATES_DIR
MRGFILE=$MRGDATES_DIR/smk_merge_dates_${YYYY}${MM}_3day_${DD1}to${DD3}.txt
{
    echo "    Date, aveday_N, aveday_Y,  mwdss_N,  mwdss_Y,   week_N,   week_Y,      all"
    for D in $D1 $D2 $D3; do
        echo "$D, $D, $D, $D, $D, $D, $D, $D"
    done
} > $MRGFILE

echo "============================================================"
echo "  PHASE 1: SMOKE 3-day operational run (9 non-met sectors)"
echo "============================================================"
echo "  Cycle dates : $D1 -> $D3"
echo "  BASE_YEAR   : $YYYY"
echo "  RUN_MONTHS  : $RUN_MONTHS"
echo "  MRGDATE file: $MRGFILE"
echo

# Export env vars (inherited by sbatch via --export=ALL)
export BASE_YEAR=$YYYY
export RUN_MONTHS=$RUN_MONTHS
export EPI_STDATE_TIME="$YYYY-$MM-$DD1 08:00:00.0"
export EPI_ENDATE_TIME="$YYYY-$MM-$DD3 23:59:00.0"
export RUN_DATE_D1=$D1
export RUN_DATE_D2=$D2
export RUN_DATE_D3=$D3
export MRGDATE_FILES=$MRGFILE

LOG_DIR=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/logs
mkdir -p $LOG_DIR

NONPOINT_DIR=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/nonpoint
POINT_DIR=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/scripts/point

# Sector list: (jobname_short, scripts_dir, script_filename)
declare -a SECTORS=(
    "nonpt:$NONPOINT_DIR:Annual_nonpt_AIRPACT_3day.csh"
    "npoilgas:$NONPOINT_DIR:Annual_np_oilgas_AIRPACT_3day.csh"
    "npsolvents:$NONPOINT_DIR:Annual_np_solvents_AIRPACT_3day.csh"
    "rwc:$NONPOINT_DIR:Annual_rwc_AIRPACT_3day.csh"
    "nonroad:$NONPOINT_DIR:Annual_nonroad_AIRPACT_3day.csh"
    "afdust:$NONPOINT_DIR:Daily_afdust_AIRPACT_3day.csh"
    "livestock:$NONPOINT_DIR:Monthly_livestock_AIRPACT_3day.csh"
    "fertilizer:$NONPOINT_DIR:Monthly_fertilizer_AIRPACT_3day.csh"
    "airports:$POINT_DIR:Annual_airports_daily_AIRPACT_3day.csh"
)

JOBIDS=()
for ENTRY in "${SECTORS[@]}"; do
    NAME=$(echo $ENTRY | cut -d: -f1)
    SCRIPT_DIR=$(echo $ENTRY | cut -d: -f2)
    SCRIPT_FILE=$(echo $ENTRY | cut -d: -f3)
    
    if [ ! -f "$SCRIPT_DIR/$SCRIPT_FILE" ]; then
        echo "WARN: $SCRIPT_DIR/$SCRIPT_FILE not found - skipping"
        continue
    fi
    
    WRAPPER=/tmp/run_${NAME}_3day_${D1}_$$.sh
    cat > $WRAPPER << WRAPEOF
#!/bin/bash
#SBATCH --job-name=${NAME}_${D1}
#SBATCH --partition=kamiak
#SBATCH --output=$LOG_DIR/${NAME}_3day_${D1}_%j.log
#SBATCH --error=$LOG_DIR/${NAME}_3day_${D1}_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=100G
#SBATCH --time=02:00:00

module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:\$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp

# Re-export env vars
export BASE_YEAR=$BASE_YEAR
export RUN_MONTHS=$RUN_MONTHS
export EPI_STDATE_TIME="$EPI_STDATE_TIME"
export EPI_ENDATE_TIME="$EPI_ENDATE_TIME"
export RUN_DATE_D1=$RUN_DATE_D1
export RUN_DATE_D2=$RUN_DATE_D2
export RUN_DATE_D3=$RUN_DATE_D3
export MRGDATE_FILES=$MRGDATE_FILES

cd $SCRIPT_DIR

echo "===== ${NAME^^} 3-DAY ($D1 - $D3) ====="
date
tcsh ./$SCRIPT_FILE
echo "[exit: \$?]"
date
echo "===== DONE ====="
WRAPEOF
    chmod +x $WRAPPER
    JOBID=$(sbatch --parsable $WRAPPER)
    JOBIDS+=($JOBID)
    echo "  Submitted $NAME -> Job $JOBID"
done

# ============================================================
# PHASE 1b: Point/CMV sectors (onetime + daily combined per sector)
# ============================================================

echo
echo "============================================================"
echo "  PHASE 1b: Point/CMV sectors (5 sectors, onetime+daily)"
echo "============================================================"

# Sector list: (jobname, onetime_script, daily_script)
declare -a PT_SECTORS=(
    "ptoilgas:Annual_pt_oilgas_onetime_AIRPACT_3day.csh:Annual_pt_oilgas_daily_AIRPACT_3day.csh"
    "ptnonipm:Annual_ptnonipm_onetime_AIRPACT_3day.csh:Annual_ptnonipm_daily_AIRPACT_3day.csh"
    "ptegu:Annual_ptegu_onetime_AIRPACT_3day_nonCEMS.csh:Annual_ptegu_summer_daily_AIRPACT_3day_nonCEMS.csh"
    "cmvc1c2:Annual_cmv_c1c2_12_onetime_AIRPACT_3day.csh:Annual_cmv_c1c2_12_daily_AIRPACT_3day.csh"
    "cmvc3:Annual_cmv_c3_12_onetime_AIRPACT_3day.csh:Annual_cmv_c3_12_daily_AIRPACT_3day.csh"
)

PT_JOBIDS=()
for ENTRY in "${PT_SECTORS[@]}"; do
    NAME=$(echo $ENTRY | cut -d: -f1)
    ONETIME=$(echo $ENTRY | cut -d: -f2)
    DAILY=$(echo $ENTRY | cut -d: -f3)
    
    if [ ! -f "$POINT_DIR/$ONETIME" ] || [ ! -f "$POINT_DIR/$DAILY" ]; then
        echo "WARN: $NAME scripts not found - skipping"
        continue
    fi
    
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

echo "===== [1/2] ${NAME^^} ONETIME ($D1 - $D3) ====="
date
tcsh ./$ONETIME
ONETIME_EXIT=\$?
echo "[onetime exit: \$ONETIME_EXIT]"
date

if [ \$ONETIME_EXIT -ne 0 ]; then
    echo "ERROR: Onetime failed - skipping daily"
    exit 1
fi

echo
echo "===== [2/2] ${NAME^^} DAILY ($D1 - $D3) ====="
date
tcsh ./$DAILY
echo "[daily exit: \$?]"
date
echo "===== DONE ====="
WRAPEOF
    chmod +x $WRAPPER
    JOBID=$(sbatch --parsable $WRAPPER)
    PT_JOBIDS+=($JOBID)
    echo "  Submitted $NAME (onetime+daily) -> Job $JOBID"
done

echo
echo "============================================================"
echo "  All ${#PT_JOBIDS[@]} Phase 1b jobs submitted"
echo "  Job IDs: ${PT_JOBIDS[@]}"
echo "============================================================"


echo
echo "============================================================"
echo "  All ${#JOBIDS[@]} Phase 1 jobs submitted"
echo "  Job IDs: ${JOBIDS[@]}"
echo "  Logs: $LOG_DIR/<sector>_3day_${D1}_<jobid>.log"
echo "============================================================"
echo
echo "Monitor: squeue -u \$USER"
echo "Wait for all: srun --dependency=afterok:$(IFS=:; echo "${JOBIDS[*]}") true  (or check manually)"
