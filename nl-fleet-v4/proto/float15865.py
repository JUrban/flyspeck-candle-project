#!/usr/bin/env python3
"""Float evaluation of the programs of a search input at a point: prints every register value.
   float15865.py INPUT x1 x2 x3 [..x6]"""
import sys, math
SC = float(1 << 40)
def parse(path):
    progs, cur = [], None
    for line in open(path):
        t = line.split()
        if not t: continue
        if t[0] in ('CELL', 'PROGS'): continue
        if t[0] == 'PROG':
            cur = []; progs.append(cur)
        else:
            cur.append(t)
    return progs
def matan(x):
    if x == 0: return 1.0
    if x > 0: return math.atan(math.sqrt(x)) / math.sqrt(x)
    s = math.sqrt(-x); return math.log((1 + s) / (1 - s)) / (2 * s)
def run(prog, x):
    regs = []
    R = lambda i: regs[int(i)]
    for n, t in enumerate(prog):
        op = t[0]
        try:
            if op == 'C': v = (int(t[1]) - int(t[2])) / SC
            elif op == 'V': v = x[int(t[1]) - 1]
            elif op == 'A': v = R(t[1]) + R(t[2])
            elif op == 'S': v = R(t[1]) - R(t[2])
            elif op == 'N': v = -R(t[1])
            elif op == 'K': v = (int(t[1]) - int(t[2])) / SC * R(t[4])
            elif op == 'W': v = x[int(t[1]) - 1] * R(t[2])
            elif op == 'M': v = R(t[1]) * R(t[2])
            elif op == 'I': v = 1.0 / R(t[1])
            elif op == 'Q': v = math.sqrt(R(t[1]))
            elif op == 'T': v = math.atan(R(t[1]))
            elif op == 'U': v = matan(R(t[1]))
            else: raise ValueError(op)
        except (ZeroDivisionError, ValueError) as e:
            print('  reg', n, ' '.join(t), 'FAIL', e, 'arg', R(t[1])); v = float('nan')
        regs.append(v)
    return regs
progs = parse(sys.argv[1])
x = [float(a) for a in sys.argv[2:]] + [0.0] * 6
for k, p in enumerate(progs):
    regs = run(p, x[:6])
    print('PROG', k, 'value', regs[-1])
    if '-v' in sys.argv or True:
        for n, (t, v) in enumerate(zip(p, regs)):
            if t[0] in 'IQU': print('   ', n, ' '.join(t), 'arg', regs[int(t[1])], '->', v)
