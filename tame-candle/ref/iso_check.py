#!/usr/bin/env python3
"""Compare the final graphs of the reference enumerator with the Flyspeck archive, modulo isomorphism of plane
graphs given by face lists (proper isomorphism or mirror image, as iso_fgraph).

   iso_check.py FINALS ARCHIVE.ML [--write-hints FILE]
Canonical form: minimum over all start darts and both orientations of the breadth-first relabelled face list."""
import sys, re, ast, collections


def canon_oriented(faces):
    darts = {}
    for i, f in enumerate(faces):
        for k in range(len(f)):
            darts[(f[k], f[(k + 1) % len(f)])] = (i, k)
    best = None
    for (i0, k0) in darts.values():
        label = {}
        seen = [False] * len(faces)
        queue = collections.deque([(i0, k0)])
        seen[i0] = True
        code = []
        while queue:
            i, k = queue.popleft()
            f = faces[i]
            n = len(f)
            row = []
            for j in range(n):
                v = f[(k + j) % n]
                if v not in label:
                    label[v] = len(label)
                row.append(label[v])
            code.append(tuple(row))
            for j in range(n):
                u, v = f[(k + j) % n], f[(k + j + 1) % n]
                opp = darts.get((v, u))
                if opp is None:
                    raise ValueError('not a closed plane graph: edge %s has no opposite' % ((u, v),))
                if not seen[opp[0]]:
                    seen[opp[0]] = True
                    queue.append(opp)
        if not all(seen):
            raise ValueError('disconnected')
        code = tuple(code)
        if best is None or code < best:
            best = code
    return best


def canon(faces):
    a = canon_oriented(faces)
    b = canon_oriented([list(reversed(f)) for f in faces])
    return min(a, b)


def read_archive(path):
    s = open(path).read()
    s = s[s.index('['):]
    s = s[:s.rindex(']') + 1]
    return ast.literal_eval(s)


def main():
    finals = [ast.literal_eval(l) for l in open(sys.argv[1]) if l.strip()]
    arch = read_archive(sys.argv[2])
    ca = {}
    for i, g in enumerate(arch):
        ca.setdefault(canon(g), []).append(i)
    cf = collections.Counter()
    for g in finals:
        cf[canon(g)] += 1
    missing = [c for c in cf if c not in ca]
    unused = [c for c in ca if c not in cf]
    print('finals %d  classes %d  | archive graphs %d  classes %d  | finals not in the archive %d  archive classes '
          'not reached %d' % (len(finals), len(cf), len(arch), len(ca), len(missing), len(unused)))


main()
