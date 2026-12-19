#!/usr/bin/env python3
"""validation_extra.txt / validation_extra2.txt for RUNS.md from the drivers' logs (partial theorems, stack checks)"""
import re, os
T = '/project/flyspeck-candle-tame/runs/rn/'
def events(run):
    out = []
    p = T + run + '/drive.log'
    if not os.path.exists(p):
        return out
    lines = open(p).read().splitlines()
    for i, l in enumerate(lines):
        m = re.search(r'final \(chunk (\d+), pops (\d+), segments (\d+)\)', l)
        if m:
            blk = ' '.join(lines[i:i + 6])
            r = re.search(r'RNPARTIAL antecedents=(\d+) frontier_graphs=(\d+) hyps=(\d+) axioms=(\d+)(.*?)(?=\d{4}-\d\d-\d\dT|$)', blk)
            f = re.search(r'RNFINAL (.*?)(?=\d{4}-\d\d-\d\dT|$)', blk)
            if r:
                out.append(('partial', int(m.group(1)), int(m.group(2)), int(r.group(1)), int(r.group(2)), int(r.group(3)), int(r.group(4)),
                            re.sub(r'\s+', ' ', r.group(5)).strip()))
            elif f:
                out.append(('final', int(m.group(1)), int(m.group(2)), re.sub(r'\s+\d+\.\d+\s+', ' ', f.group(1)).strip()[:300]))
        m = re.search(r'reference stack after (\d+) pops of the whole run: (\d+) graphs; the kernel stack is (.*)$', l)
        if m:
            out.append(('stack', int(m.group(1)), int(m.group(2)), m.group(3)))
        m = re.search(r'restoring session \S+ from checkpoint (\S+)', l)
        if m:
            out.append(('restore', l[:20], m.group(1)))
    return out
def text(run, what):
    t = []
    for e in events(run):
        if e[0] == 'partial':
            c = e[7].replace('conclusion: ', '')
            m = re.match(r'start_graphs=(\d+)', c)
            if m:
                c = 'ALL COV <the %s start graphs>' % m.group(1)
            t.append('- after chunk %d (%d pops): partial theorem `ALL COV <%d graphs> ==> %s`, antecedents=%d hyps=%d axioms=%d (PROVED, bound in the session)'
                     % (e[1], e[2], e[4], c or what, e[3], e[5], e[6]))
        elif e[0] == 'final':
            t.append('- after chunk %d (%d pops): `%s`' % (e[1], e[2], e[3]))
        elif e[0] == 'stack':
            t.append('- stack comparison: reference stack after %d pops: %d graphs; the kernel stack is %s' % (e[1], e[2], e[3]))
        elif e[0] == 'restore':
            t.append('- %s session restored from checkpoint %s' % (e[1], e[2]))
    return '\n'.join(t) + '\n' if t else ''
open(T + 'validation_extra.txt', 'w').write('Events of run p1run (from runs/rn/p1run/drive.log):\n\n' + text('p1run', '') + '\n')
x = ''
for run, what in (('p0sl1', 'ALL COV <start stack>'), ('p3h', '')):
    tx = text(run, what)
    if tx:
        x += 'Events of run %s:\n\n%s\n' % (run, tx)
open(T + 'validation_extra2.txt', 'w').write(x)
print(open(T + 'validation_extra.txt').read())
print(x)
