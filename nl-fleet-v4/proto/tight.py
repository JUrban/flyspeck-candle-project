#!/usr/bin/env python3
"""Experiment: how much of the leaf count is due to mid-rad (ball) arithmetic?

Float model of the version-2/3 Taylor evaluation with two interchangeable scalar
arithmetics: 'ball' (mid, rad) as in the checker, and 'ival' (lo, hi) with exact
hulls for products.  Width-rule search, leaf counts compared.

  tight.py INPUT [ball|ival|mix:<ops>] [maxleaves]
"""
import sys, math

N = 6
IDX = [(i, j) for i in range(N) for j in range(i + 1)]
HPOS = {ij: k for k, ij in enumerate(IDX)}
SC = float(1 << 40)


class Fail(Exception):
    pass


# ---- scalar enclosures as (lo, hi) in both modes; 'ball' mode symmetrizes products
class Arith:
    def __init__(self, mode):
        self.mode = mode          # 'ball' or 'ival'

    def mul(self, a, b):
        if self.mode == 'ival':
            p = (a[0] * b[0], a[0] * b[1], a[1] * b[0], a[1] * b[1])
            return (min(p), max(p))
        ma, ra = (a[0] + a[1]) / 2, (a[1] - a[0]) / 2
        mb, rb = (b[0] + b[1]) / 2, (b[1] - b[0]) / 2
        m = ma * mb
        r = abs(ma) * rb + abs(mb) * ra + ra * rb
        return (m - r, m + r)

    def add(self, a, b):
        return (a[0] + b[0], a[1] + b[1])

    def sub(self, a, b):
        return (a[0] - b[1], a[1] - b[0])

    def neg(self, a):
        return (-a[1], -a[0])

    def inv(self, a):
        if a[0] > 0 or a[1] < 0:
            return (1 / a[1], 1 / a[0])
        raise Fail('inv')

    def sqrt(self, a):
        if a[0] <= 0:
            raise Fail('sqrt')
        return (math.sqrt(a[0]), math.sqrt(a[1]))

    def atn(self, a):
        return (math.atan(a[0]), math.atan(a[1]))


def up(a):
    return max(abs(a[0]), abs(a[1]))


POW = False
SITES = set()
BALL = None
IVAL = None


def AX(site):
    return IVAL if site in SITES else BALL


ZERO = (0.0, 0.0)
ONE = (1.0, 1.0)


def hsym(h, i, j):
    return h[HPOS[(i, j)]] if i >= j else h[HPOS[(j, i)]]


def complete(W, t):
    v, g, h = t
    p = [sum(W[j] * up(hsym(h, i, j)) for j in range(N)) for i in range(N)]
    e = sum(W[k] * up(g[k]) for k in range(N)) + 0.5 * sum(W[k] * p[k] for k in range(N))
    V = (v[0] - e, v[1] + e)
    G = [(g[k][0] - p[k], g[k][1] + p[k]) for k in range(N)]
    return (t, V, G)


