#!/usr/bin/env python3
"""Prototype of the lean reflected NL checker (exact integer arithmetic).

Mid-rad fixed-point balls (m, r) at scale SC: x in ball  <=>  |x*SC - m| <= r.
Jets: center value v, center gradient g[6], domain Hessian h[21] (i>=j),
domain value V, domain gradient G[6].  All rounding is outward.
This mirrors the planned cval implementation one-to-one.
"""
import sys, time
from fractions import Fraction

N = 6
IDX = [(i, j) for i in range(N) for j in range(i + 1)]          # i >= j
HPOS = {(i, j): k for k, (i, j) in enumerate(IDX)}


def hidx(i, j):
    return HPOS[(i, j)] if i >= j else HPOS[(j, i)]


class Fail(Exception):
    pass


class Arith:
    def __init__(self, S):
        self.S = S
        self.SC = 1 << S
        self.nmul = 0

    # ---- balls -------------------------------------------------------
    def mulraw(self, a, b):
        self.nmul += 1
        ma, ra = a
        mb, rb = b
        aa, ab = abs(ma), abs(mb)
        return (ma * mb, (aa + ra) * (ab + rb) - aa * ab)

    def rnd(self, raw):
        M, R = raw
        m = abs(M) // self.SC
        return (m if M >= 0 else -m, R // self.SC + 2)

    def mul(self, a, b):
        return self.rnd(self.mulraw(a, b))

    @staticmethod
    def add(a, b):
        return (a[0] + b[0], a[1] + b[1])

    @staticmethod
    def sub(a, b):
        return (a[0] - b[0], a[1] + b[1])

    @staticmethod
    def neg(a):
        return (-a[0], a[1])

    @staticmethod
    def up(a):
        return abs(a[0]) + a[1]

    def one(self):
        return (self.SC, 0)

    def from_bounds(self, lo, hi):
        """ball containing the integer interval [lo, hi] (scaled)"""
        m = (lo + hi) // 2
        return (m, max(m - lo, hi - m))

    def inv(self, a):
        m, r = a
        lo, hi = m - r, m + r
        sq = self.SC * self.SC
        if lo > 0:
            return self.from_bounds(sq // hi, -((-sq) // lo))
        if hi < 0:
            b = self.from_bounds(sq // (-lo), -((-sq) // (-hi)))
            return (-b[0], b[1])
        raise Fail("inv: zero in interval")

    @staticmethod
    def isqrt(n):
        import math
        return math.isqrt(n)

    def sqrt(self, a):
        m, r = a
        lo, hi = m - r, m + r
        if lo < 0:
            raise Fail("sqrt: negative")
        s_lo = self.isqrt(lo * self.SC)
        s_hi = self.isqrt(hi * self.SC)
        if s_hi * s_hi < hi * self.SC:
            s_hi += 1
        return self.from_bounds(s_lo, s_hi)

    def halfatn(self, a):
        # a / (1 + sqrt(1 + a^2))
        d = self.add(self.one(), self.sqrt(self.add(self.one(), self.mul(a, a))))
        return self.mul(a, self.inv(d))

    ATN_TERMS = 7

    def atn(self, a):
        u = a
        for _ in range(4):
            u = self.halfatn(u)
        if self.up(u) >= self.SC:
            raise Fail("atn: reduced argument too large")
        u2 = self.mul(u, u)
        n = self.ATN_TERMS
        # Horner: s = c_n; s = c_{k} + u2 * s  with c_k = (-1)^k/(2k+1)
        def coef(k):
            q = self.SC // (2 * k + 1)
            b = (q, 1)
            return b if k % 2 == 0 else (-q, 1)
        s = coef(n)
        for k in range(n - 1, -1, -1):
            s = self.add(coef(k), self.mul(u2, s))
        s = self.mul(u, s)
        # remainder |u|^(2n+3)/(2n+3) <= |u|^3 (crude but tiny) : use up(u)^(2n+3)
        t = self.up(u)
        rem = t
        for _ in range(2 * n + 2):
            rem = rem * t // self.SC + 1
        s = (s[0], s[1] + rem // (2 * n + 3) + 1)
        return (16 * s[0], 16 * s[1])

    # ---- jets --------------------------------------------------------
    def complete(self, v, g, h, w):
        SC = self.SC
        p = []
        for i in range(N):
            acc = 0
            for j in range(N):
                acc += w[j] * self.up(h[hidx(i, j)])
            p.append(acc // SC + 1)
        G = [(g[i][0], g[i][1] + p[i]) for i in range(N)]
        e1 = sum(w[i] * self.up(g[i]) for i in range(N))
        e2 = sum(w[i] * p[i] for i in range(N))
        e = (e1 + (e2 + 1) // 2) // SC + 1
        V = (v[0], v[1] + e)
        return (v, g, h, V, G)

    def jconst(self, c, w):
        z = (0, 0)
        return (c, [z] * N, [z] * len(IDX), c, [z] * N)

    def jvar(self, k, y, w):
        z = (0, 0)
        g = [z] * N
        g[k] = self.one()
        return ((y[k], 0), g, [z] * len(IDX), (y[k], w[k]), list(g))

    def jadd(self, a, b, w):
        return self.complete(self.add(a[0], b[0]),
                             [self.add(x, y) for x, y in zip(a[1], b[1])],
                             [self.add(x, y) for x, y in zip(a[2], b[2])], w)

    def jsub(self, a, b, w):
        return self.complete(self.sub(a[0], b[0]),
                             [self.sub(x, y) for x, y in zip(a[1], b[1])],
                             [self.sub(x, y) for x, y in zip(a[2], b[2])], w)

    def jneg(self, a, w):
        return (self.neg(a[0]), [self.neg(x) for x in a[1]], [self.neg(x) for x in a[2]],
                self.neg(a[3]), [self.neg(x) for x in a[4]])

    def jmul(self, a, b, w):
        va, ga, ha, Va, Ga = a
        vb, gb, hb, Vb, Gb = b
        mr = self.mulraw
        v = self.rnd(mr(va, vb))
        g = []
        for i in range(N):
            x = mr(ga[i], vb)
            y = mr(va, gb[i])
            g.append(self.rnd((x[0] + y[0], x[1] + y[1])))
        h = []
        for (i, j) in IDX:
            k = HPOS[(i, j)]
            t1 = mr(ha[k], Vb)
            t2 = mr(Ga[i], Gb[j])
            t3 = mr(Ga[j], Gb[i])
            t4 = mr(Va, hb[k])
            h.append(self.rnd((t1[0] + t2[0] + t3[0] + t4[0], t1[1] + t2[1] + t3[1] + t4[1])))
        return self.complete(v, g, h, w)

    def jcompose(self, uc, d1c, D1, D2, a, w):
        va, ga, ha, Va, Ga = a
        mr = self.mulraw
        g = [self.rnd(mr(d1c, ga[i])) for i in range(N)]
        d2g = [self.rnd(mr(D2, Ga[j])) for j in range(N)]
        h = []
        for (i, j) in IDX:
            k = HPOS[(i, j)]
            t1 = mr(d2g[j], Ga[i])
            t2 = mr(D1, ha[k])
            h.append(self.rnd((t1[0] + t2[0], t1[1] + t2[1])))
        return self.complete(uc, g, h, w)

    def jinv(self, a, w):
        va, Va = a[0], a[3]
        uc = self.inv(va)
        d1c = self.neg(self.inv(self.mul(va, va)))
        F2 = self.mul(Va, Va)
        D1 = self.neg(self.inv(F2))
        i3 = self.inv(self.mul(F2, Va))
        D2 = (2 * i3[0], 2 * i3[1])
        return self.jcompose(uc, d1c, D1, D2, a, w)

    def jsqrt(self, a, w):
        va, Va = a[0], a[3]
        if Va[0] - Va[1] <= 0:
            raise Fail("sqrt: domain not positive")
        uc = self.sqrt(va)
        d1c = self.inv((2 * uc[0], 2 * uc[1]))
        sF = self.sqrt(Va)
        D1 = self.inv((2 * sF[0], 2 * sF[1]))
        # u'' = -1/(4 t sqrt t)
        t = self.mul(Va, sF)
        D2 = self.neg(self.inv((4 * t[0], 4 * t[1])))
        return self.jcompose(uc, d1c, D1, D2, a, w)

    def jatn(self, a, w):
        va, Va = a[0], a[3]
        uc = self.atn(va)
        d1c = self.inv(self.add(self.one(), self.mul(va, va)))
        D1 = self.inv(self.add(self.one(), self.mul(Va, Va)))
        # u'' = -2 t / (1+t^2)^2
        t = self.mul(Va, self.mul(D1, D1))
        D2 = (-2 * t[0], 2 * t[1])
        return self.jcompose(uc, d1c, D1, D2, a, w)


class Program:
    def __init__(self, name, instrs):
        self.name = name
        self.instrs = instrs

    def prepare(self, ar):
        """constants as balls for the given arithmetic"""
        SC = ar.SC
        consts = {}
        for k, ins in enumerate(self.instrs):
            if ins[0] == 'C':
                lo, hi = ins[1], ins[2]
                lo_s = (lo.numerator * SC) // lo.denominator
                hi_s = -((-hi.numerator * SC) // hi.denominator)
                consts[k] = ar.from_bounds(lo_s, hi_s)
        return consts

    def run(self, ar, consts, y, w):
        regs = []
        for k, ins in enumerate(self.instrs):
            op = ins[0]
            if op == 'C':
                regs.append(ar.jconst(consts[k], w))
            elif op == 'V':
                regs.append(ar.jvar(ins[1] - 1, y, w))
            elif op == 'A':
                regs.append(ar.jadd(regs[ins[1]], regs[ins[2]], w))
            elif op == 'S':
                regs.append(ar.jsub(regs[ins[1]], regs[ins[2]], w))
            elif op == 'M':
                regs.append(ar.jmul(regs[ins[1]], regs[ins[2]], w))
            elif op == 'N':
                regs.append(ar.jneg(regs[ins[1]], w))
            elif op == 'I':
                regs.append(ar.jinv(regs[ins[1]], w))
            elif op == 'Q':
                regs.append(ar.jsqrt(regs[ins[1]], w))
            elif op == 'T':
                regs.append(ar.jatn(regs[ins[1]], w))
            else:
                raise ValueError(op)
        return regs[-1]


def parse(path):
    """returns dict label -> (lo list, hi list, [Program])"""
    recs = {}
    cur = None
    prog = None
    for line in open(path, errors='replace'):
        t = line.split()
        if not t:
            continue
        if t[0] == 'NLDOM':
            label = t[1]
            bar = t.index('|')
            lo = [Fraction(x) for x in t[2:bar]]
            hi = [Fraction(x) for x in t[bar + 1:]]
            cur = recs[label] = (lo, hi, [])
        elif t[0] == 'NLPROG':
            prog = []
            pname = t[1] + ' ' + t[2]
        elif t[0] == 'NLI':
            op = t[1]
            if op == 'C':
                prog.append(('C', Fraction(t[2]), Fraction(t[3])))
            elif op == 'V':
                prog.append(('V', int(t[2])))
            else:
                prog.append((op,) + tuple(int(x) for x in t[2:]))
        elif t[0] == 'NLPROG_END':
            cur[2].append(Program(pname, prog))
    return recs


def check_record(lo, hi, progs, S=40, maxdepth=60, rule='width', verbose=False, limit=None):
    ar = Arith(S)
    SC = ar.SC
    consts = [p.prepare(ar) for p in progs]
    y, w = [], []
    for a, b in zip(lo, hi):
        lo_s = (a.numerator * SC) // a.denominator
        hi_s = -((-b.numerator * SC) // b.denominator)
        c = (lo_s + hi_s) // 2
        y.append(c)
        w.append(max(c - lo_s, hi_s - c))
    stats = dict(leaves=0, evals=0, fails=0, maxdepth=0, used=[0] * len(progs))
    stack = [(y, w, 0, 0)]
    while stack:
        y, w, depth, hint = stack.pop()
        stats['maxdepth'] = max(stats['maxdepth'], depth)
        passed = False
        last = None
        order = [hint] + [k for k in range(len(progs)) if k != hint]
        for k in order:
            stats['evals'] += 1
            try:
                J = progs[k].run(ar, consts[k], y, w)
            except Fail:
                continue
            last = J
            if J[3][0] + J[3][1] < 0:
                passed = True
                stats['used'][k] += 1
                hint = k
                break
        if passed:
            stats['leaves'] += 1
            if limit and stats['leaves'] >= limit:
                break
            continue
        stats['fails'] += 1
        if depth >= maxdepth:
            raise RuntimeError("max depth reached at %s %s" % (y, w))
        wmax = max(w)
        if rule == 'width' or last is None:
            k = max(range(N), key=lambda i: w[i])
        elif rule == 'grad':
            G = last[4]
            cand = [i for i in range(N) if 8 * w[i] >= wmax]
            k = max(cand, key=lambda i: w[i] * (abs(G[i][0]) + G[i][1]))
        elif rule == 'hess':
            h = last[2]
            cand = [i for i in range(N) if 8 * w[i] >= wmax]
            def score(i):
                return w[i] * sum(w[j] * (abs(h[hidx(i, j)][0]) + h[hidx(i, j)][1]) for j in range(N))
            k = max(cand, key=score)
            if score(k) == 0:
                k = max(range(N), key=lambda i: w[i])
        elif rule == 'mix':
            h = last[2]; G = last[4]
            cand = [i for i in range(N) if 8 * w[i] >= wmax]
            def score(i):
                return w[i] * sum(w[j] * (abs(h[hidx(i, j)][0]) + h[hidx(i, j)][1]) for j in range(N)) // 2 + w[i] * G[i][1]
            k = max(cand, key=score)
            if score(k) == 0:
                k = max(range(N), key=lambda i: w[i])
        if w[k] <= 1:
            raise RuntimeError("cannot split")
        wn = (w[k] + 1) // 2
        yl = list(y); yl[k] = y[k] - w[k] + wn
        yr = list(y); yr[k] = y[k] + w[k] - wn
        wl = list(w); wl[k] = wn
        stack.append((yr, wl, depth + 1, hint))
        stack.append((yl, wl, depth + 1, hint))
    stats['nmul'] = ar.nmul
    return stats


if __name__ == '__main__':
    path = sys.argv[1]
    S = int(sys.argv[2]) if len(sys.argv) > 2 else 40
    rule = sys.argv[3] if len(sys.argv) > 3 else 'width'
    recs = parse(path)
    for label, (lo, hi, progs) in recs.items():
        t0 = time.time()
        try:
            st = check_record(lo, hi, progs, S=S, rule=rule)
            print(label, 'S=%d rule=%s' % (S, rule), st, 'time %.1fs' % (time.time() - t0), flush=True)
        except Exception as e:
            print(label, 'FAILED', repr(e), 'time %.1fs' % (time.time() - t0), flush=True)
