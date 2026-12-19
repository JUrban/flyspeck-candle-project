#!/usr/bin/env python3
"""Fleet worker for the lean NL checker.

  nlfleet.py NAME CKPT QUEUE [--threads K] [--chunk N] [--rule best|width|hess]

NAME   live session name (bin/live.sh); started from checkpoint CKPT if absent
QUEUE  JSON lines {source, records:[[global,index],...]} (processing order); all workers share it

Each job is claimed with an atomic mkdir in locks/; a record with
results/<global>.json is skipped.
Per record: nl_job_dump (Candle) -> csearch/nlsearch (C, exact mirror) ->
nl_job_prove (Candle).  Everything is resumable: kill and restart at will
(remove the lock directory of an unfinished source first, see --unlock).
"""
import sys, os, re, time, json, subprocess, argparse, hashlib
from concurrent.futures import ThreadPoolExecutor

N = '/project/flyspeck-candle-nlwork'
sys.path.insert(0, N + '/bin')
from nlbatch import Session, parse_dump, ml_string

RESULTS = 'results'
CERTS = 'certs'


def result_path(g):
    return '%s/%s/%s.json' % (N, RESULTS, g)


def save(g, source, index, res):
    res = dict(res)
    res.pop('tokens', None)
    res.update(global_index=g, source=source, index=index,
               utc=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()))
    tmp = result_path(g) + '.tmp'
    with open(tmp, 'w') as f:
        json.dump(res, f)
    os.replace(tmp, result_path(g))

NLSEARCH = N + '/csearch/nlsearch'
CENSUS_TIME = {}
for _line in open(N + '/data/census.tsv'):
    _f = _line.rstrip('\n').split('\t')
    if _f[0].isdigit():
        CENSUS_TIME[_f[0]] = float(_f[9])


LOCKS = 'locks'


def lock_dir(source, first):
    return '%s/%s/%s-%s' % (N, LOCKS, hashlib.sha1(source.encode()).hexdigest()[:12], first)


def fmt_input(cell, progs):
    out = ['CELL ' + ' '.join('%d %d %d' % e for e in cell), 'PROGS %d' % len(progs)]
    for p in progs:
        out.append('PROG %d' % len(p))
        for ins in p:
            out.append('C %d %d %d' % ins[1] if ins[0] == 'C' else ' '.join(map(str, ins)))
    return '\n'.join(out) + '\n'


def search_job(args):
    label, cell, progs, rule, maxleaves, tmo = args
    t0 = time.time()
    if os.environ.get('NL_SAVE_INPUT'):
        with open('%s/%s.in' % (os.environ['NL_SAVE_INPUT'], label), 'w') as f:
            f.write(fmt_input(cell, progs))
    try:
        r = subprocess.run([NLSEARCH, '-r', rule, '-l', str(maxleaves)], input=fmt_input(cell, progs),
                           capture_output=True, text=True, timeout=tmo)
    except subprocess.TimeoutExpired:
        return label, dict(status='search-timeout', search_seconds=round(time.time() - t0, 2))
    res = dict(search_seconds=round(time.time() - t0, 2))
    toks = None
    for line in r.stdout.split('\n'):
        if line.startswith('TOKENS'):
            toks = [int(x) for x in line.split()[1:]]
        elif line.startswith('STATS'):
            for kv in line.split()[1:]:
                k, v = kv.split('=')
                res[k] = v if k in ('rule', 'used') else int(v)
        elif line.startswith('BOTH'):
            res['both'] = line[5:]
        elif line.startswith('FAILED'):
            res['error'] = line
    if r.returncode != 0 or toks is None:
        res['status'] = 'search-fail'
        res.setdefault('error', (r.stderr or r.stdout)[:300])
        return label, res
    res['status'] = 'ok'
    res['tokens'] = toks
    return label, res


