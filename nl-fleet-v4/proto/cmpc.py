#!/usr/bin/env python3
"""Compare the C evaluator with the Python mirror on random sub-cells."""
import sys, random, subprocess
sys.path.insert(0, '/project/flyspeck-candle-nlwork/proto')
import nlmirror as M
N = '/project/flyspeck-candle-nlwork'

def fmt(cells, progs):
    out = []
    for c in cells:
        out.append('CELL ' + ' '.join('%d %d %d' % e for e in c))
    out.append('PROGS %d' % len(progs))
    for p in progs:
        out.append('PROG %d' % len(p))
        for ins in p:
            out.append('C %d %d %d' % ins[1] if ins[0] == 'C' else ' '.join(map(str, ins)))
    return '\n'.join(out) + '\n'

def main():
    recs = M.parse(sys.argv[1])
    ncell = int(sys.argv[2])
    rnd = random.Random(12345)
    tot = bad = npass = nfail = 0
    for label, (cell, progs) in recs.items():
        if not progs:
            continue
        cells = [cell]
        for _ in range(ncell):
            c = list(cell)
            for _ in range(rnd.randint(1, 40)):
                k = rnd.randrange(6)
                if c[k][2] > 1:
                    c[k] = M.eleft(c[k]) if rnd.random() < 0.5 else M.eright(c[k])
            cells.append(c)
        out = subprocess.run([N + '/csearch/nlsearch', '-e'], input=fmt(cells, progs), capture_output=True, text=True)
        got = {}
        for line in out.stdout.split('\n'):
            f = line.split()
            if f and f[0] == 'EVAL':
                got[(int(f[1]), int(f[2]))] = f[3:]
        for ci, c in enumerate(cells):
            for k, p in enumerate(progs):
                try:
                    b = M.run(p, c)
                    exp = [str(b[1][0]), str(b[1][1]), str(b[1][2]), 'pass' if M.jetok(b) else 'nopass']
                except M.Fail:
                    exp = ['fail']
                tot += 1
                npass += exp[-1] == 'pass'
                nfail += exp[-1] == 'fail'
                if got.get((ci, k)) != exp:
                    bad += 1
                    if bad <= 5:
                        print('MISMATCH', label, ci, k, got.get((ci, k)), exp)
    print('compared', tot, 'mismatches', bad, 'pass', npass, 'fail', nfail)

main()
