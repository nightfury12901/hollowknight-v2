"""Joins the lists of ahead_list.tscn into data/world/ahead.json.  python ahead_join.py <dir>"""
import json, sys, glob, re, os
out = {}
for f in sorted(glob.glob(sys.argv[1] + '/ahead_*.json')):
    for k, v in json.load(open(f)).items(): out.setdefault(k, set()).update(v)
res = {}
for k, v in sorted(out.items()):
    glbs = [p for p in v if p.endswith('.glb')]; stems = [p[:-4] for p in glbs]
    keep = []
    for p in sorted(v):
        s = os.path.splitext(p)[0]
        if 'kael_v' in p or 'death_samurai' in p or p.endswith('.gdshader'): continue
        if p.endswith('.glb') and any(re.fullmatch(re.escape(s) + r'_v\d', t) for t in stems): continue          # only asked after, its newer self is used
        if p.endswith(('.png', '.jpg', '.jpeg')) and any(s.startswith(t + '_') for t in stems): continue        # comes with its model
        keep.append(p)
    res[k] = sorted(keep, key=lambda p: not p.endswith('.glb'))
os.makedirs('data/world', exist_ok=True); json.dump(res, open('data/world/ahead.json', 'w', newline='\n'), indent=1); print(len(res), 'keys', sum(map(len, res.values())), 'files')
for k in res: print(k, len(res[k]), [p.split('/')[-1] for p in res[k]][:5])
