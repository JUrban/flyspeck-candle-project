#!/usr/bin/env python3
"""Accounting over data/all_parameters.tsv and results/: one line per route, the records without a proved result,
and (with --write) reports/final.tsv: global, source, index, status, route, leaves, digest."""
import sys, os, json, collections
N = '/project/flyspeck-candle-nlwork'
rows = []
for line in open(N + '/data/all_parameters.tsv'):
    f = line.rstrip('\n').split('\t')
    if f[0].isdigit():
        rows.append((f[0], f[1], f[2]))
by_route = collections.Counter(); leaves = collections.Counter(); missing = []; bad = []; out = []
for g, source, idx in rows:
    p = '%s/results/%s.json' % (N, g)
    if not os.path.exists(p):
        missing.append(g); out.append((g, source, idx, 'missing', '', '', '')); continue
    r = json.load(open(p))
    route = r.get('route') or ('v4' if 'route=v4' in (r.get('marker') or '') else
                               'v3' if 'route=v3' in (r.get('marker') or '') else
                               'v2' if 'route=v2' in (r.get('marker') or '') else 'v1')
    ok = r.get('status') == 'proved' and 'hyps=0' in (r.get('marker') or '') and 'target=yes' in (r.get('marker') or '') and r.get('digest')
    if not ok:
        bad.append((g, r.get('status'))); out.append((g, source, idx, r.get('status') or '?', route, '', '')); continue
    lv = r.get('leaves')
    if lv is None and r.get('pieces'):
        lv = sum(p_['leaves'] for p_ in r['pieces'])
    by_route[route] += 1; leaves[route] += int(lv or 0)
    out.append((g, source, idx, 'proved', route, str(lv if lv is not None else ''), r['digest']))
print('records %d  proved %d  missing %d  not proved %d' % (len(rows), sum(by_route.values()), len(missing), len(bad)))
for route, n in sorted(by_route.items()):
    print('  route %-8s records %6d  leaves %9d' % (route, n, leaves[route]))
if bad:
    print('not proved:', bad[:20])
if missing and len(missing) <= 40:
    print('missing:', ' '.join(missing))
if '--write' in sys.argv:
    os.makedirs(N + '/reports', exist_ok=True)
    with open(N + '/reports/final.tsv', 'w') as f:
        f.write('global\tsource\tindex\tstatus\troute\tleaves\tdigest\n')
        for o in out:
            f.write('\t'.join(o) + '\n')
    print('wrote reports/final.tsv')
