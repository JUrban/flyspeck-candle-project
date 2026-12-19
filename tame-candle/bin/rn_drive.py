#!/usr/bin/env python3
"""rn_drive.py: driver of a CHUNKED, RESUMABLE kernel run of the tame-graph worklist machine (see RUNS.md).

  rn_drive.py new RUN --p P --d D [--limit L --m M] --hints HINTS.ml --base CKPT --load a.ml,b.ml [--table FILE]
                      [--first-hint N] [--session TB]
        creates runs/rn/RUN/config.json and the reference chunk table (ref/rn_machine P chunks D L M)
  rn_drive.py run RUN [--max-chunks N] [--until HH:MM] [--ckpt-every K] [--ckpt-seconds S] [--timeout S] [--final]
        starts or resumes: if the session is not alive it is restored from the run's last checkpoint (or from the base
        checkpoint + the --load files), then chunk after chunk is sent; after every chunk the kernel's pop counter,
        hints left, top segment size, stack size and segment count must equal the reference table EXACTLY, else stop.
        --reinit / --reload: start the run from scratch inside an already live session (another run was there).
  rn_drive.py restore RUN       only bring the session up from the run's last checkpoint
  rn_drive.py frontier RUN      dump the current stack as ML data (runs/rn/RUN/frontier_<pops>.txt, top first)
  rn_drive.py final RUN         the result theorem: finished run -> |- ALL COV start (seed runs: covered .. (Seed p));
                                otherwise the partial theorem  ALL COV seg_1 ==> .. ==> ALL COV seg_r ==> ...
  rn_drive.py status RUN

One chunk = one Kernel.compute call (2^D machine steps on the top stack segment) + a few kernel inferences that
extend the chain theorem; the hints sent with a chunk are exactly those the reference says the chunk consumes.
The session state (chain theorem, stack segments) lives only in the session: progress is kept by DMTCP checkpoints
ckpt/trun_<RUN>_<k>; chunks done after the last checkpoint are redone after a restart.
"""
import sys, os, re, json, time, calendar, subprocess, argparse

N = '/project/flyspeck-candle-nlwork'
T = '/project/flyspeck-candle-tame'
LIVE = N + '/bin/live.sh'