def run(prog, lo, hi, A, AH):
    """A: arithmetic for values/gradients, AH: arithmetic for Hessian-level products"""
    W = [(hi[k] - lo[k]) / 2 for k in range(N)]
    Y = [(hi[k] + lo[k]) / 2 for k in range(N)]
    regs = []
    done = {}

    def comp(i):
        if i not in done:
            done[i] = complete(W, regs[i])
        return done[i]

    def tcomp(uc, d1c, dd1, dd2, B):
        (va, ga, ha), Va, Ga = B
        g = [A.mul(d1c, ga[k]) for k in range(N)]
        h = []
        for (i, j) in IDX:
            k = HPOS[(i, j)]
            h.append(AH.add(AX('cgg').mul(AX('cgg').mul(dd2, Ga[j]), Ga[i]), AX('cdh').mul(dd1, ha[k])))
        return (uc, g, h)

    for ins in prog:
        op = ins[0]
        if op == 'C':
            c = ((ins[1][0] - ins[1][1] - ins[1][2]) / SC, (ins[1][0] - ins[1][1] + ins[1][2]) / SC)
            t = (c, [ZERO] * N, [ZERO] * len(IDX))
        elif op == 'V':
            k = ins[1] - 1
            g = [ZERO] * N
            g[k] = ONE
            t = ((Y[k], Y[k]), g, [ZERO] * len(IDX))
        elif op in 'AS':
            a, b = regs[ins[1]], regs[ins[2]]
            f = A.add if op == 'A' else A.sub
            t = (f(a[0], b[0]), [f(x, y) for x, y in zip(a[1], b[1])], [f(x, y) for x, y in zip(a[2], b[2])])
        elif op == 'N':
            a = regs[ins[1]]
            t = (A.neg(a[0]), [A.neg(x) for x in a[1]], [A.neg(x) for x in a[2]])
        elif op == 'K':
            c = ((ins[1][0] - ins[1][1] - ins[1][2]) / SC, (ins[1][0] - ins[1][1] + ins[1][2]) / SC)
            a = regs[ins[2]]
            t = (A.mul(c, a[0]), [A.mul(c, x) for x in a[1]], [AX('k').mul(c, x) for x in a[2]])
        elif op == 'W':
            k = ins[1] - 1
            (va, ga, ha), Va, Ga = comp(ins[2])
            xc = (Y[k], Y[k])
            xk = (lo[k], hi[k])
            v = A.mul(xc, va)
            g = [A.add(va, A.mul(xc, ga[i])) if i == k else A.mul(xc, ga[i]) for i in range(N)]
            h = []
            for (i, j) in IDX:
                base = AX('w').mul(xk, ha[HPOS[(i, j)]])
                if i == k and j == k:
                    base = AH.add(Ga[k], AH.add(Ga[k], base))
                elif i == k:
                    base = AH.add(Ga[j], base)
                elif j == k:
                    base = AH.add(Ga[i], base)
                h.append(base)
            t = (v, g, h)
        elif op == 'M':
            (va, ga, ha), Va, Ga = comp(ins[1])
            (vb, gb, hb), Vb, Gb = comp(ins[2])
            v = A.mul(va, vb)
            g = [A.add(A.mul(ga[k], vb), A.mul(va, gb[k])) for k in range(N)]
            h = []
            for (i, j) in IDX:
                k = HPOS[(i, j)]
                h.append(AH.add(AH.add(AX('mhv').mul(ha[k], Vb), AX('mgg').mul(Ga[i], Gb[j])),
                                AH.add(AX('mgg').mul(Ga[j], Gb[i]), AX('mhv').mul(Va, hb[k]))))
            t = (v, g, h)
        elif op == 'I':
            B = comp(ins[1])
            va, dv = B[0][0], B[1]
            r1 = A.inv(va)
            r2 = A.inv(A.mul(va, va))
            if POW:
                r = AH.inv(dv)
                r3 = AH.mul(r, r)
                r4 = AH.mul(r, r3)
            else:
                d2 = AH.mul(dv, dv)
                r3 = AH.inv(d2)
                r4 = AH.inv(AH.mul(dv, d2))
            t = tcomp(r1, A.neg(r2), AH.neg(r3), AH.mul((2.0, 2.0), r4), B)
        elif op == 'Q':
            B = comp(ins[1])
            va, dv = B[0][0], B[1]
            s1 = A.sqrt(va)
            r1 = A.inv(A.mul((2.0, 2.0), s1))
            s2 = AH.sqrt(dv)
            ds = AH.mul((2.0, 2.0), s2)
            r2 = AH.inv(ds)
            if POW:
                r3 = AH.mul(r2, AH.inv(AH.mul((2.0, 2.0), dv)))
            else:
                r3 = AH.inv(AH.mul(ds, AH.mul((2.0, 2.0), dv)))
            t = tcomp(s1, r1, r2, AH.neg(r3), B)
        elif op == 'T':
            B = comp(ins[1])
            va, dv = B[0][0], B[1]
            a1 = A.atn(va)
            r1 = A.inv(A.add(ONE, A.mul(va, va)))
            if POW:
                lo2 = 0.0 if dv[0] <= 0 <= dv[1] else min(dv[0] ** 2, dv[1] ** 2)
                sq = (lo2, max(dv[0] ** 2, dv[1] ** 2))
            else:
                sq = AH.mul(dv, dv)
            r2 = AH.inv(AH.add(ONE, sq))
            t = tcomp(a1, r1, r2, AH.mul(AH.neg(AH.mul((2.0, 2.0), dv)), AH.mul(r2, r2)), B)
        else:
            raise ValueError(op)
        regs.append(t)
    return comp(len(prog) - 1)


