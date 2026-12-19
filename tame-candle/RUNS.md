# RUNS.md: chunked, resumable, reference-checked kernel runs of the tame-graph machine

Written 2026-12-19 (the agent for "make the big runs executable"); work area /project/flyspeck-candle-tame, files with
the prefix rn_.  NOTES.md has the proof design; this file is about RUNNING c_run2 for p = 1, 2, 3.
Everything marked PROVED is a Candle theorem with 0 hypotheses and `length (axioms()) = 3`; everything marked
MEASURED is a timing or a count from the session log or the C reference; ESTIMATE is arithmetic on those.

## 0. Status in one screen

- The chunked path WORKS END TO END for p = 0: `|- covered (garch tri_archive) 0 (Seed 0)` (0 hypotheses, 3 axioms)
  was assembled twice from chunks (4 chunks of 2^17 pops; 37 chunks of 2^14 with stack cuts), with the kernel's pop
  counter, hints, stack size, top segment and segment count equal to the C reference after every chunk.  Partial
  theorem at a frontier, a subtree part and a time slice started from a reference stack: also done for p = 0.
- p = 1: validated prefix = chunks 1..109 = 6287681 pops of 238,745,781 (2.63%), 3413 hints: the kernel's five
  numbers equal the C reference's after 109 of 109 chunks (0.593 ms per pop in Kernel.compute).
  The run was resumed from a checkpoint by the driver twice (after a stop on purpose at chunk 5; after the
  memory guard had killed the session, from chunk 9).
  Partial theorem `ALL (covered (garch quad_archive) 1) <stack> ==> covered (garch quad_archive) 1 (Seed 1)`
  (0 hypotheses, 3 axioms; `!rn_thm_p1run` in the session) assembled
  after chunk 9 (502412 pops, 239 graphs) and after chunk 109 (6287681 pops, 334 graphs).  
  Kernel stack against the reference stack: after 6287681 pops (334 graphs) IDENTICAL.  
  Not finished: `bin/rn_drive.py run p1run --ckpt-seconds 1500 --ckpt-end` goes on from checkpoint trun_p1run_end109 (chunk 109).
- What killed the first attempt: heap exhaustion by KEPT TERMS, not by the computation (section 1).
- Cost (MEASURED): 0.59 ms per pop inside Kernel.compute over the 6.29 million pops of p = 1 (0.79 for p = 0, 0.56 /
  0.60 on the first chunks of p = 2 / 3), 1-2% on top for everything else with chunks of 2^16-2^17 pops, 46 s per
  checkpoint.  ESTIMATE at 0.55-0.75 ms per pop, one session: p = 1 36-50 h, p = 3 162-221 h, p = 2 399-544 h;
  divided by K with K sessions on time slices (sections 7, 8).  The 4 GB heap is enough.
- The memory of the machine was the limit today: session TB was stopped by the guard at 13:06 and at 14:37 UTC
  (available memory 25 GB / 19 GB) and the p = 1 run stood still from 14:37 to 14:49 UTC until memory came back
  (the driver then restored the last checkpoint and went on).
- Checkpoint to start from: `trun_base3` (section 4).  Session TB is stopped.


## 1. What killed the first p = 1 attempt (MEASURED, reproduced)

The session did not die of the computation but of what the ML side kept around it.

- Heap: `CML_HEAP_SIZE=4096` is two 2 GB semispaces (copying collector), so about 2 GB of LIVE data.  The tproof6
  session dies when 1,800-1,900 MB of ballast (ML int lists, 24 bytes per cell) are added (proof/rn_mem1.ml: last
  line `ballast_mb=1800`, then "Program exited with nonzero exit code").  So tproof6 itself holds about 0.15 GB and
  the HEADROOM is about 1.85 GB.  (The runtime prints this one line for heap and for stack exhaustion alike; ballast
  is pure heap data, so this limit is the heap's.)
- One monolithic call = all 29,318 hints + 1,253 archive graphs + the state in one term: 3.73 million Comb nodes.
  Built by the ML driver it costs at most 300 MB (rn_mem2.ml: with it, and a 344-graph run state, 1,600 MB of
  ballast still fit).  The RESULT term of Kernel.compute is far fatter.  With the theorem of ONE monolithic call
  kept (input + output, 7.6 million Comb nodes) only 900 MB of ballast fit (rn_mem3.ml), i.e. the kept theorem
  costs about 0.9 GB: 150-200 bytes per Comb node of the output against 24 for a node whose leaves are shared.
  (My reading, not verified in the kernel source: cv2term builds a fresh constant with its type at every node.)
- The first attempt (run2b.ml) made two calls and kept the last theorem in `tg_last2`.  During the second call
  (d = 16) the session held: the first theorem (0.9 GB), the new input (0.15-0.3 GB), compute's own copies of the
  input, and at the end the new result (0.75 GB): more than the 1.85 GB.  Reproduced in session TB with
  proof/rn_mono1.ml (same sizes: 40 real hints + 29,278 dummy hints): d = 12 passes (stack 554, as in the first
  attempt), d = 16 dies 92 s into the kernel call.  The SAME d = 16 call in a fresh session (nothing kept from a
  previous call) passes in 48.6 s: `stack=418 hints_left=29313 ok=1 visited=65536` (= the reference).
- The 57 s of the first 4,096 pops were not the kernel either: 53 s were the ML construction of the 3.73-million-node
  input term (`tg_state` / `mk_small_numeral`), 5.5 s the Kernel.compute call (rn_mono1.ml, RNMONO lines).
- Kernel.compute's clock (1,000,000,000 in the source I read, candle/prover/compute/computeScript.sml in a worktree
  under /project; not checked against the deployed binary) is passed DOWN the call chain, it does not count the
  work, so it does not limit the size of a chunk (p = 0 ran 2^20 steps in one call).

Consequences built into the chunked path: a chunk's input holds only the top of the stack, the hints of that chunk
and (optionally) the archive graphs these hints point to; nothing of a call is kept except the result stack, and that
is rebuilt with shared leaves (`rn_shared`: 48 bytes per list element instead of several hundred).  With that the
whole run state is a few MB to a few hundred MB (section 7) and the 4 GB heap is enough for all p.  No bigger
session was built.

