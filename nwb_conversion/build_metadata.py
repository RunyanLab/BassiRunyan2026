"""Build subjects.csv and sessions.csv for the Bassi et al. DANDI conversion
from Connie's inventory workbook (inventory.xlsx) plus the reviewer-cohort
session lists recorded in the project docs."""
import csv, openpyxl, re
wb = openpyxl.load_workbook('inventory.xlsx')

def norm(m):  # LD-1-00 -> LD1-00, KW-2-1L -> KW2-1L
    m = m.split('(')[0].strip()
    return re.sub(r'^([A-Z]+)-(\d+)', r'\1\2', m)

# ---- subjects (Surgery sheet) ----
subj = {}
for row in wb['Surgery'].iter_rows(min_row=2, values_only=True):
    if not row[0]: continue
    sid = norm(str(row[0]))
    subj[sid] = dict(subject_id=sid, sex=row[2], genotype=row[3],
                     date_of_birth=str(row[4])[:10] if row[4] else '',
                     surgery_date=str(row[7])[:10] if row[7] else '',
                     surgery=row[6], virus=row[8])

# ---- main + control sessions (Datasets sheet, blue rows) ----
main = {'HA1-00','HA2-1L','HA10-1L','HA11-1R','HE4-1L1R'}
control = {'HA12-00','HA13-1L'}
sessions = []
ws = wb['Datasets']; mouse = None
for r in range(6, ws.max_row+1):
    a, d = ws.cell(r,1).value, ws.cell(r,2).value
    if a and d and '-' in str(a) and any(ch.isdigit() for ch in str(a)):
        mouse = norm(str(a).split()[0])
    f = ws.cell(r,2).fill
    col = f.fgColor.rgb if f and f.fill_type else None
    if col not in ('FFC9DAF8','FFA4C2F4') or not mouse.startswith(('HA','HE')): continue
    date = str(d)[:10]
    if mouse in main: cohorts = ['main']
    elif mouse in control: cohorts = ['opto_control']
    elif mouse == 'HE1-00':
        cohorts = ['main','opto_control'] if date == '2023-05-30' else ['opto_control']
    else: continue
    sessions.append(dict(subject_id=mouse, session_date=date, cohorts=';'.join(cohorts),
        rig='Investigator', server=f"Runyan{int(ws.cell(r,3).value)}",
        depth_um=ws.cell(r,4).value or '', protocol=str(ws.cell(r,5).value or '').replace('\n',' '),
        notes=str(ws.cell(r,20).value or '').replace('\n',' ')))

# ---- reviewer cohort (from reviewer_figure_tracking.md / passive_corridor_cohort.md) ----
rev = {
 'fm_sweep_1000ms': {'LD2-1L':['08-24','08-26','08-31'], 'LD1-00':['08-24','09-07','09-08','09-09','09-10'],
                     'LD5-00':['08-25','08-26','08-27','09-07','09-10'], 'KW2-1L':['08-03','08-04','08-05','08-07'],
                     'KN8-3L':['07-28','07-29','08-03','08-05','08-07']},
 'sam_100ms':       {'KN8-3L':['06-15','06-16'], 'LD1-00':['09-16','09-17'], 'LD5-00':['09-16','09-17']},
 'passive_corridor':{'LD2-1L':['08-24','08-26','08-31'], 'LD1-00':['08-24'], 'LD5-00':['08-25','08-26','08-27'],
                     'KN8-3L':['07-28','07-29','08-05','08-07'], 'KW2-1L':['08-03','08-04','08-05','08-07']},
}
revs = {}
for coh, d in rev.items():
    for m, dates in d.items():
        for dd in dates:
            revs.setdefault((m, '2026-'+dd), []).append(coh)
# protocol text from the Datasets Reviewers sheet
ws = wb['Datasets Reviewers']; mouse=None; prot={}
for row in ws.iter_rows(min_row=2, values_only=True):
    if row[0] and str(row[0]).startswith('MICE NOT USED'): break
    if row[0] and re.match(r'^[A-Z]{2}\d', str(row[0])): mouse = norm(str(row[0]))
    if row[1] and mouse: prot[(mouse, str(row[1])[:10])] = (row[2], row[3], str(row[4] or '').replace('\n',' '))
for (m, dt), cohs in sorted(revs.items()):
    srv, depth, p = prot.get((m, dt), ('', '', 'NOT FOUND IN INVENTORY'))
    sessions.append(dict(subject_id=m, session_date=dt, cohorts='reviewer:'+';'.join(cohs),
        rig='Investigator' if m=='KW2-1L' else '2P+1',
        server='Alex Data' if srv=='Alex' else (f'Runyan{srv}' if srv else ''),
        depth_um=depth or '', protocol=p, notes=''))

for m in {s['subject_id'] for s in sessions}:
    subj.setdefault(m, dict(subject_id=m, sex='', genotype='', date_of_birth='', surgery_date='',
                            surgery='', virus='MISSING (Alex surgery; not in Surgery sheet)'))
with open('metadata/subjects.csv','w',newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(next(iter(subj.values())).keys()))
    w.writeheader(); [w.writerow(subj[m]) for m in sorted({s['subject_id'] for s in sessions})]
with open('metadata/sessions.csv','w',newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(sessions[0].keys())); w.writeheader(); w.writerows(sessions)
print(len(sessions), 'sessions')
