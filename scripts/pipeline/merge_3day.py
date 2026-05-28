#!/usr/bin/env python3
"""
Phase 3: Merge 3-day SMOKE outputs into daily merged NCFs for CMAQ.

For each of 3 dates, sum overlapping species across 15 ground-level sectors:
  - 9 area sectors (premerged/<sector>/)
  - 6 onroad modes (premerged/onroad/<MODE>/)
Output: 3 daily merged NCFs at merged_emis/cycle_<D1>_<D3>/

Inline sectors (ptfire-wild, pt_oilgas, ptnonipm, ptegu, cmv_c1c2, cmv_c3, MEGAN)
go to CMAQ separately as inline files and are NOT merged here.

Usage:
  python3 merge_3day.py <D1> <D2> <D3>
  e.g. python3 merge_3day.py 20260511 20260512 20260513
"""

import sys, os
from datetime import datetime
import netCDF4 as nc
import numpy as np

BASE = '/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT'
PREMERGED = f'{BASE}/premerged'

# Onroad modes (one NCF per mode per day in premerged/onroad/<MODE>/)
ONROAD_MODES = ['RPD', 'RPH', 'RPHO', 'RPP', 'RPS', 'RPV']

# Area sectors (each has its own subdir in premerged/<sector>/)
AREA_SECTORS = ['rwc', 'afdust', 'nonroad', 'nonpt', 'np_oilgas',
                'np_solvents', 'livestock', 'fertilizer', 'airports']

def merge_day(date_str, outdir):
    """Merge one day's gridded emissions into a single NCF."""
    # Build the sector file map
    files = {}
    for mode in ONROAD_MODES:
        files[f'ONROAD_{mode}'] = f'{PREMERGED}/onroad/{mode}/emis_05_{mode}_onroad_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf'
    for sec in AREA_SECTORS:
        files[sec.upper()] = f'{PREMERGED}/{sec}/emis_05_{sec}_{date_str}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf'

    outfile = f'{outdir}/emis_mole_merged_{date_str}_AIRPACT_04km.ncf'
    
    if os.path.exists(outfile):
        print(f"  {date_str}: output already exists, skipping ({outfile})")
        return
    
    print(f"\n{'='*70}")
    print(f"Processing {date_str}")
    print(f"{'='*70}")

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

def main():
    if len(sys.argv) != 4:
        print(f"Usage: {sys.argv[0]} <D1> <D2> <D3>")
        print(f"  e.g. {sys.argv[0]} 20260511 20260512 20260513")
        sys.exit(1)

    D1, D2, D3 = sys.argv[1], sys.argv[2], sys.argv[3]
    
    # Validate
    for d in [D1, D2, D3]:
        try:
            datetime.strptime(d, '%Y%m%d')
        except ValueError:
            print(f"ERROR: invalid date format: {d}")
            sys.exit(1)
    
    # Output dir for the cycle
    OUTDIR = f'{BASE}/merged_emis/cycle_{D1}_{D3}'
    os.makedirs(OUTDIR, exist_ok=True)
    
    print(f"=== Phase 3: Merge ===")
    print(f"Cycle dates: {D1} {D2} {D3}")
    print(f"Output dir:  {OUTDIR}")
    
    for date_str in [D1, D2, D3]:
        merge_day(date_str, OUTDIR)
    
    print(f"\n{'='*70}")
    print(f"=== Phase 3 complete ===")
    print(f"Output directory: {OUTDIR}")
    print(f"{'='*70}")
    # List final outputs
    import glob
    outputs = sorted(glob.glob(f'{OUTDIR}/emis_mole_merged_*.ncf'))
    for f in outputs:
        size_mb = os.path.getsize(f)/(1024*1024)
        print(f"  {os.path.basename(f)}: {size_mb:.1f} MB")

if __name__ == '__main__':
    main()
