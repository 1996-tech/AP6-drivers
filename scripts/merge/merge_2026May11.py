#!/usr/bin/env python3
"""Merge AIRPACT v6 gridded emissions for May 11, 2026.
Sum overlapping variables across the 15 ground-level sectors.
Inline sectors (ptfire-wild, pt_oilgas, ptnonipm, ptegu, cmv_c1c2, cmv_c3, MEGAN) 
go directly to CMAQ separately and are NOT merged here."""

import netCDF4 as nc
import numpy as np
import os
from datetime import date

def merge_day(dt):
    PREMERGED = '/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/premerged'
    OUTDIR = '/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/merged_emis/2026May11'
    date_str = dt.strftime('%Y%m%d')

    # All filenames use 'emis_05_' prefix (May = month 05)
    
    files = {
        'ONROAD_RPD':  f'{PREMERGED}/onroad/RPD/emis_05_RPD_onroad_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'ONROAD_RPH':  f'{PREMERGED}/onroad/RPH/emis_05_RPH_onroad_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'ONROAD_RPHO': f'{PREMERGED}/onroad/RPHO/emis_05_RPHO_onroad_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'ONROAD_RPP':  f'{PREMERGED}/onroad/RPP/emis_05_RPP_onroad_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'ONROAD_RPS':  f'{PREMERGED}/onroad/RPS/emis_05_RPS_onroad_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'ONROAD_RPV':  f'{PREMERGED}/onroad/RPV/emis_05_RPV_onroad_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'RWC':         f'{PREMERGED}/rwc/emis_05_rwc_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'AFDUST':      f'{PREMERGED}/afdust/emis_05_afdust_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'NONROAD':     f'{PREMERGED}/nonroad/emis_05_nonroad_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'NONPT':       f'{PREMERGED}/nonpt/emis_05_nonpt_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'NP_OILGAS':   f'{PREMERGED}/np_oilgas/emis_05_np_oilgas_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'NP_SOLVENTS': f'{PREMERGED}/np_solvents/emis_05_np_solvents_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'LIVESTOCK':   f'{PREMERGED}/livestock/emis_05_livestock_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'FERTILIZER':  f'{PREMERGED}/fertilizer/emis_05_fertilizer_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
        'AIRPORTS':    f'{PREMERGED}/airports/emis_05_airports_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf',
    }

    outfile = f'{OUTDIR}/emis_mole_merged_{date_str}_AIRPACT_04km.ncf'
    if os.path.exists(outfile):
        print(f"  {date_str} already exists - skipping")
        return
    print(f"Processing {date_str}...")
    print("=" * 70)

    datasets = {}
    template = None
    missing = []
    for name, fpath in files.items():
        if not os.path.exists(fpath):
            missing.append((name, fpath))
            print(f"  WARNING: {name} not found at {fpath}")
            continue
        ds = nc.Dataset(fpath, 'r')
        nsteps = len(ds.dimensions['TSTEP'])
        if nsteps == 0:
            print(f"  WARNING: {name} has 0 timesteps - skipping")
            ds.close()
            continue
        datasets[name] = ds
        if template is None:
            template = ds
        nvars = len([v for v in ds.variables if v != 'TFLAG'])
        print(f"  Opened {name:14s}: TSTEP={nsteps}, NVARS={nvars}")

    if template is None:
        print(f"  ERROR: No valid files for {date_str}")
        return

    print(f"\n  Total: {len(datasets)} sectors opened, {len(missing)} missing")
    if missing:
        print(f"  MISSING: {[m[0] for m in missing]}")

    nsteps = len(template.dimensions['TSTEP'])
    nrows = len(template.dimensions['ROW'])
    ncols = len(template.dimensions['COL'])
    nlays = len(template.dimensions['LAY'])
    print(f"  Grid: TSTEP={nsteps}, LAY={nlays}, ROW={nrows}, COL={ncols}")

    all_vars = set()
    for ds in datasets.values():
        for v in ds.variables:
            if v != 'TFLAG':
                all_vars.add(v)
    all_vars = sorted(all_vars)
    print(f"  Unique merged species: {len(all_vars)}")

    out = nc.Dataset(outfile, 'w', format='NETCDF3_CLASSIC')
    out.createDimension('TSTEP', None)
    out.createDimension('DATE-TIME', 2)
    out.createDimension('LAY', nlays)
    out.createDimension('VAR', len(all_vars))
    out.createDimension('ROW', nrows)
    out.createDimension('COL', ncols)

    for attr in template.ncattrs():
        setattr(out, attr, getattr(template, attr))
    out.NVARS = len(all_vars)
    out.STIME = 80000

    tflag = out.createVariable('TFLAG', 'i4', ('TSTEP', 'VAR', 'DATE-TIME'))
    tflag.units = '<YYYYDDD,HHMMSS>'
    tflag.long_name = 'TFLAG'
    tflag.var_desc = 'Timestep-valid flags:  (1) YYYYDDD or (2) HHMMSS'
    template_tflag = template.variables['TFLAG'][:, 0, :]
    for v in range(len(all_vars)):
        tflag[:, v, :] = template_tflag

    print(f"\n  Summing emissions across sectors...")
    for varname in all_vars:
        src_var = None
        for ds in datasets.values():
            if varname in ds.variables:
                src_var = ds.variables[varname]
                break
        var = out.createVariable(varname, 'f4', ('TSTEP', 'LAY', 'ROW', 'COL'))
        for attr in src_var.ncattrs():
            setattr(var, attr, getattr(src_var, attr))
        summed = np.zeros((nsteps, nlays, nrows, ncols), dtype=np.float32)
        for sname, ds in datasets.items():
            if varname in ds.variables:
                summed += ds.variables[varname][:]
        var[:] = summed

    out.setncattr('VAR-LIST', ''.join([f'{v:16s}' for v in all_vars]))

    for ds in datasets.values():
        ds.close()
    out.close()
    print(f"\n  ✓ Created {outfile}")
    print(f"    Size: {os.path.getsize(outfile)/(1024*1024):.1f} MB")

if __name__ == '__main__':
    os.makedirs('/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT/merged_emis/2026May11', exist_ok=True)
    merge_day(date(2026, 5, 11))
    print("\nDone!")