def sh(cmd, timeout=None, env=None):
    e = dict(os.environ)
    e['LINES_MAX'] = '400'
    if env:
        e.update(env)
    r = subprocess.run(cmd, cwd=N, env=e, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
    return r.returncode, r.stdout.decode('latin-1')


def avail_gb():
    for line in open('/proc/meminfo'):
        if line.startswith('MemAvailable'):
            return int(line.split()[1]) / 1048576.0
    return 0.0


def read_hints(path, offset=0):
    """hints in visit order from a file written by ref/mkhints.py: lines  tg_hints_pN := !tg_hints_pN @ [(k,[..]);..];;
    offset is added to every archive index (the run's archive constant holds other graphs before this p's part)"""
    out = []
    for line in open(path):
        if line.startswith('tg_hints_') and ':=' in line:
            for m in re.finditer(r'\((\d+),\[([0-9;]*)\]\)', line):
                out.append('(%d,[%s])' % (int(m.group(1)) + offset, m.group(2)))
    return out


def read_table(path):
    rows = {}
    end = None
    for line in open(path):
        f = line.split()
        if f and f[0] == 'C':
            k = int(f[1])
            rows[k] = dict(pops=int(f[2]), hints=int(f[3]), stack=int(f[4]), top=int(f[5]), segs=int(f[6]))
        elif f and f[0] == 'END':
            end = line.strip()
    return rows, end


class Run:
    def __init__(self, name):
        self.name = name
        self.dir = '%s/runs/rn/%s' % (T, name)
        self.cfg = json.load(open(self.dir + '/config.json'))
        self.session = self.cfg.get('session', 'TB')
        self.state_path = self.dir + '/state.json'
        self.state = json.load(open(self.state_path)) if os.path.exists(self.state_path) else \
            dict(chunk=0, pops=0, hints=0, ckpt=None, ckpt_chunk=0, ckpts=[])

    def save(self):
        tmp = self.state_path + '.new'
        json.dump(self.state, open(tmp, 'w'), indent=1)
        os.replace(tmp, self.state_path)

    def log(self, msg):
        line = '%s %s' % (time.strftime('%FT%TZ', time.gmtime()), msg)
        print(line, flush=True)
        open(self.dir + '/drive.log', 'a').write(line + '\n')

    # ---- session ----
    def send(self, text, timeout, tag):
        path = '%s/send_%s.ml' % (self.dir, tag)
        open(path, 'w').write(text)
        rc, out = sh([LIVE, 'send', self.session, path, str(int(timeout))], timeout=timeout + 60)
        return out

    def send_file(self, path, timeout):
        rc, out = sh([LIVE, 'send', self.session, path, str(int(timeout))], timeout=timeout + 60)
        return out

    def alive(self):
        """the session PROCESS exists (its DMTCP coordinator answers); it may be busy with a chunk"""
        d = '%s/live/%s' % (N, self.session)
        try:
            port = open(d + '/coord.port').read().strip()
        except OSError:
            return False
        env = dict(os.environ)
        env['PATH'] = '/project/bin:/usr/local/bin:/usr/bin:/bin'
        for attempt in (0, 1):        # twice, 3 s apart: a coordinator that was just told to quit still answers once
            r = subprocess.run(['dmtcp_command', '--port', port, '-s'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env)
            if r.returncode != 0 or b'RUNNING=yes' not in r.stdout or b'NUM_PEERS=0' in r.stdout:
                return False
            if attempt == 0:
                time.sleep(3)
        return True

    def session_state(self, timeout=900):
        """asks the session; a session busy with a chunk (a driver was killed) answers when the chunk is done"""
        out = self.send('print_endline ("RNSTATE k=" ^ string_of_int (!rn_k) ^ " pops=" ^ rn_numstr (!rn_cnt) ^ '
                        '" segs=" ^ string_of_int (length (!rn_segs)));;\n', timeout, 'state')
        m = re.search(r'RNSTATE k=(\d+) pops=(\d+) segs=(\d+)', out)
        if not m:
            raise SystemExit('cannot read the session state:\n' + out[-2000:])
        return int(m.group(1)), int(m.group(2)), int(m.group(3))

    def restore(self):
        d = '%s/live/%s' % (N, self.session)
        if self.alive():
            raise SystemExit('session %s is alive: not restoring over it' % self.session)
        if os.path.exists(d):
            os.makedirs(N + '/live/old', exist_ok=True)
            os.rename(d, '%s/live/old/%s.%d' % (N, self.session, int(time.time())))
        if avail_gb() < 23:
            raise SystemExit('available memory %.1f GB < 23 GB: not starting a session' % avail_gb())
        ck = self.state.get('ckpt') or self.cfg['base']
        self.log('restoring session %s from checkpoint %s' % (self.session, ck))
        rc, out = sh([LIVE, 'start', self.session, ck], timeout=1200, env={'ROOT': N + '/root1'})
        if 'ready' not in out:
            raise SystemExit('session start failed: ' + out[-500:])
        if not self.state.get('ckpt'):
            self.init(True)

    def init(self, load):
        """(re)start the run inside the live session: load files, cut parameters, the init command"""
        if load:
            for f in self.cfg.get('load', []):
                self.log('loading ' + f)
                out = self.send_file(f, 3600)
                bad = [l for l in out.splitlines() if re.search(r'EXCEPTION|ERROR|rror:|STILL RUNNING', l)]
                if bad:
                    raise SystemExit('load of %s failed:\n%s' % (f, '\n'.join(bad[:10])))
        out = self.send('rn_limit := %d;;\nrn_m := %d;;\n%s\n' % (self.cfg['limit'], self.cfg['m'], self.cfg['init']),
                        3600, 'init')
        if 'RNINIT' not in out:
            raise SystemExit('init failed:\n' + out[-1500:])
        self.log('init: ' + ' '.join(l.strip() for l in out.splitlines() if 'RNINIT' in l))
        self.state.update(chunk=0, pops=0, hints=0, ckpt=None, ckpt_chunk=0)     # a new life of the run
        self.save()

    def checkpoint(self):
        k = self.state['chunk']
        if self.state.get('ckpt_chunk') == k and self.state.get('ckpt'):
            return
        name = 'trun_%s_%d' % (self.name, k)
        for suffix in 'bcdefghij':                # the name is taken by an earlier life of the run
            if not os.path.exists('%s/ckpt/%s' % (N, name)):
                break
            name = 'trun_%s_%d%s' % (self.name, k, suffix)
        t0 = time.time()
        rc, out = sh([LIVE, 'ckpt', self.session, name], timeout=3600)
        ok = os.path.isdir('%s/ckpt/%s/checkpoint' % (N, name)) and \
            any(f.endswith('.dmtcp') for f in os.listdir('%s/ckpt/%s/checkpoint' % (N, name)))
        if not ok:
            self.log('CHECKPOINT FAILED: ' + out[-300:])
            return
        self.state['ckpt'] = name
        self.state['ckpt_chunk'] = k
        self.state.setdefault('ckpts', []).append(name)
        self.save()
        self.log('checkpoint %s after chunk %d (%.0f s); older checkpoints of this run can be deleted by hand: %s'
                 % (name, k, time.time() - t0, ' '.join(self.state['ckpts'][:-1]) or '-'))


def cmd_new(a):
    d = '%s/runs/rn/%s' % (T, a.run)
    os.makedirs(d, exist_ok=True)
    if os.path.exists(d + '/config.json'):
        raise SystemExit('exists: ' + d)
    table = a.table
    if not table and not a.frontier:
        table = d + '/table.txt'
        args = ['%s/ref/rn_machine' % T, str(a.p), 'chunks', str(a.d), str(a.limit), str(a.m)]
        if a.table_chunks:
            args.append(str(a.table_chunks))
        print('reference table:', ' '.join(args), flush=True)
        with open(table, 'w') as f:
            subprocess.run(args, stdout=f, check=True)
    load = [os.path.abspath(x) for x in a.load.split(',') if x]
    if a.frontier:
        # a run on the entries A..B of a dumped frontier: reference table from the same part, hints offset from it
        fa, fb = [int(x) for x in a.entries.split(':')]
        table = d + '/table.txt'
        args = ['%s/ref/rn_machine' % T, str(a.p), 'chunks', str(a.d), str(a.limit), str(a.m), str(a.table_chunks),
                str(a.frontier_pops), str(fa), str(fb)]
        print('reference table:', ' '.join(args), flush=True)
        with open(table, 'w') as f:
            subprocess.run(args, stdout=f, check=True)
        head = open(table).readline()
        mm = re.search(r'first_pops=(\d+) first_hint=(\d+)', head)
        a.first_pops, a.first_hint = int(mm.group(1)), int(mm.group(2))
        n = frontier_start_file(a.frontier, (fa, fb), d + '/start.ml', a.p, a.init)
        print('start stack: %d graphs, first_hint %d' % (n, a.first_hint))
        load.append(d + '/start.ml')
    if a.start_file:
        # a time slice planned by  ref/rn_machine P slices ..: its start stack and its table are given
        head = open(a.table).readline()
        mm = re.search(r'first_pops=(\d+) first_hint=(\d+)', head)
        a.first_pops, a.first_hint = int(mm.group(1)), int(mm.group(2))
        n = frontier_start_file(a.start_file, (0, 10 ** 9), d + '/start.ml', a.p, a.init)
        print('start stack: %d graphs after %d pops, first_hint %d' % (n, a.first_pops, a.first_hint))
        load.append(d + '/start.ml')
    cfg = dict(p=a.p, d=a.d, limit=a.limit, m=a.m, hints=os.path.abspath(a.hints), base=a.base,
               load=load, table=os.path.abspath(table),
               session=a.session, first_hint=a.first_hint, first_pops=a.first_pops, init=a.init,
               arch_offset=a.arch_offset)
    json.dump(cfg, open(d + '/config.json', 'w'), indent=1)
    print('created', d)


def cmd_restore(a):
    """bring the run's session up (from the run's last checkpoint) without running a chunk"""
    r = Run(a.run)
    if not r.alive():
        r.restore()
    k, pops, segs = r.session_state()
    r.log('session %s at chunk %d, pops %d, segments %d' % (r.session, k, pops, segs))


def cmd_status(a):
    r = Run(a.run)
    print(json.dumps(r.cfg, indent=1))
    print(json.dumps(r.state, indent=1))


def cmd_final(a):
    """the result theorem of the run: finished -> |- ALL COV start stack (seed runs: covered (garch ARCH) p (Seed p));
    not finished -> the partial theorem  ALL COV seg_1 ==> ... ==> ALL COV seg_r ==> (the same)"""
    r = Run(a.run)
    if not r.alive():
        raise SystemExit('session not alive: rn_drive.py run first')
    k, pops, segs = r.session_state()
    name = 'rn_thm_' + re.sub(r'[^a-z0-9_]', '_', r.name.lower())
    seed = 'rn_seed_form' if 'rn_init_seed' in r.cfg['init'] else ''
    if segs == 0 and seed:
        text = ('let %s = %s (rn_final ());;\n' % (name, seed) +
                'print_endline ("RNFINAL " ^ string_of_thm %s ^ "  hyps=" ^ string_of_int (length (hyp %s)) ^ '
                '" axioms=" ^ string_of_int (length (axioms())));;\n' % (name, name))
    elif segs == 0:
        text = ('let %s = ref TRUTH;;\n%s := rn_final ();;\n' % (name, name) +
                'print_endline ("RNFINAL |- ALL (" ^ string_of_term (!rn_covtm) ^ ") [" ^ '
                'string_of_int (length (dest_list (rand (concl (!%s))))) ^ " graphs]  hyps=" ^ string_of_int (length (hyp (!%s))) ^ '
                '" axioms=" ^ string_of_int (length (axioms())));;\n' % (name, name))
    else:
        fn = 'rn_partial_seed' if seed else 'rn_partial'
        concl_txt = ('" conclusion: " ^ string_of_term (snd (splitlist dest_imp (concl (!%s))))' % name if seed else
                     '" start_graphs=" ^ string_of_int (length (dest_list (rand (snd (splitlist dest_imp (concl (!%s)))))))' % name)
        text = ('let %s = ref TRUTH;;\nprint_endline "RNT p0";;\n%s := rn_partial_whole (%s ());;\nprint_endline "RNT p1";;\n' % (name, name, fn) +
                'print_endline ("RNPARTIAL antecedents=" ^ string_of_int (length (fst (splitlist dest_imp (concl (!%s))))) ^ '
                '" frontier_graphs=" ^ string_of_int (length (dest_list (rand (hd (fst (splitlist dest_imp (concl (!%s)))))))) ^ '
                '" hyps=" ^ string_of_int (length (hyp (!%s))) ^ " axioms=" ^ string_of_int (length (axioms())) ^ %s);;\n'
                % (name, name, name, concl_txt))
    out = r.send(text, a.timeout, 'final')
    lines = out.splitlines()
    keep = [l for l in lines if re.search(r'RNFINAL|RNPARTIAL|RNT p|EXCEPTION|ERROR|rror:|STILL', l)]
    for i, l in enumerate(lines):
        if 'RNPARTIAL' in l and seed:          # the conclusion may continue on the next lines
            keep += [x for x in lines[i + 1:i + 4] if 'MARK sent' not in x]
    r.log('final (chunk %d, pops %d, segments %d): theorem bound to %s\n%s' % (k, pops, segs, name, '\n'.join(keep)))
    i = out.find('RNFINAL')
    if i >= 0:
        print(out[i:i + 3000])


def cmd_frontier(a):
    """dump the session's current stack (top first) as ML data: runs/rn/RUN/frontier_<pops>.txt, one graph per line"""
    r = Run(a.run)
    if not r.alive():
        raise SystemExit('session not alive')
    logp = '%s/live/%s/log' % (N, r.session)
    off = os.path.getsize(logp)
    out = r.send('rn_print_frontier ();;\n', a.timeout, 'frontier')
    data = open(logp, 'rb').read()[off:].decode('latin-1')
    gs = re.findall(r'RNG (\d+) (\d+) (\(.*\))\s*$', data, re.M)
    m = re.search(r'RNGEND (\d+) graphs in (\d+) segments, pops=(\d+)', data)
    if not m or int(m.group(1)) != len(gs):
        raise SystemExit('frontier dump incomplete: %s graphs read, %s' % (len(gs), m.group(0) if m else 'no end line'))
    path = '%s/frontier_%s.txt' % (r.dir, m.group(3))
    with open(path, 'w') as f:
        for i, seg, g in gs:
            f.write(g + '\n')
    r.log('frontier after %s pops: %d graphs in %s segments -> %s' % (m.group(3), len(gs), m.group(2), path))
    # the same stack from the C reference: the kernel's stack must be the top of the reference stack at that time
    nabs = r.cfg.get('first_pops', 0) + int(m.group(3))
    ref = subprocess.run(['%s/ref/rn_machine' % T, str(r.cfg['p']), 'stack', str(nabs)], stdout=subprocess.PIPE,
                         stderr=subprocess.DEVNULL, check=True).stdout.decode().splitlines()
    mine = [g for i, seg, g in gs]
    same = len(ref) >= len(mine) and ref[:len(mine)] == mine
    r.log('reference stack after %d pops of the whole run: %d graphs; the kernel stack is %s'
          % (nabs, len(ref), 'IDENTICAL to its top %d entries' % len(mine) if same else 'DIFFERENT'))
    if not same:
        raise SystemExit(1)


DIGITS = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'


def graph_string(line):
    """text dump of a graph (ML data) -> the compact string of proof/rn_frontier.ml"""
    import ast
    fs, n, fls, hts = ast.literal_eval(line.replace(';', ',').replace('true', 'True').replace('false', 'False'))

    def faces(l):
        return ''.join(''.join(DIGITS[v] for v in vs) + ('#' if fin else '$') for vs, fin in l) + '!'
    return faces(fs) + DIGITS[n] + ''.join(faces(l) for l in fls) + '%' + ''.join(DIGITS[h] for h in hts) + '!'


def frontier_start_file(path, entries, out, p, arch):
    """ML file that puts the entries A..B (0 = top) of a dumped stack into rn_frs (one string per graph)"""
    gs = [l.strip() for l in open(path) if l.strip()]
    a_, b_ = entries
    part = gs[a_:b_ + 1]
    with open(out, 'w') as f:
        f.write('rn_frs := [];;\n')
        for g in part:
            f.write('rn_frs := "%s" :: !rn_frs;;\n' % graph_string(g))
        f.write('print_endline ("RNMARK frontier part " ^ string_of_int (length (!rn_frs)));;\n')
    return len(part)


def stamp(line):
    m = re.match(r'\s*(\d+\.\d+) ', line)
    return float(m.group(1)) if m else None


def cmd_run(a):
    r = Run(a.run)
    cfg = r.cfg
    rows, end = read_table(cfg['table'])
    hints = read_hints(cfg['hints'], cfg.get('arch_offset', 0))
    h0 = cfg.get('first_hint', 0)      # hints consumed before this run's start stack (runs on a frontier part)
    p0 = cfg.get('first_pops', 0)
    if not r.alive():
        r.restore()
    elif a.reinit or a.reload:
        r.init(a.reload)
    k, pops, segs = r.session_state()
    if k > 0:
        if k not in rows or rows[k]['pops'] != pops:
            raise SystemExit('session is at chunk %d with %d pops; the table says %s' % (k, pops, rows.get(k)))
    r.log('session %s at chunk %d, pops %d, segments %d' % (r.session, k, pops, segs))
    r.state['chunk'] = k
    r.state['pops'] = pops
    r.save()
    stop_at = None
    if a.until:
        hh, mm = a.until.split(':')          # today's HH:MM UTC
        now = time.gmtime()
        stop_at = calendar.timegm((now.tm_year, now.tm_mon, now.tm_mday, int(hh), int(mm), 0, 0, 0, 0))
    done = 0
    last_ck = time.time()
    last_ck_chunk = k
    prog = open(r.dir + '/progress.tsv', 'a')
    if prog.tell() == 0:
        prog.write('chunk\tpops\thints\tstack\ttop\tsegs\tcompute_s\tchunk_s\tutc\n')
    while segs > 0:
        if a.max_chunks and done >= a.max_chunks:
            break
        if stop_at and time.time() >= stop_at:
            r.log('time limit reached')
            break
        if avail_gb() < 22.5:
            r.log('available memory %.1f GB: checkpoint and pause' % avail_gb())
            break
        k += 1
        if k not in rows:
            k -= 1
            r.log('the reference table ends at chunk %d with a non-empty stack: end of this run (a time slice, or a '
                  'partial table: %s)' % (k, cfg['table']))
            break
        prev = rows[k - 1]['hints'] if k > 1 else 0
        want = rows[k]
        hs = hints[h0 + prev:h0 + want['hints'] + a.margin]
        text = 'rn_chunk %d [%s];;\n' % (cfg['d'], ';'.join(hs))
        out = r.send(text, a.timeout, 'chunk')
        m = re.search(r'RNCHUNK k=(\d+) d=(\d+) pops=(\d+) hints_given=(\d+) hints_left=(\d+) ok=1 top=(\d+) stack=(\d+) segs=(\d+)', out)
        if not m:
            r.log('CHUNK %d FAILED:\n%s' % (k, out[-1500:]))
            raise SystemExit(1)
        got = dict(k=int(m.group(1)), pops=int(m.group(3)), given=int(m.group(4)), left=int(m.group(5)),
                   top=int(m.group(6)), stack=int(m.group(7)), segs=int(m.group(8)))
        used = got['given'] - got['left']
        ok = (got['k'] == k and got['pops'] == want['pops'] and used == want['hints'] - prev and
              got['top'] == want['top'] and got['stack'] == want['stack'] and got['segs'] == want['segs'])
        ta = tb = tc = ts = None
        for line in out.splitlines():
            if 'RNT s' in line:
                ts = stamp(line)
            elif 'RNT a' in line:
                ta = stamp(line)
            elif 'RNT b' in line:
                tb = stamp(line)
            elif 'RNT c' in line:
                tc = stamp(line)
        comp = (tb - ta) if ta is not None and tb is not None else -1
        if ts is None:
            ts = ta
        tot = (tc - ts) if ts is not None and tc is not None else -1
        prog.write('%d\t%d\t%d\t%d\t%d\t%d\t%.2f\t%.2f\t%s\n' % (k, got['pops'], want['hints'], got['stack'], got['top'],
                                                           got['segs'], comp, tot, time.strftime('%FT%TZ', time.gmtime())))
        prog.flush()
        if not ok:
            r.log('MISMATCH at chunk %d: kernel %s  reference %s (hints used %d, expected %d)'
                  % (k, got, want, used, want['hints'] - prev))
            raise SystemExit(1)
        r.log('chunk %d ok: pops %d hints %d stack %d top %d segs %d  compute %.1f s  chunk %.1f s'
              % (k, got['pops'], want['hints'], got['stack'], got['top'], got['segs'], comp, tot))
        r.state.update(chunk=k, pops=got['pops'], hints=want['hints'])
        r.save()
        done += 1
        segs = 1 if got['stack'] > 0 else 0
        if (a.ckpt_every and k - last_ck_chunk >= a.ckpt_every) or (a.ckpt_seconds and time.time() - last_ck >= a.ckpt_seconds):
            r.checkpoint()
            last_ck = time.time()
            last_ck_chunk = k
    if segs == 0:
        r.log('the stack is empty after chunk %d: run finished (%s)' % (k, end))
        r.state['finished'] = True
        r.save()
    if a.ckpt_end and r.state['chunk'] > r.state.get('ckpt_chunk', 0):
        r.checkpoint()


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest='cmd')
    n = sub.add_parser('new')
    n.add_argument('run')
    n.add_argument('--p', type=int, required=True)
    n.add_argument('--d', type=int, required=True)
    n.add_argument('--limit', type=int, default=0)
    n.add_argument('--m', type=int, default=0)
    n.add_argument('--hints', required=True)
    n.add_argument('--base', required=True)
    n.add_argument('--load', default='')
    n.add_argument('--table', default='')
    n.add_argument('--table-chunks', type=int, default=0)
    n.add_argument('--first-hint', type=int, default=0)
    n.add_argument('--first-pops', type=int, default=0)
    n.add_argument('--session', default='TB')
    n.add_argument('--frontier', default='', help='frontier_<pops>.txt of a prefix run: start from a part of it')
    n.add_argument('--frontier-pops', type=int, default=0, help='the pop count of that frontier')
    n.add_argument('--entries', default='', help='A:B, the entries of the frontier (0 = top) this run covers')
    n.add_argument('--arch-offset', type=int, default=0,
                   help='added to the archive index of every hint (one archive constant for all p; untested)')
    n.add_argument('--start-file', default='', help='PREFIX_s<j>_start.txt of ref/rn_machine P slices (with --table PREFIX_s<j>.tab)')
    n.add_argument('--init', required=True, help='ML command that starts the run, e.g. "rn_init_seed 0 rn_arch_enc_p0;;"')
    n.set_defaults(fn=cmd_new)
    s = sub.add_parser('status')
    s.add_argument('run')
    s.set_defaults(fn=cmd_status)
    g = sub.add_parser('run')
    g.add_argument('run')
    g.add_argument('--max-chunks', type=int, default=0)
    g.add_argument('--until', default='')
    g.add_argument('--ckpt-every', type=int, default=0)
    g.add_argument('--ckpt-seconds', type=int, default=0)
    g.add_argument('--ckpt-end', action='store_true')
    g.add_argument('--timeout', type=int, default=3600)
    g.add_argument('--margin', type=int, default=0)
    g.add_argument('--reinit', action='store_true', help='start this run from scratch in the live session (init command only)')
    g.add_argument('--reload', action='store_true', help='as --reinit, after sending the load files again')
    g.set_defaults(fn=cmd_run)
    rs = sub.add_parser('restore')
    rs.add_argument('run')
    rs.set_defaults(fn=cmd_restore)
    fr = sub.add_parser('frontier')
    fr.add_argument('run')
    fr.add_argument('--timeout', type=int, default=3600)
    fr.set_defaults(fn=cmd_frontier)
    f = sub.add_parser('final')
    f.add_argument('run')
    f.add_argument('--timeout', type=int, default=3600)
    f.set_defaults(fn=cmd_final)
    a = ap.parse_args()
    if not a.cmd:
        ap.print_help()
        return
    a.fn(a)


if __name__ == '__main__':
    main()
