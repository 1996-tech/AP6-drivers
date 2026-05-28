#!/usr/bin/env python3
"""
Operational METMOVES generator for 3-day SMOKE pipeline.

Reads MCIP METCRO2D TEMP2 for D1, D2, D3 PLUS D3+1 (lookahead day).
The +1 lookahead is required because Movesmrg for RPP (parking emissions)
needs next-day MAXTEMP to compute overnight parking emissions that span
the day boundary.

Writes SMOKE_DAILY_<YYYY>_AIRPACT_04km_<JDAY1>-<JDAY3>.ncf (4 timesteps,
covering JDAY1 to JDAY3+1).

Usage:
  python3 generate_metmoves_cycle.py <D1> <D2> <D3>
"""
import sys, os
from datetime import datetime, timedelta
from netCDF4 import Dataset
import numpy as np

TEMPLATE = "/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/ge_dat/onroad/SMOKE_DAILY_2025_AIRPACT_04km_2025182-2025213.ncf"
GE_DAT_ONROAD = "/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/ge_dat/onroad"
MET_DIR = "/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/met/2025/AIRPACT_04km"

def ymd_to_jday(s):
    d = datetime.strptime(s, "%Y%m%d")
    return d.year * 1000 + d.timetuple().tm_yday

def ymd_to_yymdd(s):
    return datetime.strptime(s, "%Y%m%d").strftime("%y%m%d")

def day_plus_one(ymd):
    """20260513 -> 20260514"""
    d = datetime.strptime(ymd, "%Y%m%d") + timedelta(days=1)
    return d.strftime("%Y%m%d")

