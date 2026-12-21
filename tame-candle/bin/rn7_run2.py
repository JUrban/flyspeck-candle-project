#!/usr/bin/env python3
"""rn7_run2.py = rn7_run.py for a run in the ONE SESSION of the Kepler proof (the full-build session), 21 Dec 2026.
Differences from rn7_run.py (which the small-session runs TP2 / TP3 still use):
  --root DIR         working directory of a restored session (the full-build session needs its own; default root1)
  --keep-result      after rn7_finish: ks_cov_add () (port/ks_cov.ml) before the final checkpoint, so that the
                     result survives the next run's rn7_start
  send               written directly to the session's fifo (non-blocking open: a dead session is an error at once,
                     not a blocked open), and the coordinator is asked every 30 s while waiting for the answer
  checkpoint         the session must still run afterwards (exit 3 otherwise: the caller restores the checkpoint)
Text of rn7_run.py:

rn7_run.py: chunked, resumable kernel run of the machine c_run7 (SPEED.md) with the chunk rules of
proof/rn7_lemmas.ml / rn7_driver.ml (RUNS.md's protocol without a reference table).

  rn7_run.py RUN --p P --hints FILE --arch-enc ML_EXPR [--session TC] [--base CKPT] [--d 17] [--limit 256] [--m 128]
             [--give 128] [--ckpt-seconds 1800] [--max-chunks N] [--min-avail 22]

RUN names runs/rn7/RUN/ (state.json, progress.tsv, drive.log).  The session must hold the loaded files (checkpoint
--base, default trun7_base); a new run is started in it with rn7_start, a run that the session already holds (k > 0, or
a restored checkpoint of the run) is continued: the session is asked for its chunk number, hint position and pop
counter.  Every chunk gets the next --give hints (more than it can use; unused ones come back); a chunk that stops
with ok = 0 and no hint left is repeated with four times as many.  Checkpoints: ckpt/trun7_RUN_<k> every
--ckpt-seconds and at the end.  When the stack is empty: rn7_finish () and the RN7RESULT line.
The memory rule: no chunk is started below --min-avail GB available (the driver stops the session and exits 4;
run the same command again later, it restores the last checkpoint)."""
import argparse, fcntl, json, os, re, subprocess, sys, time

N = '/project/flyspeck-candle-nlwork'
T = '/project/flyspeck-candle-tame'


def avail_gb():
    for line in open('/proc/meminfo'):
        if line.startswith('MemAvailable'):
            return int(line.split()[1]) / 1048576.0
    return 0.0


def read_hints(path):
    """hints in visit order: every (k,[..]) of the file (archive graphs have no parentheses)"""
    out = []
    for m in re.finditer(r'\((\d+),\[([0-9;]*)\]\)', open(path).read()):
        out.append('(%s,[%s])' % (m.group(1), m.group(2)))
    return out


DIG = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'


def hint_string(h):
    """'(k,[a;b;..])' -> 'k:<one character per number>;'  (proof/rn7_hstr.ml)"""
    k, l = re.match(r'\((\d+),\[([0-9;]*)\]\)$', h).groups()
    return k + ':' + ''.join(DIG[int(x)] for x in l.split(';') if x) + ';'


