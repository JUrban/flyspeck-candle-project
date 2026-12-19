#!/usr/bin/env python3
"""mkreplayq.py N SEED > data/queue_replay.jsonl : a random sample of N records that have a proved result of the
ordinary checker routes (v1..v4), grouped into one job per source, for an independent second run
(bin/nlreplay.py Rk nlbase5 data/queue_replay.jsonl ... --results results-replay --locks locks-replay)."""
import sys, json, os, random, collections
N = '/project/flyspeck-candle-nlwork'
n = int(sys.argv[1]); seed = int(sys.argv[2])
cand = []
for line in open(N + '/data/all_parameters.tsv'):
    g, src, idx = line.rstrip('\n').split('\t')
    p = '%s/results/%s.json' % (N, g)
    if not g.isdigit() or not os.path.exists(p):
        continue
    r = json.load(open(p))
    route = r.get('route') or 'v1'
    if r.get('status') == 'proved' and route in ('v1', 'v2', 'v3', 'v4') and r.get('leaves'):
        cand.append((g, src, int(idx)))
rnd = random.Random(seed)
pick = rnd.sample(cand, min(n, len(cand)))
by = collections.defaultdict(list)
for g, src, idx in pick:
    by[src].append([g, idx])
for src in sorted(by):
    print(json.dumps({'source': src, 'records': sorted(by[src], key=lambda x: x[1])}))
sys.stderr.write('%d records in %d jobs out of %d candidates\n' % (len(pick), len(by), len(cand)))
