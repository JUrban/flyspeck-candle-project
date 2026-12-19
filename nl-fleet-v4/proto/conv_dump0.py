#!/usr/bin/env python3
"""Convert records of data/dump0.txt (old text dump: rational domains and constants,
M only) to csearch inputs with the version-2 instruction set (K, W).
  conv_dump0.py LABEL OUT"""
import sys
from fractions import Fraction
N = '/project/flyspeck-candle-nlwork'
SC = 1 << 40
import math
def pnr(lo, hi):
    lo_s = math.floor(lo * SC); hi_s = math.ceil(hi * SC)
    m = (lo_s + hi_s) // 2
    r = max(m - lo_s, hi_s - m)
    return (m if m >= 0 else 0, 0 if m >= 0 else -m, r)
label, out = sys.argv[1], sys.argv[2]
cell = None; progs = []; cur = None; on = False
for line in open(N + '/data/dump0.txt', errors='replace'):
    t = line.split()
    if not t: continue
    if t[0] == 'NLDOM':
        on = t[1] == label
        if on:
            i = t.index('|')
            los = [Fraction(x) for x in t[2:i]]; his = [Fraction(x) for x in t[i+1:]]
            cell = [pnr(a, b) for a, b in zip(los, his)]
    elif not on: continue
    elif t[0] == 'NLPROG': cur = []
    elif t[0] == 'NLI': cur.append(t[1:])
    elif t[0] == 'NLPROG_END': progs.append(cur); cur = None
if cell is None or len(cell) != 6 or not progs:
    sys.exit('no such 6-dim record')
lines = ['CELL ' + ' '.join('%d %d %d' % e for e in cell), 'PROGS %d' % len(progs)]
for p in progs:
    lines.append('PROG %d' % len(p))
    balls = {}
    for k, t in enumerate(p):
        if t[0] == 'C': balls[k] = pnr(Fraction(t[1]), Fraction(t[2]))
    for k, t in enumerate(p):
        op = t[0]
        if op == 'C': lines.append('C %d %d %d' % balls[k])
        elif op == 'M':
            a, b = int(t[1]), int(t[2])
            if p[a][0] == 'C': lines.append('K %d %d %d %d' % (balls[a] + (b,)))
            elif p[b][0] == 'C': lines.append('K %d %d %d %d' % (balls[b] + (a,)))
            elif p[a][0] == 'V': lines.append('W %s %d' % (p[a][1], b))
            elif p[b][0] == 'V': lines.append('W %s %d' % (p[b][1], a))
            else: lines.append('M %d %d' % (a, b))
        else: lines.append(' '.join(t))
open(out, 'w').write('\n'.join(lines) + '\n')
