#!/usr/bin/env python3
"""Is Flyspeck's tame_archive_lists (formal_graph/archive/archive_all.ml, third components, in order) the same
collection of face lists as Tri.ML + Quad.ML + Pent.ML + Hex.ML (the files the reference enumerator was checked
against)?  Prints counts, whether the collections agree as literal face lists, and where each family sits."""
import re, ast, collections
A = '/project/repos/flyspeck/formal_graph/archive/'
s = open(A + 'archive_all.ml').read()
graphs = []
for m in re.finditer(r'\("(\d+)","[^"]*",\s*(\[\[.*?\]\])\)', s, re.S):
    graphs.append(tuple(tuple(f) for f in ast.literal_eval(m.group(2).replace(';', ','))))
print('archive_all.ml entries', len(graphs), 'distinct', len(set(graphs)))
fam = {}
tot = 0
for name in ['Tri', 'Quad', 'Pent', 'Hex']:
    t = open(A + name + '.ML').read()
    t = t[t.index('['):]
    gs = [tuple(tuple(f) for f in g) for g in ast.literal_eval(t[:t.rindex(']') + 1])]
    fam[name] = gs
    tot += len(gs)
    pos = [i for i, g in enumerate(graphs) if g in set(gs)]
    print('%-4s %6d graphs; found literally in archive_all: %6d; index range %s' %
          (name, len(gs), len(pos), (min(pos), max(pos)) if pos else None))
allml = collections.Counter(g for gs in fam.values() for g in gs)
print('ML files total', tot, '; same multiset of face lists as archive_all:', allml == collections.Counter(graphs))
mx = collections.Counter(max(len(f) for f in g) for g in graphs)
print('archive_all by largest face size:', dict(sorted(mx.items())))
