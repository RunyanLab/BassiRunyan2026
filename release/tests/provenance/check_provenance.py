"""Provenance test: rebuild data/ from the full analysis outputs and compare with the files in data/.

Runs the scripts in extraction/ (build_neurons, build_fig1, build_fig2, build_fig3, build_ed) unchanged, but
writes their output to a temporary folder, then compares every file with the one in data/:
  identical   byte-for-byte the same
  equal       same columns, rows and text; numbers equal within 1e-9 relative (CSV) or exactly (MAT)
  DIFFERS     anything else (details printed)
  MISSING     in data/ but not rebuilt, or rebuilt but not in data/

Usage (from the repository root):
  python3 tests/provenance/check_provenance.py "/path/to/Bassi et al analysis from Connie"
The folder must contain Bassi2025/ and figure_check_2026-11-04/. Needs numpy, pandas, scipy, h5py.
Writes tests/provenance/provenance_report.txt. Exit code 0 if every file is identical or equal.
"""
import os, sys, runpy, tempfile, shutil, filecmp, io, contextlib, datetime
import numpy as np, pandas as pd, scipy.io as sio

REL = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EX, DATA = os.path.join(REL, 'extraction'), os.path.join(REL, 'data')
SCRIPTS = ['build_neurons.py', 'build_fig1.py', 'build_fig2.py', 'build_fig3.py', 'build_ed.py']


def rebuild(src_root, out):
    sys.path.insert(0, EX)
    import common                                   # the build scripts do `from common import *`
    common.SRC = os.path.join(src_root, 'Bassi2025')
    common.FC = os.path.join(src_root, 'figure_check_2026-11-04')
    common.DATA = out                               # out() and DATA now point at the temporary folder
    for d in (common.SRC, common.FC):
        if not os.path.isdir(d):
            sys.exit(f'not found: {d}')
    log = io.StringIO()
    for s in SCRIPTS:
        with contextlib.redirect_stdout(log):
            runpy.run_path(os.path.join(EX, s), run_name='__main__')
    return log.getvalue()


def files(root):
    return sorted(os.path.relpath(os.path.join(d, f), root).replace(os.sep, '/')
                  for d, _, fs in os.walk(root) for f in fs if not f.startswith('.'))


def cmp_csv(a, b):
    A, B = pd.read_csv(a), pd.read_csv(b)
    if list(A.columns) != list(B.columns):
        return f'columns differ: {list(A.columns)} vs {list(B.columns)}'
    if len(A) != len(B):
        return f'rows differ: {len(A)} vs {len(B)}'
    out = []
    for c in A.columns:
        x, y = A[c], B[c]
        if pd.api.types.is_numeric_dtype(x) and pd.api.types.is_numeric_dtype(y):
            x, y = x.to_numpy(float), y.to_numpy(float)
            nan = np.isnan(x) != np.isnan(y)
            d = np.abs(x - y) / np.maximum(np.abs(y), 1e-12); d[np.isnan(x) & np.isnan(y)] = 0
            if nan.any() or np.nanmax(d, initial=0) > 1e-9:
                out.append(f'{c}: {int(nan.sum() + (d > 1e-9).sum())} values differ (max rel {np.nanmax(d, initial=0):.2g})')
        elif not (x.astype(str) == y.astype(str)).all():
            k = np.flatnonzero(x.astype(str).to_numpy() != y.astype(str).to_numpy())
            out.append(f'{c}: {len(k)} text values differ (row {k[0] + 2}: {x.iloc[k[0]]!r} vs {y.iloc[k[0]]!r})')
    return '; '.join(out)


def flat(v, pre=''):
    if isinstance(v, dict):
        r = {}
        for k, w in v.items():
            if not k.startswith('__'):
                r.update(flat(w, f'{pre}{k}.'))
        return r
    if hasattr(v, '_fieldnames'):
        return flat({f: getattr(v, f) for f in v._fieldnames}, pre)
    return {pre.rstrip('.'): v}


def cmp_mat(a, b):
    A = flat(sio.loadmat(a, squeeze_me=True, struct_as_record=False))
    B = flat(sio.loadmat(b, squeeze_me=True, struct_as_record=False))
    if set(A) != set(B):
        return f'variables differ: {sorted(set(A) ^ set(B))}'
    out = []
    for k in A:
        x, y = np.asarray(A[k]), np.asarray(B[k])
        if x.shape != y.shape:
            out.append(f'{k}: shape {x.shape} vs {y.shape}')
        elif x.dtype.kind in 'fiu' and y.dtype.kind in 'fiu':
            if not np.array_equal(x, y, equal_nan=x.dtype.kind == 'f'):
                out.append(f'{k}: {int((x != y).sum())} values differ')
        elif not all(str(p) == str(q) for p, q in zip(x.ravel(), y.ravel())):
            out.append(f'{k}: values differ')
    return '; '.join(out)


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser('~/mnt/Bassi et al analysis from Connie')
    tmp = tempfile.mkdtemp(prefix='bassi_provenance_')
    try:
        log = rebuild(src, tmp)
        have, new = files(DATA), files(tmp)
        lines, bad = [], 0
        for f in sorted(set(have) | set(new)):
            if f not in new:
                st, msg = 'MISSING', 'in data/ but not produced by extraction/'
            elif f not in have:
                st, msg = 'MISSING', 'produced by extraction/ but not in data/'
            elif filecmp.cmp(os.path.join(DATA, f), os.path.join(tmp, f), shallow=False):
                st, msg = 'identical', ''
            else:
                fn = cmp_csv if f.endswith('.csv') else cmp_mat if f.endswith('.mat') else None
                msg = fn(os.path.join(DATA, f), os.path.join(tmp, f)) if fn else 'binary differs'
                st = 'DIFFERS' if msg else 'equal'
            bad += st in ('DIFFERS', 'MISSING')
            lines.append(f'{st:9s} {f}' + (f'\n          {msg}' if msg else ''))
        n = len(set(have) | set(new))
        head = (f'Provenance check {datetime.datetime.now():%Y-%m-%d %H:%M}: data/ rebuilt from {src}\n'
                f'{n} files: {sum(l.startswith("identical") for l in lines)} identical, '
                f'{sum(l.startswith("equal") for l in lines)} equal (not byte-identical), {bad} DIFFER or MISSING\n')
        report = head + '\n' + '\n'.join(lines) + '\n\n---- extraction output\n' + log
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'provenance_report.txt'), 'w') as fh:
            fh.write(report)
        print(head + '\n'.join(l for l in lines if not l.startswith('identical')))
        sys.exit(1 if bad else 0)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == '__main__':
    main()