## 2. The chunk protocol

State of the machine: (stack, hints, ok, pop counter).  inv3 (layb12.ml) only concerns the stack and ok, so:

1. ONE CHUNK = one `Kernel.compute` call of `c_run2 fuel (W, hints_k, 1, c) sizes arch` with 2^d steps, where W is the
   TOP SEGMENT of the stack as a cval term, hints_k exactly the hints the reference says this chunk consumes, c the
   pop counter so far.  Result `(W', h', 1, c')`.  The chunk theorem (RN_CHUNK_GEN below) is
   `cvall (\g. T) W' /\ (cvall COV W' ==> cvall COV W)` with COV = `covered (garch ARCH) p` and
   `cvall P s <=> ?stk. en_list rn_eng stk = s /\ ALL P stk` (s encodes a list of graphs that all satisfy P).
   The stack is NEVER decoded between chunks: the chain lives on the cval terms; well-formedness
   (`cvall (\g. T)`) is carried forward, coverage backward.
2. SEGMENTS.  The machine only touches the top of its stack, and the stack gets long (maximum 748 / 3,514 / 10,807
   entries for p = 1 / 2 / 3, MEASURED by ref/rn_machine).  After a chunk, a top segment of more than LIMIT entries is
   CUT: its top M entries become a segment of their own (RN_SPLIT_STEP: `cvall P seg <=> cvall P top /\ cvall P rest`,
   built once per M with variables and instantiated).  The next call gets only that top segment.  If a segment is
   used up before the fuel, the machine idles (idle steps are almost free) and the next chunk continues with the
   segment below.  The ML state is a list of FRAMES (segment, its well-formedness theorem, an "up" theorem
   `E seg ==> G` or a pending pair for a segment below a cut); every kernel inference of a chunk involves only the
   top segment: no hypotheses, no whole-stack term (rn_driver.ml, header comment).
3. HINTS per chunk come from the driver (Python reads proof/hints<p>.ml once; nothing of it is loaded into the
   session).  A wrong count cannot produce a wrong theorem: too few hints -> the machine stops with ok = 0 and the
   chunk fails; too many -> they come back in h' and the comparison with the reference fails.
4. ARCHIVE.  Plain mode: the archive constant's encoding is an input of every call (0.55 s per call for the 1,253
   Quad graphs, MEASURED; ESTIMATE 7 s for the 16,080 Pent graphs).  SUB-ARCHIVE mode (rn_sub.ml, `rn_sub_on`): the
   call gets only the archive graphs its hints point to, re-indexed; the statement stays about the whole archive
   (RN_RUN2_SUB: `(!y. MEM y arch ==> MEM y big) ==> inv3 p big ..`); one `MEM g_k ARCH` theorem and one encoding
   theorem per archive graph are made once (50 s for Quad).  Both modes give chunk theorems of the same form, so a run
   can switch at any chunk.
5. REFERENCE CHECK after EVERY chunk.  ref/rn_machine.c (tame_enum3.c + a main that simulates the machine itself: the
   stack holds every generated child) prints for the same (p, d, LIMIT, M) one line per chunk: pops, hints consumed,
   stack entries, entries of the top segment, number of segments.  The driver compares the kernel's five numbers
   with that line and stops at the first difference.  (The kernel prints them itself: line RNCHUNK.)
6. END.  When the last segment is used up the "up" theorem is `|- cvall COV s0`, and with the encoding of the start
   stack (CVALL_ENC) `|- ALL COV [start graphs]`; for a seed run `|- covered (garch ARCH) p (Seed p)`.
   A run stopped earlier gives the PARTIAL theorem `ALL COV <whole stack now> ==> covered (garch ARCH) p (Seed p)`
   (rn_partial_seed + rn_partial_whole; here the stack is decoded once, 34 ms per graph).
7. RESUME.  The chain exists only inside the session, so progress = a DMTCP checkpoint of the session
   (`ckpt/trun_<RUN>_<chunk>`, 45-50 s, 0.7-0.8 GB on disk) every --ckpt-seconds / --ckpt-every chunks plus
   runs/rn/<RUN>/state.json.  After a death the driver restores the last checkpoint, asks the SESSION for its chunk
   number and pop counter, checks them against the reference table and goes on; the chunks after the checkpoint are
   redone.
8. RUN FUNCTION AS A PARAMETER.  `rn_runfn := (c-constant, x-constant, refinement thm, invariant thm)`, default
   `(c_run2, x_run2, r_run2, RUN2_INV)`; RN_CHUNK_GEN is stated for any crun / xrun with theorems of these two
   shapes; the code equations are `!tg_eqs` at every call.  For a faster step function proved equal to x_run2 (as
   X_RUN3 of layb13.ml): `rn_runfn := (`c_run3`, `x_run3`, r_run3, REWRITE_RULE[GSYM X_RUN3] RUN2_INV)` before
   `rn_init`; for sub-archive mode also `rn_sub_inv := REWRITE_RULE[GSYM X_RUN3] RN_RUN2_SUB`.  (Not exercised:
   c_run3 is not in checkpoint tproof6.)

