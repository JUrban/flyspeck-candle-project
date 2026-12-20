#!/usr/bin/env python3
"""rn7_parts_times.py RUN...: for finished part runs, from their own records (drive.log, state.json): first restore,
part end, wall time, pops of the part (end - start of the plan's start command), ms per pop, last checkpoint."""
import json, os, re, sys
from datetime import datetime

def ts(s):
    return datetime.strptime(s, '%Y-%m-%dT%H:%M:%SZ')

rows = []
for run in sys.argv[1:]:
    d = os.path.join('runs/rn7', run)
    st = json.load(open(os.path.join(d, 'state.json')))
    log = open(os.path.join(d, 'drive.log')).read().splitlines()
    t0 = next(l.split()[0] for l in log if 'restoring ' in l)
    te = [l.split()[0] for l in log if 'part end:' in l]
    nrest = sum(1 for l in log if 'restoring ' in l)
    cmd = open(os.path.join(d, 'send_partstart.ml')).read().split()
    start = int(cmd[3])
    end = int(re.search(r'pops=(\d+)', st.get('result', 'pops=0')).group(1))
    if not te or not st.get('finished'):
        print('%-6s not finished' % run); continue
    wall = (ts(te[-1]) - ts(t0)).total_seconds()
    rows.append((run, t0, te[-1], wall, end - start, nrest, st['ckpts'][-1]))
    print('%-6s %s -> %s  %5.2f h  pops %11s  %.3f ms/pop  restores %d  last checkpoint %s' % (
        run, t0[11:19], te[-1][11:19], wall / 3600, format(end - start, ','), 1000 * wall / (end - start), nrest, st['ckpts'][-1]))
if rows:
    first = min(r[1] for r in rows); last = max(r[2] for r in rows)
    tot = sum(r[4] for r in rows); cpu = sum(r[3] for r in rows)
    print('%d parts: %s pops; first start %s, last end %s: %.2f h wall; sum of the parts %.2f session hours' % (
        len(rows), format(tot, ','), first, last, (ts(last) - ts(first)).total_seconds() / 3600, cpu / 3600))
