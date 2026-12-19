#!/usr/bin/env python3
"""fills the @VALIDATION@ and @COST@ sections of RUNS.md from the runs' own rows (bin/rn_report.py, bin/rn_estimate.py);
rerun after more chunks:  python3 -I runs/rn/fill_runs_md.py"""
import subprocess, re, os
T = '/project/flyspeck-candle-tame'
def sh(*a):
    return subprocess.run(list(a), stdout=subprocess.PIPE, check=True, cwd=T).stdout.decode().rstrip('\n')
n1 = sum(1 for l in open(T + '/runs/rn/p1run/progress.tsv')) - 1
p1 = sh('bin/rn_report.py', 'p1run', '1' if n1 <= 40 else '5')
p0a = sh('bin/rn_report.py', 'p0d17')
p0b = sh('bin/rn_report.py', 'p0w', '99').split('\n\n')[1]
p2 = sh('bin/rn_report.py', 'p2t')
est = sh('bin/rn_estimate.py', '0.55', '0.75', '0.90')
extra = open(T + '/runs/rn/validation_extra.txt').read() if os.path.exists(T + '/runs/rn/validation_extra.txt') else ''
def opt(run, head, every='1'):
    if not os.path.exists('%s/runs/rn/%s/progress.tsv' % (T, run)):
        return ''
    return head + '\n\n' + sh('bin/rn_report.py', run, every) + '\n\n'
sl1 = opt('p0sl1', '- run p0sl1 (time slice with cuts, final files, sub-archive mode): slice 1 of 3 of `rn_machine 0 slices 14 64 32 3`:\n'
          '  start = the reference stack after 177,235 pops (72 graphs > LIMIT 64: cut at init), 12 chunks to its end.', '99')
