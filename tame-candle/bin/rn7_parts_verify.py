#!/usr/bin/env python3
"""rn7_parts_verify.py: the records of the PARALLEL PARTS of one run, checked against each other.

  rn7_parts_verify.py P END_POPS END_HINTS LINKDIR LINK_CKPT PART...

  LINKDIR    runs/rn7/<link>: link.out (RN7LINK, RN7LINKPART lines) and plan.json of the link
  LINK_CKPT  the link checkpoint: every part session must be a clone of it
  PART       in the order of the link's antecedents:
               RUN                              the run of the part (runs/rn7/RUN)
               RUN@SUBDIR@SUB_CKPT@R1,R2,..     a heavy part cut again: SUBDIR has exact.out (the part's start and
                                                its one chunk of exactly S steps), link.out and plan.json of the
                                                sub-link; R1.. are the runs of its parts

For every link:   RN7LINK has hyps=0, axioms=3 and as many parts as given;
for every part:   its session was restored from the link checkpoint; it started as part j with the entries and the
                  hash of antecedent j of the link (RN7LINKPART), at the pops/hints of the plan; its result line is
                  RN7PART ... j=j of=K proved=1 hyps=0 axioms=3 with the same hash (the statement was compared with
                  antecedent j by aconv inside the session); it ended at the pops/hints of the plan (reference);
the chain:        part 1 starts where the link was cut, part j + 1 where part j ended, the last part ends at
                  END_POPS/END_HINTS (a sub-link: where its heavy part ends).
Prints one row per part; exit 0 only if everything holds.  All figures are read from the records."""
import json, os, re, sys

RUNS = 'runs/rn7'
bad = []


def kv(line):
    return dict(m.split('=', 1) for m in re.findall(r'\b\w+=\S+', line))


def need(cond, what):
    if not cond:
        bad.append(what)
    return cond


def read_link(d):
    link = None; parts = {}
    for line in open(os.path.join(d, 'link.out')):
        if 'RN7LINKPART' in line:
            f = kv(line); parts[int(f['j'])] = (int(f['entries']), int(f['hash']))
        elif 'RN7LINK ' in line:
            link = kv(line); link['line'] = line[line.index('RN7LINK'):].strip()
    return link, parts


