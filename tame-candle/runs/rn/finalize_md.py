#!/usr/bin/env python3
"""fills the remaining @...@ places of RUNS.md from the state of the runs (19 Dec); numbers come from the files"""
import os, re, json, subprocess
T = '/project/flyspeck-candle-tame'
N = '/project/flyspeck-candle-nlwork'
R = T + '/runs/rn/'
s = open(T + '/RUNS.md').read()
def rows(run):
    p = R + run + '/progress.tsv'
    if not os.path.exists(p):
        return []
    return [l.rstrip('\n').split('\t') for l in open(p)][1:]
def agree(run):
    out = subprocess.run([T + '/bin/rn_report.py', run, '99999'], stdout=subprocess.PIPE, cwd=T).stdout.decode()
    m = re.search(r'chunks (\d+) \(numbers (\d+)\.\.(\d+)\), all values equal to the reference in (\d+) of them; pops (\d+), hints consumed (\d+)', out)
    ms = re.search(r'([\d.]+) ms per pop in compute', out)
    return [int(x) for x in m.groups()] + [float(ms.group(1))]
st = json.load(open(R + 'p1run/state.json'))
n, lo, hi, ok, pops, hints, ms = agree('p1run')
log = open(R + 'p1run/drive.log').read()
parts = re.findall(r'final \(chunk (\d+), pops (\d+), segments \d+\)[^\n]*\n(?:[^\n]*\n){0,3}?[^\n]*RNPARTIAL antecedents=(\d+) frontier_graphs=(\d+) hyps=(\d+) axioms=(\d+)', log)
stacks = re.findall(r'reference stack after (\d+) pops of the whole run: (\d+) graphs; the kernel stack is (IDENTICAL|DIFFERENT)', log)
p1 = ('validated prefix = chunks %d..%d = %d pops of 238,745,781 (%.2f%%), %d hints: the kernel\'s five\n  numbers equal the C '
      'reference\'s after %d of %d chunks (%.3f ms per pop in Kernel.compute).\n  The run was resumed from a '
      'checkpoint by the driver twice (after a stop on purpose at chunk 5; after the\n  memory guard had killed the session, from chunk 9).\n  '
      % (lo, hi, pops, 100.0 * pops / 238745781, hints, ok, n, ms))
if parts:
    p1 += ('Partial theorem `ALL (covered (garch quad_archive) 1) <stack> ==> covered (garch quad_archive) 1 (Seed 1)`\n  '
           '(0 hypotheses, 3 axioms; `!rn_thm_p1run` in the session) assembled\n  ' +
           ' and '.join('after chunk %s (%s pops, %s graphs)' % (a, b, d) for a, b, c, d, e, f in parts) + '.  ')
if stacks:
    p1 += '\n  Kernel stack against the reference stack: ' + '; '.join('after %s pops (%s graphs) %s' % x for x in stacks) + '.  '
p1 += ('\n  Not finished: `bin/rn_drive.py run p1run --ckpt-seconds 1500 --ckpt-end` goes on from checkpoint %s '
       '(chunk %d).' % (st['ckpt'], st['ckpt_chunk']))
s = s.replace('@P1STATUS@', p1)
s = s.replace('@MEMSTATUS@', 'the p = 1 run stood still from 14:37 to 14:49 UTC until memory came back\n  (the driver then restored the last checkpoint and went on).')
have3 = os.path.isdir(N + '/ckpt/trun_base3/checkpoint')
ck = ''
if have3:
    ck += ('    trun_base3     trun_base2 + the final rn_driver.ml / rn_frontier.ml / rn_sub.ml + proof/rn_arch3s.ml (hex_archive):\n'
           '                   base for new runs without --load (it also holds the finished test runs\' state: harmless,\n'
           '                   rn_init resets it)\n')
ck += ('    %s   the p = 1 run after chunk %d (%d pops)%s: `bin/rn_drive.py run p1run` resumes here\n'
       % (st['ckpt'], st['ckpt_chunk'], st['pops'], ', partial theorem bound to rn_thm_p1run' if 'end' in st['ckpt'] else ''))
others = [c for c in st.get('ckpts', []) if c != st['ckpt']] + ['trun_p1run_thm9']
ck += '    older checkpoints of the p = 1 run, can be deleted: ' + ' '.join(sorted(set(others)))
s = s.replace('@CKPT@', ck)
p2 = R + 'p2k16_slices.out'
if os.path.exists(p2) and 'END' in open(p2).read():
    sl = re.findall(r'slice (\d+): start after (\d+) pops \((\d+) hints, stack (\d+)\), (\d+) chunks, (\d+) pops, (\d+) hints, end stack (\d+)', open(p2).read())
    pp = [int(x[5]) for x in sl]
    s = s.replace('@P2PLAN@', 'Made for p = 2, K = %d, D = 17, LIMIT 256, M 128 (runs/rn/p2k16_slices.out and p2k16_s0..%d.*): slices of '
                  '%.2f-%.2f million pops\n   (%d-%d chunks), start stacks of %s graphs.\n  ' %
                  (len(sl), len(sl) - 1, min(pp) / 1e6, max(pp) / 1e6, min(int(x[4]) for x in sl), max(int(x[4]) for x in sl),
                   ' / '.join(x[3] for x in sl)))
else:
    s = s.replace('@P2PLAN@', 'The p = 2 plan (K = 16: `ref/rn_machine 2 slices 17 256 128 16 2612584165 runs/rn/p2k16`, 45 minutes of C) '
                  'was still being computed\n   when this was written: see runs/rn/p2k16_slices.out.\n  ')
r3 = rows('p3h')
if r3:
    n3, lo3, hi3, ok3, pops3, hints3, ms3 = agree('p3h')
    note = ('Its first %d chunks (2^14 pops each, cuts 256/128, sub-archive mode, Hex archive loaded as strings) were run '
            'with the real hints: %d pops, %d hints, equal to the reference in %d of %d chunks (section 6).' % (n3, pops3, hints3, ok3, n3))
else:
    note = ('In the kernel only its first hint-free chunk was run (timing); the hints file and the string archive '
            'were NOT exercised in a session (memory).')
s = s.replace('@P3NOTE@', note)
s = s.replace('@BASE3@', 'base checkpoint trun_base3 has the final files and hex_archive' if have3 else
              'trun_base3 was not made: use `--base trun_base2 --load proof/rn_driver.ml,proof/rn_frontier.ml,proof/rn_sub.ml[,proof/rn_arch3s.ml]`')
if not have3:
    s = s.replace('--base trun_base3 \\\n        --session TP$j', '--base trun_base2 --load proof/rn_driver.ml,proof/rn_frontier.ml,proof/rn_sub.ml,proof/rn_arch3s.ml \\\n        --session TP$j')
else:
    s = s.replace("- Checkpoint to start from: `trun_base2` (+ the three final files as --load, section 4).  Session TB is stopped.",
                  "- Checkpoint to start from: `trun_base3` (section 4).  Session TB is stopped.")
open(T + '/RUNS.md.new', 'w').write(s)
os.replace(T + '/RUNS.md.new', T + '/RUNS.md')
print([m for m in re.findall(r'@[A-Z0-9]+@', s)])
