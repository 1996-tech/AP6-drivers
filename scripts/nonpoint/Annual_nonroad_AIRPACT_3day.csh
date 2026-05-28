#!/bin/csh -f
#SBATCH --export=NONE
limit stacksize unlimited


limit stacksize unlimited
setenv SECTOR "nonroad"

if ($?SLURM_SUBMIT_DIR) then
  cd $SLURM_SUBMIT_DIR
endif

## Definitions for case name, directory structures, etc, that are used
#  by every sector in the case
#  Anything defined in directory_definitions can be overridden here
#  if desired
source ../directory_definitions.csh

## Override MET_ROOT for 2025 meteorology
setenv MET_ROOT "/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/met/2025/AIRPACT_04km"

## Months for emissions processing, and spinup duration
#  In the EPA emissions modeling platforms, the only sectors that use
#    SPINUP_DURATION are biogenics and the final sector merge (Mrggrid).
#  Elsewhere, SPINUP_DURATION = 0, and when Mrggrid runs for spinup days,
#    base year emissions are used for the spinup year for all sectors except
#    biogenics.
#  Effective Jan 2019, SPINUP_DURATION now should work for all months.
#  SPINUP_MONTH_END (new for Jan 2019) specifies whether the last $SPINUP_DURATION
#    days of quarter 2/3/4 should be run at the end of a quarter (Y), or at the start
#    of the next quarter (N). For example, if runningwith SPINUP_DURATION = 10:
#    When N (old behavior), Q1 will include 10 day spinup and end on 3/21; Q2 will
#    cover 3/22 through 6/20. When Y, Q1 will include 10 day spinup and end on 3/31
#    (including all of March), remaining quarters will function as if spinup = 0.
setenv RUN_MONTHS "$RUN_MONTHS"
setenv SPINUP_DURATION "0"
setenv SPINUP_MONTH_END "Y"

## Emissions modeling year
#  (i.e. meteorological year, not necessarily the inventory year"
setenv BASE_YEAR "$BASE_YEAR"
setenv EPI_STDATE_TIME "$EPI_STDATE_TIME"
setenv EPI_ENDATE_TIME "$EPI_ENDATE_TIME"
setenv RUN_DATE_D1 "$RUN_DATE_D1"
setenv RUN_DATE_D2 "$RUN_DATE_D2"
setenv RUN_DATE_D3 "$RUN_DATE_D3"

## Inventory case name, if inventories are coming from a different case (they usually aren't)
#  CASEINPUTS is defined in directory_definitions and optionally overridden here
#setenv INVENTORY_CASE "2011ek_cb6v2_v6_11g"
#setenv CASEINPUTS "$INSTALL_DIR/$INVENTORY_CASE/inputs"


