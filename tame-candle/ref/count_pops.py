#!/usr/bin/env python3
"""Number of graphs popped by the certifying worklist machine (src/tame2b.sx, step): the seed plus all next_plane
children of every visited non-final state whose squander bound is below the target.   count_pops.py P"""
import sys
sys.argv = [sys.argv[0]] + sys.argv[1:]
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tame_enum as T

p = int(sys.argv[1])
stack = [T.seed(p)]
pops = 1
visited = 0
while stack:
    g = stack.pop()
    visited += 1
    if T.is_final_graph(g):
        continue
    if T.squander_lower_bound(g) < T.SQUANDER_TARGET:
        pops += len(T.next_plane(p, g))
    succ = T.next_tame0(p, g)
    stack.extend(reversed([h for h in succ if not T.is_final_graph(h) or T.is_tame(h)]))
print('p=%d visited=%d pops=%d' % (p, visited, pops))
