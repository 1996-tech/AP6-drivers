#!/usr/bin/env python3
"""
Generate METMOVES file for May 11-13 2026 AIRPACT_04km domain.

Reads MCIP METCRO2D TEMP2 for each day, computes daily min/max, writes
SMOKE_DAILY_2026_AIRPACT_04km_2026131-2026133.ncf.

Approach: Same as extend_metmoves_to_aug1.py (UTC-window min/max).
The official met4moves does local-time-adjusted min/max, but the UTC approach
matches what we've already validated for the Jul 1 RPD/RPV runs.
"""
from netCDF4 import Dataset
import numpy as np

TEMPLATE = "/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/ge_dat/onroad/SMOKE_DAILY_2025_AIRPACT_04km_2025182-2025213.ncf"
DST      = "/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/ge_dat/onroad/SMOKE_DAILY_2026_AIRPACT_04km_2026131-2026133.ncf"
MET_DIR  = "/weka/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/met/2025/AIRPACT_04km"

DAYS = [
    ("260511", 2026131),  # May 11 2026
    ("260512", 2026132),  # May 12 2026
    ("260513", 2026133),  # May 13 2026
]

# Read template for dimensions and attributes
with Dataset(TEMPLATE, 'r') as src:
    nrows = src.dimensions['ROW'].size
    ncols = src.dimensions['COL'].size
    src_attrs = {a: src.getncattr(a) for a in src.ncattrs()}

# Compute MIN/MAX for each day
daily_min = []
daily_max = []
for met_suffix, jday in DAYS:
    fpath = f"{MET_DIR}/METCRO2D_{met_suffix}"
    print(f"Reading {fpath} for Julian {jday}...")
    with Dataset(fpath, 'r') as mc:
        temp2 = mc.variables['TEMP2'][:24, 0, :, :]  # 24 hours, layer 0
        min_F = ((temp2.min(axis=0) - 273.15) * 9/5 + 32).astype(np.float32)
        max_F = ((temp2.max(axis=0) - 273.15) * 9/5 + 32).astype(np.float32)
        daily_min.append(min_F)
        daily_max.append(max_F)
        print(f"  MIN: {min_F.min():.1f} to {min_F.max():.1f} F, mean {min_F.mean():.1f}")
        print(f"  MAX: {max_F.min():.1f} to {max_F.max():.1f} F, mean {max_F.mean():.1f}")

# Write new METMOVES
print(f"\nWriting {DST}...")
with Dataset(DST, 'w', format='NETCDF3_CLASSIC') as dst:
    dst.createDimension('TSTEP', None)
    dst.createDimension('DATE-TIME', 2)
    dst.createDimension('LAY', 1)
    dst.createDimension('VAR', 2)
    dst.createDimension('ROW', nrows)
    dst.createDimension('COL', ncols)

    for k, v in src_attrs.items():
        dst.setncattr(k, v)
    dst.setncattr('HISTORY', 'Built from AIRPACT MCIP METCRO2D May 11-13 2026 (UTC min/max) for single-day onroad SMOKE-MOVES')
    dst.setncattr('FILEDESC', 'Met4moves-style gridded min/max temperatures for AIRPACT 2026 May 11-13')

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

    for d, (_, jday) in enumerate(DAYS):
        mt[d, 0, :, :] = daily_min[d]
        mx[d, 0, :, :] = daily_max[d]
        tflag[d, 0, :] = [jday, 0]
        tflag[d, 1, :] = [jday, 0]

# Verify
with Dataset(DST, 'r') as d:
    print(f"\n=== New METMOVES: {DST} ===")
    print(f"  TSTEP: {d.dimensions['TSTEP'].size}")
    print(f"  VAR:   {d.dimensions['VAR'].size}")
    for i in range(d.dimensions['TSTEP'].size):
        print(f"  TFLAG[{i}]: {d.variables['TFLAG'][i].tolist()}")
