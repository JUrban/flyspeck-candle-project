#!/usr/bin/env python3
"""Compare csearch/nlsearch3 -e with proto/nlmirror3.py on random sub-cells of a search input."""
import sys, random, subprocess
sys.path.insert(0, '/project/flyspeck-candle-nlwork/proto')
import nlmirror3 as M
N = '/project/flyspeck-candle-nlwork'
path = sys.argv[1]; ncell = int(sys.argv[2])
cells, progs = M.parse(path)
rnd = random.Random(4242)
cs = [cells[0]]
for _ in range(ncell):
    c = list(cells[0])
    for _ in range(rnd.randint(1, 60)):
        k = rnd.randrange(6)
        if c[k][2] > 1:
            c[k] = M.eleft(c[k]) if rnd.random() < 0.5 else M.eright(c[k])
    cs.append(c)
lines = open(path).read().split('\n')
body = [l for l in lines if l and not l.startswith('CELL')]
inp = '\n'.join(['CELL ' + ' '.join('%d %d %d' % e for e in c) for c in cs] + body) + '\n'
out = subprocess.run([N + '/csearch/nlsearch3', '-e'], input=inp, capture_output=True, text=True).stdout
got = {}
for l in out.split('\n'):
    f = l.split()
    if f and f[0] == 'EVAL':
        got[(int(f[1]), int(f[2]))] = f[3:]
tot = bad = cfail_only = 0; kinds = {}
for ci, c in enumerate(cs):
    for k, p in enumerate(progs):
        try:
            b = M.run(p, c)
            exp = [str(b[1][0]), str(b[1][1]), str(b[1][2]), 'pass' if M.jetok(b) else 'nopass']
        except M.Fail:
            exp = ['fail']
        tot += 1
        kinds[exp[-1]] = kinds.get(exp[-1], 0) + 1
        g = got.get((ci, k))
        if g != exp:
            if g == ['fail']:
                cfail_only += 1          # C overflow: allowed (never a wrong pass)
            else:
                bad += 1
                if bad <= 5: print('MISMATCH', ci, k, g, exp)
print(path.split('/')[-1], 'compared', tot, 'mismatches', bad, 'C-overflow-only', cfail_only, kinds)
