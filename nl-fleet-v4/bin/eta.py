#!/usr/bin/env python3
"""Remaining kernel time of the fleet, per source family: remaining archive terminals of a family times the
leaves-per-terminal and seconds-per-leaf observed on that family's finished records (overall figures when a family
has too little data).   eta.py [WORKERS]"""
import json, glob, csv, os, sys, collections
N = '/project/flyspeck-candle-nlwork'
workers = int(sys.argv[1]) if len(sys.argv) > 1 else 4
cen = {r['global']: int(r['pass']) for r in csv.DictReader(open(N + '/data/census.tsv'), delimiter='\t')}
params = [l.rstrip('\n').split('\t') for l in open(N + '/data/all_parameters.tsv')]
done = {}
for p in glob.glob(N + '/results/*.json'):
    try:
        done[os.path.basename(p)[:-5]] = json.load(open(p))
    except Exception:
        pass
fam = collections.defaultdict(lambda: dict(dt=0, dl=0, ds=0.0, dn=0, rt=0, rn=0))
for g, src, idx in params:
    f = fam[src]
    t = cen.get(g, 1000)
    r = done.get(g)
    if r is not None and r.get('status') == 'proved':
        f['dn'] += 1
        if r.get('leaves') and (r.get('route') or '') == 'v4':   # timings of the current checker only
            f['dt'] += t; f['dl'] += r['leaves']; f['ds'] += r.get('prove_seconds', 0) + r.get('search_seconds', 0)
    elif r is None:
        f['rn'] += 1; f['rt'] += t
T = sum(f['dt'] for f in fam.values()); L = sum(f['dl'] for f in fam.values()); S = sum(f['ds'] for f in fam.values())
tot = 0.0
rows = []
for src, f in fam.items():
    if not f['rn']:
        continue
    if f['dl'] >= 2000:
        sec = f['rt'] * f['ds'] / f['dt']
        basis = 'own %d done' % f['dn']
    else:
        sec = f['rt'] * S / T
        basis = 'overall'
    tot += sec
    rows.append((sec, src, f['rn'], f['rt'], basis))
rows.sort(reverse=True)
for sec, src, rn, rt, basis in rows[:12]:
    print('%8.1f worker-h  %5d records  %9d archive terminals  %-34s (%s)' % (sec / 3600, rn, rt, src[:34], basis))
print('remaining: %d records in %d families, %.1f worker-hours => %.1f h with %d workers' %
      (sum(r[2] for r in rows), len(rows), tot / 3600, tot / 3600 / workers, workers))
