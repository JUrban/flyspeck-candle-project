#!/usr/bin/env python3
"""ksreplay.py: the nonlinear part of ONE SESSION FOR ALL OF FLYSPECK.

  ksreplay.py NAME [--ckpt-seconds S] [--prefix ksnl] [--limit N] [--only G,G,..] [--no-ckpt] [--results DIR]
              [--state FILE] [--wait-recert]

NAME is a live session (bin/live.sh) that descends from the full-build checkpoint (ckpt/direct295) and has the NL
sources and onesess/ks_keep.ml loaded.  The driver never starts or restores a session itself: onesess/ks_supervise.sh
does that.  It proves every record of data/all_parameters.tsv in that ONE session from the stored certificates and
the session KEEPS each theorem (ks_thms), checked against the term the last build action will ask for.

What is done is asked from the session (ks_list ()), not read from files: after a restore from a checkpoint the
driver continues with exactly the records the restored session does not hold.

Routes, per record (reports/final.tsv of the fleet run):
  v4            certificate certs/<g>.tokens
  v1, v2, v3    certificate certs-results-recert/<g>.tokens (side workers prove these records again with the
                version 4 checker; a record whose new certificate is not there yet is left for a later pass)
  legacy        Solovyev's verifier in the session (nl_job_legacy; 8832 and 7534: nl_job_legacy2)
  v4arc         nl_arc_dump, search with csearch/nlsearch4, nl_arc_prove
  v4sharp       nl_sharp_begin / mono / sub-boxes from certs/<g>_c<k>.tokens / nl_sharp_finish
  records 8831, 13504 (no variables): nl_job_dump0
Results: onesess/results/<g>.json (a log; the theorems are in the session).  Log: onesess/ksreplay.log.
Checkpoints: ckpt/<prefix>_<kept> every S seconds at a record boundary; onesess/state.json names the last one.
Exit: 0 all records kept (final checkpoint <prefix>_all made) or stop file; 3 the session died; 4 nothing more can be
done now (records left: see the log); 5 a source whose cases differ from the last build action's.
"""
import sys, os, re, time, json, subprocess, argparse, fcntl

N = '/project/flyspeck-candle-nlwork'
O = N + '/onesess'
sys.path.insert(0, N + '/bin')
from nlbatch import Session, parse_dump, ml_string
import nlfleet

LEGACY2 = {'8832', '7534'}
SPEC = {'8831', '13504'}
SHARP = {'13158': 0, '13075': 0, '11959': 1, '13077': 2, '11966': 3}     # number of ordinary sub-boxes (bin/sharp.py)


class Dead(Exception):
    pass


class Live(Session):
    def start(self):
        if not (os.path.isdir(self.dir) and self.alive()):
            raise Dead('session %s is not running' % self.name)
        self.pos = os.path.getsize(self.dir + '/log')

    def send(self, text):
        """as Session.send, but a dead session raises Dead (a plain open of a fifo without a reader blocks for ever:
        that is how the first loader of K hung on 21 Dec 2026)"""
        if not text.endswith('\n'):
            text += '\n'
        try:
            fd = os.open(self.dir + '/in.fifo', os.O_WRONLY | os.O_NONBLOCK)
        except OSError as e:
            raise Dead('the fifo of %s has no reader: %s' % (self.name, e))
        try:
            fcntl.fcntl(fd, fcntl.F_SETFL, fcntl.fcntl(fd, fcntl.F_GETFL) & ~os.O_NONBLOCK)
            data = text.encode()
            while data:
                data = data[os.write(fd, data):]
        except BrokenPipeError as e:
            raise Dead('the fifo of %s broke: %s' % (self.name, e))
        finally:
            os.close(fd)


def utc():
    return time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())


