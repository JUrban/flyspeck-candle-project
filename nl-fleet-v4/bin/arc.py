#!/usr/bin/env python3
"""Prove the asn/acs records through src/nlarc.ml in one live session.

  arc.py SESSION QUEUE         (QUEUE: JSON lines {source, records:[[global, index]]})
The session must have v4 + nlarc.ml loaded.  Results go to results/<global>.json.
"""
import sys, os, json, subprocess, time, re
N = '/project/flyspeck-candle-nlwork'
sys.path.insert(0, N + '/bin')
from nlbatch import Session, parse_dump, ml_string
import nlfleet

def lit(ts):
    return '[' + ';'.join(('(%d)' % t if t < 0 else str(t)) for t in ts) + ']'

def search(cell, progs):
    r = subprocess.run([N + '/csearch/nlsearch4', '-r', 'best'], input=nlfleet.fmt_input(cell, progs),
                       capture_output=True, text=True, timeout=3600)
    for line in r.stdout.split('\n'):
        if line.startswith('TOKENS'):
            return [int(x) for x in line.split()[1:]]
    raise RuntimeError('search failed: ' + r.stdout[-200:])

def main():
    name, queue = sys.argv[1], sys.argv[2]
    sess = Session(name, 'nlbase5')
    for line in open(queue):
        job = json.loads(line)
        source = job['source']
        sess.send('nl_job_source %s;;' % ml_string(source))
        r = sess.wait(lambda t: t.startswith('NLSOURCE_'), 1800)
        for g, idx in job['records']:
            label = 'a%s' % g
            got = []
            sess.send('nl_arc_dump %s %d;;' % (ml_string(label), idx))
            r = sess.wait(lambda t: t.startswith('NLARC_DUMP_'), 1800, collect=got)
            res = dict(global_index=str(g), source=source, index=idx, route='v4arc',
                       utc=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()))
            if r is None or not r[1].startswith('NLARC_DUMP_OK'):
                res.update(status='unsupported', error=str(r)[:300])
            else:
                nsides = int(re.search(r'sides=(\d+)', r[1]).group(1))
                cells, progs, same, status = parse_dump(got)
                try:
                    t0 = time.time()
                    main_toks = search(cells[label], progs[label])
                    side_toks = [search(cells['%s_s%d' % (label, k)], progs['%s_s%d' % (label, k)]) for k in range(nsides)]
                    res['search_seconds'] = round(time.time() - t0, 2)
                    res['leaves'] = sum(1 for t in main_toks if t >= 0)
                    res['side_leaves'] = [sum(1 for t in ts if t >= 0) for ts in side_toks]
                    t0 = time.time()
                    sess.send('nl_arc_prove %s %s [%s];;' % (ml_string(label), lit(main_toks), ';'.join(lit(ts) for ts in side_toks)))
                    r = sess.wait(lambda t: ('NLPROVED %s ' % label) in t or ('NLPROVE_FAIL %s ' % label) in t, 3600)
                    res['prove_seconds'] = round(time.time() - t0, 2)
                    if r and 'NLPROVED' in r[1]:
                        res['status'] = 'proved'; res['marker'] = r[1][r[1].index('NLPROVED'):]
                        m = re.search(r'digest=([0-9a-f]+)', r[1]); res['digest'] = m.group(1) if m else None
                    else:
                        res['status'] = 'prove-fail'; res['error'] = str(r)[:300]
                except Exception as e:
                    res.update(status='search-fail', error=repr(e)[:300])
            print(g, source, idx, res['status'], res.get('leaves'), res.get('side_leaves'), res.get('error', '')[:150], flush=True)
            if res['status'] == 'proved':
                p = '%s/results/%s.json' % (N, g)
                json.dump(res, open(p + '.tmp', 'w')); os.replace(p + '.tmp', p)

main()