## 3. New lemmas (all PROVED; proof/rn_lemmas.ml, proof/rn_sub.ml)

    rn_eng   = the encoder of the type graph (definition)
    cvall    |- cvall P s <=> ?stk. en_list rn_eng stk = s /\ ALL P stk                       (definition)
    RN_ENG_INJ       |- !x y. rn_eng x = rn_eng y <=> x = y
    CVALL_NIL        |- !P. cvall P (Cexp_num 0)
    CVALL_ENC        |- !P stk. cvall P (en_list rn_eng stk) <=> ALL P stk
    CVALL_CONS       |- !P g r. cvall P (Cexp_pair g r) <=> cvall P (Cexp_pair g (Cexp_num 0)) /\ cvall P r
    RN_SPLIT_STEP    |- !P g A R B. (cvall P B <=> cvall P A /\ cvall P R)
                                    ==> (cvall P (Cexp_pair g B) <=> cvall P (Cexp_pair g A) /\ cvall P R)
    RN_CHUNK_GEN     |- !crun xrun.
                          (!fuel st szs arch. crun (enc fuel) (enc st) (enc szs) (enc arch) = enc (xrun fuel st szs arch)) /\
                          (!p. p <= 3 ==> !fuel st arch. inv3 p arch st (xrun fuel st (upt 3 (SUC (maxGon p))) arch))
                          ==> !p fuel hs arch W c W' h' c'.
                                p <= 3 ==> cvall (\g. T) W
                                ==> crun (enc fuel) (Cexp_pair W (Cexp_pair (enc hs) (Cexp_pair (Cexp_num 1) (Cexp_num c))))
                                         (enc (upt 3 (SUC (maxGon p)))) (enc arch)
                                    = Cexp_pair W' (Cexp_pair h' (Cexp_pair (Cexp_num 1) c'))
                                ==> cvall (\g. T) W' /\
                                    (cvall (covered (garch arch) p) W' ==> cvall (covered (garch arch) p) W)
                     (enc = the encoders of r_run2, written out in the file)
    RN_STEP2_SUB     |- !p st arch big. p <= 3 /\ (!y. MEM y arch ==> MEM y big)
                                        ==> inv3 p big st (x_step2 st (upt 3 (SUC (maxGon p))) arch)
    RN_RUN2_SUB      |- !p arch big. p <= 3 /\ (!y. MEM y arch ==> MEM y big)
                                     ==> !fuel st. inv3 p big st (x_run2 fuel st (upt 3 (SUC (maxGon p))) arch)
    RN_CHUNK_SUB_GEN   as RN_CHUNK_GEN with the extra antecedent (!y. MEM y arch ==> MEM y big) and the conclusion about
                       covered (garch big) p; its second hypothesis has the shape of RN_RUN2_SUB
    rn_subl          |- rn_subl a b <=> !y. MEM y a ==> MEM y b                               (definition)
    RN_SUBL_NIL / RN_SUBL_CONS / RN_SUBL_PEEL / RN_SUBL_EQ    the obvious rules for concrete lists
The archive monotonicity asked for in NOTES.md is RN_RUN2_SUB (taken at the level of the invariant).
Derived rules in ML (rn_driver.ml): rn_chunk, rn_split, rn_final, rn_partial, rn_partial_seed, rn_partial_whole.

## 4. Files, load order, checkpoints

    proof/rn_lemmas.ml     cvall, the chunk and cut lemmas                                   (2 s)
    proof/rn_driver.ml     ML state and rules of a run (rn_init_seed, rn_chunk, rn_final, ...)   (3 s)
    proof/rn_frontier.ml   stacks and archives as ML data / strings (rn_print_frontier, rn_init_strs, rn_def_arch)
    proof/rn_sub.ml        sub-archive lemmas and `rn_sub_on`
    proof/rn_arch1.ml      Quad archive: tg_arch_p1, constant quad_archive, !rn_quad_def, !rn_arch_enc_p1
                           (list literals: 335 s in the REPL + 15 s for the encoding theorem; proof/rn_arch1s.ml is
                           the same as string data, made by bin/rn_mkarch.py: see 9)
    proof/rn_arch3s.ml     Hex archive as strings (bin/rn_mkarch.py): hex_archive, !rn_hex_def, !rn_arch_enc_p3 (58 s)
    proof/rn_arch2s.ml     Pent archive as strings: pent_archive, !rn_pent_def, !rn_arch_enc_p2 (never loaded yet)
    proof/rn_hints2.ml, rn_hints3.ml   outputs of ref/mkhints.py for p = 2, 3 (read by the driver only; hints of
                           p = 0, 1: proof/hints0.ml, hints1.ml)
    proof/rn_setup_p0.ml   rn_arch_enc_p0 for tri_archive
    proof/rn_mono1.ml, rn_mem1.ml, rn_mem2.ml, rn_mem3.ml, rn_meas1.ml    the experiments of sections 1 and 7
    ref/rn_machine.c       reference: chunk tables, stack dumps, subtree sizes (gcc -O2 -o rn_machine rn_machine.c)
    bin/rn_drive.py        driver (new / run / restore / frontier / final / status)
    bin/rn_estimate.py     the estimate tables of section 7
    runs/rn/fill_runs_md.py   refills sections 6 and 7 of this file from the runs' rows
    bin/rn_report.py       agreement table + cost figures of a run from its progress.tsv
    bin/rn_split_plan.py   subtree-balanced cut of a frontier
    bin/rn_mkarch.py       archive part of a hints file -> string data file
    bin/rn_addrow.py       adds to progress.tsv a chunk the session finished after its driver was killed
    runs/rn/               run directories (config, state, progress, logs), reference tables (*.tab), slice plans
                           (p1k4_*, p3k8_*, p2k16_*), stack dumps, the scripts of today's end game (p1_end.sh,
                           p1_finish.sh, tests_final.sh), scratch/ (probe and partial-reload files, not needed)

Load order from tproof6:  rn_lemmas.ml, rn_driver.ml, rn_frontier.ml, rn_sub.ml, rn_setup_p0.ml, rn_arch1.ml
(or rn_arch1s.ml, the string form: that file itself was not loaded in a session, its twin rn_arch3s.ml was).
This exact sequence from tproof6 was not replayed in one go: the checkpoints were built in stages (base0: lemmas +
first driver; base1: + frontier, arch1; base2: + sub; base3: final driver / frontier / sub reloaded, arch3s), every
file in its final text was loaded without error in the last stage or before.
NEVER reload rn_driver.ml in a session that holds a run: it re-creates the refs (the run is lost; restore the run's
checkpoint).  A top-level `let x = <theorem with an archive or a stack>` prints megabytes: keep such values in refs.

