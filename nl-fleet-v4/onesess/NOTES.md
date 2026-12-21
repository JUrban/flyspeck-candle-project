# ONE SESSION FOR ALL OF FLYSPECK: working notes

Started 2026-12-21 06:38 UTC.  User (21 Dec 2026): "start step 1 now, keep p=2 running; ok try to follow the plan so we have
the_kepler_conjecture in one session ASAP".  Background and the facts checked before: ../NOTES.md, last section.

## Goal
ONE Candle session, 3 axioms, that derives `|- the_kepler_conjecture`:
the full-build session (state after build action 295, ckpt/direct295 -> /project/flyspeck-candle-runs/
v415-action295-corrected-ledger-continuation-dev-001) already holds
`|- import_tame_classification /\ the_nonlinear_inequalities ==> the_kepler_conjecture`; the two hypotheses
have to be proved IN THAT SESSION (theorems cannot move between sessions; no parallel parts).

## Plan (the session is called K; everything it has loaded is in onesess/steps/)
1. NL checker into K.
   A. onesess/steps/a_prep.ml: prep.hl, break_case_type/log/exec.hl by #flyspeck_needs (as action 296 loads them).
   B. onesess/steps/b_run.sh K: Solovyev's formal_ineqs + compute.ml, replayed from the previous worker's fragment
      setups v422 v423 v424 v425 v431 v444 v449 v482 (/project/flyspeck-candle-runs/<step>/setup.ml) - the chain
      my NL base nlbase5 descends from (v407 ... v521 -> nl-stock-projection-hminus-setup -> nlbase1..5).
      Only these 8 of the 22 steps are needed: my NL sources reference 173 module-qualified names
      (onesess/ids_to_test.txt), 86 were missing in the full build, all from formal_ineqs, the prep files and one
      hminus theorem.
   C, D. onesess/steps/cd_run.sh K: tools/nl_stock_projection_hminus_setup.ml (+ marker), then src/LOAD_ORDER,
      src/nlsharp1..4.ml and onesess/ks_keep.ml.
2. Replay of the 23,242 records in K from stored certificates: onesess/ks_supervise.sh K GUARD MIN_START
   (driver onesess/ksreplay.py, checkpoints ckpt/ksnl_<kept>, state onesess/state.json, log onesess/ksreplay.log,
   results onesess/results/).  K KEEPS every theorem (ks_thms in onesess/ks_keep.ml), each checked against the
   term the last build action will ask for (aconv, no hypotheses).
   Records first proved by checker versions 1-3 (5,196) get version 4 certificates from side workers:
   onesess/recert_worker.sh RC1 24 45 / RC2 26 50 (bin/nlreplay.py on nlbase5; results-recert/,
   certs-results-recert/).
3. The last build action in K with Break_case_exec.candle_nonlinear_reflected_leaf_provider := ks_provider
   (never returns None, so no legacy import and no axiom `deserialization`): #flyspeck_needs
   "nonlinear/mk_all_ineq.hl" -> Mk_all_ineq.the_nonlinear_inequalities.
4. Tame development on Flyspeck's own constants in K (bridge for proof/defs.ml, then the files of
   /project/flyspeck-candle-tame/runs/rebuild8.sh), 5. the four tame runs in K, 6. modus ponens.

## State (append below, newest last; times from date or logs)
- 2026-12-21 06:38 UTC  A done: KS_A_COUNTS prep_ineqs=812 break_data=463 all_parameters=23242 import_attempts=0 deserialization_axiom=no pending=0 ; KS_A_END axioms=3 files=340
- 2026-12-21 06:38 UTC  B running in K (background task of the Claude session; log onesess/steps/b_run.log). Side workers RC1, RC2 running.
- 2026-12-21 07:35 UTC  B done (8 steps, last line: 2026-12-21T07:31:45Z step B complete); the error counts equal the previous worker's logs (theorem names containing ERROR). Checkpoint ckpt/ks_b = direct295 + A + B (3389908377 bytes; made in 233 s by the command's own timing). C, D started: onesess/steps/cd_run.sh K

## Incident: K died after its first checkpoint (found 2026-12-21 09:16 UTC)

