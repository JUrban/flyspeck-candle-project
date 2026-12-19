# Nonlinear inequalities in Candle: result of the reflected-checker fleet

Written by `bin/report.py` at 2026-12-19 19:52 UTC; every figure below is computed from the rows.

## Records

| | records |
|---|---|
| in `data/all_parameters.tsv` | 23242 |
| proved (theorem with 0 hypotheses, alpha-equivalent to the record's target) | 23242 |
| without a result yet | 0 |
| with a result that is not a proof | 0 |

First result 2026-12-19T01:29:29Z, last result 2026-12-19T19:25:03Z.

## Routes

| route | records | certificate leaves |
|---|---|---|
| legacy | 51 | 0 |
| v1 | 3075 | 877947 |
| v2 | 2092 | 771288 |
| v3 | 29 | 7409 |
| v4 | 17986 | 15956421 |
| v4arc | 4 | 273 |
| v4sharp | 5 | 233 |

v1..v4 = versions of the reflected checker (same theorems; v4 is the current one), legacy = Solovyev's verifier run in Candle, v4arc = asn/acs records rewritten to atn forms, v4sharp = the five sharp records (monotonicity + point values), spec = records without variables.  See NOTES.md.

## Cost

| | hours |
|---|---|
| kernel proving (sum of prove_seconds of the proved records) | 68.4 |
| certificate search outside the kernel (sum of search_seconds) | 13.0 |
| worker time of all jobs in the fleet logs (1387 jobs; includes setup, dumps, repeated jobs) | 75.5 |
| native HOL Light time of the same records in the archive census (`data/census.tsv`, column time) | 9274.9 |

Archive time / (kernel proving + search) = 114.  (The search runs in threads beside the proving, and the fleet logs do not cover the first hours, so the worker-time row is a lower figure, not a total.)

Leaves of the checker routes against the archive's terminals on the same records: 17613063 / 23807608 = 0.74.

7 proved records have no row in the archive census (they are not in the native archive).

### Largest source families by kernel + search time

| family | records | leaves | kernel + search hours | archive hours |
|---|---|---|---|---|
| prep-7550003505 | 6320 | 5155010 | 23.8 | 4014.6 |
| prep-8293089898 | 333 | 3240038 | 11.8 | 598.3 |
| prep-OXLZLEZ | 7318 | 1553534 | 11.1 | 1603.9 |
| prep-TSKAJXY-WKGUESB | 234 | 905498 | 4.9 | 383.3 |
| prep-QITNPEA | 1868 | 643234 | 4.5 | 583.1 |
| prep-GLFVCVK4 | 846 | 438153 | 3.1 | 282.9 |
| prep-ZTGIJCF4 | 556 | 221697 | 1.8 | 166.0 |
| prep-IXPOTPA | 61 | 166220 | 1.3 | 75.3 |
| prep-8673686234 | 352 | 630457 | 1.2 | 28.0 |
| prep-5691615370 | 213 | 619539 | 1.2 | 18.4 |
| prep-7863247282 | 172 | 214614 | 0.9 | 82.0 |
| prep-7796879304 | 78 | 193516 | 0.9 | 22.8 |

## Second run of a random sample

400 records were proved a second time in separate sessions (`results-replay/`): 400 with the same theorem digest as the first run, 0 with another digest, 0 without a proof.

## Mutation test

`bin/mutate.py`: 12 records, each dumped again in a live session and given three certificates.

| certificate | outcome | calls |
|---|---|---|
| A-truncated | refused | 12 |
| B-one-leaf | refused | 12 |
| C-stored | proved | 12 |

Outcomes that differ from the expected one (A, B refused; C proved with the digest of the first run): 0.

## Files

- `reports/final.tsv`: one row per record (global, source, index, status, route, leaves, digest); sha256 8d1b180a6ad6a3ec04f47cfc3f1215e472c7ebfe3c100512941908c1cb9bdfa2.
- `certs/`: 23191 certificate files, 87.9 MB; sha256 over the sorted list of "name sha256" lines: 15d691a73a8fc030289411746b61e8a7b05fc58e1e477b512e5faf41a0398b49.
- `results/<global>.json`: the result of each record with the session's NLPROVED line (hyps, target, digest).
- `reports/results.jsonl.xz`: all result records, one JSON object per line, in the order of data/all_parameters.tsv; 1212120 bytes, sha256 0154e74e661e5ba1e9afc99cbe2a6619034f0d5698e698f6e582f0ffde259fc8.
- `reports/certs.tar.xz`: all certificate files; 6205976 bytes, sha256 9f77e080cfea614225cebd5e72f4ab5672839e589674524722f0da4845460e13.
- `reports/results-replay.jsonl`: the result records of the second run; 207269 bytes, sha256 eb18f5d5d5cbe5d851bbc1e54d8bc2959768998cf086413ce24955a0d731e8d0.

## What this is and what it is not

- Proved: for every record of `data/all_parameters.tsv` a Candle session derived the record's inequality as a theorem without hypotheses and tested it alpha-equivalent to the target term that the Flyspeck source builds for that record (the NLPROVED line: hyps=0 target=yes).  The numerical part is one `Kernel.compute` run of the reflected checker on the certificate, joined to the statement by the soundness theorem NL_CERT_SOUND (src/nl0..nl8, v2..v4); the special routes are listed under Routes.
- Not one session: the theorems were proved in separate worker sessions restored from the same checkpoint (nlbase5).  What is kept per record is the certificate, the digest and the log line.  The direct Flyspeck run (297 source actions) still imports the legacy archive in its last action; to have all inequalities as theorems of that one session the stored certificates have to be replayed there (kernel proving time as in the Cost table, one thread, no search).
- Development evidence: nlbase5 sits on the inherited development checkpoint chain and runtime binary (NOTES.md, Work area).  No clean rebuild of the base and no second run of the whole corpus was made; the second run above is a sample of the ordinary checker routes, the records of the special routes (legacy, v4arc, v4sharp) were not run a second time.

