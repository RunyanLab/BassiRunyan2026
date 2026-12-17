"""Add the XML path of each T-series folder of a raw date folder to xmlcache.json; stops after ~130 s (rerun)."""
import sys, os, json, glob, time
t0 = time.time(); C = os.path.expanduser('~/conv/xmlcache.json')
c = json.load(open(C)) if os.path.exists(C) else {}
for d in sorted(glob.glob(os.path.join(sys.argv[1], 'TSeries-*'))):
    if d in c: continue
    if time.time() - t0 > 130: print('partial', len(c)); break
    xs = [os.path.join(d, e.name) for e in os.scandir(d) if e.name.endswith('.xml') and 'VoltageRecording' not in e.name]
    xs = [x for x in xs if os.path.exists(x[:-4] + '.env')]
    c[d] = xs[0] if len(xs) == 1 else ''
    json.dump(c, open(C, 'w'))
else:
    print('DONE', sys.argv[1])
