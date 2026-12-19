#!/usr/bin/env python3
"""Batch driver for the lean NL checker.

  nlbatch.py NAME CKPT WORKLIST [--procs K] [--limit N]

NAME     live session name (bin/live.sh), started from checkpoint CKPT if absent
WORKLIST TSV: global_index <TAB> source_id <TAB> record_index
Results  results/<global_index>.json (one per record; existing ones are skipped)

Per source: nl_job_source; per record: nl_job_dump -> certificate search with
proto/nlmirror.py (process pool) -> nl_job_prove.  Everything is resumable.
"""
import sys, os, re, time, json, subprocess, argparse, signal
import multiprocessing as mp

N = '/project/flyspeck-candle-nlwork'
sys.path.insert(0, N + '/proto')
import nlmirror

ANSI = re.compile(rb'\x1b\[[0-9;]*m')
STAMP = re.compile(r'^\s*(\d+\.\d+) (?:#\s*)*(.*)$')


def ml_string(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


class Session:
    def __init__(self, name, ckpt):
        self.name, self.ckpt = name, ckpt
        self.dir = '%s/live/%s' % (N, name)
        self.pos = 0
        self.start()

    def alive(self):
        try:
            port = open(self.dir + '/coord.port').read().strip()
        except OSError:
            return False
        r = subprocess.run(['/project/bin/dmtcp_command', '--port', port, '-s'],
                           capture_output=True, text=True,
                           env={'PATH': '/project/bin:/usr/local/bin:/usr/bin:/bin'})
        return r.returncode == 0 and 'NUM_PEERS=1' in r.stdout

    def start(self):
        if os.path.isdir(self.dir) and self.alive():
            self.pos = os.path.getsize(self.dir + '/log')
            return
        if os.path.isdir(self.dir):
            os.rename(self.dir, '%s.dead.%d' % (self.dir, int(time.time())))
        r = subprocess.run([N + '/bin/live.sh', 'start', self.name, self.ckpt],
                           capture_output=True, text=True)
        if 'ready' not in r.stdout:
            raise RuntimeError('session start failed: ' + r.stdout + r.stderr)
        self.pos = os.path.getsize(self.dir + '/log')

    def restart(self):
        subprocess.run([N + '/bin/live.sh', 'stop', self.name], capture_output=True)
        time.sleep(2)
        self.start()

    def send(self, text):
        with open(self.dir + '/in.fifo', 'w') as f:
            f.write(text)
            if not text.endswith('\n'):
                f.write('\n')

    def lines(self):
        """new complete log lines as (stamp, text)"""
        out = []
        with open(self.dir + '/log', 'rb') as f:
            f.seek(self.pos)
            data = f.read()
        end = data.rfind(b'\n')
        if end < 0:
            return out
        self.pos += end + 1
        for raw in data[:end].split(b'\n'):
            line = ANSI.sub(b'', raw).decode('utf-8', 'replace')
            m = STAMP.match(line)
            if m:
                out.append((float(m.group(1)), m.group(2)))
            else:
                out.append((None, line.strip()))
        return out

    def wait(self, done, timeout, collect=None):
        """read lines until done(text) is true; returns (stamp, text) or None"""
        t0 = time.time()
        while time.time() - t0 < timeout:
            got = self.lines()
            for stamp, text in got:
                if collect is not None:
                    collect.append((stamp, text))
                if 'Program exited' in text or 'Out of memory' in text:
                    return ('DEAD', text)
                if done(text):
                    return (stamp, text)
            if not got:
                time.sleep(0.05)
        return None


def search_job(args):
    label, cell, progs, maxleaves, tmo = args

    def handler(signum, frame):
        raise TimeoutError()
    signal.signal(signal.SIGALRM, handler)
    signal.alarm(tmo)
    t0 = time.time()
    try:
        tokens, st = nlmirror.search(cell, progs, maxleaves=maxleaves)
        res = dict(status='ok', tokens=tokens, leaves=st['leaves'], evals=st['evals'],
                   maxdepth=st['maxdepth'], used=st['used'])
    except TimeoutError:
        res = dict(status='search-timeout')
    except Exception as e:
        res = dict(status='search-fail', error=repr(e)[:200])
    signal.alarm(0)
    res['search_seconds'] = round(time.time() - t0, 2)
    return label, res


def parse_dump(lines):
    """NLCELL / NLPROG / NLSAME / NLDUMP_* lines -> per-label data"""
    cells, progs, same, status = {}, {}, {}, {}
    cur = None
    for _, t in lines:
        f = t.split()
        if not f:
            continue
        if f[0] == 'NLCELL':
            v = [int(x) for x in f[2:]]
            cells[f[1]] = [tuple(v[3 * i:3 * i + 3]) for i in range(6)]
        elif f[0] == 'NLPROG':
            cur = []
            progs.setdefault(f[1], []).append(cur)
        elif f[0] == 'NLI' and cur is not None:
            if f[1] == 'C':
                cur.append(('C', (int(f[2]), int(f[3]), int(f[4]))))
            elif f[1] == 'V':
                cur.append(('V', int(f[2])))
            else:
                cur.append((f[1],) + tuple(int(x) for x in f[2:]))
        elif f[0] == 'NLSAME':
            same[f[1]] = f[2]
        elif f[0] == 'NLDUMP_OK':
            status[f[1]] = 'ok'
        elif f[0] == 'NLDUMP_FAIL':
            status[f[1]] = t.split('::', 1)[-1].strip()[:300]
    return cells, progs, same, status


def result_path(g):
    return '%s/results/%s.json' % (N, g)


def save(g, source, index, res):
    res = dict(res)
    res.pop('tokens', None)
    res.update(global_index=g, source=source, index=index, utc=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()))
    tmp = result_path(g) + '.tmp'
    with open(tmp, 'w') as f:
        json.dump(res, f)
    os.replace(tmp, result_path(g))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('name'); ap.add_argument('ckpt'); ap.add_argument('worklist')
    ap.add_argument('--procs', type=int, default=3)
    ap.add_argument('--limit', type=int, default=0)
    ap.add_argument('--chunk', type=int, default=24)
    ap.add_argument('--maxleaves', type=int, default=200000)
    ap.add_argument('--search-timeout', type=int, default=7200)
    a = ap.parse_args()
    os.makedirs(N + '/results', exist_ok=True)
    os.makedirs(N + '/certs', exist_ok=True)
    work = []
    for line in open(a.worklist):
        f = line.rstrip('\n').split('\t')
        if len(f) >= 3 and not os.path.exists(result_path(f[0])):
            work.append((f[0], f[1], int(f[2])))
    if a.limit:
        work = work[:a.limit]
    print('records to do:', len(work), flush=True)
    if not work:
        return
    sess = Session(a.name, a.ckpt)
    pool = mp.Pool(a.procs)
    cur_source = None
    i = 0
    while i < len(work):
        source = work[i][1]
        batch = []
        while i < len(work) and work[i][1] == source and len(batch) < a.chunk:
            batch.append(work[i]); i += 1
        if source != cur_source:
            sess.send('nl_job_source %s;;' % ml_string(source))
            r = sess.wait(lambda t: t.startswith('NLSOURCE_'), 1800)
            if r is None or r[0] == 'DEAD' or not r[1].startswith('NLSOURCE_OK'):
                for g, s, idx in batch:
                    save(g, s, idx, dict(status='source-fail', error=str(r)[:300]))
                if r is None or r[0] == 'DEAD':
                    sess.restart()
                cur_source = None
                continue
            cur_source = source
        # ---- dump ----
        labels = {('g%s' % g): (g, s, idx) for g, s, idx in batch}
        t_dump = time.time()
        sess.send(''.join('nl_job_dump %s %d;;\n' % (ml_string('g%s' % g), idx) for g, s, idx in batch) +
                  'print_endline "NLBATCH_DUMPED";;')
        got = []
        r = sess.wait(lambda t: t == 'NLBATCH_DUMPED', 3600 + 120 * len(batch), collect=got)
        if r is None or r[0] == 'DEAD':
            for g, s, idx in batch:
                save(g, s, idx, dict(status='dump-dead', error=str(r)[:300]))
            sess.restart(); cur_source = None
            continue
        dump_seconds = round(time.time() - t_dump, 2)
        cells, progs, same, status = parse_dump(got)
        jobs = []
        for label, (g, s, idx) in labels.items():
            if status.get(label) != 'ok':
                save(g, s, idx, dict(status='unsupported', error=status.get(label, 'no dump marker')))
                continue
            ps = progs.get(same.get(label, label))
            if not ps or label not in cells:
                save(g, s, idx, dict(status='dump-missing'))
                continue
            jobs.append((label, cells[label], ps, a.maxleaves, a.search_timeout))
        # ---- search (pool) and prove as results arrive ----
        for label, res in pool.imap_unordered(search_job, jobs):
            g, s, idx = labels[label]
            res['dump_seconds_batch'] = dump_seconds
            if res['status'] != 'ok':
                save(g, s, idx, res)
                sess.send('nl_job_forget %s;;' % ml_string(label))
                continue
            toks = res['tokens']
            with open('%s/certs/%s.tokens' % (N, g), 'w') as f:
                f.write(' '.join(map(str, toks)) + '\n')
            ml = '[' + ';'.join(('(%d)' % t if t < 0 else str(t)) for t in toks) + ']'
            t0 = time.time()
            sess.send('nl_job_prove %s %s;;\nnl_job_forget %s;;' % (ml_string(label), ml, ml_string(label)))
            r = sess.wait(lambda t: t.startswith('NLPROVED %s ' % label) or t.startswith('NLPROVE_FAIL %s ' % label),
                          600 + res['leaves'] * 0.5)
            res['prove_seconds'] = round(time.time() - t0, 2)
            if r is None or r[0] == 'DEAD':
                res['status'] = 'prove-dead' if r else 'prove-timeout'
                res['error'] = str(r)[:300]
                save(g, s, idx, res)
                sess.restart(); cur_source = None
                break
            if r[1].startswith('NLPROVED'):
                res['status'] = 'proved'
                res['marker'] = r[1]
                m = re.search(r'digest=([0-9a-f]+)', r[1])
                res['digest'] = m.group(1) if m else None
            else:
                res['status'] = 'prove-fail'
                res['error'] = r[1][:300]
            save(g, s, idx, res)
            print(g, s, idx, res['status'], 'leaves', res.get('leaves'), 'search', res.get('search_seconds'),
                  'prove', res.get('prove_seconds'), flush=True)
    pool.close()


if __name__ == '__main__':
    main()
