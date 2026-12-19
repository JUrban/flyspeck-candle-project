#!/usr/bin/env python3
"""rn_report.py RUN [EVERY] : the agreement table of a run (kernel values from runs/rn/RUN/progress.tsv beside the
reference table of the run's config) and its cost figures, as markdown.  Every number is computed from the rows."""
import sys, json

T = '/project/flyspeck-candle-tame'
run = sys.argv[1]
every = int(sys.argv[2]) if len(sys.argv) > 2 else 1
cfg = json.load(open('%s/runs/rn/%s/config.json' % (T, run)))
ref = {}
for line in open(cfg['table']):
    f = line.split()
    if f and f[0] == 'C':
        ref[int(f[1])] = tuple(int(x) for x in f[2:7])
rows = {}
for line in open('%s/runs/rn/%s/progress.tsv' % (T, run)):
    f = line.rstrip('\n').split('\t')
    if f[0] == 'chunk':
        continue
    rows[int(f[0])] = f          # a chunk redone after a restart: the last row counts
ks = sorted(rows)
agree = 0
print('| chunk | pops (kernel) | pops (C) | hints used (C) | stack k / C | top segment k / C | segments k / C | compute s | chunk s |')
print('|---|---|---|---|---|---|---|---|---|')
comp = tot = 0.0
prev = 0
full = fullt = 0
for k in ks:
    f = rows[k]
    pops, hints, stack, top, segs = (int(x) for x in f[1:6])
    c, t = float(f[6]), float(f[7])
    comp += c
    tot += t
    r = ref[k]
    same = (pops, stack, top, segs) == (r[0], r[2], r[3], r[4]) and hints == r[1]
    agree += same
    if pops - prev == (1 << cfg['d']):
        full += 1
        fullt += c
    prev = pops
    if k % every == 0 or k == ks[-1] or k == ks[0] or not same:
        print('| %d | %d | %d | %d | %d / %d | %d / %d | %d / %d | %.1f | %.1f |%s'
              % (k, pops, r[0], r[1], stack, r[2], top, r[3], segs, r[4], c, t, '' if same else ' MISMATCH'))
last = rows[ks[-1]]
pops = int(last[1])
print()
print('chunks %d (numbers %d..%d), all values equal to the reference in %d of them; pops %d, hints consumed %d'
      % (len(ks), ks[0], ks[-1], agree, pops, int(last[2])))
print('Kernel.compute time %.0f s, chunk time (hint encoding + compute + chain) %.0f s: %.3f ms per pop in compute, '
      '%.3f ms per pop per chunk; overhead outside compute %.1f%%'
      % (comp, tot, 1000 * comp / pops, 1000 * tot / pops, 100 * (tot - comp) / tot))
if full:
    print('full chunks (2^%d pops): %d, mean compute %.1f s' % (cfg['d'], full, fullt / full))
