#!/usr/bin/env python3
"""Bit-exact mirror of the cval NL checker (src/nl*.ml) and certificate search.

Balls are (p, n, r) with naturals; the mirror follows the cval definitions
one-to-one (same rounding points, same truncated subtractions, DIV by 0 = 0).
A flag that would be 0 in cval raises Fail (the cell is rejected either way).

Input  (from Candle, nlrec dump):
  NLCELL label p1 n1 r1 ... p6 n6 r6
  NLPROG label fK ninstr / NLI ... / NLPROG_END label fK      (K-th function)
     NLI C p n r | V k | A i j | S i j | M i j | N i | I i | Q i | T i
     (register numbers are absolute, 0-based)
Output: tokens, prefix order: leaf j -> j ; split on axis k -> -(k)  (k=1..6)
"""
import sys, time

N = 6
SC = 1 << 40
SC2 = SC * SC
IDX = [(i, j) for i in range(N) for j in range(i + 1)]       # i >= j, 0-based
HPOS = {ij: k for k, ij in enumerate(IDX)}
ZERO = (0, 0, 0)
ONE = (SC, 0, 0)
NMUL = [0]


class Fail(Exception):
    pass


def tsub(a, b):
    return a - b if a > b else 0


def cdiv(a, b):
    return a // b if b else 0


# ---- balls ------------------------------------------------------------
def bmulraw(a, b):
    NMUL[0] += 1
    ap, an, ar = a
    bp, bn, br = b
    pp = ap * bp + an * bn
    nn = ap * bn + an * bp
    return (pp, nn, tsub((ap + an + ar) * (bp + bn + br), pp + nn))


