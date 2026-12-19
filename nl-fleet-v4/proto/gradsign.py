#!/usr/bin/env python3
"""Feasibility of the monotonicity argument for the sharp records: evaluates the (v3 mirror) jet of every
program of a session dump over the whole cell (or a sub-box given as lo:hi per variable) and prints the
value ball and the cell-wide gradient balls as float intervals.
   gradsign.py LOGFILE LABEL [lo1:hi1 lo2:hi2 ...]"""
import sys, re
sys.path.insert(0, '/project/flyspeck-candle-nlwork/bin'); sys.path.insert(0, '/project/flyspeck-candle-nlwork/proto')
from nlbatch import parse_dump
import nlfleet, nlmirror3 as M
SC = 1 << 40
lines = []
for raw in open(sys.argv[1], 'rb').read().decode('latin1').split('\n'):
    t = re.sub(r'^\s*[0-9.]+\s+(# )*', '', raw)
    lines.append((0, t))
cells, progs, same, status = parse_dump(lines)
label = sys.argv[2]
cell = list(cells[label])
for k, a in enumerate(sys.argv[3:]):
    lo, hi = [float(x) for x in a.split(':')]
    p = round((lo + hi) / 2 * SC); r = round((hi - lo) / 2 * SC) + 1
    cell[k] = (p, 0, r)
open('dbg/%s.in' % label, 'w').write(nlfleet.fmt_input(cells[label], progs[label]))
def iv(b): return ((b[0] - b[1] - b[2]) / SC, (b[0] - b[1] + b[2]) / SC)
print('cell', [iv(e) for e in cell])
mprogs = M.parse('dbg/%s.in' % label)[1]
for k, p in enumerate(mprogs):
    try:
        t, V, G = M.run(p, cell)
    except M.Fail as e:
        print('prog', k, 'FAIL', e); continue
    print('prog', k, 'V [%.6g, %.6g]' % iv(V))
    for i, g in enumerate(G):
        lo, hi = iv(g)
        print('   d/dx%d [%.6g, %.6g] %s' % (i + 1, lo, hi, 'neg' if hi <= 0 else 'pos' if lo >= 0 else 'MIXED'))