Checkpoints (nlwork/ckpt):
    trun_base2     tproof6 + rn_lemmas, rn_driver, rn_frontier, rn_sub (versions of 14:20 UTC), rn_setup_p0, rn_arch1
                   (Quad archive).  The runs p1run, p0sl1, p3h name it as their base: keep it.
    trun_base3     trun_base2 + the final rn_driver.ml / rn_frontier.ml / rn_sub.ml + proof/rn_arch3s.ml (hex_archive,
                   !rn_hex_def, !rn_arch_enc_p3): THE BASE FOR NEW RUNS, no --load needed.  (It also holds the state
                   of the last test run and its sub-archive tables for Hex: harmless, rn_init / rn_sub_on reset them.)
    trun_p1run_end109   THE FINAL CHECKPOINT OF THE p = 1 RUN: after chunk 109 (6,287,681 pops), the partial theorem
                   bound to `rn_thm_p1run`; `bin/rn_drive.py run p1run` resumes here
    older checkpoints of the p = 1 run, can be deleted: trun_p1run_34 trun_p1run_5 trun_p1run_60 trun_p1run_87 trun_p1run_9 trun_p1run_thm9
    (trun_base0, trun_base1: earlier stages; trun_p1_5: a first p = 1 test.  They can be deleted.)

## 5. The driver

    cd /project/flyspeck-candle-tame
    # create a run: reference table + config (p = 1, chunks of 2^16, cut above 256 entries, top 128)
    bin/rn_drive.py new p1run --p 1 --d 16 --limit 256 --m 128 --hints proof/hints1.ml --base trun_base3 \
        --init "rn_init_seed 1 (!rn_arch_enc_p1);; rn_sub_on (!rn_quad_def);;" [--table FILE | --table-chunks N]
    #   (--load a.ml,b.ml: files sent after a restore from the BASE checkpoint, before --init.  p1run itself was
    #    created with --base trun_base2 and no --load, i.e. with the driver files of 14:20 UTC; the later changes
    #    (stack cut at init for start stacks above LIMIT, rn_def_arch) do not concern a seed run.)
    # start or resume (the same command): restores the session if it is not alive, checks every chunk
    bin/rn_drive.py run p1run --ckpt-seconds 1500 --ckpt-end [--until HH:MM] [--max-chunks N]
    bin/rn_drive.py final p1run       # result theorem (finished) or partial theorem (not finished), bound in the session
    bin/rn_drive.py frontier p1run    # dump of the stack + comparison with the C reference's stack at that pop count
    bin/rn_report.py p1run 10         # agreement table and cost figures

Without --table the full table is computed by ref/rn_machine (p = 1: 4 minutes; p = 3: 20; p = 2: 45).
The run directory runs/rn/<RUN>/ holds config.json, state.json, progress.tsv (one row per chunk), drive.log, the files
last sent.  The session is `TB` unless --session says otherwise (one session per run; live.sh as always).
`run --reinit` starts the run again from scratch in a live session, `--reload` also sends the load files again.
The driver refuses to start a session below 23 GB available memory and pauses a run below 22.5 GB.
Old checkpoints of a run are not deleted by the driver (it prints their names).

## 6. Validation

<!-- VALIDATION begin -->
### p = 0, complete, through the chunked path (PROVED)

Two seed runs in session TB (p0d17, p0w), each ends with the theorem that proof/final2.ml produces:

    |- covered (garch tri_archive) 0 (Seed 0)          hyps=0 axioms=3      (RNFINAL lines of the session log)

- run p0d17: chunks of 2^17 pops, no cut, plain archive mode.  After chunk 1 the partial theorem
  `ALL COV <79 graphs> ==> covered (garch tri_archive) 0 (Seed 0)` (antecedents=1 hyps=0) and the stack dump were
  taken; then the run went on to the end.

| chunk | pops (kernel) | pops (C) | hints used (C) | stack k / C | top segment k / C | segments k / C | compute s | chunk s |
|---|---|---|---|---|---|---|---|---|
| 1 | 131072 | 131072 | 1 | 79 / 79 | 79 / 79 | 1 / 1 | 86.0 | 86.1 |
| 2 | 262144 | 262144 | 142 | 49 / 49 | 49 / 49 | 1 / 1 | 111.1 | 111.3 |
| 3 | 393216 | 393216 | 430 | 43 / 43 | 43 / 43 | 1 / 1 | 112.8 | 113.1 |
| 4 | 488424 | 488424 | 501 | 0 / 0 | 0 / 0 | 1 / 1 | 75.0 | 75.1 |

chunks 4 (numbers 1..4), all values equal to the reference in 4 of them; pops 488424, hints consumed 501
Kernel.compute time 385 s, chunk time (hint encoding + compute + chain) 386 s: 0.788 ms per pop in compute, 0.789 ms per pop per chunk; overhead outside compute 0.2%
full chunks (2^17 pops): 3, mean compute 103.3 s

- run p0w: chunks of 2^14 pops, cut above 64 entries (top 32): 37 chunks, 9 of them ended early on a used-up
  segment.
  chunks 37 (numbers 1..37), all values equal to the reference in 37 of them; pops 488424, hints consumed 501
  Kernel.compute time 434 s, chunk time (hint encoding + compute + chain) 438 s: 0.888 ms per pop in compute, 0.897 ms per pop per chunk; overhead outside compute 1.0%
  full chunks (2^14 pops): 28, mean compute 14.6 s
- run p0part1 (subtree part): the entries 64..74 of the stack after 131,072 pops, as their own run:
  3 chunks, 37,949 pops, 29 hints (those after the first 122 of the list), all equal to the reference;
  `|- ALL (covered (garch tri_archive) 0) [11 graphs]`.
- run p0slice (time slice, sub-archive mode): start = the C reference's stack after 131,072 pops (79 graphs, sent as
  strings), one chunk of 2^17 pops with 141 hints: pops, stack 49 equal to the reference; the kernel's stack is
  IDENTICAL (text of all 49 graphs) to the reference's stack after 262,144 pops; partial theorem
  `ALL COV S(262144) ==> ALL COV S(131072)`, antecedents=1 hyps=0 axioms=3.
- run p0sl1 (time slice with cuts, final files, sub-archive mode): slice 1 of 3 of `rn_machine 0 slices 14 64 32 3`:
  start = the reference stack after 177,235 pops (72 graphs > LIMIT 64: cut at init), 12 chunks to its end.

