#!/usr/bin/env python3
"""rn_split_plan.py: cut a frontier into K parts of about equal work, for parallel sessions (RUNS.md, "Parallel").

  rn_split_plan.py P N K [--frontier-file F] [--d D --limit L --m M --hints H.ml --base CKPT --init-arch EXPR]

  P, N   the frontier is the stack of the machine after N pops (N must be the pop count at a chunk boundary of the
         prefix run, so that the prefix session holds exactly this stack)
  K      number of parts (sessions)

The C reference (ref/rn_machine P frontier N) reports for every stack entry, top first, the pops and hints of its
subtree.  The machine works the stack top-down, so a part = a run of consecutive entries A..B; its work is the sum of
the subtree sizes and its hints are a contiguous piece of the hint list.  Parts are chosen greedily (target = rest /
parts left).  One entry cannot be cut here: if a single entry holds more than a part's share, the plan says so; run
the prefix further (larger N) or plan that part again from its own prefix run.
Prints the table and, with the run options, the rn_drive.py commands that create the K runs.
"""
import sys, subprocess, argparse, os

T = '/project/flyspeck-candle-tame'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('p', type=int)
    ap.add_argument('n', type=int)
    ap.add_argument('k', type=int)
    ap.add_argument('--listing', default='', help='saved output of rn_machine P frontier N (else it is run now)')
    ap.add_argument('--frontier-file', default='', help='frontier_<N>.txt dumped by rn_drive.py frontier (for the commands)')
    ap.add_argument('--d', type=int, default=17)
    ap.add_argument('--limit', type=int, default=0)
    ap.add_argument('--m', type=int, default=0)
    ap.add_argument('--hints', default='')
    ap.add_argument('--base', default='')
    ap.add_argument('--init-arch', default='', help='ML expression of the archive encoding theorem, e.g. "(!rn_arch_enc_p1)"')
    ap.add_argument('--name', default='')
    a = ap.parse_args()
    if a.listing:
        text = open(a.listing).read()
    else:
        text = subprocess.run(['%s/ref/rn_machine' % T, str(a.p), 'frontier', str(a.n)], stdout=subprocess.PIPE,
                              check=True).stdout.decode()
    rows = []
    head = ''
    for line in text.splitlines():
        f = line.split()
        if f and f[0] == 'F':
            rows.append((int(f[1]), int(f[2]), int(f[3])))
        elif line.startswith('#'):
            head = line
    total = sum(r[1] for r in rows)
    print(head)
    print('entries %d, pops below the frontier %d, hints %d; largest subtrees: %s'
          % (len(rows), total, sum(r[2] for r in rows),
             ', '.join('%d:%d' % (r[0], r[1]) for r in sorted(rows, key=lambda r: -r[1])[:8])))
    parts = []
    i = 0
    rest = total
    for part in range(a.k):
        if i >= len(rows):
            break
        left = a.k - part
        target = rest / left
        j = i
        acc = rows[j][1]
        # extend while it brings the part closer to the target (the last part takes everything)
        while j + 1 < len(rows) and (left == 1 or abs(acc + rows[j + 1][1] - target) <= abs(acc - target)):
            j += 1
            acc += rows[j][1]
        parts.append((i, j, acc, sum(r[2] for r in rows[i:j + 1])))
        rest -= acc
        i = j + 1
    print('part\tentries\tpops\thints\tshare\tnote')
    worst = 0
    for n, (i, j, acc, h) in enumerate(parts):
        note = ''
        if i == j and acc > 1.5 * total / a.k:
            note = 'ONE entry above the share: cut it again from its own prefix run'
        worst = max(worst, acc)
        print('%d\t%d:%d\t%d\t%d\t%.1f%%\t%s' % (n, i, j, acc, h, 100.0 * acc / max(total, 1), note))
    print('largest part %d pops = %.2f x the ideal share; wall time of the parallel phase = largest part x ms/pop'
          % (worst, worst * a.k / max(total, 1)))
    if a.frontier_file:
        name = a.name or 'p%d' % a.p
        for n, (i, j, acc, h) in enumerate(parts):
            print('bin/rn_drive.py new %s_part%d --p %d --d %d --limit %d --m %d --hints %s --base %s --session T%s%d '
                  '--frontier %s --frontier-pops %d --entries %d:%d --init "rn_init_strs %d %s;;"'
                  % (name, n, a.p, a.d, a.limit, a.m, a.hints, a.base, 'P', n, a.frontier_file, a.n, i, j, a.p, a.init_arch))


if __name__ == '__main__':
    main()
