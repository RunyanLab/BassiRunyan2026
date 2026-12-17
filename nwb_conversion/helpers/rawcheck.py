import sys, os, glob, numpy as np, scipy.io as sio
subj, date, src, drive = sys.argv[1:5]
M=os.path.expanduser("~/mnt"); P=f"{M}/Connie/{src}/ProcessedData/{subj}/{date}"; R=f"{M}/{drive}/{subj}"
ai=np.atleast_1d(sio.loadmat(P+"/alignment_info.mat",squeeze_me=True,struct_as_record=False)["alignment_info"])
ndff=sio.whosmat(P+"/dff.mat")[0][1][1]
ws=f"{R}/wavesurfer/{date}"; probs=[]; tot=[0,0,0]; nbytes=0
for a in ai:
    name=str(a.imaging_id); d=f"{R}/{date}/{name}"; ns=len(np.atleast_1d(a.frame_times))
    if not os.path.isdir(d):
        alt=[x for x in os.listdir(f"{R}/{date}") if x.lower()==name.lower()]
        if alt: name=alt[0]; d=f"{R}/{date}/{name}"
    if not os.path.isdir(d): probs.append(f"{name}: folder missing"); continue
    import json; cache=os.path.expanduser(f"~/rawcache/{subj}_{date}_{name}.json"); os.makedirs(os.path.dirname(cache),exist_ok=True)
    if os.path.exists(cache): c1,c2,sz,hasxml=json.load(open(cache))
    else:
        fs=os.listdir(d); c1=sum(1 for f in fs if f.endswith('.tif') and '_Ch1_' in f); c2=sum(1 for f in fs if f.endswith('.tif') and '_Ch2_' in f)
        tl=[f for f in fs if f.endswith('.tif')]; sz=os.path.getsize(f"{d}/{tl[len(tl)//2]}") if tl else 0
        hasxml=os.path.exists(f"{d}/{name}.xml"); json.dump([c1,c2,sz,hasxml],open(cache,'w'))
    tot[0]+=ns; tot[1]+=c1; tot[2]+=c2
    if not hasxml: probs.append(f"{name}: xml missing")
    if c2 < ns or (c1 and c1!=c2): probs.append(f"{name}: sync {ns} Ch1 {c1} Ch2 {c2}")
    sid=str(a.sync_id); p=sid.split('_')
    if not (os.path.exists(f"{ws}/{sid}") or glob.glob(f"{ws}/{p[0]}_*_{p[-1]}")): probs.append(f"{name}: ABF {sid} missing")
    # size estimate from one tif
    nbytes+=sz*(c1+c2)
print(f"{subj} {date}: {len(ai)} T-series | sync {tot[0]} dff {ndff} Ch1 {tot[1]} Ch2 {tot[2]} | ~{nbytes/1e9:.0f} GB | {'OK' if not probs else '; '.join(probs[:6])+(f' (+{len(probs)-6} more)' if len(probs)>6 else '')}")