def parse(path):
    cells, progs, cur = [], [], None
    for line in open(path):
        t = line.split()
        if not t:
            continue
        if t[0] == 'CELL':
            v = [int(x) for x in t[1:]]
            cells.append([tuple(v[3 * i:3 * i + 3]) for i in range(N)])
        elif t[0] == 'PROGS':
            pass
        elif t[0] == 'PROG':
            cur = []
            progs.append(cur)
        elif t[0] == 'C':
            cur.append(('C', (int(t[1]), int(t[2]), int(t[3]))))
        elif t[0] == 'K':
            cur.append(('K', (int(t[1]), int(t[2]), int(t[3])), int(t[4])))
        else:
            cur.append((t[0],) + tuple(int(x) for x in t[1:]))
    return cells, progs


def search(lo, hi, progs, A, AH, maxleaves):
    stack = [(lo, hi, 0)]
    leaves = evals = 0
    while stack:
        lo, hi, hint = stack.pop()
        ok = False
        for q in range(len(progs)):
            k = hint if q == 0 else (q - 1 if q <= hint else q)
            evals += 1
            try:
                b = run(progs[k], lo, hi, A, AH)
            except Fail:
                continue
            if b[1][1] < 0:
                ok = True
                hint = k
                break
        if ok:
            leaves += 1
            if maxleaves and leaves >= maxleaves:
                return leaves, evals, False
            continue
        k = max(range(N), key=lambda i: hi[i] - lo[i])
        mid = (lo[k] + hi[k]) / 2
        l2 = list(lo); h2 = list(hi)
        h1 = list(hi); h1[k] = mid
        l2[k] = mid
        stack.append((l2, h2, hint))
        stack.append((lo, h1, hint))
    return leaves, evals, True


if __name__ == '__main__':
    cells, progs = parse(sys.argv[1])
    mode = sys.argv[2] if len(sys.argv) > 2 else 'ball'
    maxleaves = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    cell = cells[0]
    lo = [(e[0] - e[1] - e[2]) / SC for e in cell]
    hi = [(e[0] - e[1] + e[2]) / SC for e in cell]
    POW = mode.endswith('pow')
    if mode in ('ball', 'ballpow'):
        A = AH = Arith('ball')
    elif mode == 'ival':
        A = AH = Arith('ival')
    elif mode.startswith('sites:'):
        A = AH = Arith('ball')
        SITES = set(mode[6:].split(','))
        POW = 'pow' in SITES
    else:                       # ballv-ivalh : values/gradients as balls, Hessian products exact
        A = Arith('ball'); AH = Arith('ival')
    BALL = Arith('ball'); IVAL = Arith('ival')
    if mode in ('ival', 'mixed'):
        SITES = {'cgg', 'cdh', 'k', 'w', 'mhv', 'mgg'}
    leaves, evals, done = search(lo, hi, progs, A, AH, maxleaves)
    print(mode, 'leaves', leaves, 'evals', evals, 'complete' if done else 'stopped')