## Inputs for all sectors
setenv GRIDDESC "${GE_DAT}/gridding/griddesc_lambertonly_18jan2019_v7.txt"
setenv COSTCY "${GE_DAT}/costcy_for_2017platform_20dec2023_v8.txt"
setenv SCCDESC "${GE_DAT}/smkreport/sccdesc_2021platform_24may2024_nf_v1.txt"
setenv SRGDESC "${GE_DAT}/gridding/srgdesc_AIRPACT_04km_hybrid_20260517.txt"
setenv ARTOPNT "${GE_DAT}/artopnt_2002detroit_20aug2019_v2.txt"
setenv HOLIDAYS "${GE_DAT}/temporal/holidays_19dec2023_v5.txt"
setenv GSCNV "${GE_DAT}/speciation/gscnv_SPECIATE_5_3_fromS2S_20230911_01nov2023_v0.txt"
setenv PELVCONFIG "${GE_DAT}/point/pelvconfig_elevate_everything_17apr2020_v0.txt"
setenv ORISDESC "${GE_DAT}/smkreport/orisdesc_04dec2006_v0.txt"
setenv PSTK "${GE_DAT}/point/pstk_13nov2018_v1.txt"
setenv MTREF "${GE_DAT}/temporal/mtref_onroad_MOVES_2017NEI_03sep2020_v1"
setenv EFTABLES "${CASEINPUTS}/onroad/eftables/rateperdistance_smoke_aq_cb6_saprc_20240220_rates2022v1-2022-20240214_10003_1.csv"
setenv MTPRO_HOURLY "${GE_DAT}/temporal/mtpro_hourly_onroad_MOVES_2022hc_28feb2024_v0"
setenv NAICSDESC "${GE_DAT}/smkreport/naicsdesc_20220222_29feb2024_nf_v1.txt"
setenv SRGPRO "${GE_DAT}/gridding/surrogates/AIRPACT4_aeolus/USA_100_4km.txt"
setenv AGREF "${GE_DAT}/gridding/agref_us_2020platform_19apr2024_nf_v6.txt"
setenv MTPRO_WEEKLY "${GE_DAT}/temporal/mtpro_weekly_onroad_MOVES_2022hc_28feb2024_v0"
setenv ATREF "${GE_DAT}/temporal/tref_general_2022platform_01jul2024_nf_v1"
setenv PTPRO_MONTHLY "${GE_DAT}/temporal/tpro_monthly_general_2022platform_13jun2024_nf_v1"
setenv ATPRO_MONTHLY "${GE_DAT}/temporal/tpro_monthly_general_2022platform_13jun2024_nf_v1"
setenv ATPRO_HOURLY_NCF "${GE_DAT}/temporal/Gentpro_TPRO_HOUR_HOURLY_BASH_NH3.agNH3_bash_2022m_12US1.ncf"
setenv MTPRO_MONTHLY "${GE_DAT}/temporal/tpro_monthly_general_2022platform_03jun2024_v0"
setenv PTPRO_HOURLY "${GE_DAT}/temporal/tpro_hourly_general_2022platform_13jun2024_nf_v1"
setenv PTREF "${GE_DAT}/temporal/tref_general_2022platform_01jul2024_nf_v1"
setenv PTPRO_WEEKLY "${GE_DAT}/temporal/tpro_weekly_general_2022platform_13jun2024_nf_v1"
setenv ATPRO_WEEKLY "${GE_DAT}/temporal/tpro_weekly_general_2022platform_13jun2024_nf_v1"
setenv ATPRO_HOURLY "${GE_DAT}/temporal/tpro_hourly_general_2022platform_13jun2024_nf_v1"
setenv MTREF_8 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month8_28feb2024_v0"
setenv MTREF_6 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month6_28feb2024_v0"
setenv MTREF_4 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month4_28feb2024_v0"
setenv MTREF_5 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month5_28feb2024_v0"
setenv MTREF_3 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month3_28feb2024_v0"
setenv MTREF_2 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month2_28feb2024_v0"
setenv MTREF_12 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month12_28feb2024_v0"
setenv MTREF_11 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month11_28feb2024_v0"
setenv MTREF_10 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month10_28feb2024_v0"
setenv MTREF_1 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month1_28feb2024_v0"
setenv MTREF_7 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month7_28feb2024_v0"
setenv MTREF_9 "${GE_DAT}/temporal/mtref_onroad_MOVES_2022hc_month9_28feb2024_v0"
setenv MRGDATE_FILES "$MRGDATE_FILES"
setenv INVTABLE "${GE_DAT}/invtable_2022platform_integrate_03jun2024_v0.txt"