| chunk | pops (kernel) | pops (C) | hints used (C) | stack k / C | top segment k / C | segments k / C | compute s | chunk s |
|---|---|---|---|---|---|---|---|---|
| 1 | 5729 | 5729 | 4 | 40 / 40 | 0 / 0 | 2 / 2 | 7.4 | 7.5 |
| 12 | 171609 | 171609 | 205 | 57 / 57 | 57 / 57 | 1 / 1 | 15.4 | 15.6 |

chunks 12 (numbers 1..12), all values equal to the reference in 12 of them; pops 171609, hints consumed 205
Kernel.compute time 170 s, chunk time (hint encoding + compute + chain) 172 s: 0.989 ms per pop in compute, 1.002 ms per pop per chunk; overhead outside compute 1.3%
full chunks (2^14 pops): 10, mean compute 16.0 s


### p = 1, prefix (kernel values against the C reference at every chunk boundary)

Run p1run: chunks of 2^16 pops, cut above 256 entries (top 128), sub-archive mode, Quad archive (constant
quad_archive, 1,253 graphs).  The session was stopped on purpose after chunk 5 and the run resumed from checkpoint
trun_p1run_5 by the same driver command (chunks 6.. are after the restore); the memory guard killed the session
during a test after chunk 9, the run went on from checkpoint trun_p1run_9 twelve minutes later.  Rows 9 and 109: the
driver had been stopped by hand while the chunk was in flight; the kernel's values were taken from the session log
(RNCHUNK line) and compared with the reference in the same way.  One row in five is shown; all rows are in
runs/rn/p1run/progress.tsv, the reference in runs/rn/p1_d16_w256.tab (`bin/rn_report.py p1run` prints both).

| chunk | pops (kernel) | pops (C) | hints used (C) | stack k / C | top segment k / C | segments k / C | compute s | chunk s |
|---|---|---|---|---|---|---|---|---|
| 1 | 65536 | 65536 | 5 | 418 / 418 | 418 / 418 | 1 / 1 | 43.2 | 43.8 |
| 5 | 240268 | 240268 | 15 | 344 / 344 | 0 / 0 | 3 / 3 | 10.4 | 10.9 |
| 10 | 567948 | 567948 | 108 | 359 / 359 | 197 / 197 | 2 / 2 | 49.6 | 50.2 |
| 15 | 836298 | 836298 | 196 | 268 / 268 | 67 / 67 | 2 / 2 | 50.4 | 51.2 |
| 20 | 1027036 | 1027036 | 244 | 210 / 210 | 210 / 210 | 1 / 1 | 46.2 | 46.7 |
| 25 | 1292558 | 1292558 | 306 | 159 / 159 | 0 / 0 | 2 / 2 | 1.8 | 1.9 |
| 30 | 1620238 | 1620238 | 343 | 86 / 86 | 86 / 86 | 1 / 1 | 15.3 | 15.4 |
| 35 | 1947607 | 1947607 | 451 | 519 / 519 | 519 / 519 | 1 / 1 | 34.7 | 35.9 |
| 40 | 2178211 | 2178211 | 691 | 344 / 344 | 0 / 0 | 3 / 3 | 38.5 | 38.8 |
| 45 | 2478394 | 2478394 | 879 | 357 / 357 | 222 / 222 | 2 / 2 | 45.1 | 45.5 |
| 50 | 2714380 | 2714380 | 1249 | 304 / 304 | 0 / 0 | 3 / 3 | 20.9 | 21.4 |
| 55 | 3042060 | 3042060 | 1516 | 492 / 492 | 357 / 357 | 2 / 2 | 29.6 | 30.5 |
| 60 | 3299873 | 3299873 | 1688 | 302 / 302 | 167 / 167 | 2 / 2 | 37.4 | 38.4 |
| 65 | 3572250 | 3572250 | 1771 | 364 / 364 | 229 / 229 | 2 / 2 | 36.3 | 37.0 |
| 70 | 3899930 | 3899930 | 1859 | 422 / 422 | 287 / 287 | 2 / 2 | 26.1 | 26.8 |
| 75 | 4177485 | 4177485 | 2361 | 293 / 293 | 158 / 158 | 2 / 2 | 38.4 | 39.3 |
| 80 | 4505165 | 4505165 | 2578 | 393 / 393 | 258 / 258 | 2 / 2 | 31.9 | 32.8 |
| 85 | 4785620 | 4785620 | 2780 | 237 / 237 | 102 / 102 | 2 / 2 | 37.1 | 37.5 |
| 90 | 5113300 | 5113300 | 2931 | 317 / 317 | 182 / 182 | 2 / 2 | 28.8 | 29.5 |
| 95 | 5440980 | 5440980 | 3084 | 239 / 239 | 104 / 104 | 2 / 2 | 25.1 | 25.5 |
| 100 | 5757459 | 5757459 | 3165 | 288 / 288 | 153 / 153 | 2 / 2 | 32.3 | 32.9 |
| 105 | 6085139 | 6085139 | 3199 | 442 / 442 | 307 / 307 | 2 / 2 | 28.8 | 29.7 |
| 109 | 6287681 | 6287681 | 3413 | 334 / 334 | 199 / 199 | 2 / 2 | 28.1 | 28.8 |

chunks 109 (numbers 1..109), all values equal to the reference in 109 of them; pops 6287681, hints consumed 3413
Kernel.compute time 3729 s, chunk time (hint encoding + compute + chain) 3799 s: 0.593 ms per pop in compute, 0.604 ms per pop per chunk; overhead outside compute 1.8%
full chunks (2^16 pops): 88, mean compute 38.4 s

Events of run p1run (from runs/rn/p1run/drive.log):

- 2026-12-19T14:31:41Z session restored from checkpoint trun_p1run_5
- 2026-12-19T14:49:27Z session restored from checkpoint trun_p1run_9
- after chunk 9 (502412 pops): partial theorem `ALL COV <239 graphs> ==> covered (garch quad_archive) 1 (Seed 1)`, antecedents=1 hyps=0 axioms=3 (PROVED, bound in the session)
- after chunk 109 (6287681 pops): partial theorem `ALL COV <334 graphs> ==> covered (garch quad_archive) 1 (Seed 1)`, antecedents=1 hyps=0 axioms=3 (PROVED, bound in the session)
- stack comparison: reference stack after 6287681 pops: 334 graphs; the kernel stack is IDENTICAL to its top 334 entries


