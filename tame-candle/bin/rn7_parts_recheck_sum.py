#!/usr/bin/env python3
"""rn7_parts_recheck_sum.py OUTDIR GROUP...: summary of the restore checks (bin/rn7_parts_recheck.py).
  GROUP = LINKDIR:LINK_CKPT:PART_CKPT,PART_CKPT,..   (part checkpoints in the order of the link's antecedents;
          "-" for an antecedent that has no checkpoint of its own: a heavy part that was cut again)
For every checkpoint of the group: the link the restored session holds has no hypotheses, 3 axioms and exactly the
antecedent hashes of LINKDIR/link.out; a part checkpoint's theorem has no hypotheses, is aconv to antecedent j of
that link (tested in the session) and has the hash of antecedent j.  Exit 0 only if all hold."""
import os, re, sys


def kv(line):
    return dict(m.split('=', 1) for m in re.findall(r'\b\w+=\S+', line))


def lines(path, key):
    if not os.path.exists(path):
        return []
    return [l[l.index(key):].strip() for l in open(path) if key in l]


def main():
    outdir = sys.argv[1]
    bad = 0; nparts = 0; nlinks = 0
    for g in sys.argv[2:]:
        ld, lck, pcks = g.split(':')
        want = [int(kv(l)['hash']) for l in lines(os.path.join(ld, 'link.out'), 'RN7LINKPART')]
        print('link %s (%d antecedents)' % (lck, len(want)))
        for j, ck in enumerate([lck] + pcks.split(',')):
            if ck == '-':
                print('  antecedent %d: cut again, see its own link' % j); continue
            out = os.path.join(outdir, ck + '.out')
            L = lines(out, 'RN7RECHECKLINK'); P = [l for l in lines(out, 'RN7RECHECK ') if 'name=' in l]
            if not L:
                print('  %-18s NO OUTPUT' % ck); bad += 1; continue
            lk = kv(L[0])
            ok = lk['hyps'] == '0' and lk['axioms'] == '3' and [int(x) for x in lk['hashes'].split(',')] == want
            goal = L[0][L[0].index('goal=') + 5:]
            if j == 0:
                ok = ok and lk['unfinished'] == '1' and lk['goal_is_own_part'] in ('-', '1')
                nlinks += 1
                print('  %-18s link checkpoint: held by %s, goal %s%s: %s' % (ck, lk['held_by'], goal,
                      ' (aconv to the session\'s own part)' if lk['goal_is_own_part'] == '1' else '', 'ok' if ok else 'BAD'))
            else:
                p = kv(P[0]) if P else {}
                ok = ok and p.get('j') == str(j) and p.get('of') == str(len(want)) and p.get('hyps') == '0' and \
                    p.get('is_antecedent') == '1' and p.get('hash') == str(want[j - 1]) and lk['held_by'] == p.get('name')
                nparts += 1
                print('  %-18s part %-6s j=%s: hyps=%s is_antecedent=%s hash=%s end pops=%s hints=%s; holds the link (same %d hashes, goal %s): %s'
                      % (ck, p.get('name'), p.get('j'), p.get('hyps'), p.get('is_antecedent'), p.get('hash'), p.get('pops'),
                         p.get('hpos'), len(want), goal, 'ok' if ok else 'BAD'))
            bad += not ok
    print('%d link checkpoints and %d part checkpoints restored and checked; %d not ok' % (nlinks, nparts, bad))
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