def process_source(sess, pool, source, records, a, log):
    """records: [(global, index)].  Returns False if the session had to be restarted."""
    sess.send('nl_job_source %s;;' % ml_string(source))
    r = sess.wait(lambda t: t.startswith('NLSOURCE_'), 3600)
    if r is None or r[0] == 'DEAD' or not r[1].startswith('NLSOURCE_OK'):
        for g, idx in records:
            save(g, source, idx, dict(status='source-fail', error=str(r)[:300]))
        log('source-fail %s %s' % (source, str(r)[:200]))
        if r is None or r[0] == 'DEAD':
            sess.restart()
            return False
        return True
    ok = True
    for c0 in range(0, len(records), a.chunk):
        batch = records[c0:c0 + a.chunk]
        labels = {('g%s' % g): (g, idx) for g, idx in batch}
        t_dump = time.time()
        sess.send(''.join('%s %s %d;;\n' % (a.dump_fn, ml_string('g%s' % g), idx) for g, idx in batch) +
                  'print_endline "NLBATCH_DUMPED";;')
        got = []
        r = sess.wait(lambda t: t == 'NLBATCH_DUMPED', 3600 + 120 * len(batch), collect=got)
        if r is None or r[0] == 'DEAD':
            for g, idx in batch:
                save(g, source, idx, dict(status='dump-dead', error=str(r)[:300]))
            log('dump-dead %s' % source)
            sess.restart()
            return False
        dump_seconds = round(time.time() - t_dump, 2)
        cells, progs, same, status = parse_dump(got)
        for label, ps in list(progs.items()):
            sess.progs[label] = ps
        jobs = []
        for label, (g, idx) in labels.items():
            if status.get(label) != 'ok':
                err = status.get(label, 'no dump marker')
                if a.legacy and CENSUS_TIME.get(g, 0.0) <= a.legacy_max_archive:
                    # fallback: Solovyev's formal verifier (src/nllegacy.ml must be loaded)
                    t0 = time.time()
                    sess.send('nl_job_legacy %s %d;;' % (ml_string(label), idx))
                    r = sess.wait(lambda t: ('NLPROVED %s ' % label) in t or ('NLPROVE_FAIL %s ' % label) in t,
                                  max(a.legacy_timeout, 1800 + 20 * CENSUS_TIME.get(g, 600.0)))
                    res = dict(route='legacy', lean_error=err, prove_seconds=round(time.time() - t0, 2))
                    if r is None or r[0] == 'DEAD':
                        res['status'] = 'legacy-dead' if r else 'legacy-timeout'
                        save(g, source, idx, res)
                        log('%s %s %d %s' % (g, source, idx, res['status']))
                        sess.restart()
                        return False
                    if 'NLPROVED' in r[1]:
                        res['status'] = 'proved'
                        res['marker'] = r[1][r[1].index('NLPROVED'):]
                        m = re.search(r'digest=([0-9a-f]+)', r[1])
                        res['digest'] = m.group(1) if m else None
                    else:
                        res['status'] = 'legacy-fail'
                        res['error'] = r[1][-300:]
                    save(g, source, idx, res)
                    log('%s %s %d %s route legacy prove %s' % (g, source, idx, res['status'], res['prove_seconds']))
                    continue
                save(g, source, idx, dict(status='unsupported', error=err))
                log('%s %s %d unsupported %s' % (g, source, idx, err[:80]))
                continue
            ps = sess.progs.get(same.get(label, label))
            if not ps or label not in cells:
                save(g, source, idx, dict(status='dump-missing'))
                continue
            jobs.append((label, cells[label], ps, a.rule, a.maxleaves, a.search_timeout))
        for label, res in pool.map(search_job, jobs):
            g, idx = labels[label]
            res['dump_seconds_batch'] = dump_seconds
            res['nfun'] = len(sess.progs.get(same.get(label, label)) or [])
            if res['status'] != 'ok':
                sess.send('nl_job_forget %s;;' % ml_string(label))
                if a.legacy and a.legacy_on_search_fail:
                    t0 = time.time()
                    sess.send('nl_job_legacy %s %d;;' % (ml_string(label), idx))
                    r = sess.wait(lambda t: ('NLPROVED %s ' % label) in t or ('NLPROVE_FAIL %s ' % label) in t,
                                  a.legacy_timeout)
                    res2 = dict(route='legacy', lean_error=res.get('error', res['status']),
                                prove_seconds=round(time.time() - t0, 2))
                    if r is None or r[0] == 'DEAD':
                        res2['status'] = 'legacy-dead' if r else 'legacy-timeout'
                        save(g, source, idx, res2)
                        log('%s %s %d %s' % (g, source, idx, res2['status']))
                        sess.restart()
                        return False
                    if 'NLPROVED' in r[1]:
                        res2['status'] = 'proved'
                        res2['marker'] = r[1][r[1].index('NLPROVED'):]
                        m = re.search(r'digest=([0-9a-f]+)', r[1])
                        res2['digest'] = m.group(1) if m else None
                    else:
                        res2['status'] = 'legacy-fail'
                        res2['error'] = r[1][-300:]
                    save(g, source, idx, res2)
                    log('%s %s %d %s route legacy prove %s' % (g, source, idx, res2['status'], res2['prove_seconds']))
                    continue
                save(g, source, idx, res)
                log('%s %s %d %s' % (g, source, idx, res['status']))
                continue
            toks = res['tokens']
            with open('%s/%s/%s.tokens' % (N, CERTS, g), 'w') as f:
                f.write(' '.join(map(str, toks)) + '\n')
            def lit(ts):
                return '[' + ';'.join(('(%d)' % t if t < 0 else str(t)) for t in ts) + ']'
            t0 = time.time()
            if a.chunk_tokens and len(toks) > a.chunk_tokens:
                # a long list literal is compiled very slowly by the REPL: send it in pieces
                for c0t in range(0, len(toks), a.chunk_tokens):
                    sess.send('nl_tok_add %s;;' % lit(toks[c0t:c0t + a.chunk_tokens]))
                sess.send('nl_job_prove_buf %s;;\nnl_job_forget %s;;' % (ml_string(label), ml_string(label)))
            else:
                sess.send('nl_job_prove %s %s;;\nnl_job_forget %s;;' % (ml_string(label), lit(toks), ml_string(label)))
            r = sess.wait(lambda t: t.startswith('NLPROVED %s ' % label) or t.startswith('NLPROVE_FAIL %s ' % label),
                          900 + res['leaves'] * 0.5)
            res['prove_seconds'] = round(time.time() - t0, 2)
            if r is None or r[0] == 'DEAD':
                res['status'] = 'prove-dead' if r else 'prove-timeout'
                res['error'] = str(r)[:300]
                save(g, source, idx, res)
                log('%s %s %d %s' % (g, source, idx, res['status']))
                sess.restart()
                return False
            if r[1].startswith('NLPROVED'):
                res['status'] = 'proved'
                res['marker'] = r[1]
                m2 = re.search(r'route=(\w+)', r[1])
                res['route'] = m2.group(1) if m2 else 'v1'
                m = re.search(r'digest=([0-9a-f]+)', r[1])
                res['digest'] = m.group(1) if m else None
            else:
                res['status'] = 'prove-fail'
                res['error'] = r[1][:300]
            save(g, source, idx, res)
            log('%s %s %d %s leaves %s rule %s search %s prove %s' %
                (g, source, idx, res['status'], res.get('leaves'), res.get('rule'),
                 res.get('search_seconds'), res.get('prove_seconds')))
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('name'); ap.add_argument('ckpt'); ap.add_argument('queue')
    ap.add_argument('--threads', type=int, default=3)
    ap.add_argument('--chunk', type=int, default=16)
    ap.add_argument('--rule', default='best')
    ap.add_argument('--maxleaves', type=int, default=2000000)
    ap.add_argument('--search-timeout', type=int, default=14400)
    ap.add_argument('--init', default='', help='ML file to send once after the session starts')
    ap.add_argument('--legacy', action='store_true', help='prove unsupported records with the legacy verifier')
    ap.add_argument('--legacy-on-search-fail', action='store_true', help='also use the legacy verifier when the search fails')
    ap.add_argument('--legacy-timeout', type=float, default=7200.0)
    ap.add_argument('--legacy-max-archive', type=float, default=120.0,
                    help='only when the archived native time is at most this many seconds (unknown = 0)')
    ap.add_argument('--locks', default='locks', help='lock directory name (one per queue)')
    ap.add_argument('--results', default='results', help='result directory name')
    ap.add_argument('--dump-fn', default='nl_job_dump', help='ML dump entry point (nl_job_dump0 for records without variables)')
    ap.add_argument('--chunk-tokens', type=int, default=0, help='send certificates longer than this in pieces (needs nl_tok_add, v4)')
    ap.add_argument('--search-bin', default='nlsearch', help='csearch binary: nlsearch (v1 programs) or nlsearch2 (v2)')
    a = ap.parse_args()
    global LOCKS, NLSEARCH, RESULTS, CERTS
    LOCKS = a.locks
    RESULTS = a.results
    CERTS = 'certs' if a.results == 'results' else 'certs-' + a.results
    NLSEARCH = N + '/csearch/' + a.search_bin
    for d in (a.results, CERTS, a.locks, 'runs'):
        os.makedirs('%s/%s' % (N, d), exist_ok=True)
    queue = [json.loads(l) for l in open(a.queue) if l.strip()]
    logf = open('%s/runs/%s-%s.log' % (N, 'fleet' if a.results == 'results' else a.results, a.name), 'a')

    def log(msg):
        logf.write('%s %s\n' % (time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), msg))
        logf.flush()

    sess = Session(a.name, a.ckpt)
    sess.progs = {}
    if a.init:
        sess.send(open(a.init).read() + '\nprint_endline "NLFLEET_INIT_DONE";;')
        r = sess.wait(lambda t: t == 'NLFLEET_INIT_DONE', 1800)
        log('init %s' % (r,))
    pool = ThreadPoolExecutor(a.threads)
    log('worker start, queue %d sources' % len(queue))
    for job in queue:
        if os.path.exists('%s/STOP' % N) or os.path.exists('%s/STOP-%s' % (N, a.name)):
            log('stop file seen')
            break
        source = job['source']
        allrec = [(str(g), int(idx)) for g, idx in job['records']]
        records = [(g, idx) for g, idx in allrec if not os.path.exists(result_path(g))]
        if not records:
            continue
        ld = lock_dir(source, allrec[0][0])
        try:
            os.mkdir(ld)
        except FileExistsError:
            continue
        with open(ld + '/owner', 'w') as f:
            f.write('%s %d %s\n' % (a.name, os.getpid(), source))
        t0 = time.time()
        log('job begin %s first %s records %d' % (source, allrec[0][0], len(records)))
        sess.progs = {}
        done = process_source(sess, pool, source, records, a, log)
        log('job end %s first %s seconds %.1f complete %s' % (source, allrec[0][0], time.time() - t0, done))
        left = [g for g, idx in allrec if not os.path.exists(result_path(g))]
        if left:
            # give the job back (records that died are recorded, the rest stay open)
            os.remove(ld + '/owner')
            os.rmdir(ld)
            if not done and a.init:
                sess.send(open(a.init).read() + '\nprint_endline "NLFLEET_INIT_DONE";;')
                sess.wait(lambda t: t == 'NLFLEET_INIT_DONE', 1800)
        else:
            open(ld + '/done', 'w').close()
    log('worker end')


if __name__ == '__main__':
    main()
