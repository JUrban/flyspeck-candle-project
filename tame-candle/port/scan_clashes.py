#!/usr/bin/env python3
"""scan_clashes.py: identifiers in the quotations of the port files that are constants of the full-build session
but not of the small tame session (port/consts.KP.out, port/consts.TS.out: dumps by port/dump_consts.ml).  In the
small session such an identifier was a variable (or a constant defined by the proof files themselves, when KP's dump
was made after the load); in the full-build session it parses as Flyspeck's constant."""
import re
T = '/project/flyspeck-candle-tame/'
def rd(f):
    return set(m.group(1) for l in open(T + f, errors='replace') for m in [re.search(r'KSC (\S+)\s*$', l)] if m)
kp = rd('port/consts.KP.out'); ts = rd('port/consts.TS.out')
fly = kp - ts
print('KP', len(kp), 'TS', len(ts), 'only in the full-build session', len(fly), '; TS constants missing in KP:', sorted(ts - kp)[:20])
order = [l.split('\t')[0] for l in open(T + 'port/ORDER')]
ident = re.compile(r"[A-Za-z_][A-Za-z_0-9']*")
hits = {}
for f in order:
    s = open(T + 'port/files/%s.ml' % f).read()
    for q in re.findall(r'`([^`]*)`', s):
        for w in set(ident.findall(q)):
            if w in fly: hits.setdefault(w, set()).add(f)
for w, fs in sorted(hits.items()):
    print('%-14s %s' % (w, ' '.join(sorted(fs))[:150]))
