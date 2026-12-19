#!/usr/bin/env python3
"""Fleet status: counts by status, progress against the census, failures."""
import json, glob, csv, collections, os, sys, time
N = '/project/flyspeck-candle-nlwork'
cen = {r['global']: r for r in csv.DictReader(open(N + '/data/census.tsv'), delimiter='\t')}
params = [l.rstrip('\n').split('\t') for l in open(N + '/data/all_parameters.tsv')]
tot_est = sum(int(cen[g]['pass']) if g in cen else 1000 for g, s, i in params)
c = collections.Counter(); done_est = 0; leaves = 0; arch = 0; prove = 0.0; bad = []; newest = 0
for p in glob.glob(N + '/results/*.json'):
    try:
        r = json.load(open(p))
    except Exception:
        continue
    c[r['status']] += 1
    g = r['global_index']
    est = int(cen[g]['pass']) if g in cen else 1000
    done_est += est
    newest = max(newest, os.path.getmtime(p))
    if r['status'] == 'proved':
        leaves += r.get('leaves', 0); prove += r.get('prove_seconds', 0)
        if g in cen: arch += int(cen[g]['pass'])
    else:
        bad.append((r['status'], g, r['source'], r['index'], str(r.get('error', ''))[:90]))
print('records %d / %d  by status %s' % (sum(c.values()), len(params), dict(c)))
print('archive-terminal coverage %.2f%%  (%d / %d)' % (100.0 * done_est / tot_est, done_est, tot_est))
if arch:
    print('proved: leaves %d  archive terminals %d  ratio %.3f  candle seconds %.0f  ms/leaf %.1f' % (leaves, arch, leaves / arch, prove, 1000 * prove / max(1, leaves)))
print('newest result %.0f s ago' % (time.time() - newest) if newest else 'no results')
bc = collections.Counter((b[0], b[4][:40]) for b in bad)
for k, v in bc.most_common(12):
    print('  %5d  %s  %s' % (v, k[0], k[1]))
if len(sys.argv) > 1:
    for b in bad[:int(sys.argv[1])]:
        print('   ', b)
