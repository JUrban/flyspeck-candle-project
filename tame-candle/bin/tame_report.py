#!/usr/bin/env python3
"""tame_report.py: writes REPORT.md from REPORT.in.md.

  python3 -I bin/tame_report.py            (works in the directory above bin/; the checks of the parts also look
                                            for the checkpoints, so it runs on the machine of the runs)

REPORT.in.md is the hand-written text with {{key}} places; every figure, time and table that stands in such a place
is computed here from the run records (runs/rn7/*), the reference outputs (ref/*.out), the audit outputs (audit/*.out)
and, for single measurements of the first days, from the line of NOTES.md / SPEED.md that recorded them.
The script stops if a place has no value, if a source line is missing, or if one of the two checks of the parts
(bin/rn7_parts_verify.py) does not end with exit 0.  Writes REPORT.md.new, then renames it."""
import json, os, re, subprocess, sys
from datetime import datetime, timezone, timedelta

T = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))     # the directory that holds bin/, runs/, ref/
os.chdir(T)
RUNS = 'runs/rn7'
F = {}


def n(x):
    return format(int(x), ',')


def ts(s):
    return datetime.strptime(s[:19], '%Y-%m-%dT%H:%M:%S').replace(tzinfo=timezone.utc)


def day(t):
    return '%d %s %s UTC' % (t.day, t.strftime('%b'), t.strftime('%H:%M'))


def grab(path, rx):
    m = re.search(rx, open(path, errors='replace').read(), re.M)
    if not m:
        sys.exit('tame_report: no line like %r in %s' % (rx, path))
    return m.group(1)


def rows(run):
    out = []
    with open(os.path.join(RUNS, run, 'progress.tsv')) as f:
        head = f.readline().rstrip('\n').split('\t')
        for line in f:
            v = line.rstrip('\n').split('\t')
            if len(v) == len(head):
                out.append(dict(zip(head, v)))
    return out


def sup(run, what):
    return [l.split()[0] for l in open(os.path.join(RUNS, run, 'supervise.log')) if what in l]


def kv(line):
    return dict(m.split('=', 1) for m in re.findall(r'\b\w+=\S+', line))


# ---------------------------------------------------------------- reference counts, archives, audits
ARCH = ['Tri', 'Quad', 'Pent', 'Hex']
CASE = ['triangle', 'quadrilateral', 'pentagon', 'hexagon']
ARCHC = ['tri_archive', 'quad_archive', 'pent_archive', 'hex_archive']
visited = {}; finals = {}; pops = {}; oldpops = {}; arch = {}
for p in range(4):
    src = 'ref/plane0.out' if p == 0 else 'ref/count%d.out' % p
    visited[p] = int(grab(src, r'^p=%d visited=(\d+) final_visits=\d+' % p))
    finals[p] = int(grab(src, r'^p=%d visited=\d+ final_visits=(\d+)' % p))
    src = 'ref/front0.out' if p == 0 else 'ref/sp_adv%d.out' % p
    pops[p] = int(grab(src, r'^pops: old_machine=\d+ x_step4/5=\d+ x_step6=(\d+)'))
    oldpops[p] = int(grab(src, r'^pops: old_machine=(\d+)'))
    arch[p] = int(grab('audit/cmparch.out', r'^%s\s+(\d+) graphs' % ARCH[p]))
    F['visited%d' % p] = n(visited[p]); F['finals%d' % p] = n(finals[p]); F['pops%d' % p] = n(pops[p])
    F['oldpops%d' % p] = n(oldpops[p]); F['arch%d' % p] = n(arch[p])
F['visited_total'] = n(sum(visited.values())); F['finals_total'] = n(sum(finals.values()))
F['pops_total'] = n(sum(pops.values())); F['arch_total'] = n(sum(arch.values()))
if grab('audit/cmparch.out', r'^ML files total (\d+)') != str(sum(arch.values())):
    sys.exit('tame_report: archive total')
