#!/usr/bin/env python3
"""Independent reference enumerator for the tame plane graphs: a direct transcription of the AFP
Flyspeck-Tame definitions (Graph, FaceDivision, Enumerator, Plane, Plane1, Tame, Generator, TameEnum; release
2014-08-28), with the search statistics of the worklist.

   tame_enum.py P [--plane] [--finals FILE] [--limit N]

A face is (vertices tuple, final flag); a graph is (faces list, n, faceListAt list of lists, heights list).
--plane also counts the raw next_plane children of every visited state (slow).
"""
import sys

SQUANDER_TARGET = 15410
EXCESS_TCOUNT = 6295
B_TABLE = {(0, 3): 6177, (0, 4): 9696, (1, 2): 6557, (1, 3): 6176, (2, 1): 7967, (2, 2): 4116, (2, 3): 12846,
           (3, 1): 3106, (3, 2): 8165, (4, 0): 3466, (4, 1): 3655, (5, 0): 395, (5, 1): 11354, (6, 0): 6854,
           (7, 0): 14493}
D_TABLE = {3: 0, 4: 2058, 5: 4819, 6: 7120}


def squander_vertex(p, q):
    return B_TABLE.get((p, q), SQUANDER_TARGET)


def squander_face(n):
    return D_TABLE.get(n, SQUANDER_TARGET)


# ---- lists ---------------------------------------------------------------------------------------
def split_at(c, xs):
    for i, a in enumerate(xs):
        if a == c:
            return xs[:i], xs[i + 1:]
    return xs, xs[:0]


def between(vs, r1, r2):
    pre1, post1 = split_at(r1, vs)
    if r2 in post1:
        return split_at(r2, post1)[0]
    return post1 + split_at(r2, pre1)[0]


def next_elem(xs, b, x):
    for i, a in enumerate(xs):
        if a == x:
            return xs[i + 1] if i + 1 < len(xs) else b
    return b


def replace(x, ys, zs):
    for i, z in enumerate(zs):
        if z == x:
            return zs[:i] + ys + zs[i + 1:]
    return zs


def minimal(m, xs):
    # leftmost minimal element (m x <= m (minimal of the rest) -> x)
    best = xs[-1]
    for x in reversed(xs[:-1]):
        if m(x) <= m(best):
            best = x
    return best


# ---- faces and graphs ----------------------------------------------------------------------------
def next_vertex(f, v):
    vs = f[0]
    return next_elem(vs, vs[0], v)


def next_vertices(f, n, v):
    for _ in range(n):
        v = next_vertex(f, v)
    return v


def directed_length(f, a, b):
    return 0 if a == b else len(between(f[0], a, b)) + 1


def seed(p):
    n = p + 3
    vs = tuple(range(n))
    fs = [(vs, True), (tuple(reversed(vs)), False)]
    return (fs, n, [list(fs) for _ in range(n)], [0] * n)


def is_final_graph(g):
    return all(f[1] for f in g[0])


def neighbors(g, v):
    return [next_vertex(f, v) for f in g[2][v]]


def duplicate_edge(g, f, a, b):
    return 2 <= directed_length(f, a, b) and 2 <= directed_length(f, b, a) and b in neighbors(g, a)


def contains_unacceptable_edge_snd(N, v, ws):
    while True:
        if len(ws) < 2:
            return False
        w, w2 = ws[0], ws[1]
        if v < w and w < w2 and N(w, w2):
            return True
        v, ws = w, ws[1:]


def contains_unacceptable_edge(N, vs):
    if len(vs) < 2:
        return False
    v, w = vs[0], vs[1]
    if v < w and N(v, w):
        return True
    return contains_unacceptable_edge_snd(N, v, vs[1:])


def contains_duplicate_edge(g, f, v, idx):
    return contains_unacceptable_edge(
        lambda i, j: duplicate_edge(g, f, next_vertices(f, i, v), next_vertices(f, j, v)), idx)


ENUM_CACHE = {}


def enumerator(inner, outer):
    key = (inner, outer)
    if key not in ENUM_CACHE:
        nmax = outer - 2
        iss = [[i] for i in range(nmax + 1)]
        for _ in range(inner - 3):
            iss = [xs + [n] for xs in iss for n in range(xs[-1], nmax + 1)]
        ENUM_CACHE[key] = [[0] + xs + [outer - 1] for xs in iss]
    return ENUM_CACHE[key]


def hide_dups(xs):
    out = []
    prev = None
    for i, b in enumerate(xs):
        out.append(b if i == 0 or b != prev else None)
        prev = b
    return out


def index_to_vertex_list(f, v, idx):
    return hide_dups([next_vertices(f, k, v) for k in idx])


def map_at(ns, fn, xs):
    xs = list(xs)
    for n in ns:
        if n < len(xs):
            xs[n] = fn(xs[n])
    return xs


def split_face_graph(g, ram1, ram2, old, new_vs):
    fs, n, Fs, h = g
    vs = old[0]
    vs1 = between(vs, ram1, ram2)
    vs2 = between(vs, ram2, ram1)
    f1 = (tuple(reversed(new_vs)) + (ram1,) + vs1 + (ram2,), False)
    f2 = ((ram2,) + vs2 + (ram1,) + tuple(new_vs), False)
    Fs = map_at(vs1, lambda l: replace(old, [f1], l), Fs)
    Fs = map_at(vs2, lambda l: replace(old, [f2], l), Fs)
    Fs = map_at([ram1], lambda l: replace(old, [f2, f1], l), Fs)
    Fs = map_at([ram2], lambda l: replace(old, [f1, f2], l), Fs)
    Fs = Fs + [[f1, f2] for _ in new_vs]
    k = len(new_vs)
    h1, h2 = h[ram1], h[ram2]
    hs = h + [min(h1 + i + 1, h2 + k - i) for i in range(k)]
    return f1, f2, (replace(old, [f2], fs) + [f1], n + k, Fs, hs)


