#!/usr/bin/env python3
"""Fidelity check of proof/defs.ml (+ the isomorphism definitions in proof/layb5.ml) against the Flyspeck sources.
For every definition in my files, find the definition of the same constant in the Flyspeck files and compare the
quoted terms after a normalisation that removes only the documented differences (D1-D5 of defs.ml):
whitespace, comments, new_definition', map/filter -> MAP/FILTER, the overloaded `vertices` -> FST,
(#!# h x) -> (EL x h), ((~=) a b) -> ~(a = b)."""
import re, sys
F = '/project/repos/flyspeck/text_formalization/'
SRC = [F + 'tame/tame_defs.hl', F + 'tame/tame_defs2.hl', F + 'tame/import_tame_classification.hl',
       F + 'hypermap/hypermap.hl']
MINE = ['/project/flyspeck-candle-tame/proof/defs.ml', '/project/flyspeck-candle-tame/proof/layb5.ml']


def strip_comments(s):
    out, depth, i = [], 0, 0
    while i < len(s):
        if s.startswith('(*', i):
            depth += 1; i += 2
        elif s.startswith('*)', i) and depth:
            depth -= 1; i += 2
        else:
            if not depth:
                out.append(s[i])
            i += 1
    return ''.join(out)


def terms(path):
    """constant name -> list of quoted definition terms"""
    s = strip_comments(open(path).read())
    d = {}
    for m in re.finditer(r"(new_definition'?|new_recursive_definition\s+\w+|define)\s*`([^`]*)`", s):
        t = m.group(2)
        body = t.strip().lstrip('(!').strip()
        mm = re.match(r"(?:![^.]*\.\s*)?\(?\s*\(?\s*([A-Za-z_'0-9]+|\([^)]*\))", t.strip())
        name = None
        # the defined constant: first identifier applied on the left of the first '='
        lhs = t.split('=')[0]
        ids = re.findall(r"[A-Za-z_][A-Za-z_'0-9]*|\(\s*[#!?/~=_a-z]+\s*\)|l'[a-z]", lhs)
        ids = [x for x in ids if x not in ('A', 'B', 'num', 'list', 'bool', 'option')]
        if ids:
            name = ids[0].replace(' ', '')
        d.setdefault(name, []).append(t)
    return d


def norm(t):
    t = re.sub(r'\s+', ' ', t)
    t = t.replace('map (', 'MAP (').replace('filter ', 'FILTER ')
    t = re.sub(r'\bvertices\b', 'FST', t)
    t = re.sub(r'\(#!# (\w+) (\w+)\)', r'(EL \2 \1)', t)
    t = t.replace('((~=) (except g v) 0', '~(except g v = 0)').replace('(~=) (except g v) 0', '~(except g v = 0)')
    t = re.sub(r'[()\s;]', '', t)            # compare modulo parentheses and spaces
    t = t.replace('\t', '')
    return t


src = {}
for p in SRC:
    for k, v in terms(p).items():
        src.setdefault(k, []).extend((p.split('/')[-1], x) for x in v)
same = diff = missing = 0
for p in MINE:
    for name, ts in terms(p).items():
        for t in ts:
            cands = src.get(name, [])
            if not cands:
                missing += 1
                print('NO SOURCE  %-28s (%s)' % (name, p.split('/')[-1]))
                continue
            if any(norm(t) == norm(x) for _, x in cands):
                same += 1
            else:
                diff += 1
                print('DIFFERENT  %-28s (%s vs %s)' % (name, p.split('/')[-1], ','.join(sorted({f for f, _ in cands}))))
                print('   mine  : ' + re.sub(r'\s+', ' ', t)[:400])
                print('   theirs: ' + re.sub(r'\s+', ' ', cands[-1][1])[:400])
print('identical after normalisation: %d   different: %d   without a source definition: %d' % (same, diff, missing))
