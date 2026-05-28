#!/usr/bin/env python3
"""
Phase 2: TFLAG relabel for 3-day SMOKE pipeline.

Walks premerged/ (gridded area) and smoke_out/.../cmaq_cb6ae7/ (point inline) for
sector NCFs dated at SOURCE_YEAR for the specific 3-day window. For each such NCF:
  - Copies to a new file with TARGET_YEAR in the filename
  - Updates SDATE attribute
  - Updates all TFLAG[*,*,0] entries (year-shift)
  - Leaves source NCF intact (cycle re-runnable)

Strict source matching: only files of the form
  emis_NN_<sector>_<YYYYMMDD>_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf  (area)
  inln_NN_<sector>_<YYYYMMDD>_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf  (inline)
are considered source. Files with extra suffixes (e.g. _LOW_MAG_PROBLEMATIC, 
_relabeled_to_*) are ignored.

Usage:
  python3 relabel_tflag.py SOURCE_DATE_D1 SOURCE_DATE_D3 TARGET_YEAR
  e.g. python3 relabel_tflag.py 20220511 20220513 2026
"""

import sys, os, shutil, glob
from datetime import datetime, timedelta
import netCDF4 as nc
import numpy as np

BASE = '/data/lab/meng/priom_zarrah/SMOKEv5.2/EPM_2022v1/v1/AIRPACT'

AREA_SECTORS = ['nonpt', 'np_oilgas', 'np_solvents', 'rwc', 'nonroad',
                'afdust', 'livestock', 'fertilizer', 'airports']
INLINE_SECTORS = ['pt_oilgas', 'ptnonipm', 'ptegu',
                  'cmv_c1c2_12', 'cmv_c3_12']

def yyyymmdd_to_jday(s):
    d = datetime.strptime(s, '%Y%m%d')
    return int(f"{d.year}{d.timetuple().tm_yday:03d}")

def shift_jday(jday, target_year):
    src_year = jday // 1000
    ddd = jday % 1000
    src_dt = datetime.strptime(f"{src_year}{ddd:03d}", "%Y%j")
    tgt_dt = src_dt.replace(year=target_year)
    return target_year * 1000 + tgt_dt.timetuple().tm_yday

def list_cycle_dates(d1, d3):
    """Return list of YYYYMMDD strings from d1 to d3 inclusive."""
    a = datetime.strptime(d1, '%Y%m%d')
    b = datetime.strptime(d3, '%Y%m%d')
    out = []
    while a <= b:
        out.append(a.strftime('%Y%m%d'))
        a += timedelta(days=1)
    return out

def relabel_one(src_path, src_ymd, tgt_ymd, target_year):
    """Copy src to target-named version, update SDATE/TFLAG."""
    src_dir = os.path.dirname(src_path)
    src_fname = os.path.basename(src_path)
    dst_fname = src_fname.replace(src_ymd, tgt_ymd, 1)
    
    if dst_fname == src_fname:
        return ('error', f'no rename: {src_fname}')
    
    dst_path = os.path.join(src_dir, dst_fname)
    
    # Skip if already exists with correct SDATE
    if os.path.exists(dst_path):
        try:
            with nc.Dataset(dst_path) as ds:
                if ds.SDATE // 1000 == target_year:
                    return ('skip', dst_path)
        except: pass
    
    shutil.copy2(src_path, dst_path)
    src_year = int(src_ymd[:4])
    
    with nc.Dataset(dst_path, 'a') as ds:
        old_sdate = ds.SDATE
        ds.SDATE = shift_jday(old_sdate, target_year)
        if 'TFLAG' in ds.variables:
            tflag = ds.variables['TFLAG'][:]
            unique_jdays = np.unique(tflag[..., 0])
            for ujd in unique_jdays:
                if ujd <= 0 or ujd // 1000 != src_year:
                    continue
                new_jd = shift_jday(int(ujd), target_year)
                tflag[..., 0] = np.where(tflag[..., 0] == ujd, new_jd, tflag[..., 0])
            ds.variables['TFLAG'][:] = tflag
    
    return ('relabeled', dst_path)

def main():
    if len(sys.argv) != 4:
        print(f"Usage: {sys.argv[0]} SOURCE_DATE_D1 SOURCE_DATE_D3 TARGET_YEAR")
        sys.exit(1)
    
    src_d1, src_d3 = sys.argv[1], sys.argv[2]
    target_year = int(sys.argv[3])
    src_year = int(src_d1[:4])
    
    cycle_dates_src = list_cycle_dates(src_d1, src_d3)
    cycle_dates_tgt = []
    for src_ymd in cycle_dates_src:
        jd = yyyymmdd_to_jday(src_ymd)
        tjd = shift_jday(jd, target_year)
        tgt_ymd = datetime.strptime(f"{tjd//1000}{tjd%1000:03d}", "%Y%j").strftime("%Y%m%d")
        cycle_dates_tgt.append(tgt_ymd)
    
    print(f"Source dates: {cycle_dates_src}")
    print(f"Target dates: {cycle_dates_tgt}")
    print()
    
    n_relabeled, n_skipped, n_error = 0, 0, 0
    
    def process(sector_group, sectors, prefix, subdir):
        nonlocal n_relabeled, n_skipped, n_error
        print(f"=== {sector_group} ===")
        for sector in sectors:
            sec_dir = f"{BASE}/{subdir}/{sector}" if subdir == 'premerged' else \
                      f"{BASE}/smoke_out/AIRPACT/AIRPACT_04km/cmaq_cb6ae7/{sector}"
            sec_files = []
            for src_ymd, tgt_ymd in zip(cycle_dates_src, cycle_dates_tgt):
                # STRICT canonical pattern: prefix_NN_sector_YYYYMMDD_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf
                pat = f"{sec_dir}/{prefix}_*_{sector}_{src_ymd}_AIRPACT_04km_cmaq_cb6ae7_AIRPACT.ncf"
                matches = sorted(glob.glob(pat))
                for m in matches:
                    sec_files.append((m, src_ymd, tgt_ymd))
            
            if not sec_files:
                print(f"  {sector}: no source files")
                continue
            print(f"  {sector}: {len(sec_files)} source NCFs")
            for src, src_ymd, tgt_ymd in sec_files:
                result, info = relabel_one(src, src_ymd, tgt_ymd, target_year)
                if result == 'relabeled':
                    print(f"    [relabeled] {os.path.basename(info)}")
                    n_relabeled += 1
                elif result == 'skip':
                    print(f"    [skip]      {os.path.basename(info)}")
                    n_skipped += 1
                else:
                    print(f"    [error]     {info}")
                    n_error += 1
    
    process('Area sectors (premerged/)', AREA_SECTORS, 'emis', 'premerged')
    print()
    process('Inline point/CMV sectors (smoke_out/)', INLINE_SECTORS, 'inln', 'smoke_out')
    
    print()
    print(f"=== Summary ===")
    print(f"  Relabeled: {n_relabeled}")
    print(f"  Skipped:   {n_skipped}")
    print(f"  Errors:    {n_error}")

if __name__ == '__main__':
    main()