## Inputs specific to this sector and/or job
setenv REPCONFIG_INV "${GE_DAT}/smkreport/repconfig/repconfig_area_inv_2016beta_15nov2021_nf_v3.txt"
setenv REPCONFIG_GRID "${GE_DAT}/smkreport/repconfig/repconfig_area_inv_grid_2016beta_15nov2021_nf_v2.txt"
setenv GSPROTMP_A "${GE_DAT}/speciation/gspro_static_cmaq_21feb2012_v13.txt"
setenv GSPROTMP_C "${GE_DAT}/speciation/gspro_PM2_5_AE6_Spec_5_2_S2S_20221213_15dec2022_v0.txt"
setenv GSPROTMP_B "${GE_DAT}/speciation/gspro_sulf_29jun2007_v1.txt"
setenv GSREFTMP_A "${GE_DAT}/speciation/gsref_static_cap_pf4_2014v1_platform_23jan2017_v0.txt"
setenv GSREFTMP_C "${GE_DAT}/speciation/gsref_static_nox_hono_pf4_2014v1_platform_04jan2024_nf_v4.txt"
setenv GSREFTMP_B "${GE_DAT}/speciation/gsref_sulf__2014v1_platform_23jan2017_v0.txt"
setenv GSPROTMP_E "${GE_DAT}/speciation/gspro_CB6R3_AE7_integrate_Spec_5_3_S2S_20230911_01nov2023_v1.txt"
setenv GSPROTMP_I "${GE_DAT}/speciation/gspro_speciated_voc_cb6cmaq_21jul2017_v1.txt"
setenv GSPROTMP_G "${GE_DAT}/speciation/gspro_nox_hono_pf4_06aug2008_v0.txt"
setenv GSREFTMP_K "${GE_DAT}/speciation/gsref_alaska_onroad_26sep2017_nf_v2.txt"
setenv GSPROTMP_M "${GE_DAT}/speciation/gspro_NMOG_HAPs_only_22dec2022_v1.txt"
setenv GSPROTMP_E1 "${GE_DAT}/speciation/gspro_CB6R3_AE7_integrate_tracer_Spec_5_3_S2S_20230911_01nov2023_v0.txt"
setenv GSPROTMP_X1 "${GE_DAT}/speciation/gspro_hapmetals_05dec2017_nf_v2.txt"
setenv GSPROTMP_X2 "${GE_DAT}/speciation/gspro_chromium_05dec2017_nf_v2.txt"
setenv GSREFTMP_X1 "${GE_DAT}/speciation/gsref_metals_chromium_stationary_2014v1_platform_17jan2017_v0.txt"
setenv GSPROTMP_X3 "${GE_DAT}/speciation/gspro_hg_2017platform_16apr2020_nf_v1.txt"
setenv GSPROTMP_X4 "${GE_DAT}/speciation/gspro_pahs_2014v1_nata_02apr2020_nf_v1.txt"
setenv GSREFTMP_X4 "${GE_DAT}/speciation/gsref_dieselpm_2014v1_platform_15apr2020_nf_v2.txt"
setenv GSPROTMP_X5 "${GE_DAT}/speciation/gspro_diesel_pm_2014v1_nata_21oct2016_nf_v1.txt"
setenv GSREFTMP_X5 "${GE_DAT}/speciation/gsref_hg_2017_2021_platforms_07may2024_nf_v5.txt"
setenv GSREFTMP_X1A "${GE_DAT}/speciation/gsref_minnesota_metals_05dec2017_v0.txt"
setenv GSREFTMP_F2 "${GE_DAT}/speciation/gsref_voc_2022hc_oilgas_combo_ERG_14jun2024_v0.txt"
setenv GSPROTMP_F "${GE_DAT}/speciation/gspro_haps_2022platform_03jun2024_v0.txt"
setenv GSREFTMP_H1 "${GE_DAT}/speciation/gsref_nonhapvoc_2022hc_oilgas_basin_specific_ramboll_08may2024_v0.txt"
setenv GSREFTMP_H "${GE_DAT}/speciation/gsref_nonhapvoc_2022platform_15jun2024_v0.txt"
setenv GSREFTMP_H2 "${GE_DAT}/speciation/gsref_nonhapvoc_2022hc_oilgas_combo_ERG_14jun2024_v0.txt"
setenv GSREFTMP_F "${GE_DAT}/speciation/gsref_voc_2022platform_27jun2024_nf_v1.txt"
setenv GSREFTMP_E "${GE_DAT}/speciation/gsref_pm25_2022platform_27jun2024_nf_v1.txt"
setenv GSREFTMP_F1 "${GE_DAT}/speciation/gsref_voc_2022hc_oilgas_basin_specific_ramboll_08may2024_v0.txt"
setenv GSREFTMP_X5B "${GE_DAT}/speciation/gsref_hg_2017platform_geothermal_06apr2020_v0.txt"
setenv GSREF_SUMMER "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_nostarts_summer_27feb2024_v0.txt"
setenv GSREF_STARTS_9 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m9_27feb2024_v0.txt"
setenv GSREF_STARTS_8 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m8_27feb2024_v0.txt"
setenv GSREF_STARTS_7 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m7_27feb2024_v0.txt"
setenv GSREF_STARTS_6 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m6_27feb2024_v0.txt"
setenv GSREF_STARTS_5 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m5_27feb2024_v0.txt"
setenv GSREF_STARTS_4 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m4_27feb2024_v0.txt"
setenv GSREF_STARTS_2 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m2_27feb2024_v0.txt"
setenv GSREF_STARTS_12 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m12_27feb2024_v0.txt"
setenv GSREF_STARTS_11 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m11_27feb2024_v0.txt"
setenv GSREF_STARTS_10 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m10_27feb2024_v0.txt"
setenv GSREF_STARTS_1 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m1_27feb2024_v0.txt"
setenv GSPROTMP_D "${GE_DAT}/speciation/gspro_CB6R3_AE7_criteria_Spec_5_3_S2S_20230911_01nov2023_v0.txt"
setenv GSPROTMP_D1 "${GE_DAT}/speciation/gspro_CB6R3_AE7_criteria_tracer_Spec_5_3_S2S_20230911_01nov2023_v0.txt"
setenv GSREF_WINTER "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_nostarts_winter_27feb2024_v0.txt"
setenv GSREF_STARTS_3 "${GE_DAT}/speciation/gsref_MOVES4_custom_speciation_2022hc_all_starts_m3_27feb2024_v0.txt"
setenv REPCONFIG_INV "${GE_DAT}/smkreport/repconfig/repconfig_area_inv_2016beta_15nov2021_nf_v4.txt"
setenv REPCONFIG_TEMP "${GE_DAT}/smkreport/repconfig/repconfig_area_temporal_2016beta_15nov2021_nf_v1.txt"
setenv GSPROTMP_E "${GE_DAT}/speciation/gspro_CB6R3_AE7_integrate_MOVES_nonroad_Spec_5_3_S2S_20230911_09nov2023_v0.txt"
setenv GSPROTMP_M "${GE_DAT}/speciation/gspro_NMOG_HAPs_only_22dec2022_nf_v2.txt"
setenv GSPROTMP_E1 "${GE_DAT}/speciation/gspro_CB6R3_AE7_integrate_tracer_MOVES_nonroad_Spec_5_3_S2S_20230911_09nov2023_v0.txt"
setenv GSREFTMP_X1 "${GE_DAT}/speciation/gsref_chromium_nonroad_2014v1_platform_17jan2017_v0.txt"
setenv GSREFTMP_X2 "${GE_DAT}/speciation/gsref_metals_nonroad_2014v1_platform_17jan2017_v0.txt"
setenv GSPROTMP_X5 "${GE_DAT}/speciation/gspro_PM2_5_AE6_CROC_nonroad_DIESEL_PM_Spec_5_3_S2S_20230911_09nov2023_v0.txt"
setenv GSPROTMP_F1 "${GE_DAT}/speciation/gspro_Create_Speciate4_5_CB6CMAQ_MOVES_nonroad_haplist_13jul2017_nf_v1.txt"
setenv GSPROTMP_C1 "${GE_DAT}/speciation/gspro_PM2_5_AE6_nonroad_CROC_Spec_5_3_S2S_20230911_09nov2023_v0.txt"
setenv SUB_SEC_SOURCES "${GE_DAT}/sa/source_groups_nonroad_gas1_diesel2_16sep2022_nf_v1"
setenv EMISINV_B "${CASEINPUTS}/nonroad/2022proj_from_2020NEI_california_nonroad_for_SMOKE_24jan2024_nf_v1.csv"
setenv EMISINV_A "${CASEINPUTS}/nonroad/nonroad_ff10_2022hc_MOVES_ROC_AE6_13mar2024_v1.csv"
setenv INVTABLE "${GE_DAT}/invtable_2022platform_MOVES_nonroad_16jun2024_nf_v1.txt"


