#!/usr/bin/env python3
"""rn7_parts_plan.py: plan of the PARALLEL PARTS of a run from one checkpoint (proof/rn7_slice.ml).

  rn7_parts_plan.py LISTING Q FRAMES END_POPS END_HINTS (--k K | --bound B) [--out PLAN.json]

  LISTING    output of ref/sp_front7b (FRONT=N): root frontier "FQ 0 N m h0" / "FR 0 j T H" and the sub-frontiers of
             the heavy entries "GQ id parent height start N m floor h0" / "GR id j T H"
  Q          the frontier to plan: 0 = the root (the checkpoint of the run), id = a sub-frontier (the session of the
             heavy entry after its one chunk of exactly S steps: it holds the top m - floor entries)
  FRAMES     the sizes of the session's frames, top first, as rn7_frames () prints them: "16,8,35"
  END_POPS, END_HINTS   the counters at the end of the whole run (for the root's last entry)
  --k K      the largest part as small as possible with at most K parts (+ one per extra frame)
  --bound B  consecutive entries while their pops stay <= B; an entry above B is a part of its own, marked HEAVY
             with the id of its sub-frontier (to be cut again)

The machine works the stack top-down, so a part = consecutive entries of one frame; its pops and hints are a
contiguous piece of the whole run.  Prints the table and writes the plan."""
import argparse, json, sys


def read_listing(path):
    qs = {}
    for line in open(path):
        f = line.split()
        if not f:
            continue
        if f[0] == 'FQ' and len(f) == 5:
            qs[int(f[1])] = {'id': int(f[1]), 'parent': -1, 'height': 0, 'start': int(f[2]), 'n': int(f[2]),
                             'm': int(f[3]), 'floor': 0, 'h0': int(f[4]), 'rec': {}}
        elif f[0] == 'GQ' and len(f) == 9:
            qs[int(f[1])] = {'id': int(f[1]), 'parent': int(f[2]), 'height': int(f[3]), 'start': int(f[4]),
                             'n': int(f[5]), 'm': int(f[6]), 'floor': int(f[7]), 'h0': int(f[8]), 'rec': {}}
    for line in open(path):
        f = line.split()
        if len(f) == 5 and f[0] in ('FR', 'GR') and int(f[1]) in qs:
            qs[int(f[1])]['rec'][int(f[2])] = (int(f[3]), int(f[4]))
    return qs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('listing'); ap.add_argument('q', type=int); ap.add_argument('frames')
    ap.add_argument('end_pops', type=int); ap.add_argument('end_hints', type=int)
    ap.add_argument('--k', type=int, default=0); ap.add_argument('--bound', type=int, default=0)
    ap.add_argument('--out', default='')
    a = ap.parse_args()
    qs = read_listing(a.listing)
    if a.q not in qs:
        sys.exit('no frontier %d in %s' % (a.q, a.listing))
    q = qs[a.q]
    n0, m, h0, floor = q['n'], q['m'], q['h0'], q['floor']
    frames = [int(x) for x in a.frames.split(',')]
    held = sum(frames)
    if held != m - floor:
        sys.exit('the frames hold %d entries, the frontier has %d' % (held, m - floor))

    def after(d):
        """(pops, hints) when the stack first has d entries (d = m: the frontier itself)"""
        if d == m:
            return (n0, h0)
        if d in q['rec']:
            return q['rec'][d]
        if d == 0 and a.q == 0:
            return (a.end_pops, a.end_hints)
        return None
    unfinished = [i for i in range(held) if after(m - i - 1) is None]
    if unfinished:
        sys.exit('the listing has not finished entries %d.. (of %d): wait for the reference' % (unfinished[0], held))
    w = [after(m - i - 1)[0] - after(m - i)[0] for i in range(held)]
    total = sum(w)
    bounds = set(); acc = 0
    for s in frames[:-1]:
        acc += s; bounds.add(acc)

    def parts_for(limit):
        cuts = []; cur = 0; start = 0
        for i in range(held):
            if i > start and (cur + w[i] > limit or i in bounds):
                cuts.append((start, i)); start = i; cur = 0
            cur += w[i]
        cuts.append((start, held))
        return cuts
    if a.bound:
        cuts = parts_for(a.bound)
    else:
        lo, hi = max(w), total
        while lo < hi:
            mid = (lo + hi) // 2
            if len(parts_for(mid)) <= a.k + len(frames) - 1:
                hi = mid
            else:
                lo = mid + 1
        cuts = parts_for(lo)
    # sub-frontiers of this frontier's entries: height -> id
    subs = {x['height']: x['id'] for x in qs.values() if x['parent'] == a.q}
    plan = {'q': a.q, 'n0': n0, 'h0': h0, 'stack': m, 'floor': floor, 'held': held, 'frames': frames,
            'total_pops': total, 'parts': []}
    print('frontier %d: pops %d hints %d stack %d (held %d, frames %s); work below it: %d pops; largest entry %d (%.1f%%)'
          % (a.q, n0, h0, m, held, a.frames, total, max(w), 100.0 * max(w) / total))
    print('part  entries        n       pops   share   start_pops  start_hints    end_pops  end_hints  note')
    for j, (x, y) in enumerate(cuts, 1):
        sp, sh = after(m - x); ep, eh = after(m - y)
        heavy = bool(a.bound) and (ep - sp) > a.bound
        sub = subs.get(m - x, 0) if y - x == 1 else 0
        plan['parts'].append({'j': j, 'from': x, 'to': y, 'n': y - x, 'pops': ep - sp, 'hints': eh - sh, 'start_pops': sp,
                              'start_hints': sh, 'end_pops': ep, 'end_hints': eh, 'heavy': heavy, 'sub': sub})
        print('%3d  %5d..%-5d %5d %11d %6.1f%% %12d %10d %12d %10d  %s' % (j, x, y - 1, y - x, ep - sp,
              100.0 * (ep - sp) / total, sp, sh, ep, eh,
              ('HEAVY sub-frontier %d' % sub if heavy else ('single entry, sub-frontier %d' % sub if sub else ''))))
    sizes = []; acc = 0
    for s in frames:
        sizes.append([p['n'] for p in plan['parts'] if acc <= p['from'] < acc + s]); acc += s
    plan['sizes'] = sizes
    plan['make_link'] = 'rn7_make_link [%s];;' % '; '.join('[' + '; '.join(str(n) for n in l) + ']' for l in sizes)
    print(plan['make_link'])
    if a.out:
        json.dump(plan, open(a.out, 'w'), indent=1)


if __name__ == '__main__':
    main()