def main():
    if len(sys.argv) != 4:
        print(f"Usage: {sys.argv[0]} <D1> <D2> <D3>")
        sys.exit(1)
    
    D1, D2, D3 = sys.argv[1], sys.argv[2], sys.argv[3]
    D4 = day_plus_one(D3)  # lookahead for RPP

    # Build day list: D1, D2, D3, D4 (4 days total)
    DAYS_FULL = []
    for ymd in [D1, D2, D3, D4]:
        DAYS_FULL.append((ymd_to_yymdd(ymd), ymd_to_jday(ymd), ymd))
    
    YYYY = D1[:4]
    JDAY1 = DAYS_FULL[0][1]
    JDAY3 = DAYS_FULL[2][1]  # output filename still uses D3 (the actual end of cycle)
    
    DST = f"{GE_DAT_ONROAD}/SMOKE_DAILY_{YYYY}_AIRPACT_04km_{JDAY1}-{JDAY3}.ncf"
    
    print(f"=== METMOVES generator (with +1 lookahead) ===")
    print(f"  Cycle dates: {D1} {D2} {D3}")
    print(f"  Lookahead:   {D4} (for RPP parking emissions)")
    print(f"  Output:      {DST}")
    print(f"  MCIP source: {MET_DIR}")
    print()

    # Check which MCIP files exist
    DAYS = []
    missing_d4 = False
    for met_suffix, jday, ymd in DAYS_FULL:
        f = f"{MET_DIR}/METCRO2D_{met_suffix}"
        if os.path.exists(f):
            DAYS.append((met_suffix, jday, ymd))
        else:
            if ymd == D4:
                print(f"  WARNING: Lookahead MCIP {met_suffix} not found; reusing D3 data for D4 slot")
                missing_d4 = True
            else:
                print(f"  ERROR: Required MCIP file missing: {f}")
                sys.exit(1)
    
    # Read template
    with Dataset(TEMPLATE, 'r') as src:
        nrows = src.dimensions['ROW'].size
        ncols = src.dimensions['COL'].size
        src_attrs = {a: src.getncattr(a) for a in src.ncattrs()}
    
    # Compute MIN/MAX for each AVAILABLE day
    daily_min, daily_max, daily_meta = [], [], []
    for met_suffix, jday, ymd in DAYS:
        fpath = f"{MET_DIR}/METCRO2D_{met_suffix}"
        print(f"Reading {fpath} for {ymd} (Julian {jday})...")
        with Dataset(fpath, 'r') as mc:
            temp2 = mc.variables['TEMP2'][:24, 0, :, :]
            min_F = ((temp2.min(axis=0) - 273.15) * 9/5 + 32).astype(np.float32)
            max_F = ((temp2.max(axis=0) - 273.15) * 9/5 + 32).astype(np.float32)
            daily_min.append(min_F)
            daily_max.append(max_F)
            daily_meta.append((jday, ymd))
            print(f"  MIN: {min_F.min():.1f} to {min_F.max():.1f} F, mean {min_F.mean():.1f}")
            print(f"  MAX: {max_F.min():.1f} to {max_F.max():.1f} F, mean {max_F.mean():.1f}")
    
    # If D4 missing, duplicate D3 data into D4 slot
    if missing_d4:
        d4_jday = ymd_to_jday(D4)
        daily_min.append(daily_min[-1])  # reuse D3 values
        daily_max.append(daily_max[-1])
        daily_meta.append((d4_jday, D4))
        print(f"  D4 ({D4}, Julian {d4_jday}): reused D3 MIN/MAX as fallback")
    
    today_jday = datetime.now().year * 1000 + datetime.now().timetuple().tm_yday
    
    print(f"\nWriting {DST} with {len(daily_min)} timesteps...")
    with Dataset(DST, 'w', format='NETCDF3_CLASSIC') as dst:
        dst.createDimension('TSTEP', None)
        dst.createDimension('DATE-TIME', 2)
        dst.createDimension('LAY', 1)
        dst.createDimension('VAR', 2)
        dst.createDimension('ROW', nrows)
        dst.createDimension('COL', ncols)
        
        for k, v in src_attrs.items():
            dst.setncattr(k, v)
        dst.setncattr('SDATE', np.int32(JDAY1))
        dst.setncattr('STIME', np.int32(0))
        dst.setncattr('TSTEP', np.int32(240000))
        dst.setncattr('CDATE', np.int32(today_jday))
        dst.setncattr('WDATE', np.int32(today_jday))
        dst.setncattr('HISTORY',
            f'Built from AIRPACT MCIP METCRO2D {D1}-{D3} +1 lookahead day, generate_metmoves_cycle.py')
        dst.setncattr('FILEDESC',
            f'Gridded min/max temperatures for AIRPACT {YYYY} JDAY {JDAY1}-{JDAY3} +1 lookahead')
        
        tflag = dst.createVariable('TFLAG', 'i4', ('TSTEP', 'VAR', 'DATE-TIME'))
        tflag.units = "<YYYYDDD,HHMMSS>"
        tflag.long_name = "TFLAG           "
        tflag.var_desc = "Timestep-valid flags:  (1) YYYYDDD or (2) HHMMSS                                "
        
        mt = dst.createVariable('MINTEMP', 'f4', ('TSTEP', 'LAY', 'ROW', 'COL'))
        mt.long_name = "MINTEMP         "
        mt.units = "Fahrenheit      "
        mt.var_desc = "Daily minimum temperature by cell                                               "
        
        mx = dst.createVariable('MAXTEMP', 'f4', ('TSTEP', 'LAY', 'ROW', 'COL'))
        mx.long_name = "MAXTEMP         "
        mx.units = "Fahrenheit      "
        mx.var_desc = "Daily maximum temperature by cell                                               "
        
        for d, (jday, ymd) in enumerate(daily_meta):
            mt[d, 0, :, :] = daily_min[d]
            mx[d, 0, :, :] = daily_max[d]
            tflag[d, 0, :] = [jday, 0]
            tflag[d, 1, :] = [jday, 0]
    
    with Dataset(DST, 'r') as d:
        print(f"\n=== Verification ===")
        print(f"  SDATE: {d.getncattr('SDATE')}")
        print(f"  TSTEP dim: {d.dimensions['TSTEP'].size}")
        for i in range(d.dimensions['TSTEP'].size):
            print(f"  TFLAG[{i}]: {d.variables['TFLAG'][i,0,:].tolist()}")
    print(f"\nMETMOVES path: {DST}")

if __name__ == "__main__":
    main()
