#!/bin/csh -f
#
# set_days_single_day.csh
#
# Single-day replacement for $SCRIPTS/run/set_days_v5.csh
#
# When this script is sourced INSTEAD OF EPA's set_days_v5.csh, it writes
# SMK_RUN_DATES and PROCDATES files containing only ONE day (RUN_DATE)
# instead of a full month. This makes the EPA monthly wrapper
# (smk_ar_monthly_emf.csh) process just one day per invocation.
#
# Required env vars (set by caller before sourcing):
#   RUN_DATE      Gregorian YYYYMMDD of the day to process (e.g., 20250701)
#   SMK_RUN_DATES Path to primary output file
#   G_STTIME      Start time HHMMSS (default 080000 for PST-aligned)
#   G_RUNLEN      Run length HHMMSS (default 250000 for 25 hours)
#
# Optional (set by wrapper before sourcing):
#   SMK_RUN_DATES_1, SMK_RUN_DATES_2  (also populated; same content)
#   PROCDATES                          (also populated)
#
# OUTPUT FORMAT matches set_days_v5.csh:
#   SMK_RUN_DATES line:  "JDATE GREGDATE   DAYNAME, Month D, YYYY"
#                        e.g.: "2025182 20250701   Tuesday, July 1, 2025"
#                        Wrapper uses only $line[1] (JDATE) and $line[2] (GREGDATE).
#                        Trailing description is never read by T_TYPE=all path.
#
#   PROCDATES line:      "GREGDATE STIME RUNLEN"
#                        e.g.: "20250701 080000 250000"

# --- Required env var checks ---

if (! $?RUN_DATE) then
   echo "SCRIPT ERROR (set_days_single_day): RUN_DATE not set"
   echo "       Set RUN_DATE to YYYYMMDD before sourcing this script."
   exit 1
endif

if (! $?SMK_RUN_DATES) then
   echo "SCRIPT ERROR (set_days_single_day): SMK_RUN_DATES not set"
   exit 1
endif

if (! $?G_STTIME) setenv G_STTIME 080000
if (! $?G_RUNLEN) setenv G_RUNLEN 250000

# --- Parse RUN_DATE into components ---

set YYYY        = `echo $RUN_DATE | cut -c1-4`
set MM          = `echo $RUN_DATE | cut -c5-6`
set DD          = `echo $RUN_DATE | cut -c7-8`
set JDATE       = `date -d "$YYYY-$MM-$DD" +%Y%j`
set DOW         = `date -d "$YYYY-$MM-$DD" +%A`
set MONTH_NAME  = `date -d "$YYYY-$MM-$DD" +%B`
set DD_NOLEAD   = `date -d "$YYYY-$MM-$DD" +%-d`

# Format matching set_days_v5.csh output:
# "2025182 20250701   Tuesday, July 1, 2025"
set SMK_LINE = "$JDATE $RUN_DATE   $DOW, $MONTH_NAME $DD_NOLEAD, $YYYY"
set PROC_LINE = "$RUN_DATE $G_STTIME $G_RUNLEN"

echo "set_days_single_day: Writing single-day overrides"
echo "  RUN_DATE = $RUN_DATE  JDATE = $JDATE  DOW = $DOW"
echo "  SMK line  : $SMK_LINE"
echo "  PROC line : $PROC_LINE"

# Primary SMK_RUN_DATES (always written)
if (-e $SMK_RUN_DATES) /bin/rm -f $SMK_RUN_DATES
set OUTDIR = `dirname $SMK_RUN_DATES`
if (! -d $OUTDIR) mkdir -p $OUTDIR
echo "$SMK_LINE" > $SMK_RUN_DATES
chmod g+w $SMK_RUN_DATES >& /dev/null
echo "  wrote $SMK_RUN_DATES"

# SMK_RUN_DATES_1 (Temporal stage)
if ($?SMK_RUN_DATES_1) then
   if (-e $SMK_RUN_DATES_1) /bin/rm -f $SMK_RUN_DATES_1
   set OUTDIR = `dirname $SMK_RUN_DATES_1`
   if (! -d $OUTDIR) mkdir -p $OUTDIR
   echo "$SMK_LINE" > $SMK_RUN_DATES_1
   chmod g+w $SMK_RUN_DATES_1 >& /dev/null
   echo "  wrote $SMK_RUN_DATES_1"
endif

# SMK_RUN_DATES_2 (Smkmerge stage)
if ($?SMK_RUN_DATES_2) then
   if (-e $SMK_RUN_DATES_2) /bin/rm -f $SMK_RUN_DATES_2
   set OUTDIR = `dirname $SMK_RUN_DATES_2`
   if (! -d $OUTDIR) mkdir -p $OUTDIR
   echo "$SMK_LINE" > $SMK_RUN_DATES_2
   chmod g+w $SMK_RUN_DATES_2 >& /dev/null
   echo "  wrote $SMK_RUN_DATES_2"
endif

# PROCDATES (Temporal non-sequential mode)
if ($?PROCDATES) then
   if (-e $PROCDATES) /bin/rm -f $PROCDATES
   set OUTDIR = `dirname $PROCDATES`
   if (! -d $OUTDIR) mkdir -p $OUTDIR
   echo "$PROC_LINE" > $PROCDATES
   chmod g+w $PROCDATES >& /dev/null
   echo "  wrote $PROCDATES"
endif

# Wrapper expects $status == 0 after sourcing
set eflag = 0