- What happened (from live/old/K.*/dmtcp-tmp/*/dmtcp_coordinator*.log): the checkpoint ks_b completed
  ("Checkpoint complete; all workers running", 07:35:48.753 UTC), then the coordinator tried to write
  dmtcp_restart_script_*.sh into ITS WORKING DIRECTORY, which is ROOT = the previous worker's run directory
  (not writable for me): "JASSERT(fp != 0) failed; Permission denied".  The coordinator ended and the session
  with it (last log write of K: 2026-12-21 07:35:51 UTC).  The image ks_b itself is complete.
- The first loader (onesess/steps/cd_run.sh) then blocked for ever in "live.sh send" (open of the fifo of a dead
  session); I noticed only at the next check.  Nothing was lost but the waiting time.
- Reproduced with a tiny process (sleep) restored in ROOT: without DMTCP_CHECKPOINT_DIR the coordinator dies after
  the checkpoint, with DMTCP_CHECKPOINT_DIR=<writable dir> it stays (status RUNNING=yes, restart script written there).
- Fix: bin/live.sh start now passes DMTCP_CHECKPOINT_DIR=$d/checkpoint (old script: bin/live.sh.before-ckptdir).
  Sessions started before the fix with a writable ROOT (root0: RC1, RC2, TP2, TP3) are not affected.
- K restored from ks_b (KS_RESTORE_CHECK axioms=3 actions=296 files=340 prep=812), loader started again as
  onesess/steps/cd_run2.sh K (asks the coordinator before every send; every send under timeout).
- RULE: after every checkpoint of K, check "dmtcp_command -s" says RUNNING=yes before going on.

## State lines after the restore (times from the logs)

- C, D done by onesess/steps/cd_run2.sh K: 2026-12-21T09:16:42Z to 2026-12-21T09:24:47Z, 71 files with errors=0, no other count.
- HEAP of K after the load (onesess/heapprobe.ml, read by onesess/heapprobe.py live/K/log):
    steps 500, median step 0.087 s, total 48.6 s, pauses 7
      pause at step 4: 1.58 s
      pause at step 77: 1.88 s  73 steps = 6.53 GB since the last pause
      pause at step 150: 1.98 s  73 steps = 6.53 GB since the last pause
      pause at step 223: 1.32 s  73 steps = 6.53 GB since the last pause
      pause at step 296: 1.33 s  73 steps = 6.53 GB since the last pause
      pause at step 369: 1.97 s  73 steps = 6.53 GB since the last pause
      pause at step 442: 1.25 s  73 steps = 6.53 GB since the last pause
    free space (median gap): 6.53 GB ; median pause 1.58 s
  The heap mapping is 17.00 GB (/proc/PID/maps; heap + stack).  With a cons cell of 3 words the collector runs
  after every 6.5 GB of allocation: that is the free space; a collection takes 1.3-2 s.  So the full-build
  session has room for the NL replay and for the tame runs (which ran in sessions with an 8 GB heap).
- Checkpoint ckpt/ksnl_0 = ks_b + C + D (3076765306 bytes); K still RUNNING after it (the fix works).
  onesess/state.json names it as the restore point.
- TRIAL IN K ITSELF (not in a spare copy: a failed trial costs one restore of ksnl_0, a passed one costs nothing):
  onesess/trial_records.txt = the 28 records of test_records.txt + all records of the sources prep-8384511215 and
  prep-2563100177; ks_check_sources := true during the trial; results onesess/results-test, log onesess/ksreplay.log.
  Then onesess/provider_test.ml (the last action's prove_serialized_idv with ks_provider on 11 complete sources and
  one incomplete source that must fail).
- Driver changes before the trial: a send to a dead session raises Dead (non-blocking open of the fifo), the
  coordinator is asked every 30 s while waiting, after every checkpoint the session must still run;
  ks_supervise.sh ends with exit 6 after three deaths at the same checkpoint.

## Trial, the last action's leaf source, start of the replay (2026-12-21 09:54 UTC)

- TRIAL PASSED (onesess/trial_compare.out; log onesess/ksreplay.log up to the first "ALL DONE"):
  records 33, proved 33, digest same 33, digest differs 0; record 7533 (legacy) was proved before a driver fix and has
  no result file: its digest in live/K/log equals the fleet's.  30 source lines "KSSOURCE same checked=yes", 0 different or failed.
  Driver bug found by the trial and fixed: a marker may follow other output on its line (the legacy verifier
  prints "100 100 100 " before NLPROVED); markers are now searched in the line.
- SPEED in K (from the stamps of live/K/log, 26 records after the first): preparation of the first record of a
  source 2-9 s, of a further record of the same source about 0.2 s; proving 343.8 s against the fleet's 375.4 s
  for the same records.  So the replay should need about the fleet's proving time (68.4 h) or a little less.
- CORRECTION of an earlier statement of mine ("the previous worker's leaf-provider hook accepts proved theorems"):
  that hook (Break_case_exec.candle_nonlinear_reflected_leaf_provider) exists only in the source tree
  /project/worktrees/flyspeck-strictbuild-bootstrap-v1.  THE FULL-BUILD SESSION DOES NOT USE THAT TREE: its
  flyspeck_dir is /project/flyspeck-candle-runs/v352-full-boundary-materialization-heap16-dev-005/snapshot/flyspeck/
  text_formalization, and for nonlinear/break_case_log.hl, break_case_exec.hl (and mk_all_ineq.hl) the loader
  "selects the normalized source" in /project/worktrees/flyspeck-direct-action296-643bfd12/text_formalization/nonlinear/
  (first K log, lines "Selecting normalized source").  In that break_case_exec.hl every leaf comes from
  Serialization.mk_nonlinear_legacy_ser_thm (the import, axiom deserialization); there is no hook.  And that
  mk_all_ineq.hl asserts "nonlinear_legacy_import_attempts = 23242".  So the last action cannot run unchanged with
  proved leaves.
- STEP 3 AS IT WILL BE DONE: onesess/ks_step3.ml = the module's prove_serialize_processed_idq / SERIAL_TAC /
  prove_serialized_idv / prove_prep word for word, with the leaf taken from the kept theorems (ks_leaf: no
  hypotheses, aconv to the requested term, failure if missing), proof by TAC_PROOF; and a variant of the last
  action's file, onesess/mk_all_ineq_ks.hl (diff against the loaded file in onesess/mk_all_ineq_ks.diff), which
  calls ks_prove_prep and checks "23242 kept leaves, no import, axioms unchanged" in place of the import count.
  TESTED IN K (onesess/provider_test2.out): the prepared inequality of each of the 11 complete trial sources is
  proved from the kept theorems (hyps=0, imports=0, axioms=3), and a source with a missing case fails.
- THE REPLAY RUNS: onesess/ks_supervise.sh K 8 25 --ckpt-seconds 5400 --wait-recert (background task of the Claude
  session; supervisor log onesess/ks_supervise.log, driver log onesess/ksreplay.log, results onesess/results/).
  The driver switches ks_check_sources on at every start and requires "KSSOURCE same checked=yes" for every source.
  IF THE CLAUDE SESSION DIES: start the same command again (never two supervisors); it restores the last checkpoint
  of onesess/state.json and continues with the records the restored session does not keep.
- Still to do for step 3: a full rehearsal in a spare session restored from ksnl_0 (ks_rehearsal := true: missing
  leaves from the legacy import, there only), to see that mk_all_ineq_ks.hl runs to the end in this environment
  (Solovyev's library and my NL sources loaded, which the previous worker's action-296 run did not have).

## 2026-12-21 11:00 UTC  Where the whole plan stands, and what is still to be done in K (in this order)

DONE / RUNNING
- Step 1 (NL checker into the full build): done, checkpoint ksnl_0.
- Step 2 (replay of the 23,242 certificates in K): RUNNING under onesess/ks_supervise.sh (see above);
  estimate by onesess/progress.py: estimate for the rest (wall per fleet second 1.00): 67.4 h -> about 2026-12-24 06:26 UTC.
  756 of the 5,196 old-version records still needed a version 4 certificate at 10:38 UTC (side worker:
  onesess/recert_worker.sh RC1 20 38; it waits while memory is short).
- Step 3 (last build action with proved leaves): functions tested in K on 11 sources; FULL REHEARSAL RUNNING in
  spare session KT (onesess/rehearse_step3.sh KT 14: leaves from the legacy import there; log onesess/rehearsal.log,
  output onesess/rehearsal.out).
- Step 4 (tame on Flyspeck's own constants): DONE AS A REHEARSAL in spare session KP, see
  /project/flyspeck-candle-tame/NOTES.md (section "PORT TO FLYSPECK'S OWN CONSTANTS") and port/: the bridge of the
  87 definition names (all signatures equal), the 60 proof files without error, the archive bridge, the final
  steps.  A complete p = 0 run there gave the same 20 chunks as the small-session run at the same speed
  (118.0 s against 116.0 s).  KERNEL THEOREM IN KP (port/final_shape_test.ml):
      the_nonlinear_inequalities, covered (garch quad_archive) 1 (Seed 1), covered (garch pent_archive) 2 (Seed 2),
      covered (garch hex_archive) 3 (Seed 3)  |-  the_kepler_conjecture          (3 axioms, p = 0 already proved)

TO DO IN K, when the replay has ended (driver exit 0, log line "ALL DONE", final checkpoint ksnl_all):
 a. Step 3: send onesess/ks_step3.ml (again: K holds an older copy), then onesess/mk_all_ineq_ks.hl with a long
    time limit (the previous worker's run of the original file took 3 h 11 min); expect the line
    "KSSTEP3 leaves_kept=23242 leaves_imported=0 legacy_import_attempts=0 ... axioms=3 ... rehearsal=no" and
    Mk_all_ineq.the_nonlinear_inequalities : |- the_nonlinear_inequalities with no hypotheses; checkpoint (e.g. ks_nl).
 b. Tame port: /project/flyspeck-candle-tame/port/port_all.sh K, then port/ks_cov.ml; checkpoint (e.g. kst_port).
 c. The four runs, one after the other, each with --session K --root <the full-build ROOT> --keep-result and
    --base = the last checkpoint before it (bin/rn7_supervise3.sh with SESSION=K; parameters of the runs that
    worked: tame NOTES.md).  Order p = 0, 1, 3, 2.  After each: the driver's final checkpoint is the next --base.
 d. ks_show "KEPLER" (ks_kepler_thm Mk_all_ineq.the_nonlinear_inequalities): must print hyps=0 axioms=3
    |- the_kepler_conjecture.  Final checkpoint, restore check, report.

## 2026-12-21 12:56 UTC  New certificates complete; the tame phase script can be rehearsed with 4 axioms
- ALL RECORDS OF THE QUEUE data/queue_recert.jsonl HAVE A VERSION 4 CERTIFICATE: the last side worker ended at
  2026-12-21T12:53:36Z with exit 0; results-recert/ holds 5196 results (all with status "proved", counted from the files),
  certs-results-recert/ 5196 non-empty token files.  No side worker runs any more; the replay does not have to wait.
- Rehearsal of step 3 in KT at the time of this note: still in the FIRST part of the file (the reconstruction
  "prepared_nonlinear ==> inequality" for every id of Ineq.ineqs, independent of the leaves); last line of live/KT/log:
  "10840.152 ZTGIJCF4 1 1 1 0 1821661595" (first column = seconds since the restore).  This part alone takes more than 3 hours:
  step 3 in K will take that long before the first leaf is used.
- tame/bin/rn7_run2.py: new option --axioms N (default 3) for the check of the line "KSCOV p=.. kept=.. axioms=N"
  (old file: bin/rn7_run2.py.before-axioms).
- onesess/tame_phase.sh: rehearsal options (refused for K): AXIOMS=4 (port, kept results and final lines expect 4
  axioms and deserialization_axiom=YES), KS_RUNS="k0 k1" (only these seeds), KS_FINAL_HYPS=2 (the final step ASSUMEs
  the missing results and must show that number of hypotheses).  Planned rehearsal in KT when its step 3 has ended:
    checkpoint kt_nl; KS_TAG=t KS_BASE=kt_nl AXIOMS=4 KS_RUNS="k0 k1" KS_FINAL_HYPS=2 onesess/tame_phase.sh KT 14 25
  (port, p = 0 and p = 1 complete, about 10 hours, then the final step with p = 2, 3 assumed).
