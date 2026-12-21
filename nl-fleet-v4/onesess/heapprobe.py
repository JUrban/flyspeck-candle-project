#!/usr/bin/env python3
"""heapprobe.py LOG [STEP_BYTES]: read the KSPROBE lines of a session log (time stamp first on each line) and print
the pauses (steps that took much longer than the median step) and the allocation between them."""
import sys, re, statistics
log = sys.argv[1]; step_bytes = float(sys.argv[2]) if len(sys.argv) > 2 else 24 * 4000000
rows = []; on = False
for line in open(log, errors='replace'):
    m = re.match(r'\s*([0-9.]+)\s+(?:#\s*)*KSPROBE (\S+)', line)
    if not m: continue
    if m.group(2) == 'begin': rows = []; on = True; t_begin = float(m.group(1)); continue
    if m.group(2) == 'end': on = False; continue
    if on: rows.append((int(m.group(2)), float(m.group(1))))
if not rows: sys.exit('no KSPROBE lines')
dts = [(rows[0][0], rows[0][1] - t_begin)] + [(rows[k][0], rows[k][1] - rows[k - 1][1]) for k in range(1, len(rows))]
med = statistics.median(d for _, d in dts)
pauses = [(i, d) for i, d in dts if d > 5 * med and d > 0.5]
print('steps %d, median step %.3f s, total %.1f s, pauses %d' % (len(rows), med, rows[-1][1] - t_begin, len(pauses)))
prev = None
for i, d in pauses:
    gap = '' if prev is None else '  %d steps = %.2f GB since the last pause' % (i - prev, (i - prev) * step_bytes / 2 ** 30)
    print('  pause at step %d: %.2f s%s' % (i, d, gap)); prev = i
if len(pauses) >= 2:
    gaps = [pauses[k][0] - pauses[k - 1][0] for k in range(1, len(pauses))]
    print('free space (median gap): %.2f GB ; median pause %.2f s' % (statistics.median(gaps) * step_bytes / 2 ** 30,
          statistics.median(d for _, d in pauses)))
