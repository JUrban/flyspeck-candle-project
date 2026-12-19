#!/usr/bin/env python3
"""Convert a v1 search input (M only) to the v2 instruction set (K, W)."""
import sys
out = []; prog = None
def flush(prog):
    kinds = [l.split() for l in prog]
    for t in kinds:
        if t[0] == 'M':
            a, b = int(t[1]), int(t[2])
            if kinds[a][0] == 'C': out.append('K %s %s %s %d' % (kinds[a][1], kinds[a][2], kinds[a][3], b))
            elif kinds[b][0] == 'C': out.append('K %s %s %s %d' % (kinds[b][1], kinds[b][2], kinds[b][3], a))
            elif kinds[a][0] == 'V': out.append('W %s %d' % (kinds[a][1], b))
            elif kinds[b][0] == 'V': out.append('W %s %d' % (kinds[b][1], a))
            else: out.append(' '.join(t))
        else:
            out.append(' '.join(t))
for line in sys.stdin:
    t = line.split()
    if not t: continue
    if t[0] in ('CELL', 'PROGS'):
        out.append(line.strip())
    elif t[0] == 'PROG':
        if prog is not None: flush(prog)
        out.append(line.strip()); prog = []
    else:
        prog.append(line.strip())
if prog is not None: flush(prog)
print('\n'.join(out))