def badd(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def bneg(a):
    return (a[1], a[0], a[2])


def bsub(a, b):
    return (a[0] + b[1], a[1] + b[0], a[2] + b[2])


def bround(a):
    return (tsub(a[0], a[1]) // SC, tsub(a[1], a[0]) // SC, a[2] // SC + 2)


def bmul(a, b):
    return bround(bmulraw(a, b))


def bnorm(a):
    return (tsub(a[0], a[1]), tsub(a[1], a[0]), a[2])


def baddn(a, b):
    return bnorm(badd(a, b))


def bsubn(a, b):
    return bnorm(bsub(a, b))


def up(a):
    return a[0] + a[1] + a[2]


def bdouble(a):
    return (2 * a[0], 2 * a[1], 2 * a[2])


def binvpos(l, h):
    a = cdiv(SC2, h)
    b = cdiv(SC2, l) + 1
    m = (a + b) // 2
    return (m, tsub(b, m))


def brecip(b):
    p, n, r = b
    if n + r < p:
        q = binvpos(p - (n + r), (p + r) - n)
        return (q[0], 0, q[1])
    if p + r < n:
        q = binvpos(n - (p + r), (n + r) - p)
        return (0, q[0], q[1])
    raise Fail("recip")


def isqrt_step(n, x):
    return (x + cdiv(n, x)) // 2


def isqrt(n):
    x = isqrt_step(n, SC * 1024)
    y = isqrt_step(n, x)
    fuel = 80
    while fuel > 0:
        if y < x:
            x, y = y, isqrt_step(n, y)
            fuel -= 1
        else:
            return x
    return x


def bsqrt(b):
    p, n, r = b
    l = tsub(p, n + r) * SC
    h = tsub(p + r, n) * SC
    s = isqrt(l)
    t = isqrt(h) + 1
    m = (s + t) // 2
    if not (n + r < p + 1 and s * s < l + 1 and h < t * t + 1):
        raise Fail("sqrt")
    return (m, 0, tsub(t, m))


def bpos(b):
    return b[1] + b[2] < b[0]


def bhalf(b):
    s = bsqrt(badd(ONE, bmul(b, b)))
    r = brecip(badd(s, ONE))
    return bmul(b, r)


def invk(k):
    return (SC // k, 0, 1)


def atn_poly(q):
    inner = invk(13)
    for k in (11, 9, 7, 5, 3, 1):
        inner = bsubn(ONE if k == 1 else invk(k), bmul(q, inner))
    return inner


def batn(b):
    u = bhalf(bhalf(bhalf(bhalf(b))))
    s = bmul(u, atn_poly(bmul(u, u)))
    return bdouble(bdouble(bdouble(bdouble((s[0], s[1], s[2] + 1)))))


# ---- Taylor parts: (v, g[6], h[21]) ; bodies: (t, V, G[6]) -----------------
def hsym(h, i, j):
    return h[HPOS[(i, j)]] if i >= j else h[HPOS[(j, i)]]


def jcomplete(cell, t):
    v, g, h = t
    W = [e[2] for e in cell]
    p = []
    for i in range(N):
        acc = 0
        for j in range(N):
            acc += W[j] * up(hsym(h, i, j))
        p.append(acc // SC + 1)
    e1 = 0
    e2 = 0
    for k in range(N):
        e1 += W[k] * up(g[k])
        e2 += W[k] * p[k]
    e = (e1 + (e2 + 1) // 2) // SC + 1
    V = (v[0], v[1], v[2] + e)
    G = [(g[k][0], g[k][1], g[k][2] + p[k]) for k in range(N)]
    return (t, V, G)


def tconst(b):
    return (b, [ZERO] * N, [ZERO] * len(IDX))


def tvar(cell, k):
    e = cell[k]
    g = [ZERO] * N
    g[k] = ONE
    return ((e[0], e[1], 0), g, [ZERO] * len(IDX))


def tadd(a, b):
    return (baddn(a[0], b[0]), [baddn(x, y) for x, y in zip(a[1], b[1])],
            [baddn(x, y) for x, y in zip(a[2], b[2])])


def tsubt(a, b):
    return (bsubn(a[0], b[0]), [bsubn(x, y) for x, y in zip(a[1], b[1])],
            [bsubn(x, y) for x, y in zip(a[2], b[2])])


def tneg(a):
    return (bneg(a[0]), [bneg(x) for x in a[1]], [bneg(x) for x in a[2]])


def tmul(A, B):
    (va, ga, ha), Va, Ga = A
    (vb, gb, hb), Vb, Gb = B
    v = bmul(va, vb)
    g = [bround(badd(bmulraw(ga[k], vb), bmulraw(va, gb[k]))) for k in range(N)]
    h = []
    for (i, j) in IDX:
        k = HPOS[(i, j)]
        h.append(bround(badd(badd(bmulraw(ha[k], Vb), bmulraw(Ga[i], Gb[j])),
                             badd(bmulraw(Ga[j], Gb[i]), bmulraw(Va, hb[k])))))
    return (v, g, h)


def tcomp(uc, d1c, dd1, dd2, A):
    (va, ga, ha), Va, Ga = A
    g = [bmul(d1c, ga[k]) for k in range(N)]
    h = []
    for (i, j) in IDX:
        k = HPOS[(i, j)]
        h.append(bround(badd(bmulraw(bmul(dd2, Ga[j]), Ga[i]), bmulraw(dd1, ha[k]))))
    return (uc, g, h)


def tinvop(A):
    va = A[0][0]
    dv = A[1]
    r1 = brecip(va)
    r2 = brecip(bmul(va, va))
    d2 = bmul(dv, dv)
    r3 = brecip(d2)
    r4 = brecip(bmul(dv, d2))
    brecip(dv)
    return tcomp(r1, bneg(r2), bneg(r3), bdouble(r4), A)


def tsqrtop(A):
    va = A[0][0]
    dv = A[1]
    s1 = bsqrt(va)
    r1 = brecip(bdouble(s1))
    s2 = bsqrt(dv)
    ds = bdouble(s2)
    r2 = brecip(ds)
    r3 = brecip(bmul(ds, bdouble(dv)))
    if not bpos(dv):
        raise Fail("sqrt domain")
    return tcomp(s1, r1, r2, bneg(r3), A)


def tatnop(A):
    va = A[0][0]
    dv = A[1]
    a1 = batn(va)
    r1 = brecip(badd(ONE, bmul(va, va)))
    r2 = brecip(badd(ONE, bmul(dv, dv)))
    return tcomp(a1, r1, r2, bmul(bneg(bdouble(dv)), bmul(r2, r2)), A)


def run(prog, cell):
    """prog: list of instructions with absolute register numbers; returns body"""
    regs = []
    for ins in prog:
        op = ins[0]
        if op == 'C':
            t = tconst(ins[1])
        elif op == 'V':
            t = tvar(cell, ins[1] - 1)
        elif op == 'A':
            t = tadd(regs[ins[1]][0], regs[ins[2]][0])
        elif op == 'S':
            t = tsubt(regs[ins[1]][0], regs[ins[2]][0])
        elif op == 'M':
            t = tmul(regs[ins[1]], regs[ins[2]])
        elif op == 'N':
            t = tneg(regs[ins[1]][0])
        elif op == 'I':
            t = tinvop(regs[ins[1]])
        elif op == 'Q':
            t = tsqrtop(regs[ins[1]])
        elif op == 'T':
            t = tatnop(regs[ins[1]])
        else:
            raise ValueError(op)
        regs.append(jcomplete(cell, t))
    return regs[-1]


def jetok(body):
    V = body[1]
    return V[0] + V[2] < V[1]


def eleft(e):
    yp, yn, w = e
    h = (w + 1) // 2
    return (tsub(yp + h, yn + w), tsub(yn + w, yp + h), h)


def eright(e):
    yp, yn, w = e
    h = (w + 1) // 2
    return (tsub(yp + w, yn + h), tsub(yn + h, yp + w), h)


def split(cell, k):
    l = list(cell)
    r = list(cell)
    l[k] = eleft(cell[k])
    r[k] = eright(cell[k])
    return l, r


# ---- input ---------------------------------------------------------------
def parse(path):
    """label -> (cell, [programs])"""
    recs = {}
    cur = None
    prog = None
    for line in open(path, errors='replace'):
        t = line.split()
        if not t:
            continue
        if t[0] == 'NLCELL':
            v = [int(x) for x in t[2:]]
            cell = [tuple(v[3 * i:3 * i + 3]) for i in range(N)]
            cur = recs[t[1]] = (cell, [])
        elif t[0] == 'NLPROG':
            prog = []
        elif t[0] == 'NLI':
            op = t[1]
            if op == 'C':
                prog.append(('C', (int(t[2]), int(t[3]), int(t[4]))))
            elif op == 'V':
                prog.append(('V', int(t[2])))
            else:
                prog.append((op,) + tuple(int(x) for x in t[2:]))
        elif t[0] == 'NLPROG_END':
            cur[1].append(prog)
    return recs


# ---- search ------------------------------------------------------------------
def choose_axis(cell, body):
    W = [e[2] for e in cell]
    wmax = max(W)
    cand = [i for i in range(N) if 8 * W[i] >= wmax and W[i] > 1]
    if not cand:
        return None
    if body is None:
        return max(cand, key=lambda i: W[i])
    h = body[0][2]

    def score(i):
        return W[i] * sum(W[j] * up(hsym(h, i, j)) for j in range(N))
    k = max(cand, key=score)
    if score(k) == 0:
        k = max(cand, key=lambda i: W[i])
    return k


def search(cell, progs, maxdepth=80, maxleaves=None):
    """returns (tokens, stats).  tokens: leaf j -> j, split axis k (1..6) -> -k"""
    tokens = []
    stats = dict(leaves=0, evals=0, maxdepth=0, used=[0] * len(progs))
    stack = [(cell, 0, 0)]
    while stack:
        c, depth, hint = stack.pop()
        if depth > stats['maxdepth']:
            stats['maxdepth'] = depth
        order = [hint] + [k for k in range(len(progs)) if k != hint]
        last = None
        found = -1
        for k in order:
            stats['evals'] += 1
            try:
                body = run(progs[k], c)
            except Fail:
                continue
            if last is None:
                last = body
            if jetok(body):
                found = k
                break
        if found >= 0:
            tokens.append(found)
            stats['leaves'] += 1
            stats['used'][found] += 1
            if maxleaves and stats['leaves'] > maxleaves:
                raise RuntimeError("too many leaves")
            continue
        if depth >= maxdepth:
            raise RuntimeError("max depth")
        k = choose_axis(c, last)
        if k is None:
            raise RuntimeError("cannot split")
        l, r = split(c, k)
        tokens.append(-(k + 1))
        stack.append((r, depth + 1, hint))
        stack.append((l, depth + 1, hint))
    return tokens, stats


if __name__ == '__main__':
    path = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else None
    recs = parse(path)
    for label, (cell, progs) in recs.items():
        t0 = time.time()
        NMUL[0] = 0
        try:
            tokens, st = search(cell, progs)
            print(label, 'OK', st, 'nmul', NMUL[0], 'time %.1f' % (time.time() - t0), flush=True)
            if out:
                with open(out, 'a') as f:
                    f.write('%s %s\n' % (label, ' '.join(map(str, tokens))))
        except Exception as e:
            print(label, 'FAILED', repr(e), 'time %.1f' % (time.time() - t0), flush=True)