p3h = opt('p3h', '### p = 3, first chunks with real hints (proof/rn_hints3.ml) and the Hex archive loaded as strings (proof/rn_arch3s.ml)')
extra2 = open(T + '/runs/rn/validation_extra2.txt').read() if os.path.exists(T + '/runs/rn/validation_extra2.txt') else ''
val = '''### p = 0, complete, through the chunked path (PROVED)

Two seed runs in session TB (p0d17, p0w), each ends with the theorem that proof/final2.ml produces:

    |- covered (garch tri_archive) 0 (Seed 0)          hyps=0 axioms=3      (RNFINAL lines of the session log)

- run p0d17: chunks of 2^17 pops, no cut, plain archive mode.  After chunk 1 the partial theorem
  `ALL COV <79 graphs> ==> covered (garch tri_archive) 0 (Seed 0)` (antecedents=1 hyps=0) and the stack dump were
  taken; then the run went on to the end.

''' + p0a + '''

- run p0w: chunks of 2^14 pops, cut above 64 entries (top 32): 37 chunks, 9 of them ended early on a used-up
  segment.
  ''' + p0b.replace('\n', '\n  ') + '''
- run p0part1 (subtree part): the entries 64..74 of the stack after 131,072 pops, as their own run:
  3 chunks, 37,949 pops, 29 hints (those after the first 122 of the list), all equal to the reference;
  `|- ALL (covered (garch tri_archive) 0) [11 graphs]`.
- run p0slice (time slice, sub-archive mode): start = the C reference's stack after 131,072 pops (79 graphs, sent as
  strings), one chunk of 2^17 pops with 141 hints: pops, stack 49 equal to the reference; the kernel's stack is
  IDENTICAL (text of all 49 graphs) to the reference's stack after 262,144 pops; partial theorem
  `ALL COV S(262144) ==> ALL COV S(131072)`, antecedents=1 hyps=0 axioms=3.
''' + sl1 + '''
### p = 1, prefix (kernel values against the C reference at every chunk boundary)

Run p1run: chunks of 2^16 pops, cut above 256 entries (top 128), sub-archive mode, Quad archive (constant
quad_archive, 1,253 graphs).  The session was stopped on purpose after chunk 5 and the run resumed from checkpoint
trun_p1run_5 by the same driver command (chunks 6.. are after the restore); the memory guard killed the session
during a test after chunk 9, the run went on from checkpoint trun_p1run_9 twelve minutes later.  Rows 9 and 109: the
driver had been stopped by hand while the chunk was in flight; the kernel's values were taken from the session log
(RNCHUNK line) and compared with the reference in the same way.  One row in five is shown; all rows are in
runs/rn/p1run/progress.tsv, the reference in runs/rn/p1_d16_w256.tab (`bin/rn_report.py p1run` prints both).

''' + p1 + '''

''' + extra + '''
### p = 2, 3: first chunks only (timing; no hints needed there, statement about tri_archive, of no use)

''' + p2 + '''

p = 3 (tri_archive, no hints): chunk 1 (2^14 pops): pops 16384, stack 1799 = the reference; 8.85 s in Kernel.compute
(0.54 ms per pop).  The session was then stopped by the memory guard (available memory 19 GB, 14:37:51 UTC).

''' + p3h + extra2
cost = '''All times are session-clock differences of log lines (MEASURED), on the shared machine (load 13-15 of 112 cores,
two C reference jobs beside the session).  The same 4,096 pops took 1.7 s right after a restore and 2.3-2.5 s later
or with 200-600 MB of ballast, so read every figure as +-30%.

Per pop (Kernel.compute only):
- p = 0: 0.79 ms (the whole run, 488,424 pops; 0.89 ms in the run with 2^14 chunks while two C jobs ran).
- p = 1: ''' + p1.split('\n')[-2].split(': ')[1].split(',')[0] + ''' over the prefix of section 6 (its last lines); single chunks
  0.23-0.96 ms per pop depending on the region of the tree.
- p = 2: 0.56 ms over the first 51,827 pops (no hints there).
- p = 3: 0.60 ms over the first 163,840 pops (real hints, sub-archive mode; 0.54 ms in the first chunk alone).

Per call, on top of the pops (rn_meas1.ml, p = 1, plain mode):
- Kernel.compute with one machine step, 1-entry stack, Quad archive as input: 0.72-0.89 s; p = 0 with the 9 Tri
  graphs: 0.08 s for 16 steps.  So the archive costs about 0.5 ms per archive graph per call: 0.6 s Quad, ESTIMATE 8 s
  Pent, 1.2 s Hex.  Sub-archive mode removes it (setup once by `rn_sub_on`: 50 s for the 1,253 Quad graphs, 177 s
  for the 2,373 Hex graphs; a chunk then carries the 5-30 graphs its hints use).  Loading an archive from strings:
  58 s for Hex (definition + encoding theorem).
- the stack segment: conversion in and out, shared rebuild of the result and the chain inferences: 1.8-2.3 s for a
  530-entry segment (about 4 ms per entry), 0.1-0.2 s for 60-80 entries.  A cut costs 0.1 s.  With LIMIT 256 the top
  segment stays below about 500 entries.
- hints: 3.6 ms each for the encoding theorem, 0.1 ms each inside compute; the ML literal costs the REPL about 7 ms
  per hint for 300 hints, 20 ms per hint for 3,000.
- idle steps (segment used up before the fuel): 2^14 idle steps < 0.5 s.
- measured overhead outside compute per run: the last lines of the tables above (0.2% to 1.6% with chunks of 2^16
  or 2^17 pops; 14% for p = 2 with 2^14 chunks and an 850-entry first segment).
Chunk size: 2^16-2^17 pops (40-110 s per call) keeps the overhead at 1-2% and the redo after a death below two
minutes plus the chunks since the last checkpoint.

Memory: the session (4 GB heap) has 1.85 GB of headroom (section 1).  A run keeps the stack terms (shared form) and
the frames; the transient per call is the unshared result of compute: about 190 bytes x 2 Comb nodes x 620 numbers
per graph = 0.24 MB per graph of the top segment, 0.12 GB for 500 entries.  Not a single death by memory in the chunked runs
(longest session life: 100 chunks of p = 1, session clock 3,700 s; its checkpoints stayed at 0.57-0.70 GB).  RSS of a session: 5.2-5.4 GB.
Checkpoint: 45-48 s, 0.58-0.78 GB on disk; restore + state check by the driver: 30 s.  A checkpoint every 25 minutes
costs 3%.

Wall-clock ESTIMATES (pops MEASURED by ref/rn_machine; ms per pop as measured above; no allowance for the shared
machine getting busier):

''' + est + '''

One closed theorem per p needs that p in ONE session; with K sessions there are K theorems per p that chain by
identical stack literals (section 8).  Today the machine cannot hold even one extra 5.2 GB session reliably beside
the NL fleet (TB was stopped twice by the memory guard at 19-25 GB available).'''
s = open(T + '/RUNS.md').read()
for key, txt in (('@VALIDATION@', val), ('@COST@', cost)):
    if key in s:
        s = s.replace(key, '<!-- ' + key[1:-1] + ' begin -->\n' + txt + '\n<!-- ' + key[1:-1] + ' end -->')
    else:
        k = key[1:-1]
        s = re.sub('<!-- %s begin -->.*?<!-- %s end -->' % (k, k), lambda m: '<!-- %s begin -->\n%s\n<!-- %s end -->' % (k, txt, k), s, flags=re.S)
open(T + '/RUNS.md.new', 'w').write(s)
os.replace(T + '/RUNS.md.new', T + '/RUNS.md')
print('filled', len(s))