### p = 2, 3: first chunks only (timing; no hints needed there, statement about tri_archive, of no use)

| chunk | pops (kernel) | pops (C) | hints used (C) | stack k / C | top segment k / C | segments k / C | compute s | chunk s |
|---|---|---|---|---|---|---|---|---|
| 1 | 16384 | 16384 | 0 | 847 / 847 | 847 / 847 | 1 / 1 | 10.5 | 12.5 |
| 2 | 32186 | 32186 | 0 | 719 / 719 | 0 / 0 | 2 / 2 | 7.5 | 8.8 |
| 3 | 48570 | 48570 | 0 | 873 / 873 | 282 / 282 | 2 / 2 | 8.8 | 9.8 |
| 4 | 51827 | 51827 | 0 | 745 / 745 | 0 / 0 | 3 / 3 | 2.0 | 2.6 |

chunks 4 (numbers 1..4), all values equal to the reference in 4 of them; pops 51827, hints consumed 0
Kernel.compute time 29 s, chunk time (hint encoding + compute + chain) 34 s: 0.556 ms per pop in compute, 0.649 ms per pop per chunk; overhead outside compute 14.4%
full chunks (2^14 pops): 2, mean compute 9.7 s

p = 3 (tri_archive, no hints): chunk 1 (2^14 pops): pops 16384, stack 1799 = the reference; 8.85 s in Kernel.compute
(0.54 ms per pop).  The session was then stopped by the memory guard (available memory 19 GB, 14:37:51 UTC).

### p = 3, first chunks with real hints (proof/rn_hints3.ml) and the Hex archive loaded as strings (proof/rn_arch3s.ml)

| chunk | pops (kernel) | pops (C) | hints used (C) | stack k / C | top segment k / C | segments k / C | compute s | chunk s |
|---|---|---|---|---|---|---|---|---|
| 1 | 16384 | 16384 | 0 | 1799 / 1799 | 1799 / 1799 | 1 / 1 | 9.6 | 12.3 |
| 2 | 32768 | 32768 | 0 | 1789 / 1789 | 118 / 118 | 2 / 2 | 10.2 | 10.7 |
| 3 | 49152 | 49152 | 0 | 1779 / 1779 | 108 / 108 | 2 / 2 | 9.3 | 9.7 |
| 4 | 65536 | 65536 | 0 | 1812 / 1812 | 141 / 141 | 2 / 2 | 10.6 | 11.0 |
| 5 | 81920 | 81920 | 2 | 1791 / 1791 | 120 / 120 | 2 / 2 | 10.2 | 10.7 |
| 6 | 98304 | 98304 | 4 | 1805 / 1805 | 134 / 134 | 2 / 2 | 9.6 | 10.1 |
| 7 | 114688 | 114688 | 6 | 1775 / 1775 | 104 / 104 | 2 / 2 | 10.9 | 11.3 |
| 8 | 131072 | 131072 | 6 | 1780 / 1780 | 109 / 109 | 2 / 2 | 9.1 | 9.3 |
| 9 | 147456 | 147456 | 8 | 1799 / 1799 | 128 / 128 | 2 / 2 | 9.3 | 9.7 |
| 10 | 163840 | 163840 | 13 | 1785 / 1785 | 114 / 114 | 2 / 2 | 9.8 | 10.0 |

chunks 10 (numbers 1..10), all values equal to the reference in 10 of them; pops 163840, hints consumed 13
Kernel.compute time 98 s, chunk time (hint encoding + compute + chain) 105 s: 0.601 ms per pop in compute, 0.639 ms per pop per chunk; overhead outside compute 6.0%
full chunks (2^14 pops): 10, mean compute 9.8 s

Events of run p0sl1:

- 2026-12-19T15:55:38Z session restored from checkpoint trun_base2
- stack comparison: reference stack after 348844 pops: 57 graphs; the kernel stack is IDENTICAL to its top 57 entries
- after chunk 12 (171609 pops): partial theorem `ALL COV <57 graphs> ==> ALL COV <the 72 start graphs>`, antecedents=1 hyps=0 axioms=3 (PROVED, bound in the session)

Events of run p3h:

- stack comparison: reference stack after 163840 pops: 1785 graphs; the kernel stack is IDENTICAL to its top 1785 entries


<!-- VALIDATION end -->

## 7. Cost model

<!-- COST begin -->
All times are session-clock differences of log lines (MEASURED), on the shared machine (load 13-15 of 112 cores,
two C reference jobs beside the session).  The same 4,096 pops took 1.7 s right after a restore and 2.3-2.5 s later
or with 200-600 MB of ballast, so read every figure as +-30%.

Per pop (Kernel.compute only):
- p = 0: 0.79 ms (the whole run, 488,424 pops; 0.89 ms in the run with 2^14 chunks while two C jobs ran).
- p = 1: 0.593 ms per pop in compute over the prefix of section 6 (its last lines); single chunks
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

| p | pops of the machine | hints (final tame graphs) | max stack entries | one session at 0.55 ms/pop | one session at 0.75 ms/pop | one session at 0.90 ms/pop |
|---|---|---|---|---|---|---|
| 0 | 488424 | 501 | 98 | 0.1 h (0.0 d) | 0.1 h (0.0 d) | 0.1 h (0.0 d) |
| 1 | 238745781 | 29318 | 748 | 36.5 h (1.5 d) | 49.7 h (2.1 d) | 59.7 h (2.5 d) |
| 2 | 2612584165 | 302410 | 3514 | 399.1 h (16.6 d) | 544.3 h (22.7 d) | 653.1 h (27.2 d) |
| 3 | 1061388896 | 29740 | 10807 | 162.2 h (6.8 d) | 221.1 h (9.2 d) | 265.3 h (11.1 d) |
| all | 3913207266 | 361969 | | 598 h (24.9 d) | 815 h (34.0 d) | 978 h (40.8 d) |