def lit(ts):
    return '[' + ';'.join(('(%d)' % t if t < 0 else str(t)) for t in ts) + ']'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('name')
    ap.add_argument('--ckpt-seconds', type=float, default=2700.0)
    ap.add_argument('--prefix', default='ksnl')
    ap.add_argument('--limit', type=int, default=0, help='stop after this many records (tests)')
    ap.add_argument('--only', default='', help='only these global indices (tests)')
    ap.add_argument('--no-ckpt', action='store_true')
    ap.add_argument('--results', default=O + '/results')
    ap.add_argument('--state', default=O + '/state.json')
    ap.add_argument('--wait-recert', action='store_true', help='when only records without a new certificate are left, wait for the side workers')
    a = ap.parse_args()
    os.makedirs(a.results, exist_ok=True)
    logf = open(O + '/ksreplay.log', 'a')

    def log(msg):
        logf.write('%s %s %s\n' % (utc(), a.name, msg)); logf.flush()

    params = []
    for line in open(N + '/data/all_parameters.tsv'):
        g, src, idx = line.rstrip('\n').split('\t')
        if g.isdigit():
            params.append((g, src, int(idx)))
    fleet = {}
    for line in open(N + '/reports/final.tsv'):
        f = line.rstrip('\n').split('\t')
        if f[0].isdigit():
            fleet[f[0]] = dict(route=f[4], leaves=f[5], digest=f[6])
    only = set(x for x in a.only.split(',') if x)

    try:
        sess = Live(a.name, None)
    except Dead as e:
        log(str(e)); sys.exit(3)

    def step(text, ok, tmo, collect=None):
        """send, then wait for a line that starts with one of ok; None after tmo seconds.  The coordinator is asked
        every 30 s without an answer, so a dead session is noticed at once and not after the time limit."""
        def at(t):          # a marker may follow other output on its line (the legacy verifier prints "100 100 100 ")
            ks = [t.find(p) for p in ok]
            ks = [k for k in ks if k >= 0]
            return min(ks) if ks else -1
        sess.send(text)
        t0 = time.time()
        while True:
            r = sess.wait(lambda t: at(t) >= 0, min(30.0, tmo), collect=collect)
            if r is not None:
                if r[0] == 'DEAD':
                    raise Dead(r[1])
                return (r[0], r[1][at(r[1]):])
            if not sess.alive():
                raise Dead('no answer and the session is gone')
            if time.time() - t0 >= tmo:
                return None

    def kept_in_session():
        got = []
        r = step('ks_list ();;', ['KSLIST_END'], 1800, collect=got)
        if r is None:
            raise RuntimeError('ks_list gave no answer')
        done = set()
        for _, t in got:
            k = t.find('KSKEPT ')
            if k >= 0:
                f = t[k:].split(' ', 2)
                done.add((f[2], int(f[1])))
        m = re.match(r'KSLIST_END (\d+) axioms=(\d+)', r[1])
        if int(m.group(1)) != len(done):
            raise RuntimeError('ks_list: %s lines for count %s' % (len(done), m.group(1)))
        if m.group(2) != '3':
            raise RuntimeError('the session has %s axioms' % m.group(2))
        return done

    def cert_path(g):
        route = fleet[g]['route']
        if route == 'v4':
            return '%s/certs/%s.tokens' % (N, g)
        p = '%s/results-recert/%s.json' % (N, g)
        if os.path.exists(p) and json.load(open(p)).get('status') == 'proved':
            return '%s/certs-results-recert/%s.tokens' % (N, g)
        return None

    def read_tokens(path):
        return [int(x) for x in open(path).read().split()]

    def save(g, src, idx, res):
        res = dict(res, global_index=g, source=src, index=idx, utc=utc(), session=a.name)
        d = fleet[g]['digest']
        if res.get('digest'):
            res['fleet_digest'] = d; res['digest_same'] = (res['digest'] == d)
        tmp = '%s/%s.json.tmp' % (a.results, g)
        json.dump(res, open(tmp, 'w')); os.replace(tmp, '%s/%s.json' % (a.results, g))

    def proved(r, res):
        if r is not None and r[1].startswith('NLPROVED'):
            res['status'] = 'proved'; res['marker'] = r[1][:400]
            m = re.search(r'digest=([0-9a-f]+)', r[1]); res['digest'] = m.group(1) if m else None
            m = re.search(r'kept=(\d+)', r[1]); res['kept'] = int(m.group(1)) if m else None
            return True
        res['status'] = 'prove-fail' if r is not None else 'prove-timeout'
        res['error'] = (r[1] if r is not None else 'timeout')[:400]
        return False

    def send_tokens(toks):
        for c0 in range(0, len(toks), 2000):
            sess.send('nl_tok_add %s;;' % lit(toks[c0:c0 + 2000]))

    def search(cell, progs):
        r = subprocess.run([N + '/csearch/nlsearch4', '-r', 'best'], input=nlfleet.fmt_input(cell, progs),
                           capture_output=True, text=True, timeout=3600)
        for line in r.stdout.split('\n'):
            if line.startswith('TOKENS'):
                return [int(x) for x in line.split()[1:]]
        raise RuntimeError('search failed: ' + r.stdout[-200:])

    def do_record(g, src, idx):
        """True if the session now keeps the theorem"""
        route = fleet[g]['route']
        res = dict(fleet_route=route)
        t0 = time.time()
        if route == 'legacy':
            fn = 'nl_job_legacy2' if g in LEGACY2 else 'nl_job_legacy'
            label = 'g' + g
            r = step('%s %s %d;;' % (fn, ml_string(label), idx), ['NLPROVED %s ' % label, 'NLPROVE_FAIL %s ' % label], 4 * 3600)
        elif route == 'v4arc':
            label = 'a' + g
            got = []
            r = step('nl_arc_dump %s %d;;' % (ml_string(label), idx), ['NLARC_DUMP_'], 1800, collect=got)
            if r is None or not r[1].startswith('NLARC_DUMP_OK'):
                res.update(status='dump-fail', error=str(r)[:300]); save(g, src, idx, res); return False
            nsides = int(re.search(r'sides=(\d+)', r[1]).group(1))
            cells, progs, same, status = parse_dump(got)
            main_toks = search(cells[label], progs[label])
            side_toks = [search(cells['%s_s%d' % (label, k)], progs['%s_s%d' % (label, k)]) for k in range(nsides)]
            res['leaves'] = sum(1 for t in main_toks if t >= 0)
            res['side_leaves'] = [sum(1 for t in ts if t >= 0) for ts in side_toks]
            r = step('nl_arc_prove %s %s [%s];;' % (ml_string(label), lit(main_toks), ';'.join(lit(ts) for ts in side_toks)),
                     ['NLPROVED %s ' % label, 'NLPROVE_FAIL %s ' % label], 3600)
        elif route == 'v4sharp':
            r = step('nl_sharp_begin %s %d;;' % (ml_string(g), idx), ['NLSHARP_BEGIN', 'NLSHARP_FAIL'], 600)
            if r is None or not r[1].startswith('NLSHARP_BEGIN'):
                res.update(status='sharp-fail', error=str(r)[:300]); save(g, src, idx, res); return False
            r = step('nl_sharp_mono %s;;' % ml_string(g), ['NLSHARP_MONO_OK', 'NLSHARP_FAIL'], 3600)
            if r is None or not r[1].startswith('NLSHARP_MONO_OK'):
                res.update(status='sharp-fail', error=str(r)[:300]); save(g, src, idx, res); return False
            for k in range(1, SHARP[g] + 1):
                label = '%s_c%d' % (g, k)
                r = step('nl_sharp_dump %s %d;;' % (ml_string(g), k), ['NLDUMP_OK', 'NLDUMP_FAIL'], 3600)
                if r is None or not r[1].startswith('NLDUMP_OK'):
                    res.update(status='sharp-fail', error=str(r)[:300]); save(g, src, idx, res); return False
                toks = read_tokens('%s/certs/%s.tokens' % (N, label))
                send_tokens(toks)
                r = step('nl_sharp_prove_buf %s %d;;' % (ml_string(g), k), ['NLPROVED %s ' % label, 'NLPROVE_FAIL %s ' % label],
                         1800 + len(toks))
                if r is None or not r[1].startswith('NLPROVED'):
                    res.update(status='sharp-fail', error=str(r)[:300]); save(g, src, idx, res); return False
            r = step('nl_sharp_finish %s;;' % ml_string(g), ['NLPROVED g%s ' % g, 'NLPROVE_FAIL g%s ' % g], 3600)
        else:
            path = cert_path(g)
            label = 'g' + g
            dump = 'nl_job_dump0' if g in SPEC else 'nl_job_dump'
            r = step('%s %s %d;;' % (dump, ml_string(label), idx), ['NLDUMP_OK %s ' % label, 'NLDUMP_FAIL %s ' % label], 3600)
            if r is None or not r[1].startswith('NLDUMP_OK'):
                res.update(status='dump-fail', error=str(r)[:300]); save(g, src, idx, res); return False
            toks = read_tokens(path)
            res['leaves'] = sum(1 for t in toks if t >= 0); res['certificate'] = path[len(N) + 1:]
            send_tokens(toks)
            r = step('nl_job_prove_buf %s;;\nnl_job_forget %s;;' % (ml_string(label), ml_string(label)),
                     ['NLPROVED %s ' % label, 'NLPROVE_FAIL %s ' % label], 1800 + res['leaves'] * 0.5)
        ok = proved(r, res)
        res['prove_seconds'] = round(time.time() - t0, 2)
        save(g, src, idx, res)
        log('%s %s %d %s route %s leaves %s seconds %s kept %s%s' % (
            g, src, idx, res['status'], route, res.get('leaves'), res['prove_seconds'], res.get('kept'),
            '' if res.get('digest') == fleet[g]['digest'] or not ok else ' DIGEST-DIFFERS'))
        return ok

    def checkpoint(name):
        t0 = time.time()
        r = subprocess.run([N + '/bin/live.sh', 'ckpt', a.name, name], capture_output=True, text=True,
                           env=dict(os.environ, PATH='/project/bin:/usr/local/bin:/usr/bin:/bin'))
        files = [f for f in os.listdir('%s/ckpt/%s/checkpoint' % (N, name))] if os.path.isdir('%s/ckpt/%s/checkpoint' % (N, name)) else []
        if r.returncode != 0 or not any(f.endswith('.dmtcp') for f in files):
            log('CHECKPOINT %s FAILED: %s' % (name, (r.stdout + r.stderr)[-300:]))
            if not sess.alive():
                raise Dead('the session is gone after a failed checkpoint')
            return False
        time.sleep(3)
        if not sess.alive():       # the image is complete, but work after it would be lost: restore from it
            st = json.load(open(a.state)) if os.path.exists(a.state) else {'ckpts': []}
            st['ckpts'].append(name); st['last_ckpt'] = name; st['kept'] = len(done)
            json.dump(st, open(a.state + '.tmp', 'w'), indent=1); os.replace(a.state + '.tmp', a.state)
            raise Dead('the session did not survive checkpoint %s (the image is recorded as the last checkpoint)' % name)
        st = json.load(open(a.state)) if os.path.exists(a.state) else {'ckpts': []}
        st['ckpts'].append(name); st['last_ckpt'] = name; st['kept'] = len(done)
        json.dump(st, open(a.state + '.tmp', 'w'), indent=1); os.replace(a.state + '.tmp', a.state)
        size = sum(os.path.getsize('%s/ckpt/%s/checkpoint/%s' % (N, name, f)) for f in files)
        log('checkpoint %s: %d kept, %.0f s, %.2f GB' % (name, len(done), time.time() - t0, size / 2 ** 30))
        return True

    try:
        done = kept_in_session()
        log('driver start: the session keeps %d of %d' % (len(done), len(params)))
        # every source's cases are compared with the cases the last build action asks for (a restored session may
        # have the switch off: the driver sets it at every start)
        if step('ks_check_sources := true;;\nprint_endline "KSCHECK_ON";;', ['KSCHECK_ON'], 120) is None:
            raise RuntimeError('ks_check_sources could not be set')
        last_ckpt = time.time()
        failed = set()
        nrec = 0
        while True:
            progress = False
            waiting = 0
            cur = None
            for g, src, idx in params:
                if (src, idx) in done or g in failed or (only and g not in only):
                    continue
                if fleet[g]['route'] in ('v1', 'v2', 'v3') and cert_path(g) is None:
                    waiting += 1
                    continue
                if os.path.exists(O + '/STOP') or os.path.exists('%s/STOP-%s' % (O, a.name)):
                    log('stop file seen: %d kept' % len(done))
                    if not a.no_ckpt:
                        checkpoint('%s_%d' % (a.prefix, len(done)))
                    sys.exit(0)
                if cur != src:
                    t0 = time.time()
                    r = step('ks_job_source %s;;' % ml_string(src), ['KSSOURCE '], 7200)
                    if r is None or not r[1].startswith('KSSOURCE same checked=yes'):
                        log('SOURCE NOT USABLE %s: %s' % (src, str(r)[:300]))
                        if r is not None and r[1].startswith('KSSOURCE DIFFERENT'):
                            sys.exit(5)
                        for g2, s2, i2 in params:
                            if s2 == src:
                                failed.add(g2)
                        cur = None
                        continue
                    cur = src
                    log('source %s (%.1f s)' % (src, time.time() - t0))
                if do_record(g, src, idx):
                    done.add((src, idx)); progress = True
                else:
                    failed.add(g)
                nrec += 1
                if a.limit and nrec >= a.limit:
                    log('limit reached: %d kept' % len(done)); sys.exit(0)
                if not a.no_ckpt and time.time() - last_ckpt >= a.ckpt_seconds:
                    checkpoint('%s_%d' % (a.prefix, len(done)))
                    last_ckpt = time.time()
            left = [g for g, src, idx in params if (src, idx) not in done and not (only and g not in only)]
            if not left:
                break
            if not progress:
                if waiting and a.wait_recert and not failed:
                    log('waiting for %d new certificates' % waiting)
                    time.sleep(120)
                    continue
                log('NOTHING MORE CAN BE DONE NOW: %d left (%d wait for a certificate, %d failed: %s)' % (
                    len(left), waiting, len(failed), ' '.join(sorted(failed, key=int)[:40])))
                if not a.no_ckpt:
                    checkpoint('%s_%d' % (a.prefix, len(done)))
                sys.exit(4)
        check = kept_in_session()
        log('ALL DONE: the session keeps %d theorems' % len(check))
        if not a.no_ckpt and not only:
            checkpoint(a.prefix + '_all')
        sys.exit(0)
    except Dead as e:
        log('SESSION DEAD: %s' % str(e)[:300])
        sys.exit(3)


if __name__ == '__main__':
    main()