class Run:
    def __init__(self, a):
        self.a = a
        self.dir = '%s/runs/rn7/%s' % (T, a.run)
        os.makedirs(self.dir, exist_ok=True)
        self.statep = self.dir + '/state.json'
        self.state = json.load(open(self.statep)) if os.path.exists(self.statep) else {'ckpts': []}
        self.logf = open(self.dir + '/drive.log', 'a')

    def log(self, msg):
        line = '%s %s' % (time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), msg)
        self.logf.write(line + '\n'); self.logf.flush()
        print(line, flush=True)

    def save(self):
        tmp = self.statep + '.tmp'
        json.dump(self.state, open(tmp, 'w'), indent=1)
        os.replace(tmp, self.statep)

    def alive(self):
        d = '%s/live/%s' % (N, self.a.session)
        if not os.path.exists(d + '/coord.port'):
            return False
        r = subprocess.run(['dmtcp_command', '--port', open(d + '/coord.port').read().strip(), '-s'],
                           capture_output=True, text=True)
        return r.returncode == 0 and 'NUM_PEERS=1' in r.stdout.replace(' ', '')

    def send(self, text, timeout, tag):
        """the text and a marker line go to the fifo; returns the new part of the session log up to the marker
        (ANSI colours removed, last 400 lines), or what there is after the time limit.  A dead session: exit 3."""
        d = '%s/live/%s' % (N, self.a.session)
        f = '%s/send_%s.ml' % (self.dir, tag)
        open(f, 'w').write(text + '\n')
        mark = 'MARK sent-%d' % time.time_ns()
        off = os.path.getsize(d + '/log')
        try:
            fd = os.open(d + '/in.fifo', os.O_WRONLY | os.O_NONBLOCK)
        except OSError as e:
            self.log('the fifo of %s has no reader (%s): the session is gone' % (self.a.session, e)); sys.exit(3)
        try:
            fcntl.fcntl(fd, fcntl.F_SETFL, fcntl.fcntl(fd, fcntl.F_GETFL) & ~os.O_NONBLOCK)
            data = (text + '\nprint_endline "%s";;\n' % mark).encode()
            while data:
                data = data[os.write(fd, data):]
        except BrokenPipeError as e:
            self.log('the fifo of %s broke (%s)' % (self.a.session, e)); sys.exit(3)
        finally:
            os.close(fd)
        t0 = time.time(); last_alive = t0; out = b''
        with open(d + '/log', 'rb') as lf:
            lf.seek(off)
            while True:
                chunk = lf.read()
                if chunk:
                    out += chunk
                    if (mark + '\n').encode() in out or out.endswith(mark.encode()):
                        break
                else:
                    time.sleep(0.2)
                now = time.time()
                if now - last_alive >= 30:
                    last_alive = now
                    if not self.alive():
                        self.log('the session died while it was working on %s' % tag); sys.exit(3)
                if now - t0 >= timeout:
                    break
        txt = re.sub(r'\x1b\[[0-9;]*m', '', out.decode('utf-8', 'replace'))
        lines = [l[:4000] for l in txt.split('\n') if mark not in l]
        return '\n'.join(lines[-400:])

    def restore(self):
        ck = self.state['ckpts'][-1] if self.state.get('ckpts') else self.a.base
        d = '%s/live/%s' % (N, self.a.session)
        if os.path.exists(d):
            os.makedirs(N + '/live/old', exist_ok=True)
            os.rename(d, '%s/live/old/%s.%d' % (N, self.a.session, int(time.time())))
        self.log('restoring %s into session %s' % (ck, self.a.session))
        env = dict(os.environ, ROOT=self.a.root)
        r = subprocess.run([N + '/bin/live.sh', 'start', self.a.session, ck], capture_output=True, text=True, env=env,
                           cwd=N)
        if 'ready' not in r.stdout:
            self.log('restore FAILED: %s %s' % (r.stdout[-300:], r.stderr[-300:]))
            sys.exit(2)

    def session_state(self):
        out = self.send('rn7_state ();;', 300, 'state')
        m = re.search(r'RN7STATE p=(\d+) k=(\d+) hpos=(\d+) pops=(\d+) stack=(\d+) segs=(\d+)', out)
        if not m:
            self.log('no RN7STATE line: %r' % out[-400:])
            sys.exit(2)
        return dict(zip(('p', 'k', 'hpos', 'pops', 'stack', 'segs'), map(int, m.groups())))

    def checkpoint(self, k):
        """checkpoint trun7_<run>_<k>.  True when its image exists and is recorded in the state file.  A directory
        of that name that is not recorded (an attempt that did not complete) is set aside first."""
        name = 'trun7_%s_%d' % (self.a.run, k)
        path = '%s/ckpt/%s' % (N, name)
        def image():
            fs = [f for f in os.listdir(path + '/checkpoint')] if os.path.isdir(path + '/checkpoint') else []
            return any(f.endswith('.dmtcp') and os.path.getsize('%s/checkpoint/%s' % (path, f)) > 0 for f in fs)
        if name in self.state.get('ckpts', []) and image():
            return True
        if os.path.exists(path):
            os.makedirs(N + '/ckpt/old', exist_ok=True)
            os.rename(path, '%s/ckpt/old/%s.%d' % (N, name, int(time.time())))
            self.log('checkpoint directory %s of an attempt that did not complete: set aside' % name)
        t0 = time.time()
        env = dict(os.environ, ROOT=self.a.root)
        r = subprocess.run([N + '/bin/live.sh', 'ckpt', self.a.session, name], capture_output=True, text=True, env=env,
                           cwd=N)
        ok = r.returncode == 0 and image()
        self.log('checkpoint %s %s (%.0f s)' % (name, 'ok' if ok else 'FAILED ' + r.stdout[-200:] + r.stderr[-200:],
                                              time.time() - t0))
        if ok:
            self.state.setdefault('ckpts', []).append(name)
            self.save()
        return ok

    def after_checkpoint(self):
        time.sleep(3)
        if not self.alive():
            self.log('the session did not survive the checkpoint'); sys.exit(3)

    def check_have(self):
        """--have: the results of the earlier runs that the session must keep (port/ks_cov.ml), checked at every
        driver start: a run that starts from a checkpoint without them would only fail at the very end"""
        out = self.send('print_endline ("KSCOVHAVE " ^ itlist (fun p s -> (if can (assoc p) !ks_cov then '
                        'string_of_int p else "-") ^ s) [0;1;2;3] "");;', 300, 'have')
        pat = ''.join('[%d-]' % q if q == self.a.p else (str(q) if str(q) in self.a.have else '-') for q in range(4))
        m = re.search(r'KSCOVHAVE ([0-3-]{4})\s', out + '\n')
        if not m or not re.fullmatch(pat, m.group(1)):
            self.log('KEPT RESULTS ARE NOT THE EXPECTED ONES: session %r, expected %s' % (
                m.group(1) if m else out[-300:], pat))
            sys.exit(2)
        self.log('kept results in the session: %s (expected %s)' % (m.group(1), pat))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('run'); ap.add_argument('--p', type=int, required=True)
    ap.add_argument('--hints', required=True); ap.add_argument('--arch-enc', required=True)
    ap.add_argument('--session', default='TC'); ap.add_argument('--base', default='trun7_base')
    ap.add_argument('--root', default=N + '/root1', help='working directory for a restored session')
    ap.add_argument('--keep-result', action='store_true', help='ks_cov_add () after rn7_finish (port/ks_cov.ml)')
    ap.add_argument('--have', default=None, help='with --keep-result: the p of the earlier runs whose results the '
                    'session must keep at every driver start, as a string of digits ("" for the first run)')
    ap.add_argument('--axioms', type=int, default=3, help='with --keep-result: the number of axioms the session '
                    'must have (3; 4 only in a rehearsal session that holds the import axiom)')
    ap.add_argument('--d', type=int, default=17); ap.add_argument('--limit', type=int, default=256)
    ap.add_argument('--m', type=int, default=128); ap.add_argument('--give', type=int, default=128)
    ap.add_argument('--ckpt-seconds', type=float, default=1800.0)
    ap.add_argument('--max-chunks', type=int, default=0)
    ap.add_argument('--min-avail', type=float, default=22.0)
    ap.add_argument('--chunk-timeout', type=int, default=1800)
    ap.add_argument('--load', default='', help='comma-separated ML files sent at every driver start (must be safe '
                    'for a session that holds a run, like proof/rn7_fast.ml)')
    ap.add_argument('--hint-strings', action='store_true', help='hints as one string per chunk (rn7_step_s of '
                    'proof/rn7_hstr.ml) instead of an ML list literal')
    ap.add_argument('--okany', action='store_true', help='with --blk: rn7_bounded_s (proof/rn7_opt.ml): a chunk that '
                    'stops because its hints are used up is a valid chunk; the next one gets more hints')
    ap.add_argument('--halve', action='store_true', help='cut rule of proof/rn7_opt.ml: a top segment of more than '
                    '--limit entries is halved until it has at most --limit (sent at every start, like --retune)')
    ap.add_argument('--retune', action='store_true', help='set the cut parameters --limit/--m of a run that the '
                    'session already holds (they are otherwise fixed by rn7_start)')
    ap.add_argument('--blk', type=int, default=-1, help='block-wise run function c_run7w (proof/rn7_bounded.ml, in '
                    'the base checkpoint trun7_baseb): a block is 2^BLK steps and --d counts BLOCKS')
    ap.add_argument('--mlim', type=int, default=0, help='with --blk: a chunk returns after the first block that '
                    'leaves more than MLIM entries in its stack segment (or none, or ok = 0)')
    a = ap.parse_args()
    R = Run(a)
    hints = read_hints(a.hints)
    R.log('run %s p=%d d=%d hints %d (%s)' % (a.run, a.p, a.d, len(hints), a.hints))
    if not R.alive():
        if avail_gb() < a.min_avail + 6:
            R.log('available memory %.1f GB: not restoring' % avail_gb()); sys.exit(4)
        R.restore()
        if not R.state.get('ckpts'):
            R.state['started'] = False      # restored from the base: the run starts again
    for f in [x for x in a.load.split(',') if x]:
        out = R.send(open(T + '/' + f if not f.startswith('/') else f).read(), 600, 'load')
        tail = ' | '.join(l.strip() for l in out.splitlines() if re.search(r'LOADED|RN7FAST|xception|rror', l))
        R.log('loaded %s: %s' % (f, tail[:300]))
    if a.have is not None:
        R.check_have()
    st = R.session_state()
    started = R.state.get('started')
    if not started:
        out = R.send('rn7_start %d (%s) %d %d;;' % (a.p, a.arch_enc, a.limit, a.m), 600, 'start')
        if 'RNINIT' not in out:
            R.log('rn7_start failed: %r' % out[-500:]); sys.exit(2)
        R.state['started'] = True; R.state['p'] = a.p; R.save()
        st = R.session_state()
    if st['p'] != a.p:
        R.log('session holds a run with p=%d' % st['p']); sys.exit(2)
    if a.blk >= 0:       # after rn7_start: rn7_init builds the plain rule
        fn = 'rn7_bounded_s' if a.okany else 'rn7_bounded'
        out = R.send('%s %d %d (%s);;' % (fn, a.blk, a.mlim, a.arch_enc), 900, 'bounded')
        m = re.search(r'RN7BOUNDED b=%d lim=%d p=%d hyps=0( okany=1)?' % (a.blk, a.mlim, a.p), out)
        if not m or bool(m.group(1)) != a.okany:
            R.log('%s failed: %r' % (fn, out[-500:])); sys.exit(2)
        R.log(m.group(0))
    if a.retune or a.halve:
        out = R.send('rn7_tune %d %d %s;;' % (a.limit, a.m, 'true' if a.halve else 'false'), 300, 'retune')
        m = re.search(r'RN7TUNE limit=\d+ m=\d+ halving=\d', out)
        if not m:
            R.log('rn7_tune failed: %r' % out[-400:]); sys.exit(2)
        R.log(m.group(0))
    R.log('session state %s' % st)
    prog = open(R.dir + '/progress.tsv', 'a')
    if prog.tell() == 0:
        prog.write('utc\tk\td\tpops\thpos\tstack\tsegs\tgiven\tseconds\n')
    give = a.give
    last_ck = time.time(); done = 0; recent = []
    while st['segs'] > 0:
        if a.max_chunks and done >= a.max_chunks:
            R.log('max chunks reached'); break
        if avail_gb() < a.min_avail:
            R.log('available memory %.1f GB < %.1f: stopping the session' % (avail_gb(), a.min_avail))
            subprocess.run([N + '/bin/live.sh', 'stop', a.session], capture_output=True)
            sys.exit(4)
        hs = hints[st['hpos']:st['hpos'] + give]
        t0 = time.time()
        if a.hint_strings:
            out = R.send('rn7_step_s %d "%s";;' % (a.d, ''.join(hint_string(h) for h in hs)), a.chunk_timeout, 'chunk')
        else:
            out = R.send('rn7_step %d [%s];;' % (a.d, ';'.join(hs)), a.chunk_timeout, 'chunk')
        dt = time.time() - t0
        m = re.search(r'RN7STATE p=(\d+) k=(\d+) hpos=(\d+) pops=(\d+) stack=(\d+) segs=(\d+)', out)
        res = re.search(r'RNRES k=(\d+) ok=(\d+) pops=(\d+) hints_left=(\d+) top=(\d+)', out)
        if not m:
            if res and res.group(2) == '0' and res.group(4) == '0' and len(hs) < len(hints) - st['hpos']:
                give *= 4
                R.log('chunk %d used all %d hints and stopped: repeating with %d' % (st['k'] + 1, len(hs), give))
                continue
            if not R.alive():
                R.log('the session died in chunk %d' % (st['k'] + 1)); sys.exit(3)
            R.log('chunk %d FAILED: %r' % (st['k'] + 1, out[-600:])); sys.exit(2)
        new = dict(zip(('p', 'k', 'hpos', 'pops', 'stack', 'segs'), map(int, m.groups())))
        used = new['hpos'] - st['hpos']
        if new['pops'] == st['pops'] and len(hs) == 0:
            R.log('chunk %d: no pop and no hint left to give: the machine needs a hint that the file does not have' % new['k'])
            sys.exit(2)
        prog.write('%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%.1f\n' % (time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()),
                   new['k'], a.d, new['pops'], new['hpos'], new['stack'], new['segs'], len(hs), dt))
        prog.flush()
        R.log('chunk %d pops %d (+%d) hints %d (+%d) stack %d segs %d %.1f s' % (
            new['k'], new['pops'], new['pops'] - st['pops'], new['hpos'], used, new['stack'], new['segs'], dt))
        # supply: twice the largest use of the last three chunks plus the start value (a given hint costs about
        # 20 ms of encoding, a chunk repeated for lack of hints a whole chunk)
        recent = (recent + [used])[-3:]
        give = a.give + 2 * max(recent)
        st = new; done += 1
        if time.time() - last_ck >= a.ckpt_seconds and st['segs'] > 0:
            R.checkpoint(st['k']); R.after_checkpoint(); last_ck = time.time()
    if st['segs'] == 0:
        out = R.send('rn7_finish ();;', 600, 'finish')
        m = re.search(r'RN7RESULT.*', out)
        R.log(m.group(0)[:600] if m else 'rn7_finish failed: %r' % out[-600:])
        R.log('hints consumed %d of %d' % (st['hpos'], len(hints)))
        if m and a.keep_result:
            out = R.send('ks_cov_add ();;', 600, 'keep')
            k = re.search(r'KSCOV p=%d kept=\d+ axioms=%d .*' % (a.p, a.axioms), out)
            R.log(k.group(0)[:600] if k else 'ks_cov_add failed: %r' % out[-600:])
            if not k:
                sys.exit(2)
            R.state['kept'] = k.group(0)[:600]
        if m:
            # the run counts as finished only when a checkpoint holds its result: the next run starts from it
            R.state['result'] = m.group(0)[:2000]; R.save()
            if not R.checkpoint(st['k']):
                R.log('NO FINAL CHECKPOINT: the run is not marked finished'); sys.exit(3)
            R.state['finished'] = True; R.state['final_ckpt'] = 'trun7_%s_%d' % (a.run, st['k']); R.save()
            R.log('finished: final checkpoint %s' % R.state['final_ckpt'])
            R.after_checkpoint()


if __name__ == '__main__':
    main()