| K sessions (time slices, 0.75 ms/pop) | p = 1 | p = 3 | p = 2 | all p, K sessions busy throughout | memory (5.2 GB RSS each) |
|---|---|---|---|---|---|
| 1 | 49.7 h | 221.1 h | 544.3 h | 815 h |  5.2 GB |
| 2 | 24.9 h | 110.6 h | 272.1 h | 408 h |  10.4 GB |
| 4 | 12.4 h | 55.3 h | 136.1 h | 204 h |  20.8 GB |
| 8 | 6.2 h | 27.6 h | 68.0 h | 102 h |  41.6 GB |
| 16 | 3.1 h | 13.8 h | 34.0 h | 51 h |  83.2 GB |
| 32 | 1.6 h | 6.9 h | 17.0 h | 25 h |  166.4 GB |

One closed theorem per p needs that p in ONE session; with K sessions there are K theorems per p that chain by
identical stack literals (section 8).  Today the machine cannot hold even one extra 5.2 GB session reliably beside
the NL fleet (TB was stopped twice by the memory guard at 19-25 GB available).
<!-- COST end -->

## 8. Parallel sessions

Two ways to cut the work; both use the same machinery (a session starts from a stack given as data: `--start-file` /
`--frontier` of `rn_drive.py new`), both were run for p = 0 in session TB (section 6: p0slice, p0sl1, p0part1);
no parallel session was launched.