if grab('audit/cmparch.out', r'same multiset of face lists as archive_all: (\w+)') != 'True':
    sys.exit('tame_report: archive audit does not say True')
F['arch_ranges'] = ', '.join('%s %s' % (a, grab('audit/cmparch.out', r'^%s\s+\d+ graphs.*index range \((\d+, \d+)\)' % a).replace(', ', '-'))
                             for a in ARCH)
F['defs_same'] = grab('audit/cmpdefs.out', r'identical after normalisation: (\d+)')
F['defs_diff'] = grab('audit/cmpdefs.out', r'different: (\d+)')
F['defs_nosrc'] = grab('audit/cmpdefs.out', r'without a source definition: (\d+)')
F['defs_all'] = str(int(F['defs_same']) + int(F['defs_diff']) + int(F['defs_nosrc']))

# ---------------------------------------------------------------- single measurements, from the notes that recorded them
CITE = {
    'afp_lines': ('NOTES.md', r'AFP Flyspeck-Tame 2014-08-28 \(([\d,]+) lines of theories'),
    'afp_needed': ('NOTES.md', r"of the AFP entry's [\d,]+ lines about ([\d,]+) are needed"),
    'prev_visits': ('NOTES.md', r'disagreed with Isabelle \((\d+) visits instead of'),
    'p0_untyped_s': ('NOTES.md', r'COMPLETE p = 0: .* in (\d+) s$'),
    'p0_typed_s': ('NOTES.md', r'Kernel\.compute on c_run \(2\^20 steps, (\d+) s\)'),
    'p0_typed_pops': ('NOTES.md', r'ok = 1, ([\d,]+) graphs popped = ref/count_pops\.py'),
    'tab_s': ('NOTES.md', r'run by Kernel\.compute in (\d+) s, gives\s+tabprop18'),
    'm7_s': ('SPEED.md', r'`c_run7` ([\d.]+) s, `c_run3` [\d.]+ s, `c_run2` [\d.]+ s'),
    'm2_s': ('SPEED.md', r'`c_run7` [\d.]+ s, `c_run3` [\d.]+ s, `c_run2` ([\d.]+) s'),
    'm7_factor': ('SPEED.md', r': ([\d.]+)x against the proved machine'),
    'rebuild_files': ('NOTES.md', r'development \((\d+) files, [\d.]+ minutes, 3 axioms\)'),
    'rebuild_min': ('NOTES.md', r'development \(\d+ files, ([\d.]+) minutes, 3 axioms\)'),
    'heap4_dies': ('NOTES.md', r'and died\s+at about ([\d,]+) \(p3test\)'),
    'entry_nodes': ('NOTES.md', r'an entry of p = 3 is about ([\d,]+) term nodes'),
    'recheck_line': ('NOTES.md', r'^\s+(\d+ link checkpoints and \d+ part checkpoints restored and checked; \d+ not ok)'),
    'p0_test_parts': ('NOTES.md', r'parts p0La1\.\.6 each in its own clone: (\d+ of \d+) proved'),
    'start_note': ('NOTES.md', r'^Started (\S+) at the user'),
    'p0_thm_note': ('NOTES.md', r'^## RESULT \(([\d:]+ UTC, 19 Dec)\): the complete p = 0 case'),
    'allp_note': ('NOTES.md', r'^## PROOF SIDE COMPLETE FOR ALL p \(([\d:]+ UTC, 19 Dec)'),
    'agents_note': ('NOTES.md', r"^## AGENTS' RESULTS \((\S+ [\d:]+ UTC)"),
    'cert_p1': ('NOTES.md', r'p = 1: 0 failures in ([\d,]+) states \('),
    'cert_p2_skipped': ('NOTES.md', r'p = 2: [\d,]+ states, ([\d.]+e9) skipped patterns'),
    'heap_claim': ('NOTES.md', r'"a 16 GB heap is (\d+)% slower" was WRONG'),
    'heap_chunks': ('NOTES.md', r'The same (\d+) chunks of p = 3 \(runs/rn7/p3m4'),
    'heap_faster': ('NOTES.md', r'the big heap is (\d+)% FASTER'),
    'enc_min': ('NOTES.md', r'was still being encoded after\s+(\d+) minutes by rn_def_arch'),
    'enc_s': ('NOTES.md', r'rn7_def_arch does it in (\d+) s'),
    'step_push': ('NOTES.md', r'A SINGLE step can push\s+about ([\d,]+) graphs'),
    'bug_drivers': ('NOTES.md', r'where (\w+) drivers met that p = 0 session'),
    'p0_test_subparts': ('NOTES.md', r'parts p0Ly1\.\.6: (\d+ of \d+) proved'),
    'clone_gb': ('NOTES.md', r'every clone of an 8 GB session is ([\d.]+) GB resident'),
    'blk': ('NOTES.md', r'--base trun7_base8 --blk (\d+) --d \d+ --mlim \d+ --limit 1024'),
    'mlim': ('NOTES.md', r'--base trun7_base8 --blk \d+ --d \d+ --mlim (\d+) --limit 1024'),
    'ckpt_s': ('NOTES.md', r'--ckpt-seconds (\d+) --chunk-timeout 14400 --min-avail 17'),
}
for k, (f, rx) in CITE.items():
    F[k] = grab(f, rx)
