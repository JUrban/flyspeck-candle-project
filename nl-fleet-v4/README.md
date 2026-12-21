# Nonlinear inequalities in Candle: reflected checker v4 and the proving fleet

Result: all 23,242 records of the nonlinear corpus are proved (19 Dec 2026). Read `reports/REPORT.md` first (figures,
second run, mutation test, what is and is not claimed), then `NOTES.md` (how it was built, in order).

Copy of the working directory `/project/flyspeck-candle-nlwork` (sources, drivers, notes, queue data, reports).
Per-record evidence: `reports/final.tsv` (status, route, leaves, theorem digest), `reports/results.jsonl.xz` (the full
result records with the sessions' NLPROVED lines), `reports/certs.tar.xz` (all certificates).
Not included here: DMTCP checkpoints (`ckpt/`), live session directories, run logs, and the session root directories
`root0`/`root1` (symlink farms into the Candle runtime worktree; `bin/mkckpt.sh` and `NOTES.md` say how they are made).

## One session for all of Flyspeck (started 21 Dec 2026, in progress)

`onesess/NOTES.md` is the place to start: the plan, the state, every command. In short: the checker is loaded into
the session that holds the full Flyspeck build, the stored certificates are replayed there (`onesess/ksreplay.py`
under `onesess/ks_supervise.sh`), the last nonlinear build action is then run with these theorems as its leaves
(`onesess/ks_step3.ml`, `onesess/mk_all_ineq_ks.hl`, `onesess/step3_run.sh`), and the tame part follows in the same
session (`onesess/tame_phase.sh`, `../tame-candle/port/`). `onesess/kepler_all.sh` runs these stages one after the
other.

For this replay the 5,196 records whose stored certificate was made for an older checker version were proved again:
`data/queue_recert.jsonl` (the queue), `reports/certs-recert.tar.xz` (the new certificates),
`reports/results-recert.jsonl.xz` (their result records). `onesess/steps-out.tar.xz` holds the outputs of loading the
checker into the full-build session.

Outside this repository, on the machine only: the checkpoints of the sessions, and the full-build session itself
(the build of everything before the last nonlinear action was made by the earlier direct-build work; the notes name
the run directory, the checkpoint and the source trees it was loaded from).