A. TIME SLICES (recommended).  The run is a sequence of pops; slice j (j = 0..K-1) is "the pops N_j + 1 .. N_(j+1)",
   N_0 = 0.  A session for slice j starts from the WHOLE stack S(N_j) and stops after its own C_j chunks; its theorem

       T_j  |- ALL COV S(N_(j+1)) ==> ALL COV S(N_j)        (rn_partial_whole; the last slice: |- ALL COV S(N_(K-1)))

   and T_0: `ALL COV S(N_1) ==> covered (garch ARCH) p (Seed p)`.  The K theorems chain by transitivity because
   the stack literals are identical.  The start stacks come from the C reference (`rn_machine P stack N`, or all
   at once from `rn_machine P slices`): they are DATA, not trusted: a session proves its T_j for whatever start
   stack it is given, and `rn_drive.py frontier` checks at the slice end that the kernel's stack is identical,
   graph by graph, to the reference stack at N_(j+1) (= the next session's start).  MEASURED for p = 0: the reference
   stack after 131,072 pops (79 graphs) and after 262,144 pops (49 graphs) are byte-identical to the kernel's dumps;
   the same for p = 0 after 348,844 pops (57 graphs, end of a slice with cuts), p = 1 after 6,287,681 pops (334
   graphs) and p = 3 after 163,840 pops (1,785 graphs).
   Slices are balanced to within one chunk, whatever the shape of the tree.  Planning, one C pass:

       ref/rn_machine P slices D LIMIT M K TOTAL runs/rn/pP          # pP_s<j>_start.txt, pP_s<j>.tab, j = 0..K-1
       bin/rn_drive.py new pP_s<j> --p P --d D --limit LIMIT --m M --hints proof/hintsP.ml --base trun_base3 \
           --session TP<j> --table runs/rn/pP_s<j>.tab --start-file runs/rn/pP_s<j>_start.txt \
           --init "rn_init_strs P (!rn_arch_enc_pP);; rn_sub_on (!rn_<arch>_def);;"
       bin/rn_drive.py run pP_s<j> --ckpt-seconds 1800 --ckpt-end ; bin/rn_drive.py frontier pP_s<j> ; bin/rn_drive.py final pP_s<j>

   (slice 0 is the seed run: `--init "rn_init_seed P ..."` and no start file.)  Made for p = 1, K = 4, D = 16,
   LIMIT 256, M 128 (runs/rn/p1k4_slices.out, p1k4_s0..3.tab, p1k4_s0..3_start.txt; 4 minutes of C):
   slices of 59,707,492 / 59,696,331 / 59,692,773 / 59,649,185 pops (1,012 / 993 / 997 / 987 chunks; 14,857 /
   5,745 / 5,307 / 3,409 hints), start stacks of 1 / 162 / 317 / 301 graphs.
   Made for p = 3, K = 8, D = 17, LIMIT 256, M 128 (runs/rn/p3k8_slices.out and p3k8_s0..7.*; 18 minutes of C): eight
   slices of 132.46-132.78 million pops (1,252-1,835 chunks), start stacks of 1 / 1,519 / 2,226 / 1,535 / 750 / 688 /
   262 / 528 graphs; hints proof/rn_hints3.ml (ref/mkhints.py on finals3.txt and Hex.ML: 29,740 hints, 2,373 archive
   graphs, all hit), archive proof/rn_arch3s.ml (constant hex_archive, !rn_hex_def, !rn_arch_enc_p3).
   Made for p = 2, K = 16, D = 17, LIMIT 256, M 128 (runs/rn/p2k16_slices.out and p2k16_s0..15.*): slices of 163.15-163.39 million pops
   (1638-2191 chunks), start stacks of 1 / 604 / 1219 / 1329 / 503 / 735 / 897 / 158 / 624 / 531 / 370 / 566 / 683 / 247 / 365 / 119 graphs.
    TOTAL = 238745781 / 2612584165 /
   1061388896 for p = 1 / 2 / 3 (MEASURED by rn_machine, = ref/pops<p>.out for p = 1, 3).  The driver takes the
   session name per run (--session); bin/live.sh must be allowed to run those sessions (5.2 GB RSS each).
B. SUBTREE PARTS.  A prefix session runs N pops; its partial theorem is `ALL COV frontier ==> covered .. (Seed p)`;
   each part = consecutive frontier entries A..B, run to the empty stack in its own session:
   `|- ALL COV [g_A; ..; g_B]`.  `rn_machine P frontier N` gives the subtree size of every entry,
   `bin/rn_split_plan.py P N K` the greedy cut.  The tree is very uneven: p = 1 after 851,367 pops (201 entries):
   one entry holds 30.8% of the rest (73,201,164 pops), four more hold 17.3 / 15.5 / 11.6 / 7.3%; K = 4 gives parts
   of 20.7 / 26.4 / 21.5 / 31.4% (largest 1.26 x the ideal), K = 8 already 2.46 x, K = 16 4.92 x, unless the big
   entries are cut again from their own prefix runs.  Use A unless a part must be re-done alone.

Ready-made commands (nothing of this was launched; base checkpoint trun_base3 has the final files and hex_archive):

    # p = 3, slice j of 8 (j = 1..7; slice 0: rn_init_seed and no --start-file), one session TP<j> each
    bin/rn_drive.py new p3_s$j --p 3 --d 17 --limit 256 --m 128 --hints proof/rn_hints3.ml --base trun_base3 \
        --session TP$j --table runs/rn/p3k8_s$j.tab --start-file runs/rn/p3k8_s${j}_start.txt \
        --init "rn_init_strs 3 (!rn_arch_enc_p3);; rn_sub_on (!rn_hex_def);;"
    bin/rn_drive.py run p3_s$j --ckpt-seconds 1800 --ckpt-end      # the slice ends where its table ends
    bin/rn_drive.py frontier p3_s$j ; bin/rn_drive.py final p3_s$j   # stack = reference?  theorem T_j
    # p = 2: the same with proof/rn_hints2.ml, runs/rn/p2k16_s$j.*, and proof/rn_arch2s.ml added to --load
    #        (or loaded once into a base checkpoint), --init "rn_init_strs 2 (!rn_arch_enc_p2);; rn_sub_on (!rn_pent_def);;"

A slice run stops by itself at the last row of its table (with a checkpoint if --ckpt-end is given).

What a final session can do with the K theorems: nothing but take them as hypotheses (a theorem cannot move
between sessions), exactly as for the NL records; ONE closed theorem needs all pops in one session (section 7).
With sub-archive mode `big` can be the constant of the WHOLE archive (all 19,715 graphs) for every p, so the four
coverage theorems are about the same constant and CLASSIFICATION applies as it stands (not set up: section 9).

## 9. Unfinished, caveats

- p = 1 is NOT finished: section 6 says how far the validated prefix goes.  `bin/rn_drive.py run p1run
  --ckpt-seconds 1500 --ckpt-end` continues it from its last checkpoint to the end; its reference table
  runs/rn/p1_d16_w256.tab is complete (3,991 chunks, 238,745,781 pops, 29,318 hints).
- p = 3: inputs are ready (proof/rn_hints3.ml, proof/rn_arch3s.ml, the 8-slice plan runs/rn/p3k8_*), the run itself
  is not started.  Its first 10 chunks (2^14 pops each, cuts 256/128, sub-archive mode, Hex archive loaded as
  strings) were run with the real hints: 163,840 pops, 13 hints, equal to the reference in 10 of 10 chunks, kernel
  stack identical to the reference stack (section 6, run p3h).
- p = 2: inputs are ready too: proof/rn_hints2.ml (ref/mkhints.py on finals2.txt and Pent.ML: 302,410 hints, 16,080
  archive graphs, all hit; 25 minutes of Python, 1.4 GB), proof/rn_arch2s.ml (constant pent_archive, !rn_pent_def,
  !rn_arch_enc_p2; NOT loaded in any session yet: ESTIMATE from the Hex rates (58 s to load, 177 s for `rn_sub_on`,
  2,373 graphs) 7 minutes to load and 20 minutes for `rn_sub_on`, once per session; load it into a base
  checkpoint).  Nothing of p = 2 with hints was run in the kernel.
  (An archive as list literals, as in a ref/mkhints.py file, costs the REPL 0.27 s per graph: 72 minutes for Pent;
  bin/rn_mkarch.py turns the archive part of such a file into string data.)
- One constant for the whole archive (all four parts) with hint indices offset per p, so that the four coverage
  theorems fit CLASSIFICATION directly: not set up (sub-archive mode makes it cheap: the statement's archive `big`
  is independent of what a call gets; `rn_drive.py new --arch-offset N` adds N to every hint's archive index:
  written, not exercised).
- Encoding theorems of big data use PURE_REWRITE_CONV (rn_enc_conv): 12 ms per archive graph, 34 ms per stack
  graph (Quad; 24 ms Hex, with the definition), 34 ms per stack graph, 3.6 ms per hint.  Fine for chunks; the largest
  start stack of the plans (2,226 graphs, p = 3) takes about 76 s (ESTIMATE).  A structural encoder (instantiate
  P_LIST per cell) would be several times faster; not written.
- Kernel-side cost of the chain grows with the top segment only, but the STACK TERMS all stay in the session
  (48 bytes per list element after sharing, about 30 KB per graph: ESTIMATE 0.3 GB at the p = 3 maximum of 10,807
  entries).  Not measured at that size.  Without cuts (LIMIT = 0) a p = 3 call would convert the whole stack in and
  out at every chunk and its unshared result would be gigabytes: always run p = 2, 3 with a LIMIT.
- The run-function parameter (rn_runfn) was only exercised with c_run2 (c_run3 is not in tproof6).
- The driver does not delete old checkpoints (0.7-0.8 GB each).
- A hint list literal of thousands of hints would cost the REPL 15-20 ms per hint (60 s for 3,005), but no chunk
  needs that: the largest per-chunk hint counts in the reference tables are 205 (p = 1, d = 16 with cuts), 348
  (p = 1, d = 17), 300 (p = 2, d = 17), 138 (p = 3, d = 17 with cuts): 2-3 s.
- Long runs: whether the REPL's memory grows with thousands of sent statements was not measured.  The longest
  session life today had 100 chunks (p = 1, chunks 10..109); its checkpoint images were 0.58 / 0.60 / 0.61 GB after
  chunks 34 / 60 / 87: no visible growth, weak evidence.  A death is survivable (checkpoint + resume), but a checkpoint restores
  the same heap, so a slow leak would have to be met by re-starting a run from a stack dump (a time slice).
- The largest top segment a chunk can produce is not bounded by LIMIT (a chunk starts with at most LIMIT entries and
  may push many children): 740 entries for p = 1 (END line of runs/rn/p1_d16_w256.tab: max_topseg), not tabulated
  for p = 2, 3 with cuts (without cuts the whole stack: 3,514 / 10,807).