if ts(F['start_note'].replace('Z', ':00Z')) is None:
    sys.exit('tame_report: start time')
F['start_note'] = day(ts(F['start_note'].replace('Z', ':00Z')))
for k in ('p0_thm_note', 'allp_note'):          # "12:10 UTC, 19 Dec" -> "19 Dec 12:10 UTC"
    m = re.match(r'(\d\d:\d\d) UTC, (\d+ \w+)$', F[k])
    F[k] = '%s %s UTC' % (m.group(2), m.group(1))
F['agents_note'] = day(ts(F['agents_note'].replace(' UTC', '').replace(' ', 'T') + ':00'))
F['mlim'] = n(F['mlim']); F['ckpt_min'] = '%d' % (int(F['ckpt_s']) // 60)
if not os.path.exists('runs/rebuild8.log') or grab('runs/rebuild8.log', r'REBUILD8 axioms=(\d+)') != '3':
    sys.exit('tame_report: rebuild log')

# ---------------------------------------------------------------- p = 0 and p = 1 (one kernel theorem each)
st0 = json.load(open(os.path.join(RUNS, 'p0test', 'state.json')))
r0 = kv(st0['result'])
if not (st0.get('finished') and r0['hyps'] == '0' and r0['axioms'] == '3' and int(r0['pops']) == pops[0]
        and int(r0['hpos']) == finals[0]):
    sys.exit('tame_report: p0 result')
F['p0_line'] = st0['result']
st1 = json.load(open(os.path.join(RUNS, 'p1', 'state.json')))
r1 = kv(st1['result'])
if not (st1.get('finished') and r1['hyps'] == '0' and r1['axioms'] == '3' and int(r1['pops']) == pops[1]
        and int(r1['hpos']) == finals[1]):
    sys.exit('tame_report: p1 result')
F['p1_line'] = st1['result']
p1res = grab(os.path.join(RUNS, 'p1', 'nohup.out'), r'^(\S+) RN7RESULT hyps=0 axioms=3')
rw1 = rows('p1')
F['p1_chunks'] = n(rw1[-1]['k'])
F['p1_result_time'] = day(ts(p1res))
F['p1_start_time'] = day(ts(sup('p1', 'starting the driver')[0]))
F['p1_wall_h'] = '%.1f' % ((ts(p1res) - ts(sup('p1', 'starting the driver')[0])).total_seconds() / 3600)
p1_chunk_s = sum(float(r['seconds']) for r in rw1)
F['p1_chunk_h'] = '%.1f' % (p1_chunk_s / 3600)
F['p1_stops'] = str(len(sup('p1', 'driver stopped')))
F['p1_ms'] = '%.2f' % (1000 * p1_chunk_s / pops[1])
p1tame = grab('NOTES.md', r'^\s+RN7TAME\s+(hyps=0 axioms=3 \|- .*)$')
F['p1_tame_line'] = 'RN7TAME ' + p1tame

# ---------------------------------------------------------------- the parts
def part_times(run):
    d = os.path.join(RUNS, run)
    st = json.load(open(os.path.join(d, 'state.json')))
    log = open(os.path.join(d, 'drive.log')).read().splitlines()
    t0 = next(l.split()[0] for l in log if 'restoring ' in l)
    te = [l.split()[0] for l in log if 'part end:' in l][-1]
    same = [l for l in log if 'part end:' in l][-1].rstrip().endswith('THE SAME')
    nrest = sum(1 for l in log if 'restoring ' in l)
    return st, t0, te, nrest, same


def link_table(linkdir, runs_, heavy=None):
    """markdown rows for the parts of one link; returns (rows, list of (run, wall seconds, pops, t0, te))"""
    plan = json.load(open(os.path.join(RUNS, linkdir, 'plan.json')))
    out = []; tm = []
    for pp, run in zip(plan['parts'], runs_):
        if heavy and run == heavy[0]:
            out.append('| %s | %d | %s | %s | %s to %s | cut again after one chunk of %s steps: parts %s | | | |' % (
                run, pp['n'], n(pp['pops']), n(pp['hints']), n(pp['start_pops']), n(pp['end_pops']), n(heavy[1]), heavy[2]))
            continue
        st, t0, te, nrest, same = part_times(run)
        res = kv(st['result'])
        if not (st.get('finished') and st.get('end_as_reference') is True and same and res['proved'] == '1'
                and res['hyps'] == '0' and res['axioms'] == '3' and int(res['pops']) == pp['end_pops']
                and int(res['hpos']) == pp['end_hints']):
            sys.exit('tame_report: part %s is not a finished, proved part' % run)
        wall = (ts(te) - ts(t0)).total_seconds()
        tm.append((run, wall, pp['pops'], t0, te, nrest))
        out.append('| %s | %d | %s | %s | %s to %s | %s to %s | %.2f | %.3f | `%s` |' % (
            run, pp['n'], n(pp['pops']), n(pp['hints']), n(pp['start_pops']), n(pp['end_pops']),
            ts(t0).strftime('%H:%M'), ts(te).strftime('%H:%M'), wall / 3600, 1000 * wall / pp['pops'], st['ckpts'][-1]))
    return out, tm


HEAD = ('| part | stack entries | steps | hints | step counter of the whole run | ran (UTC, 20 Dec) | hours | ms per step | last checkpoint (holds the theorem) |\n'
        '|---|---|---|---|---|---|---|---|---|')


def verify(args):
    r = subprocess.run(['python3', '-I', 'bin/rn7_parts_verify.py'] + args, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit('tame_report: rn7_parts_verify.py %s: exit %d' % (' '.join(args), r.returncode))
    return r.stdout.strip().splitlines()[-1]


def link_line(linkdir):
    return grab(os.path.join(RUNS, linkdir, 'link.out'), r'(RN7LINK parts=.*)$').strip()


def summary(tm):
    first = min(t[3] for t in tm); last = max(t[4] for t in tm)
    return ((ts(last) - ts(first)).total_seconds() / 3600, sum(t[1] for t in tm) / 3600, sum(t[2] for t in tm), first, last,
            sum(t[5] for t in tm))


P3 = ['p3a1', 'p3a2', 'p3a3', 'p3a4', 'p3a5']
P2 = ['p2a%d' % i for i in range(1, 12)]
P2B = ['p2b1', 'p2b2', 'p2b3', 'p2b4']
F['verify3'] = verify(['3', str(pops[3]), str(finals[3]), 'runs/rn7/p3L', 'trun7_p3L_link'] + P3)
F['verify2'] = verify(['2', str(pops[2]), str(finals[2]), 'runs/rn7/p2L', 'trun7_p2L_link'] +
                      [r if r != 'p2a9' else 'p2a9@p2a9L@trun7_p2a9_link@' + ','.join(P2B) for r in P2])
F['verify3_cmd'] = 'python3 -I bin/rn7_parts_verify.py 3 %d %d runs/rn7/p3L trun7_p3L_link %s' % (pops[3], finals[3], ' '.join(P3))
F['verify2_cmd'] = 'python3 -I bin/rn7_parts_verify.py 2 %d %d runs/rn7/p2L trun7_p2L_link %s' % (
    pops[2], finals[2], ' '.join(r if r != 'p2a9' else 'p2a9@p2a9L@trun7_p2a9_link@' + ','.join(P2B) for r in P2))
ex = [kv(l) for l in open(os.path.join(RUNS, 'p2a9L', 'exact.out')) if 'RN7STATE' in l]
exact_steps = int(ex[1]['pops']) - int(ex[0]['pops'])
t3, tm3 = link_table('p3L', P3)
t2, tm2 = link_table('p2L', P2, heavy=('p2a9', exact_steps, 'p2b1 to p2b4 below'))
t2b, tm2b = link_table('p2a9L', P2B)
F['table_parts_p3'] = HEAD + '\n' + '\n'.join(t3)
F['table_parts_p2'] = HEAD + '\n' + '\n'.join(t2 + t2b)
F['link3_line'] = link_line('p3L'); F['link2_line'] = link_line('p2L'); F['link2b_line'] = link_line('p2a9L')
l3 = kv(F['link3_line']); l2 = kv(F['link2_line']); l2b = kv(F['link2b_line'])
for l in (l3, l2, l2b):
    if l['hyps'] != '0' or l['axioms'] != '3':
        sys.exit('tame_report: link line')
F['p3_cut_pops'] = n(l3['pops']); F['p2_cut_pops'] = n(l2['pops'])
F['p3_cut_entries'] = n(l3['entries']); F['p2_cut_entries'] = n(l2['entries'])
F['p3_cut_share'] = '%.0f' % (100.0 * int(l3['pops']) / pops[3]); F['p2_cut_share'] = '%.0f' % (100.0 * int(l2['pops']) / pops[2])
F['p3_nparts'] = str(len(tm3)); F['p2_nparts'] = str(len(tm2) + len(tm2b))
F['p3_nthm'] = str(1 + len(tm3)); F['p2_nthm'] = str(2 + len(tm2) + len(tm2b))
F['p2_link_parts'] = l2['parts']; F['p2_sub_parts'] = l2b['parts']
F['exact_steps'] = n(exact_steps); F['heavy_pops'] = n(json.load(open(os.path.join(RUNS, 'p2L', 'plan.json')))['parts'][8]['pops'])
F['sub_entries'] = n(l2b['entries'])
w3, s3, pp3, f3, e3, nr3 = summary(tm3)
w2, s2, pp2, f2, e2, nr2 = summary(tm2 + tm2b)
if nr3 != len(tm3) or nr2 != len(tm2) + len(tm2b):
    F['parts_restores'] = 'some part sessions were restored more than once (see their drive.log)'
else:
    F['parts_restores'] = 'no part session was ever stopped and restored'
F['p3_parts_wall_h'] = '%.1f' % w3; F['p3_parts_sess_h'] = '%.1f' % s3; F['p3_parts_pops'] = n(pp3)
F['p2_parts_wall_h'] = '%.1f' % w2; F['p2_parts_sess_h'] = '%.1f' % s2; F['p2_parts_pops'] = n(pp2 + exact_steps)
F['p3_parts_first'] = day(ts(f3)); F['p3_parts_end'] = day(ts(e3))
F['p2_parts_first'] = day(ts(f2)); F['p2_parts_end'] = day(ts(e2))
allms = [1000 * t[1] / t[2] for t in tm3 + tm2 + tm2b if t[2] > 10 ** 7]
F['parts_ms_lo'] = '%.2f' % min(allms); F['parts_ms_hi'] = '%.2f' % max(allms)
pool_end = grab(os.path.join(RUNS, 'parts', 'jobs.txt.log'), r'^(\S+) pool end: finished 19, failed 0')
F['pool_end'] = day(ts(pool_end))
F['pool_line'] = grab(os.path.join(RUNS, 'parts', 'jobs.txt.log'), r'^\S+ (pool end: finished \d+, failed \d+)')

# ---------------------------------------------------------------- the sequential runs (prefix before the cut, state now)
seq_h = {}
now = datetime.now(timezone.utc)
for p, run, cut in ((3, 'p3', l3), (2, 'p2', l2)):
    rw = rows(run)
    starts = sup(run, 'starting the driver')
    i = next(j for j, r in enumerate(rw) if r['pops'] == cut['pops'] and r['hpos'] == cut['hpos'])
    F['p%d_cut_time' % p] = day(ts(rw[i]['utc']))
    F['p%d_cut_chunk' % p] = rw[i]['k']
    F['p%d_start' % p] = day(ts(starts[0]))
    pre = (ts(rw[i]['utc']) - ts(starts[0])).total_seconds() / 3600
    F['p%d_prefix_h' % p] = '%.1f' % pre
    seq_h[p] = pre
    last = rw[-1]
    a = rw[-min(len(rw), 60)]
    rate = (ts(last['utc']) - ts(a['utc'])).total_seconds() / (int(last['pops']) - int(a['pops']))
    eta = ts(last['utc']) + timedelta(seconds=(pops[p] - int(last['pops'])) * rate)
    st = json.load(open(os.path.join(RUNS, run, 'state.json')))
    F['seq%d_pops' % p] = n(last['pops']); F['seq%d_share' % p] = '%.0f' % (100.0 * int(last['pops']) / pops[p])
    F['seq%d_row' % p] = day(ts(last['utc'])); F['seq%d_ms' % p] = '%.3f' % (1000 * rate)
    F['seq%d_eta' % p] = 'finished' if st.get('finished') else day(eta)
    F['seq%d_stops' % p] = str(len(sup(run, 'driver stopped')))
    F['seq%d_finished' % p] = 'yes' if st.get('finished') else 'no'
    F['seq%d_ckpts' % p] = str(len(st['ckpts']))
    F['one_session_h%d' % p] = '%.0f' % (pops[p] * rate / 3600)
# ---------------------------------------------------------------- p = 3 as ONE theorem (its one-session run has ended)
st3 = json.load(open(os.path.join(RUNS, 'p3', 'state.json')))
r3 = kv(st3['result'])
if not (st3.get('finished') and r3['hyps'] == '0' and r3['axioms'] == '3' and int(r3['pops']) == pops[3]
        and int(r3['hpos']) == finals[3]):
    sys.exit('tame_report: p3 result')
F['p3_line'] = st3['result']
p3res = grab(os.path.join(RUNS, 'p3', 'drive.log'), r'^(\S+) RN7RESULT hyps=0 axioms=3')
rw3 = rows('p3')
F['p3_result_time'] = day(ts(p3res))
F['p3_wall_h'] = '%.1f' % ((ts(p3res) - ts(sup('p3', 'starting the driver')[0])).total_seconds() / 3600)
F['p3_chunks'] = n(rw3[-1]['k'])
F['p3_rows'] = n(len(rw3))
F['p3_chunk_h'] = '%.1f' % (sum(float(r['seconds']) for r in rw3) / 3600)
F['p3_starts'] = str(len(sup('p3', 'starting the driver')))
cl3 = [re.sub(r'^\s*[0-9.]+\s+(#\s*)*', '', l.rstrip('\n')).strip() for l in open(os.path.join(RUNS, 'p3', 'classify.out'))]
cl3 = [l for l in cl3 if l and not l.startswith('MARK')]
if not cl3 or not cl3[0].startswith('RN7TAME hyps=0 axioms=3 |- '):
    sys.exit('tame_report: p3 classify.out')
F['p3_tame_line'] = ' '.join(cl3)
fc3 = open(os.path.join(RUNS, 'p3', 'final_check.out')).read()
if 'FINALCHECK result hyps=0 |- covered (garch hex_archive) 3 (Seed 3)' not in fc3 or 'FINALCHECK tame hyps=0 axioms=3' not in fc3:
    sys.exit('tame_report: p3 final_check.out')
stop3 = [l.split()[0] for l in open(os.path.join(RUNS, 'p3', 'supervise.log')) if 'STOP file' in l][0]
resume3 = min(t for t in sup('p3', 'starting the driver') if t > stop3)
F['p3_pause_h'] = '%.1f' % ((ts(resume3) - ts(stop3)).total_seconds() / 3600)
F['work_h'] = '%.0f' % ((ts(pool_end) - ts(grab('NOTES.md', r'^Started (\S+) at the user').replace('Z', ':00Z'))).total_seconds() / 3600)
F['one_session_days'] = '%.1f' % ((p1_chunk_s / 3600 + sum(float(F['one_session_h%d' % p]) for p in (2, 3))) / 24)
F['total_parts_route_h'] = '%.0f' % (p1_chunk_s / 3600 + seq_h[3] + s3 + seq_h[2] + s2)
F['wall_all_cases_h'] = '%.1f' % ((ts(pool_end) - ts(sup('p3', 'starting the driver')[0])).total_seconds() / 3600)

# ---------------------------------------------------------------- sizes of the sources
sh = open('runs/rebuild8.sh').read()
m = re.search(r'for f in (.*?); do', sh, re.S)
load = m.group(1).replace('\\\n', ' ').split() + ['sp_layb23', 'rn7_lemmas_s', 'rn7_slice', 'rn7_final']


def wc(path):
    return sum(1 for _ in open(path, errors='replace'))


def cat(f):
    if f.endswith('_gen'):
        return 'gen'
    if f == 'defs':
        return 'defs'
    if f in ('hints0', 'rn_arch1s', 'rn_arch3s'):
        return 'data'
    if re.match(r'(mono\d|enc$|layb|sp_layb|rn_lemmas|rn_sub|rn7_lemmas|rn7_arch|rn7_final)', f):
        return 'proof'
    return 'glue'


sizes = {}; counts = {}
for f in load:
    c = cat(f)
    sizes[c] = sizes.get(c, 0) + wc('proof/%s.ml' % f); counts[c] = counts.get(c, 0) + 1
for c in ('defs', 'proof', 'gen', 'glue'):
    F['lines_' + c] = n(sizes[c]); F['files_' + c] = str(counts[c])
F['files_loaded'] = str(len(load))
progs = ['src/%s.sx' % f[:-4] for f in load if f.endswith('_gen')]
F['lines_sx'] = n(sum(wc(f) for f in progs)); F['files_sx'] = str(len(progs))
F['lines_gen2'] = n(wc('src/gen2.py'))
cfiles = sorted(f for f in os.listdir('ref') if f.endswith('.c'))
F['lines_c'] = n(sum(wc('ref/' + f) for f in cfiles)); F['files_c'] = str(len(cfiles))
F['lines_enum_py'] = n(wc('ref/tame_enum.py')); F['lines_enum_c'] = n(wc('ref/tame_enum.c'))

# ---------------------------------------------------------------- the port to Flyspeck's own constants (rehearsal)
sig = grab('port/port_all.log', r'definition signatures: (\d+ names, same \d+, different \d+)')
ms = re.match(r'(\d+) names, same (\d+), different (\d+)', sig)
if ms.group(1) != ms.group(2) or ms.group(3) != '0':
    sys.exit('tame_report: port signatures')
F['port_names'] = ms.group(1)
port_order = [l.split('\t')[0] for l in open('port/ORDER') if l.strip()]
port_ok = [l for l in open('port/load_port.log') if 'error lines 0' in l]
if len(port_ok) != len(port_order) or 'all files loaded' not in open('port/load_port.log').read():
    sys.exit('tame_report: port load')
F['port_files'] = str(len(port_order))
F['port_arch_s'] = grab('port/port_all.log', r'arch_bridge: (\d+) s, error lines 0')
grab('port/port_all.log', r'(port complete)')
F['port_day'] = day(ts(grab('port/port_all.log', r'^(\S+) \S+ port complete')))
a0 = rows('p0test'); b0 = rows('kp0')
key = lambda r: (r['k'], r['pops'], r['hpos'], r['stack'], r['segs'])
if len(a0) != len(b0) or any(key(x) != key(y) for x, y in zip(a0, b0)):
    sys.exit('tame_report: kp0 is not chunk-identical to p0test')
F['kp0_chunks'] = str(len(b0))
F['kp0_s'] = '%.1f' % sum(float(r['seconds']) for r in b0); F['p0test_s'] = '%.1f' % sum(float(r['seconds']) for r in a0)
stk = json.load(open(os.path.join(RUNS, 'kp0', 'state.json')))
if not stk.get('finished') or 'KSCOV p=0 kept=1 axioms=3 |- covered (garch tri_archive) 0 (Seed 0)' not in stk.get('kept', ''):
    sys.exit('tame_report: kp0 result')

# ---------------------------------------------------------------- the status table
F['table_status'] = '\n'.join([
    '| p | seed face | archive graphs | machine steps | final graphs checked | status | kernel theorems | time |',
    '|---|---|---|---|---|---|---|---|',
    '| 0 | %s | %s | %s | %s | proved | 1 | %s s |' % (CASE[0], F['arch0'], F['pops0'], F['finals0'], F['m7_s']),
    '| 1 | %s | %s | %s | %s | proved | 1 | %s h |' % (CASE[1], F['arch1'], F['pops1'], F['finals1'], F['p1_wall_h']),
    '| 2 | %s | %s | %s | %s | proved by parts; one-session run at %s%% | %s, in %s sessions | %s h + %s h |' % (
        CASE[2], F['arch2'], F['pops2'], F['finals2'], F['seq2_share'], F['p2_nthm'], F['p2_nthm'], F['p2_prefix_h'], F['p2_parts_wall_h']),
    '| 3 | %s | %s | %s | %s | proved | 1 (earlier also by parts: %s in %s sessions) | %s h (by parts: %s h + %s h) |' % (
        CASE[3], F['arch3'], F['pops3'], F['finals3'], F['p3_nthm'], F['p3_nthm'], F['p3_wall_h'], F['p3_prefix_h'], F['p3_parts_wall_h']),
    '| all | | %s | %s | %s | | | |' % (F['arch_total'], F['pops_total'], F['finals_total'])])
F['now'] = now.strftime('%Y-%m-%d %H:%M UTC')

# ---------------------------------------------------------------- fill the text
text = open('REPORT.in.md').read()
used = set()


def fill(m):
    k = m.group(1)
    if k not in F:
        sys.exit('tame_report: no value for {{%s}}' % k)
    used.add(k)
    return F[k]


out = re.sub(r'\{\{(\w+)\}\}', fill, text)
with open('REPORT.md.new', 'w') as f:
    f.write(out)
os.replace('REPORT.md.new', 'REPORT.md')
print('REPORT.md written: %d lines, %d values used, %d not used: %s' % (
    out.count('\n'), len(used), len(set(F) - used), ' '.join(sorted(set(F) - used))))
