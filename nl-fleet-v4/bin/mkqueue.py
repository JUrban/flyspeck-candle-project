#!/usr/bin/env python3
"""Build the job queue: chunks of consecutive records of one source.

  mkqueue.py OUT [--leaves 60000] [--records 64]
Jobs are ordered by the source's estimated total cost (cheap sources first).
"""
import sys, csv, json, argparse, collections
N = '/project/flyspeck-candle-nlwork'
ap = argparse.ArgumentParser()
ap.add_argument('out'); ap.add_argument('--leaves', type=int, default=60000); ap.add_argument('--records', type=int, default=64)
a = ap.parse_args()
cen = {r['global']: r for r in csv.DictReader(open(N + '/data/census.tsv'), delimiter='\t')}
by = collections.OrderedDict()
for line in open(N + '/data/all_parameters.tsv'):
    g, s, idx = line.rstrip('\n').split('\t')
    est = int(cen[g]['pass']) if g in cen else 1000
    by.setdefault(s, []).append((g, int(idx), est))
jobs = []
for s, recs in by.items():
    total = sum(e for _, _, e in recs)
    cur, cur_est = [], 0
    for g, idx, est in recs:
        if cur and (cur_est + est > a.leaves or len(cur) >= a.records):
            jobs.append(dict(source=s, records=cur, est=cur_est, source_est=total))
            cur, cur_est = [], 0
        cur.append([g, idx]); cur_est += est
    if cur:
        jobs.append(dict(source=s, records=cur, est=cur_est, source_est=total))
jobs.sort(key=lambda j: (j['source_est'], j['source'], int(j['records'][0][0])))
with open(a.out, 'w') as f:
    for j in jobs:
        f.write(json.dumps(j) + '\n')
c = collections.Counter()
for j in jobs:
    c['jobs'] += 1; c['records'] += len(j['records']); c['est'] += j['est']
print(dict(c), 'sources', len(by), 'max job est', max(j['est'] for j in jobs))
