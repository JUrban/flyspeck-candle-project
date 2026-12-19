#!/usr/bin/env python3
"""Remove stale job locks: lock directories without a `done` file that are not
the current job of a running worker (per runs/fleet-<name>.log)."""
import os, re, glob, subprocess, sys
N = '/project/flyspeck-candle-nlwork'
locks = sys.argv[1] if len(sys.argv) > 1 else 'locks'
ps = subprocess.run(['ps', '-eo', 'args'], capture_output=True, text=True).stdout
running = set()
for line in ps.split('\n'):
    f = line.split()
    if len(f) >= 4 and f[0] == 'python3' and f[2] == 'bin/nlfleet.py':
        running.add(f[3])
active = set()
for w in running:
    last = None
    try:
        for line in open('%s/runs/fleet-%s.log' % (N, w)):
            m = re.search(r'job begin .* first (\d+) records', line)
            if m:
                last = m.group(1)
            elif 'job end' in line or 'worker end' in line:
                last = None
    except OSError:
        pass
    if last:
        active.add(last)
removed = 0
for d in glob.glob('%s/%s/*' % (N, locks)):
    if os.path.exists(d + '/done'):
        continue
    first = d.rsplit('-', 1)[-1]
    if first in active:
        continue
    for f in os.listdir(d):
        os.remove(d + '/' + f)
    os.rmdir(d)
    removed += 1
print('running workers', sorted(running), 'active jobs', sorted(active), 'stale locks removed', removed)
