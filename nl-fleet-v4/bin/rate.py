#!/usr/bin/env python3
"""Throughput over the last M minutes (default 10) and a projection."""
import json, glob, csv, os, sys, time
N = '/project/flyspeck-candle-nlwork'
M = float(sys.argv[1]) if len(sys.argv) > 1 else 10.0
cen = {r['global']: r for r in csv.DictReader(open(N + '/data/census.tsv'), delimiter='\t')}
params = [l.rstrip('\n').split('\t') for l in open(N + '/data/all_parameters.tsv')]
tot = sum(int(cen[g]['pass']) if g in cen else 1000 for g, s, i in params)
now = time.time(); done = 0; rec = leaves = arch = 0; prove = 0.0; nall = 0
for p in glob.glob(N + '/results/*.json'):
    g = os.path.basename(p)[:-5]
    est = int(cen[g]['pass']) if g in cen else 1000
    done += est; nall += 1
    if now - os.path.getmtime(p) <= M * 60:
        try:
            r = json.load(open(p))
        except Exception:
            continue
        rec += 1; arch += est
        if r['status'] == 'proved':
            leaves += r.get('leaves', 0); prove += r.get('prove_seconds', 0)
left = tot - done
print('last %.0f min: %d records, %d leaves, %d archive terminals, candle %.0f s (%.1f ms/leaf)' %
      (M, rec, leaves, arch, prove, 1000 * prove / max(1, leaves)))
if arch:
    rate = arch / (M * 60)
    print('done %d/%d records, %.2f%% of archive terminals; rate %.0f terminals/s; projected remaining %.1f h' %
          (nall, len(params), 100.0 * done / tot, rate, left / rate / 3600))