def make_face_final(f, g):
    fs, n, Fs, h = g
    ff = (f[0], True)
    return (replace(f, [ff], fs), n, [replace(f, [ff], l) for l in Fs], h)


def subdiv_face(g, f, vos):
    u = vos[0]
    n = 0
    for vo in vos[1:]:
        if vo is None:
            n += 1
        elif next_vertex(f, u) == vo and n == 0:
            u = vo
        else:
            ws = tuple(range(g[1], g[1] + n))
            _, f2, g = split_face_graph(g, u, vo, f, ws)
            f = f2
            u = vo
            n = 0
    return make_face_final(f, g)


# ---- tameness ------------------------------------------------------------------------------------
def vertex_counts(g, v):
    t = q = e = 0
    for f in g[2][v]:
        if f[1]:
            k = len(f[0])
            if k == 3:
                t += 1
            elif k == 4:
                q += 1
            elif k >= 5:
                e += 1
    return t, q, e


def notame(g):
    if g[1] > 15:
        return True
    for v in range(g[1]):
        t, q, e = vertex_counts(g, v)
        if len(g[2][v]) > (7 if e == 0 else 6):
            return True
    return False


def excess_at_type(t, q, e):
    if e == 0:
        if 7 < t + q:
            return SQUANDER_TARGET
        return max(0, squander_vertex(t, q) - t * squander_face(3) - q * squander_face(4))
    if t + q + e != 6:
        return 0
    return EXCESS_TCOUNT if t == 5 else SQUANDER_TARGET


def excess_at(g, v):
    if not all(f[1] for f in g[2][v]):
        return 0
    return excess_at_type(*vertex_counts(g, v))


def delete_around(g, v, ps):
    ws = set()
    for f in g[2][v]:
        a = next_vertex(f, v)
        ws.add(a)
        if len(f[0]) == 4:
            ws.add(next_vertex(f, a))
    return [p for p in ps if p[0] not in ws]


def excess_not_at_rec(ps, g):
    if not ps:
        return 0
    (x, y), rest = ps[0], ps[1:]
    return max(excess_not_at_rec(rest, g), y + excess_not_at_rec(delete_around(g, x, rest), g))


def squander_lower_bound(g):
    face = sum(squander_face(len(f[0])) for f in g[0] if f[1])
    table = [(v, e) for v in range(g[1]) for e in [excess_at(g, v)] if e > 0]
    return face + excess_not_at_rec(table, g)


def is_tame(g):
    n = g[1]
    if not (13 <= n <= 15):
        return False
    for v in range(n):
        t, q, e = vertex_counts(g, v)
        d = len(g[2][v])
        if d < 3:
            return False
        if e != 0 and d == 6 and (t, q, e) != (5, 0, 1):
            return False
    return squander_lower_bound(g) < SQUANDER_TARGET


# ---- generators ----------------------------------------------------------------------------------
def minimal_face_vertex(g):
    nonfinals = [f for f in g[0] if not f[1]]
    if not nonfinals:
        return None, None
    f = minimal(lambda x: len(x[0]), nonfinals)
    v = minimal(lambda x: g[3][x], list(f[0]))
    return f, v


def generate_polygon(n, v, f, g):
    out = []
    for idx in enumerator(n, len(f[0])):
        if not contains_duplicate_edge(g, f, v, idx):
            out.append(subdiv_face(g, f, index_to_vertex_list(f, v, idx)))
    return out


def next_plane(p, g):
    f, v = minimal_face_vertex(g)
    if f is None:
        return []
    return [h for i in range(3, p + 4) for h in generate_polygon(i, v, f, g)]


def next_tame0(p, g):
    f, v = minimal_face_vertex(g)
    if f is None:
        return []
    lb = squander_lower_bound(g)
    out = []
    for i in range(3, p + 4):
        if lb + squander_face(i) < SQUANDER_TARGET:
            out.extend(h for h in generate_polygon(i, v, f, g) if not notame(h))
    return out


def fgraph(g):
    return [list(f[0]) for f in g[0]]


def main():
    p = int(sys.argv[1])
    plane = '--plane' in sys.argv
    limit = int(sys.argv[sys.argv.index('--limit') + 1]) if '--limit' in sys.argv else None
    out = open(sys.argv[sys.argv.index('--finals') + 1], 'w') if '--finals' in sys.argv else None
    stack = [seed(p)]
    visited = finals = tame0 = retained = raw = maxfront = 0
    maxn = 0
    while stack:
        maxfront = max(maxfront, len(stack))
        g = stack.pop()
        visited += 1
        if is_final_graph(g):
            finals += 1
            if out:
                out.write(repr(fgraph(g)) + '\n')
            continue
        maxn = max(maxn, g[1])
        if plane:
            raw += len(next_plane(p, g))
        succ = next_tame0(p, g)
        tame0 += len(succ)
        keep = [h for h in succ if not is_final_graph(h) or is_tame(h)]
        retained += len(keep)
        stack.extend(reversed(keep))
        if limit and visited >= limit:
            break
    print('p=%d visited=%d final_visits=%d next_tame0_children=%d retained_children=%d raw_next_plane_children=%s '
          'max_frontier=%d' % (p, visited, finals, tame0, retained, raw if plane else 'n/a', maxfront))


if __name__ == '__main__':
    main()
