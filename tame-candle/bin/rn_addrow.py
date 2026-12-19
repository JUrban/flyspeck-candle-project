#!/usr/bin/env python3
"""rn_addrow.py RUN [SESSION_LOG] : appends to runs/rn/RUN/progress.tsv the chunks that the SESSION finished but the
driver did not record (the driver was killed while a chunk was in flight).  The values are the kernel's own
(RNCHUNK lines of the session log), the hint total is the previous row's plus the hints the chunk consumed."""
import sys, re, json

T = '/project/flyspeck-candle-tame'
N = '/project/flyspeck-candle-nlwork'
run = sys.argv[1]
cfg = json.load(open('%s/runs/rn/%s/config.json' % (T, run)))
logp = sys.argv[2] if len(sys.argv) > 2 else '%s/live/%s/log' % (N, cfg.get('session', 'TB'))
prog = '%s/runs/rn/%s/progress.tsv' % (T, run)
rows = [l.rstrip('\n').split('\t') for l in open(prog)][1:]
last = int(rows[-1][0])
hints = int(rows[-1][2])
ts = ta = tb = None
cur = None
out = []
for line in open(logp, 'rb').read().decode('latin-1').splitlines():
    m = re.match(r'\s*(\d+\.\d+) ', line)
    st = float(m.group(1)) if m else None
    if 'RNT s' in line:
        ts = st
    elif 'RNT a k=' in line:
        ta = st
    elif 'RNT b' in line:
        tb = st
    mm = re.search(r'RNCHUNK k=(\d+) d=(\d+) pops=(\d+) hints_given=(\d+) hints_left=(\d+) ok=1 top=(\d+) stack=(\d+) segs=(\d+)', line)
    if mm:
        cur = [int(x) for x in mm.groups()] + [ts, ta, tb]
    elif 'RNT c' in line and cur:
        k, d, pops, given, left, top, stack, segs, s0, a0, b0 = cur
        if k == last + 1:
            hints += given - left
            out.append('%d\t%d\t%d\t%d\t%d\t%d\t%.2f\t%.2f\t%s\n' % (k, pops, hints, stack, top, segs, b0 - a0, st - s0,
                                                                 'from-the-session-log'))
            last = k
        cur = None
open(prog, 'a').write(''.join(out))
print('added %d rows, last chunk %d' % (len(out), last))
