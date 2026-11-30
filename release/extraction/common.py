import os, numpy as np, pandas as pd, scipy.io as sio
H = os.path.expanduser('~/mnt')
SRC = f'{H}/Bassi et al analysis from Connie/Bassi2025'      # Connie's results folder (W:/Connie/results/Bassi2025)
FC = f'{H}/Bassi et al analysis from Connie/figure_check_2026-11-04'
REL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = f'{REL}/data'

def out(fig):
    d = f'{DATA}/{fig}'; os.makedirs(d, exist_ok=True); return d

def savemat(fn, dct):
    """Compressed MAT (v7-compatible) readable by MATLAB and Octave."""
    sio.savemat(fn, dct, do_compression=True, long_field_names=True, oned_as='column')

def to_csv(df, fn, digits=7):
    for c in df.columns:   # the MATLAB reader splits on commas: no commas inside text fields
        if df[c].dtype == object or str(df[c].dtype).startswith('str'):
            assert not df[c].astype(str).str.contains(',').any(), (fn, c)
    df.to_csv(fn, index=False, float_format=f'%.{digits}g')

def sessions():
    return pd.read_csv(f'{FC}/lme_main_figs_2026-11-15/session_mouse_map.csv')
