#!/usr/bin/env python3
"""mutate.py SESSION N SEED: mutation test of the reflected checker in a live session.
For N random records proved by route v4 (5..400 leaves, different sources) the record is dumped again and
nl_job_prove is called with
  A  the certificate without its last token      (the bisection tree is incomplete: must be refused)
  B  a certificate that is one leaf              (the search split the root cell because it does not pass: must be refused)
  C  the stored certificate                      (must give the theorem with the digest of the first run)
Rows go to reports/mutation.tsv: global, source, index, leaves, variant, outcome, digest, expected."""
import sys, os, json, random, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nlbatch import Session, ml_string

N = '/project/flyspeck-candle-nlwork'
name, n, seed = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])


def lit(ts):
    return '[' + ';'.join(('(%d)' % t if t < 0 else str(t)) for t in ts) + ']'


cand = []
for line in open(N + '/data/all_parameters.tsv'):
    g, src, idx = line.rstrip('\n').split('\t')
    p = '%s/results/%s.json' % (N, g)
    if not g.isdigit() or not os.path.exists(p):
        continue
    r = json.load(open(p))
    if r.get('status') == 'proved' and r.get('route') == 'v4' and 5 <= int(r.get('leaves') or 0) <= 400 \
            and os.path.exists('%s/certs/%s.tokens' % (N, g)):
        cand.append((g, src, int(idx), r))
rnd = random.Random(seed)
rnd.shuffle(cand)
pick = []; seen = set()
for c in cand:
    if c[1] not in seen:
        seen.add(c[1]); pick.append(c)
    if len(pick) == n:
        break
sess = Session(name, 'nlbase5')
if not sess.alive():
    sess.start()
else:
    sess.pos = os.path.getsize(sess.dir + '/log')
os.makedirs(N + '/reports', exist_ok=True)
out = open(N + '/reports/mutation.tsv', 'a')
if out.tell() == 0:
    out.write('global\tsource\tindex\tleaves\tvariant\toutcome\tdigest\texpected\n')
bad = 0
for g, src, idx, r in pick:
    toks = [int(t) for t in open('%s/certs/%s.tokens' % (N, g)).read().split()]
    label = 'g%s' % g
    sess.send('nl_job_source %s;;' % ml_string(src))
    w = sess.wait(lambda t: t.startswith('NLSOURCE_'), 3600)
    if w is None or not w[1].startswith('NLSOURCE_OK'):
        print('source failed', g, src, w); bad += 1; continue
    sess.send('nl_job_dump %s %d;;\nprint_endline "NLBATCH_DUMPED";;' % (ml_string(label), idx))
    w = sess.wait(lambda t: 'NLBATCH_DUMPED' in t, 3600)
    first_leaf = [t for t in toks if t >= 0][0]
    for var, ts, want in (('A-truncated', toks[:-1], 'refused'), ('B-one-leaf', [first_leaf], 'refused'),
                          ('C-stored', toks, 'proved')):
        sess.send('nl_job_prove %s %s;;' % (ml_string(label), lit(ts)))
        w = sess.wait(lambda t: t.startswith('NLPROVED %s ' % label) or t.startswith('NLPROVE_FAIL %s ' % label), 3600)
        if w is None:
            outcome, dig = 'no-answer', ''
        elif w[1].startswith('NLPROVED'):
            outcome = 'proved'
            dig = w[1].split('digest=')[1].split()[0] if 'digest=' in w[1] else ''
        else:
            outcome, dig = 'refused', ''
        expected = (outcome == want) and (want != 'proved' or dig == r.get('digest'))
        bad += 0 if expected else 1
        out.write('%s\t%s\t%d\t%s\t%s\t%s\t%s\t%s\n' % (g, src, idx, r.get('leaves'), var, outcome, dig,
                                                    'yes' if expected else 'NO'))
        out.flush()
        print(g, var, outcome, 'as expected' if expected else 'UNEXPECTED', flush=True)
    sess.send('nl_job_forget %s;;' % ml_string(label))
print('records %d, unexpected outcomes %d' % (len(pick), bad))