## Parameters for all sectors
setenv M3XTRACT_LENGTH "250000" ## Length of m3xtract extractions
setenv SPC "$EMF_SPC" ## Speciation type name
setenv PLATFORM "v9.1" ## Platform name
setenv FILL_ANNUAL "N" ## Fill annual values
setenv SMKINVEN_FORMULA "PMC=PM10-PM2_5" ## Formula for Smkinven
setenv SMK_DEFAULT_SRGID "100" ## Default surrogate code
setenv REPORT_DEFAULTS "Y" ## Report default profiles used
setenv SMK_AVEDAY_YN "N" ## Use average day emissions
setenv SMK_MAXWARNING "10" ## Maximum warnings printed
setenv SMK_MAXERROR "10000" ## Maximum errors printed
setenv FULLSCC_ONLY "Y" ## Match full SCCs
setenv RUN_HOLIDAYS "Y" ## Run holidays
setenv L_TYPE "all" ## Temporal type
setenv M_TYPE "all" ## Merge type
setenv RAW_DUP_CHECK "N" ## Check for duplicate sources
setenv SMK_SPECELEV_YN "Y" ## Laypoint uses Elevpoint to set sources for plume rise calc
setenv SMK_PING_METHOD "0" ## Plume-in-grid method
setenv INLINE_MODE "only" ## Run in "inline" mode
setenv RUN_PYTHON_ANNUAL "Y" ## Run script for Smkmerge annual totals
setenv NO_SPC_ZERO_EMIS "Y" ## Don't speciate zero emission SCCs
setenv WRF_VERSION "4" ## WRF version (affects afdust adjustments)
setenv DEFAULT_CONV_FAC_ERROR "Y" ## Error if profile missing from GSCNV
setenv OUTPUT_FORMAT "$EMF_AQM" ## Model output format
setenv SMKMERGE_CUSTOM_OUTPUT "Y" ## Custom merge output
setenv MRG_REPSTA_YN "N" ## Output state totals
setenv IOAPI_ISPH "20" ## I/O API Sphere type
setenv POLLUTANT_CONVERSION "Y" ## Use pollutant conversion
setenv RENORM_TPROF "Y" ## Renormalize temporal profiles
setenv OUTZONE "0" ## Output time zone
setenv MRG_REPCNY_YN "Y" ## Output county totals
setenv WEST_HSPHERE "Y" ## Western hemisphere?
setenv MRG_MARKETPEN_YN "N" ## Include market penetration


## Parameters specific to this sector and/or job
setenv FILL_ANNUAL "Y" ## Fill annual values
setenv SMK_ARTOPNT_YN "Y" ## Use area-to-point
setenv NONHAP_TYPE "VOC" ## Nonhap Type
setenv SMK_PROCESS_HAPS "" ## Use NHAPEXCLUDE file
setenv SMK_SUB_SECTOR_OUTPUT_YN "N" ## Generate subsector emissions
setenv SUBOUT02_NAME "nonroad_diesel" ## Generate subsector emissions - sector name2
setenv SUBOUT01_NAME "nonroad_gas" ## Generate subsector emissions - sector name
setenv SMKINVEN_FORMULA "PMC=PM10-PM25TOTAL" ## Formula for Smkinven
setenv POLLUTANT_CONVERSION "N" ## Use pollutant conversion

./smk_ar_monthly_emf_noqa_3day.csh $REGION_ABBREV $REGION_IOAPI_GRIDNAME -m "$RUN_MONTHS" $SPINUP_DURATION all