#!/bin/bash
#
# master_run_3day_emission.sh — Full operational 3-day SMOKE pipeline for AIRPACT-6
#
# Usage: ./master_run_3day_emission.sh <D1> <D2> <D3>
# Example: ./master_run_3day_emission.sh 20260511 20260512 20260513
#
# End-to-end pipeline:
#   Setup:    Auto-generate METMOVES + MRGDATE files, pre-clean stale intermed
#   Phase 1:  9 area sectors at 2022 (parallel SLURM)
#   Phase 1b: 5 point/CMV at 2022 (onetime+daily, parallel SLURM)
#   Phase 1c: 6 onroad modes at target year (parallel SLURM)
#   Phase 1d: ptfire-wild at target year (onetime+daily SLURM)
#   Phase 2:  TFLAG-relabel 2022→target for 14 non-met sectors
#   Phase 3:  Merge gridded sectors into 3 daily merged NCFs
#
# Outputs:
#   merged_emis/cycle_<D1>_<D3>/emis_mole_merged_<YYYYMMDD>_AIRPACT_04km.ncf  (3 files)
#   smoke_out/.../cmaq_cb6ae7/<inline_sector>/inln_*_<YYYYMMDD>_*.ncf

set -e

# ============================================================
# 1. Argument validation
# ============================================================
if [ $# -ne 3 ]; then
    echo "Usage: $0 <D1> <D2> <D3>"
    echo "Example: $0 20260511 20260512 20260513"
    exit 1
fi
D1=$1; D2=$2; D3=$3
for D in $D1 $D2 $D3; do
    [[ "$D" =~ ^[0-9]{8}$ ]] || { echo "ERROR: Invalid date format: $D"; exit 1; }
done
EXPECTED_D2=$(date -d "${D1:0:4}-${D1:4:2}-${D1:6:2} + 1 day" +%Y%m%d)
EXPECTED_D3=$(date -d "${D1:0:4}-${D1:4:2}-${D1:6:2} + 2 days" +%Y%m%d)
if [ "$D2" != "$EXPECTED_D2" ] || [ "$D3" != "$EXPECTED_D3" ]; then
    echo "ERROR: 3 contiguous days required. Got: $D1 $D2 $D3"
    exit 1
fi
[ "${D1:0:6}" = "${D3:0:6}" ] || { echo "ERROR: All 3 dates must be in same month"; exit 1; }

YYYY=${D1:0:4}; MM=${D1:4:2}; DD1=${D1:6:2}; DD3=${D3:6:2}
RUN_MONTHS=$((10#$MM))
# 2022 mirror dates
D1_2022=2022${MM}${DD1}
D2_2022=2022${MM}${D2:6:2}
D3_2022=2022${MM}${DD3}

# ============================================================
# 2. Paths
# ============================================================
INSTALL_DIR=/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1
AIRPACT=/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT
PIPELINE=$AIRPACT/scripts/pipeline
NONPOINT_DIR=$AIRPACT/scripts/nonpoint
POINT_DIR=$AIRPACT/scripts/point
ONROAD_DIR=$AIRPACT/scripts/onroad
LOG_DIR=$AIRPACT/logs
INTERMED=$AIRPACT/intermed
DATEFILES=$INTERMED/datefiles
mkdir -p $LOG_DIR

# ============================================================
# 3. Header
# ============================================================
CYCLE_START_TS=$(date +%s)
echo "============================================================"
echo "  AIRPACT-6 3-DAY SMOKE PIPELINE"
echo "============================================================"
echo "  Cycle dates  : $D1 $D2 $D3 (target year)"
echo "  2022 mirror  : $D1_2022 $D2_2022 $D3_2022 (area/point/CMV)"
echo "  Started      : $(date)"
echo "============================================================"

# ============================================================
# 4. SETUP: METMOVES + MRGDATE files
# ============================================================
echo
echo "=== SETUP: Generating METMOVES (+ D3+1 lookahead) ==="
module load intel/25.0 >/dev/null 2>&1
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:$LD_LIBRARY_PATH

python3 $PIPELINE/generate_metmoves_cycle.py $D1 $D2 $D3
JDAY1=$YYYY$(date -d "${D1:0:4}-${D1:4:2}-${D1:6:2}" +%j)
JDAY3=$YYYY$(date -d "${D3:0:4}-${D3:4:2}-${D3:6:2}" +%j)
METMOVES_FILE=$INSTALL_DIR/ge_dat/onroad/SMOKE_DAILY_${YYYY}_AIRPACT_04km_${JDAY1}-${JDAY3}.ncf
echo "METMOVES file: $METMOVES_FILE"

echo
echo "=== SETUP: Generating MRGDATE files ==="
# 2022 MRGDATE file for area/point/CMV phase
MRGFILE_2022=$INSTALL_DIR/smoke5.1/scripts/smk_dates/2022/smk_merge_dates_2022${MM}_3day_${DD1}to${DD3}.txt
mkdir -p $(dirname $MRGFILE_2022)
{
    echo "    Date, aveday_N, aveday_Y,  mwdss_N,  mwdss_Y,   week_N,   week_Y,      all"
    for D in $D1_2022 $D2_2022 $D3_2022; do
        echo "$D, $D, $D, $D, $D, $D, $D, $D"
    done
} > $MRGFILE_2022
echo "  2022 MRGDATE: $MRGFILE_2022"

# Target year MRGDATE file for onroad/fire phase
MRGFILE_TGT=$INSTALL_DIR/smoke5.1/scripts/smk_dates/$YYYY/smk_merge_dates_${YYYY}${MM}_3day_${DD1}to${DD3}.txt
mkdir -p $(dirname $MRGFILE_TGT)
{
    echo "    Date, aveday_N, aveday_Y,  mwdss_N,  mwdss_Y,   week_N,   week_Y,      all"
    for D in $D1 $D2 $D3; do
        echo "$D, $D, $D, $D, $D, $D, $D, $D"
    done
} > $MRGFILE_TGT
echo "  Target MRGDATE: $MRGFILE_TGT"

# ============================================================
# 5. PRE-CLEAN stale intermed (so set_days_3day owns procdates)
# ============================================================
echo
echo "=== SETUP: Pre-cleaning stale intermed for all sectors ==="
TS=$(date +%H%M%S)
for SEC in nonpt np_oilgas np_solvents rwc nonroad afdust livestock fertilizer airports \
           pt_oilgas ptnonipm ptegu cmv_c1c2_12 cmv_c3_12 ptfire-wild onroad; do
    DIR=$INTERMED/$SEC
    if [ -d "$DIR" ]; then
        mv "$DIR" "${DIR}_prerun_$TS" 2>/dev/null || true
    fi
done
# Clean stale datefiles too
rm -f $DATEFILES/procdates_*.txt $DATEFILES/smk_run_dates_*.txt 2>/dev/null || true
echo "  Stale intermed archived as *_prerun_$TS"

# ============================================================
# Helper: submit a SLURM job, return job ID
# ============================================================
submit_job() {
    local SCRIPT=$1
    sbatch --parsable $SCRIPT
}

# ============================================================
# 6. PHASE 1: 9 area sectors (parallel, 2022 dates)
# ============================================================
echo
echo "============================================================"
echo "  PHASE 1: 9 area sectors @ 2022 dates"
echo "============================================================"

# Env vars for area sectors (2022)
export BASE_YEAR=2022
export RUN_MONTHS=$RUN_MONTHS
export EPI_STDATE_TIME="2022-$MM-$DD1 08:00:00.0"
export EPI_ENDATE_TIME="2022-$MM-$DD3 23:59:00.0"
export RUN_DATE_D1=$D1_2022
export RUN_DATE_D2=$D2_2022
export RUN_DATE_D3=$D3_2022
export MRGDATE_FILES=$MRGFILE_2022

declare -a AREA_SECTORS=(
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

PHASE1_JOBS=()
for ENTRY in "${AREA_SECTORS[@]}"; do
    NAME=$(echo $ENTRY | cut -d: -f1)
    SCRIPT_DIR=$(echo $ENTRY | cut -d: -f2)
    SCRIPT_FILE=$(echo $ENTRY | cut -d: -f3)
    [ -f "$SCRIPT_DIR/$SCRIPT_FILE" ] || { echo "WARN: $SCRIPT_FILE not found"; continue; }
    
    WRAPPER=/tmp/m3d_${NAME}_${D1_2022}_$$.sh
    cat > $WRAPPER << WRAPEOF
#!/bin/bash
#SBATCH --job-name=${NAME}_${D1_2022}
#SBATCH --partition=kamiak
#SBATCH --export=ALL
#SBATCH --output=$LOG_DIR/${NAME}_3day_${D1_2022}_%j.log
#SBATCH --error=$LOG_DIR/${NAME}_3day_${D1_2022}_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=100G
#SBATCH --time=02:00:00
module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:\$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp
export BASE_YEAR=$BASE_YEAR RUN_MONTHS=$RUN_MONTHS
export EPI_STDATE_TIME="$EPI_STDATE_TIME"
export EPI_ENDATE_TIME="$EPI_ENDATE_TIME"
export RUN_DATE_D1=$RUN_DATE_D1 RUN_DATE_D2=$RUN_DATE_D2 RUN_DATE_D3=$RUN_DATE_D3
export MRGDATE_FILES=$MRGDATE_FILES
cd $SCRIPT_DIR
unset SLURM_SUBMIT_DIR
echo "===== ${NAME^^} 3-DAY (\$RUN_DATE_D1-\$RUN_DATE_D3) ====="
date
tcsh ./$SCRIPT_FILE
echo "[exit: \$?]"
date
WRAPEOF
    chmod +x $WRAPPER
    JID=$(submit_job $WRAPPER)
    PHASE1_JOBS+=($JID)
    echo "  $NAME -> Job $JID"
done

# ============================================================
# 7. PHASE 1b: 5 point/CMV (parallel, 2022 dates, onetime+daily)
# ============================================================
echo
echo "============================================================"
echo "  PHASE 1b: 5 point/CMV sectors @ 2022 (onetime+daily)"
echo "============================================================"

declare -a PT_SECTORS=(
    "ptoilgas:Annual_pt_oilgas_onetime_AIRPACT_3day.csh:Annual_pt_oilgas_daily_AIRPACT_3day.csh"
    "ptnonipm:Annual_ptnonipm_onetime_AIRPACT_3day.csh:Annual_ptnonipm_daily_AIRPACT_3day.csh"
    "ptegu:Annual_ptegu_onetime_AIRPACT_3day_nonCEMS.csh:Annual_ptegu_summer_daily_AIRPACT_3day_nonCEMS.csh"
    "cmvc1c2:Annual_cmv_c1c2_12_onetime_AIRPACT_3day.csh:Annual_cmv_c1c2_12_daily_AIRPACT_3day.csh"
    "cmvc3:Annual_cmv_c3_12_onetime_AIRPACT_3day.csh:Annual_cmv_c3_12_daily_AIRPACT_3day.csh"
)

for ENTRY in "${PT_SECTORS[@]}"; do
    NAME=$(echo $ENTRY | cut -d: -f1)
    ONETIME=$(echo $ENTRY | cut -d: -f2)
    DAILY=$(echo $ENTRY | cut -d: -f3)
    [ -f "$POINT_DIR/$ONETIME" ] && [ -f "$POINT_DIR/$DAILY" ] || { echo "WARN: $NAME scripts missing"; continue; }
    
    WRAPPER=/tmp/m3d_${NAME}_${D1_2022}_$$.sh
    cat > $WRAPPER << WRAPEOF
#!/bin/bash
#SBATCH --job-name=${NAME}_${D1_2022}
#SBATCH --partition=kamiak
#SBATCH --export=ALL
#SBATCH --output=$LOG_DIR/${NAME}_3day_${D1_2022}_%j.log
#SBATCH --error=$LOG_DIR/${NAME}_3day_${D1_2022}_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=100G
#SBATCH --time=03:00:00
module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:\$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp
export BASE_YEAR=$BASE_YEAR RUN_MONTHS=$RUN_MONTHS
export EPI_STDATE_TIME="$EPI_STDATE_TIME"
export EPI_ENDATE_TIME="$EPI_ENDATE_TIME"
export RUN_DATE_D1=$RUN_DATE_D1 RUN_DATE_D2=$RUN_DATE_D2 RUN_DATE_D3=$RUN_DATE_D3
export MRGDATE_FILES=$MRGDATE_FILES
cd $POINT_DIR
unset SLURM_SUBMIT_DIR
echo "===== [1/2] ${NAME^^} ONETIME ====="
date
tcsh ./$ONETIME
OE=\$?
echo "[onetime exit: \$OE]"
[ \$OE -ne 0 ] && { echo "Onetime failed, but continuing to daily anyway"; }
echo "===== [2/2] ${NAME^^} DAILY ====="
date
tcsh ./$DAILY
echo "[daily exit: \$?]"
date
WRAPEOF
    chmod +x $WRAPPER
    JID=$(submit_job $WRAPPER)
    PHASE1_JOBS+=($JID)
    echo "  $NAME (onetime+daily) -> Job $JID"
done

# ============================================================
# 8. PHASE 1c: 6 onroad modes @ target year
# ============================================================
echo
echo "============================================================"
echo "  PHASE 1c: 6 onroad modes @ target year ($YYYY)"
echo "============================================================"

# Target year env vars for onroad/fire
ONROAD_ENV="export BASE_YEAR=$YYYY RUN_MONTHS=$RUN_MONTHS
export EPI_STDATE_TIME=\"$YYYY-$MM-$DD1 08:00:00.0\"
export EPI_ENDATE_TIME=\"$YYYY-$MM-$DD3 23:59:00.0\"
export RUN_DATE_D1=$D1 RUN_DATE_D2=$D2 RUN_DATE_D3=$D3
export MRGDATE_FILES=$MRGFILE_TGT
export METMOVES_FILE=$METMOVES_FILE"

declare -a ONROAD_MODES=(
    "RPV:RPV_v3"
    "RPD:RPD_v3"
    "RPP:RPP_v3"
    "RPH:RPH"
    "RPHO:RPHO"
    "RPS:RPS"
)

PHASE1C_JOBS=()
for MODE_INFO in "${ONROAD_MODES[@]}"; do
    MODE=$(echo $MODE_INFO | cut -d: -f1)
    SUFFIX=$(echo $MODE_INFO | cut -d: -f2)
    SCRIPT_FILE="Monthly_onroad_${SUFFIX}_AIRPACT_3day.csh"
    [ -f "$ONROAD_DIR/$SCRIPT_FILE" ] || { echo "WARN: $SCRIPT_FILE not found"; continue; }
    
    WRAPPER=/tmp/m3d_onroad_${MODE}_${D1}_$$.sh
    cat > $WRAPPER << WRAPEOF
#!/bin/bash
#SBATCH --job-name=onroad_${MODE}_${D1}
#SBATCH --partition=meng
#SBATCH --export=ALL
#SBATCH --output=$LOG_DIR/onroad_${MODE}_3day_${D1}_%j.log
#SBATCH --error=$LOG_DIR/onroad_${MODE}_3day_${D1}_%j.err
#SBATCH --cpus-per-task=64
#SBATCH --mem=400G
#SBATCH --time=04:00:00
module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:\$LD_LIBRARY_PATH
export OMP_NUM_THREADS=64
export FI_PROVIDER=tcp
$ONROAD_ENV
cd $ONROAD_DIR
unset SLURM_SUBMIT_DIR
echo "===== ONROAD ${MODE} 3-DAY (\$RUN_DATE_D1-\$RUN_DATE_D3) ====="
date
tcsh ./$SCRIPT_FILE
echo "[exit: \$?]"
date
WRAPEOF
    chmod +x $WRAPPER
    JID=$(submit_job $WRAPPER)
    PHASE1C_JOBS+=($JID)
    echo "  onroad_$MODE -> Job $JID"
done

# ============================================================
# 9. PHASE 1d: ptfire-wild @ target year (onetime+daily)
# ============================================================
echo
echo "============================================================"
echo "  PHASE 1d: ptfire-wild @ target year (onetime+daily)"
echo "============================================================"

WRAPPER=/tmp/m3d_ptfire_${D1}_$$.sh
cat > $WRAPPER << WRAPEOF
#!/bin/bash
#SBATCH --job-name=ptfire_${D1}
#SBATCH --partition=kamiak
#SBATCH --export=ALL
#SBATCH --output=$LOG_DIR/ptfire_wild_3day_${D1}_%j.log
#SBATCH --error=$LOG_DIR/ptfire_wild_3day_${D1}_%j.err
#SBATCH --cpus-per-task=20
#SBATCH --mem=100G
#SBATCH --time=02:00:00
module load intel/25.0
export LD_LIBRARY_PATH=/weka/data/lab/meng/priom_zarrah/CMAQv5.5/build/LIBRARIES_intel/lib:\$LD_LIBRARY_PATH
export OMP_NUM_THREADS=20
export FI_PROVIDER=tcp
$ONROAD_ENV
cd $POINT_DIR
unset SLURM_SUBMIT_DIR
echo "===== [1/2] PTFIRE ONETIME ====="
date
tcsh ./Annual_ptfire_wild_onetime_AIRPACT_3day.csh
OE=\$?
echo "[onetime exit: \$OE]"
PNTS=$INTERMED/ptfire-wild/pnts_ptfire-wild.ncf
if [ ! -f "\$PNTS" ]; then
    echo "ERROR: PNTS not built, aborting"
    exit 1
fi
cd $POINT_DIR
unset SLURM_SUBMIT_DIR
echo "===== [2/2] PTFIRE DAILY ====="
date
tcsh ./Annual_ptfire_wild_daily_AIRPACT_3day.csh
echo "[daily exit: \$?]"
date
WRAPEOF
chmod +x $WRAPPER
PTFIRE_JOB=$(submit_job $WRAPPER)
PHASE1C_JOBS+=($PTFIRE_JOB)
echo "  ptfire-wild -> Job $PTFIRE_JOB"

ALL_PHASE1_JOBS=("${PHASE1_JOBS[@]}" "${PHASE1C_JOBS[@]}")
echo
echo "Total Phase 1 jobs submitted: ${#ALL_PHASE1_JOBS[@]}"
echo "Job IDs: ${ALL_PHASE1_JOBS[@]}"

# ============================================================
# 10. WAIT for all Phase 1 jobs (any of 1, 1b, 1c, 1d)
# ============================================================
echo
echo "============================================================"
echo "  Waiting for all Phase 1 jobs to complete..."
echo "============================================================"
DEP_LIST=$(IFS=:; echo "${ALL_PHASE1_JOBS[*]}")
# Submit a sentinel job that depends on all Phase 1 jobs and exits immediately
SENTINEL=$(sbatch --parsable --partition=kamiak --time=00:05:00 \
    --dependency=afterany:$DEP_LIST \
    --output=$LOG_DIR/sentinel_${D1}_%j.log \
    --wrap="echo Phase 1 complete; date" 2>/dev/null) || true

if [ -n "$SENTINEL" ]; then
    echo "Sentinel job: $SENTINEL"
    # Poll until sentinel completes
    while squeue -j $SENTINEL >/dev/null 2>&1 && squeue -j $SENTINEL | grep -q $SENTINEL; do
        sleep 30
        STILL_RUNNING=$(squeue -u $USER -h | grep -E "_${D1_2022}|_${D1}|ptfire_" | wc -l)
        echo "  [$(date +%H:%M:%S)] $STILL_RUNNING Phase 1 jobs still active"
    done
fi
echo "  Phase 1 wait complete at $(date)"

# ============================================================
# 11. PHASE 2: TFLAG relabel
# ============================================================
echo
echo "============================================================"
echo "  PHASE 2: TFLAG relabel ${D1_2022:0:4} -> ${YYYY}"
echo "============================================================"
python3 $PIPELINE/relabel_tflag.py $D1_2022 $D3_2022 $YYYY

# ============================================================
# 12. PHASE 3: Merge
# ============================================================
echo
echo "============================================================"
echo "  PHASE 3: Merge gridded sectors"
echo "============================================================"
# Clear any stale merged NCFs so re-runs always regenerate
rm -f $AIRPACT/merged_emis/cycle_${D1}_${D3}/emis_mole_merged_*.ncf 2>/dev/null || true
python3 $PIPELINE/merge_3day.py $D1 $D2 $D3

# ============================================================
# 13. Final report
# ============================================================
CYCLE_END_TS=$(date +%s)
ELAPSED_MIN=$(( (CYCLE_END_TS - CYCLE_START_TS) / 60 ))
OUTDIR=$AIRPACT/merged_emis/cycle_${D1}_${D3}

echo
echo "============================================================"
echo "  PIPELINE COMPLETE"
echo "============================================================"
echo "  Total wall time : ${ELAPSED_MIN} min"
echo "  Output dir      : $OUTDIR"
echo
echo "  Merged gridded NCFs (for CMAQ AREA emissions):"
for F in $OUTDIR/emis_mole_merged_*.ncf; do
    [ -f "$F" ] && echo "    $(basename $F) ($(du -h $F | cut -f1))"
done
echo
echo "  Inline NCFs (for CMAQ STK_EMIS):"
for SEC in pt_oilgas ptnonipm ptegu cmv_c1c2_12 cmv_c3_12 ptfire-wild; do
    N=$(ls $AIRPACT/smoke_out/AIRPACT/AIRPACT_04km/cmaq_cb6ae7/$SEC/inln_*_${D1}_*.ncf $AIRPACT/smoke_out/AIRPACT/AIRPACT_04km/cmaq_cb6ae7/$SEC/inln_*_${D2}_*.ncf $AIRPACT/smoke_out/AIRPACT/AIRPACT_04km/cmaq_cb6ae7/$SEC/inln_*_${D3}_*.ncf 2>/dev/null | wc -l)
    echo "    $SEC : $N/3 NCFs"
done
echo "============================================================"
