#!/usr/bin/env python3
"""Make a queue of the records whose result has one of the given statuses and
move those result files aside (results-old/), so that a worker redoes them.

  requeue.py OUT STATUS [STATUS...] [--error SUBSTR] [--max-archive SECONDS] [--dry]
"""
import sys, os, json, glob, argparse, collections, csv
N = '/project/flyspeck-candle-nlwork'
ap = argparse.ArgumentParser()
ap.add_argument('out'); ap.add_argument('status', nargs='+')
ap.add_argument('--error', default=''); ap.add_argument('--max-archive', type=float, default=1e18)
ap.add_argument('--dry', action='store_true')
a = ap.parse_args()
cen = {r['global']: float(r['time']) for r in csv.DictReader(open(N + '/data/census.tsv'), delimiter='\t')}
jobs = collections.OrderedDict()
picked = []
for p in sorted(glob.glob(N + '/results/*.json'), key=lambda p: int(os.path.basename(p)[:-5])):
    r = json.load(open(p))
    if r['status'] in a.status and a.error in str(r.get('error', '')) and cen.get(r['global_index'], 0.0) <= a.max_archive:
        jobs.setdefault(r['source'], []).append([r['global_index'], r['index']])
        picked.append(p)
print('records', len(picked), 'sources', len(jobs))
if not a.dry:
    os.makedirs(N + '/results-old', exist_ok=True)
    with open(a.out, 'w') as f:
        for s, recs in jobs.items():
            f.write(json.dumps(dict(source=s, records=recs)) + '\n')
    for p in picked:
        os.replace(p, N + '/results-old/' + os.path.basename(p))
    # the job locks of these sources are released by hand: locks are per (source, first record)
