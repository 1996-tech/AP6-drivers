#!/bin/csh -f
#
# set_days_3day.csh
# 3-day replacement for set_days_v5.csh
# Reads RUN_DATE_D1, RUN_DATE_D2, RUN_DATE_D3 env vars

if (! $?RUN_DATE_D1) then
   echo "ERROR (set_days_3day): RUN_DATE_D1 not set"
   exit 1
endif
if (! $?RUN_DATE_D2) then
   echo "ERROR (set_days_3day): RUN_DATE_D2 not set"
   exit 1
endif
if (! $?RUN_DATE_D3) then
   echo "ERROR (set_days_3day): RUN_DATE_D3 not set"
   exit 1
endif
if (! $?SMK_RUN_DATES) then
   echo "ERROR (set_days_3day): SMK_RUN_DATES not set"
   exit 1
endif

if (! $?G_STTIME) setenv G_STTIME 080000
if (! $?G_RUNLEN) setenv G_RUNLEN 250000

set TMPSMK = /tmp/.set_days_3day_smk_$$
set TMPPROC = /tmp/.set_days_3day_proc_$$
/bin/rm -f $TMPSMK $TMPPROC
touch $TMPSMK
touch $TMPPROC

foreach DATE_VAR ( $RUN_DATE_D1 $RUN_DATE_D2 $RUN_DATE_D3 )
   set YYYY = `echo $DATE_VAR | cut -c1-4`
   set MM = `echo $DATE_VAR | cut -c5-6`
   set DD = `echo $DATE_VAR | cut -c7-8`
   set JDATE = `date -d "$YYYY-$MM-$DD" +%Y%j`
   set DOW = `date -d "$YYYY-$MM-$DD" +%A`
   set MONTH_NAME = `date -d "$YYYY-$MM-$DD" +%B`
   set DD_NOLEAD = `date -d "$YYYY-$MM-$DD" +%-d`
   
   echo "$JDATE $DATE_VAR   $DOW, $MONTH_NAME $DD_NOLEAD, $YYYY" >> $TMPSMK
   echo "$DATE_VAR $G_STTIME $G_RUNLEN" >> $TMPPROC
end

echo "set_days_3day: Writing 3-day overrides"
echo "  RUN_DATE_D1 = $RUN_DATE_D1"
echo "  RUN_DATE_D2 = $RUN_DATE_D2"
echo "  RUN_DATE_D3 = $RUN_DATE_D3"

if (-e $SMK_RUN_DATES) /bin/rm -f $SMK_RUN_DATES
set OUTDIR1 = `dirname $SMK_RUN_DATES`
if (! -d $OUTDIR1) mkdir -p $OUTDIR1
/bin/cp $TMPSMK $SMK_RUN_DATES
chmod g+w $SMK_RUN_DATES >& /dev/null
echo "  wrote SMK_RUN_DATES"

if ($?SMK_RUN_DATES_1) then
   if (-e $SMK_RUN_DATES_1) /bin/rm -f $SMK_RUN_DATES_1
   set OUTDIR2 = `dirname $SMK_RUN_DATES_1`
   if (! -d $OUTDIR2) mkdir -p $OUTDIR2
   /bin/cp $TMPSMK $SMK_RUN_DATES_1
   chmod g+w $SMK_RUN_DATES_1 >& /dev/null
   echo "  wrote SMK_RUN_DATES_1"
endif

if ($?SMK_RUN_DATES_2) then
   if (-e $SMK_RUN_DATES_2) /bin/rm -f $SMK_RUN_DATES_2
   set OUTDIR3 = `dirname $SMK_RUN_DATES_2`
   if (! -d $OUTDIR3) mkdir -p $OUTDIR3
   /bin/cp $TMPSMK $SMK_RUN_DATES_2
   chmod g+w $SMK_RUN_DATES_2 >& /dev/null
   echo "  wrote SMK_RUN_DATES_2"
endif

if ($?PROCDATES) then
   if (-e $PROCDATES) /bin/rm -f $PROCDATES
   set OUTDIR4 = `dirname $PROCDATES`
   if (! -d $OUTDIR4) mkdir -p $OUTDIR4
   /bin/cp $TMPPROC $PROCDATES
   chmod g+w $PROCDATES >& /dev/null
   echo "  wrote PROCDATES"
endif

/bin/rm -f $TMPSMK $TMPPROC

set eflag = 0