def check_link(name, d, ckpt, specs, start, end, origin):
    """start = (pops, hints) where this link was cut, end = where its last part must end"""
    link, lparts = read_link(d)
    plan = json.load(open(os.path.join(d, 'plan.json')))
    K = len(specs)
    print('LINK %s  (checkpoint %s)' % (name, ckpt))
    print('  ' + link['line'])
    need(link['hyps'] == '0' and link['axioms'] == '3', name + ': link hyps/axioms')
    need(int(link['parts']) == K == len(lparts) == len(plan['parts']), name + ': number of parts')
    need(link['from'] == origin, name + ': link made in a session of ' + link['from'])
    need((int(link['pops']), int(link['hpos'])) == start, name + ': link pops/hpos are not the start')
    need(os.path.isdir('/project/flyspeck-candle-nlwork/ckpt/' + ckpt + '/checkpoint'), name + ': no checkpoint ' + ckpt)
    need(sum(e for e, _ in lparts.values()) == int(link['entries']), name + ': entries do not add up')
    cur = start
    print('  %-7s %3s %7s %10s %13s %8s %13s %8s  %s' % ('part', 'j', 'entries', 'hash', 'start_pops', 'hints',
                                                           'end_pops', 'hints', 'checks'))
    nproved = 0
    for j, spec in enumerate(specs, 1):
        pp = plan['parts'][j - 1]
        ent, hsh = lparts[j]
        need(pp['j'] == j and pp['n'] == ent, '%s part %d: plan entries' % (name, j))
        need((pp['start_pops'], pp['start_hints']) == cur, '%s part %d: does not start where the last one ended' % (name, j))
        pend = (pp['end_pops'], pp['end_hints'])
        f = spec.split('@')
        run = f[0]
        if len(f) == 1:
            rd = os.path.join(RUNS, run)
            st = json.load(open(os.path.join(rd, 'state.json'))) if os.path.exists(os.path.join(rd, 'state.json')) else {}
            log = open(os.path.join(rd, 'drive.log')).read() if os.path.exists(os.path.join(rd, 'drive.log')) else ''
            rest = re.findall(r'restoring (\S+) into session', log)
            cmd = open(os.path.join(rd, 'send_partstart.ml')).read().strip() if os.path.exists(os.path.join(rd, 'send_partstart.ml')) else ''
            ps = kv(st.get('part', '')); res = kv(st.get('result', ''))
            c = [need(bool(st.get('finished')), run + ': not finished'),
                 need(bool(rest) and rest[0] == ckpt, run + ': first restore is not the link checkpoint'),
                 need(cmd == 'rn7_part_start "%s" %d %d %d;;' % (run, j, cur[0], cur[1]), run + ': start command'),
                 need(ps.get('name') == run and ps.get('j') == str(j) and ps.get('entries') == str(ent) and
                      ps.get('hash') == str(hsh), run + ': started part is not antecedent %d' % j),
                 need(res.get('name') == run and res.get('j') == str(j) and res.get('of') == str(K) and
                      res.get('proved') == '1' and res.get('hyps') == '0' and res.get('axioms') == '3' and
                      res.get('hash') == str(hsh), run + ': result line'),
                 need((int(res.get('pops', -1)), int(res.get('hpos', -1))) == pend, run + ': end is not the planned end'),
                 need(st.get('end_as_reference') is True, run + ': end differs from the reference')]
            ok = all(c)
            nproved += ok
            print('  %-7s %3d %7d %10d %13d %8d %13d %8d  %s' % (run, j, ent, hsh, cur[0], cur[1], pend[0], pend[1],
                                                                 'proved, all checks hold' if ok else 'NOT COMPLETE'))
        else:
            run, sd, sck, sruns = f
            sd = os.path.join(RUNS, sd)
            ex = [kv(l) | {'_': l} for l in open(os.path.join(sd, 'exact.out'))]
            st0 = [x for x in ex if 'RN7PARTSTART' in x['_']]
            states = [x for x in ex if 'RN7STATE' in x['_']]
            bnd = [x for x in ex if 'RN7BOUNDED' in x['_']]
            ok = need(len(st0) == 1 and st0[0]['name'] == run and st0[0]['j'] == str(j) and st0[0]['entries'] == str(ent)
                      and st0[0]['hash'] == str(hsh), run + ': heavy part did not start as antecedent %d' % j)
            ok &= need(len(states) == 2 and (int(states[0]['pops']), int(states[0]['hpos'])) == cur, run + ': heavy start')
            ok &= need(len(bnd) == 1 and bnd[0]['hyps'] == '0', run + ': bounded rule')
            step = int(states[1]['pops']) - int(states[0]['pops'])
            ok &= need(step == 2 ** int(bnd[0]['b']), run + ': the first chunk is not exactly 2^b steps')
            sstart = (int(states[1]['pops']), int(states[1]['hpos']))
            print('  %-7s %3d %7d %10d %13d %8d %13d %8d  %s' % (run, j, ent, hsh, cur[0], cur[1], pend[0], pend[1],
                  'HEAVY: one chunk of %d steps, then cut again (below)%s' % (step, '' if ok else ' NOT COMPLETE')))
            sub_ok = check_link(run + ' cut again', sd, sck, sruns.split(','), sstart, pend, run)
            nproved += ok and sub_ok
        cur = pend
    need(cur == end, name + ': the last part does not end at %d/%d' % end)
    print('  %s: %d of %d parts proved; chain %d/%d -> %d/%d %s' % (name, nproved, K, start[0], start[1], cur[0], cur[1],
          'complete' if nproved == K and cur == end else 'NOT COMPLETE'))
    return nproved == K and cur == end


def main():
    p, end_pops, end_hints = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
    d, ckpt = sys.argv[4], sys.argv[5]
    specs = sys.argv[6:]
    link, _ = read_link(d)
    need(('(Seed %d)' % p) in link['line'], 'the link is not for p = %d' % p)
    ok = check_link(os.path.basename(d.rstrip('/')), d, ckpt, specs, (int(link['pops']), int(link['hpos'])),
                    (end_pops, end_hints), 'seed')
    if ok and not bad:
        print('ALL CHECKS HOLD: p = %d is proved by the link and its parts (theorems in separate sessions)' % p)
        sys.exit(0)
    print('NOT COMPLETE (%d problems):' % len(bad))
    for b in bad:
        print('  - ' + b)
    sys.exit(1)


if __name__ == '__main__':
    main()
