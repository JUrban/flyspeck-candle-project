#!/usr/bin/env python3
"""The five sharp records (src/nlsharp1..4.ml) in one live session.

  sharp.py SESSION [--load] [GLOBAL ...]
--load sends src/nlsharp1.ml .. nlsharp4.ml first (a session fresh from nlbase5).
Per record: source, nl_sharp_begin, nl_sharp_mono, for every ordinary sub-box dump / search / prove, nl_sharp_finish.
Results: results/<global>.json, certificates of the sub-boxes: certs/<global>_c<k>.tokens.
"""
import sys, os, json, subprocess, time, re
N = '/project/flyspeck-candle-nlwork'
sys.path.insert(0, N + '/bin')
from nlbatch import Session, parse_dump, ml_string
import nlfleet

RECORDS = {'13158': ('prep-TSKAJXY-RIBCYXU sharp', 0, 0), '13075': ('prep-QZECFIC wt0 corner', 0, 0),
           '11959': ('prep-GRKIBMP B V2', 0, 1), '13077': ('prep-TSKAJXY-IYOUOBF sharp v2', 0, 2),
           '11966': ('prep-OMKYNLT 3336871894', 0, 3)}


def lit(ts):
    return '[' + ';'.join(('(%d)' % t if t < 0 else str(t)) for t in ts) + ']'


def search(label, cell, progs, threads=6):
    inp = nlfleet.fmt_input(cell, progs)
    open('%s/dbg/%s.in' % (N, label), 'w').write(inp)
    t0 = time.time()
    r = subprocess.run([N + '/csearch/nlsearch4', '-r', 'best', '-l', '20000000'], input=inp,
                       capture_output=True, text=True, timeout=6 * 3600)
    toks = None
    for line in r.stdout.split('\n'):
        if line.startswith('TOKENS'):
            toks = [int(x) for x in line.split()[1:]]
    if toks is None:
        raise RuntimeError('search failed: ' + r.stdout[-300:])
    return toks, round(time.time() - t0, 2)


def main():
    args = sys.argv[1:]
    name = args.pop(0)
    load = '--load' in args
    todo = [a for a in args if a != '--load'] or list(RECORDS)
    sess = Session(name, 'nlbase5')

    def say(msg):
        print(time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), msg, flush=True)

    def step(text, ok, tmo, collect=None):
        sess.send(text)
        return sess.wait(lambda t: any(t.startswith(p) for p in ok), tmo, collect=collect)

    if load:
        for k in (1, 2, 3, 4):
            r = step(open('%s/src/nlsharp%d.ml' % (N, k)).read(), ['NLSHARP%d_LOADED' % k], 1200)
            say('load nlsharp%d: %s' % (k, r))
            if r is None or r[0] == 'DEAD':
                return
    for g in todo:
        source, idx, nothers = RECORDS[g]
        res = dict(global_index=g, source=source, index=idx, route='v4sharp', pieces=[])
        t_start = time.time()
        r = step('nl_job_source %s;;' % ml_string(source), ['NLSOURCE_'], 1800)
        r = step('nl_sharp_begin %s %d;;' % (ml_string(g), idx), ['NLSHARP_BEGIN', 'NLSHARP_FAIL'], 600)
        t0 = time.time()
        r = step('nl_sharp_mono %s;;' % ml_string(g), ['NLSHARP_MONO_OK', 'NLSHARP_FAIL'], 3600)
        say('%s mono: %s' % (g, r and r[1][:200]))
        if r is None or not r[1].startswith('NLSHARP_MONO_OK'):
            res.update(status='sharp-fail', error=str(r)[:300])
            say('%s FAILED' % g)
            continue
        res['mono_seconds'] = round(time.time() - t0, 2)
        ok = True
        for k in range(1, nothers + 1):
            label = '%s_c%d' % (g, k)
            got = []
            r = step('nl_sharp_dump %s %d;;' % (ml_string(g), k), ['NLDUMP_OK', 'NLDUMP_FAIL'], 3600, collect=got)
            if r is None or not r[1].startswith('NLDUMP_OK'):
                say('%s dump failed: %s' % (label, r)); ok = False; break
            cells, progs, same, status = parse_dump(got)
            toks, secs = search(label, cells[label], progs[label])
            leaves = sum(1 for t in toks if t >= 0)
            open('%s/certs/%s.tokens' % (N, label), 'w').write(' '.join(map(str, toks)) + '\n')
            say('%s search: leaves %d in %s s' % (label, leaves, secs))
            t0 = time.time()
            for c0 in range(0, len(toks), 2000):
                sess.send('nl_tok_add %s;;' % lit(toks[c0:c0 + 2000]))
            r = step('nl_sharp_prove_buf %s %d;;' % (ml_string(g), k), ['NLPROVED %s ' % label, 'NLPROVE_FAIL %s ' % label],
                     1800 + leaves * 0.5)
            say('%s prove: %s (%.1f s)' % (label, r and r[1][:160], time.time() - t0))
            if r is None or not r[1].startswith('NLPROVED'):
                ok = False; break
            res['pieces'].append(dict(label=label, leaves=leaves, search_seconds=secs,
                                      prove_seconds=round(time.time() - t0, 2), marker=r[1]))
        if not ok:
            res.update(status='sharp-fail', error='sub-box failed')
            say('%s FAILED' % g)
            continue
        r = step('nl_sharp_finish %s;;' % ml_string(g), ['NLPROVED g%s ' % g, 'NLPROVE_FAIL g%s ' % g], 3600)
        say('%s finish: %s' % (g, r and r[1][:200]))
        if r and r[1].startswith('NLPROVED'):
            res['status'] = 'proved'; res['marker'] = r[1]
            res['digest'] = re.search(r'digest=([0-9a-f]+)', r[1]).group(1)
            res['seconds'] = round(time.time() - t_start, 2)
            res['utc'] = time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())
            p = '%s/results/%s.json' % (N, g)
            if os.path.exists(p):
                os.makedirs(N + '/results-old', exist_ok=True)
                os.replace(p, '%s/results-old/%s.before-sharp.json' % (N, g))
            json.dump(res, open(p + '.tmp', 'w')); os.replace(p + '.tmp', p)
        else:
            say('%s FAILED' % g)


main()
