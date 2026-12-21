#!/usr/bin/env python3
"""trial_compare.py [RESULTS_DIR]: compare the one-session results with the fleet's results of the same records:
digests, and the session's seconds per record (dump + tokens + proof) against the fleet's prove_seconds."""
import sys, os, json, re
N = '/project/flyspeck-candle-nlwork'
R = sys.argv[1] if len(sys.argv) > 1 else N + '/onesess/results-test'
rows = []
for f in sorted(os.listdir(R), key=lambda x: int(x.split('.')[0]) if x.split('.')[0].isdigit() else 0):
    if not f.endswith('.json'): continue
    r = json.load(open(R + '/' + f)); g = r['global_index']
    fl = json.load(open('%s/results/%s.json' % (N, g))) if os.path.exists('%s/results/%s.json' % (N, g)) else {}
    rc = '%s/results-recert/%s.json' % (N, g)
    rcj = json.load(open(rc)) if os.path.exists(rc) else {}
    rows.append((g, r.get('fleet_route'), r.get('status'), r.get('digest_same'), r.get('leaves'), r.get('prove_seconds'),
                 fl.get('prove_seconds'), rcj.get('prove_seconds')))
print('%6s %-8s %-8s %-6s %7s %8s %8s %8s' % ('g', 'route', 'status', 'digest', 'leaves', 'here_s', 'fleet_s', 'recert_s'))
for r in rows:
    print('%6s %-8s %-8s %-6s %7s %8s %8s %8s' % tuple('-' if x is None else x for x in r))
ok = [r for r in rows if r[2] == 'proved']
print('records %d, proved %d, digest same %d, digest differs %d' % (len(rows), len(ok), sum(1 for r in ok if r[3] is True), sum(1 for r in ok if r[3] is False)))
v4 = [r for r in ok if r[1] == 'v4' and r[5] and r[6]]
if v4:
    print('v4 records with both times: %d; seconds here %.1f, fleet prove_seconds %.1f, ratio %.2f' % (
        len(v4), sum(float(r[5]) for r in v4), sum(float(r[6]) for r in v4), sum(float(r[5]) for r in v4) / sum(float(r[6]) for r in v4)))
