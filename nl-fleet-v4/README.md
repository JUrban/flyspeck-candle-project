# Nonlinear inequalities in Candle: reflected checker v4 and the proving fleet

Result: all 23,242 records of the nonlinear corpus are proved (19 Dec 2026). Read `reports/REPORT.md` first (figures,
second run, mutation test, what is and is not claimed), then `NOTES.md` (how it was built, in order).

Copy of the working directory `/project/flyspeck-candle-nlwork` (sources, drivers, notes, queue data, reports).
Per-record evidence: `reports/final.tsv` (status, route, leaves, theorem digest), `reports/results.jsonl.xz` (the full
result records with the sessions' NLPROVED lines), `reports/certs.tar.xz` (all certificates).
Not included here: DMTCP checkpoints (`ckpt/`), live session directories, run logs, and the session root directories
`root0`/`root1` (symlink farms into the Candle runtime worktree; `bin/mkckpt.sh` and `NOTES.md` say how they are made).
