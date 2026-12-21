# Flyspeck-in-Candle NL: working notes (Claude, started 2026-12-18 23:05 UTC)

Goal (user, 18 Dec): finish the nonlinear (NL) part ASAP; own judgment on the route; budget ~100 GB RAM, ~20 cores.
Handoff read: /project/flyspeck-candle-project/HANDOFF.md.

## Work area
- `/project/flyspeck-candle-nlwork/` (mine; on disk, not tmpfs)
  - `bin/mkckpt.sh`, `bin/run.sh` : DMTCP checkpoint / restore-and-run helpers (timestamps every log line via `bin/ts.py`)
  - `bin/census.py` -> `data/census.tsv` : per-record archive census (source, index, pass, time, hash), 23,235 records
  - `data/source-support.tsv` : per source: dimension, #disjuncts, unsupported family
  - `ckpt/core4g` : core HOL + candle/compute.ml, 4 GB heap (restore 28 s)
  - `ckpt/stockbase` -> previous worker's generic stock base (`nl-stock-projection-hminus-setup-checkpoint-v1-dev-005`, 16 GB heap, RSS 18 GB, restore ~105 s)
  - `ckpt/p139` : stockbase + plan/cells/repaired plan of prep-1395142356/3
  - `src/nlprof.ml` : per-function profiler for compute equations
- Runtime binary: `/project/flyspeck-candle-runs/nonpromotable-dev-link-direct-fast-nl-b3fb54e-0f9690d-bc47e65-attempt-005/cake`
  (cwd must hold candle_boot.ml + config_enc_str.txt; no chdir FFI; no clock inside Candle: time from log timestamps)
- HOL root symlink farm: `root0/` (from worktree candle-direct-fast-nl-runtime-v1)

## Facts measured (18-19 Dec)
- Raw CakeML: small-int op ~3 ns; 120-bit mul ~150 ns; mul+div by 2^40 ~400 ns.
- Kernel.compute: ~15-27 ns per node, ~150 ns per function call, bignum mul+div ~250 ns extra.
- Core HOL load 147 s. DMTCP `-bc` returns early: wait for the non-.temp ckpt file.
- pkill -f matches own shell: use exact names / awk on ps.
- Stock reflected route reproduced in my harness: 139514/3 theorem digest ad47952d... OK (compute 5 min for 534 cells, RSS 18 GB).
- Profile of stock checker (4 cells of 139514, 201 instructions): 40M interpreter nodes + 3M calls per cell.
  Waste: completion recomputes each row dot 4x; 4-mult signed products; rational GCD builds a 128-element fuel list per call;
  no CSE in programs (tree, not DAG).
- New records: generic plan probe works (ZTGIJCF4, FHBVYXZ b, OXLZLEZ 2 17), but programs have 1,200-1,400 instructions
  (vs 201), so stock compute would be several s/cell there. "verifier-functions" phase costs 2-3 min per source.
- Corpus: 6-dim multi-function OK 12,379 records / 19.7M terminals; 6-dim single OK 9,970 / 3.75M; hminus 724 / 297K;
  matan 105 / 44K; non-6-dim ~66 records (<1000 terminals). All archived certificates: pass leaves + glue only.
- Each worker restored from existing checkpoints costs 18 GB (heap size baked in) -> only ~5 workers in 100 GB.

## Decision (19 Dec 00:05 UTC)
The 44-stage verified-runtime rebuild (G7) is not pursued: it yields a case-16594-only fast path, ~3.6x, 30 h per build.
Patching the stock evaluator equationally (Kernel.compute accepts any proven equation as code) gives maybe 3-5x: not enough.
Route chosen: NEW lean reflected checker run by stock Kernel.compute, soundness built directly on Solovyev's general
theorems (formal_ineqs/taylor: MK_M_TAYLOR_*', m_taylor_interval, partial/partial2, m_taylor_bounds), with:
  - mid-rad fixed-point jets (value, 6 gradient, 21 Hessian) in cval, branch-light arithmetic;
  - program = DAG instruction list (HOL datatype, encoded), generic interpreter, soundness by list induction;
  - certificate-free adaptive bisection inside compute first (any split rule is sound); external search later;
  - final theorem via the existing source reconstruction + M_verifier_main.normalize_disj_result.
Expected ~10 ms per cell evaluation (vs 600-3500 ms stock) -> corpus in ~100-300 CPU-h.
Fallbacks: (a) equational patches of stock; (b) legacy Solovyev verifier in Candle for odd records.

## Log
- 00:05 legacy verifier timing on 139514/3 still running after 1,120 s (archive OCaml native: 851 s).
- 00:22 legacy verifier on 139514/3 (521 leaves) stopped unfinished after 2,317 s (archive OCaml native: 851 s for the whole record): legacy in Candle is >2.7x slower than the archive; only usable for small leftovers.
- 00:33 new checker: ball layer (nl0,nl1,nl1b), cells (nl2), jet layout + Taylor completion (nl3..nl3e) proved in live session L1 (files in src/, load order nl0 nl1 nl1b nl2 nl3 nl3b nl3c nl3d nl3e). Python prototype proto/nlcheck.py validated on 7 real records (leaves 1.0-1.7x archive, seconds each). Candle parser quirk: "a" ^ f x, y parses as "a" ^ (f x, y): parenthesize. Background: runs/dump0 dumps record 0 of all 812 sources (programs+domains).
- 00:54 jet layer complete in Candle: NL_TCONST, NL_TVAR, NL_TADD/TSUB/TNEG/TMUL, NL_TINVOP, NL_TSQRTOP, NL_TATNOP, NL_JCOMPLETE proved (src/nl0..nl5k, order in src/LOAD_ORDER; bin/replay.sh LIVE replays into a live session; all 0 errors). Live session L1 died from a looping tactic (REPEAT (x ORELSE ALL_TAC)); L2 is the current one. Reify of record 0 of all 812 sources: 793 OK (hminus included), 19 fail (12 matan, 3 acs, 2 asn, 2 'find').
- 01:11 TOP THEOREM NL_CERT_SOUND proved (src/nl6 flagged jets, nl7 programs+interpreter+NL_CELLOK, nl8 bisection+certificate stream). First compute run: 139514 root cell, 161-instr program: ~35 ms per evaluation after removing a duplicated run (stock: 590 ms). Remaining: per-record glue (program semantics = Flyspeck function, wf of constants, root cell covers the float domain, normalize_disj_result), Python mirror of the cval numerics for certificate search, batch runner.
- 01:21 FIRST RECORD PROVED BY THE NEW ROUTE: prep-1395142356/3, certificate 693 leaves (1385 tokens) found by proto/nlmirror.py (13 s),
  Candle nl_pass_thm 15.8 s (23 ms/leaf), final theorem hyps=0, aconv target, digest ad47952de83b1c56748556d69c4e1cb0 (same as stock route).
  Pipeline: nlsrc.ml (record source) -> nlrec2 nl_reify2/nl_prog_terms/nl_wfprog_thm/nl_frun_thm -> nlrec3 nl_get_pkg, nl_make_progs,
  nl_make_cell (domain SUBSET thm), nl_dump_* (NLCELL/NLPROG lines) -> proto/nlmirror.py search (tokens: leaf j>=0, split axis -k)
  -> nl_pass_thm (Kernel.compute on nl_cert) -> nl_final_thm (M_verifier_main.normalize_disj_result + reconstruction).
  Tests: src/test5.ml, src/test6.ml in live session L4.
- 01:59 Pipeline hardened and measured. (1) Per-source setup was ~150 s (frun theorem walked expanded function terms: O(n^3) in Candle,
  no pointer equality) -> src/nlrec4.ml: function variables + one INST, 1.9 s for 269 instructions; cell/domain theorem 4-7 s -> 0.12 s
  (cached bound theorems, NL_DOM_SUBSET_PNR). (2) Split rule: plain widest-axis ('width') is robust (~1.27x archive leaves), the
  Hessian-score rule ('hess') is better on most sources but 10-70x worse on ~30 heavy ones; search now runs both and keeps the smaller
  ('best', ~1.14x archive). data/dump0_width40.tsv vs data/dump0_hess40.tsv. (3) csearch/nlsearch.c: exact C mirror of the cval checker
  (u128 checked arithmetic, overflow => not passed); identical token stream to proto/nlmirror.py on 139514/3, 338/338 random sub-cell
  evaluations identical (proto/cmpc.py); 40x faster than Python. (4) bin/nlfleet.py + bin/mkqueue.py: job queue data/queue1.jsonl
  (1229 jobs, 23,242 records from data/all_parameters.tsv), atomic mkdir locks in locks/, results/<global>.json, certs/<global>.tokens,
  STOP / STOP-<name> files end workers after the current job. (5) Zero float mantissa fixed in nlrec1 (NL_NUM_ZERO_CONV).
  Breadth test: record 0 of 36 varied sources + 12 records of 139514 all proved (0 rejections). Memory: 17.2 GB RSS per session
  (heap fixed at 16 GB in the inherited checkpoint chain; no rebuild) => 4-5 workers.
- 02:40 Fleet running since 02:05 (v1 checker, 3 workers L4 W1 W2; 17.2 GB each; a 4th left the machine with 8 GB available, stopped).
  Measured on real records: v1 costs 20-35 ms/leaf on 150-300-instruction programs => ~290 CPU-h for the corpus: too slow.
  VERSION 2 of the checker core (src/v2a..v2g.ml, all proved in L5, 0 errors):
    * OScale (constant * register) and OMulV (x_k * register) instructions: 28 ball products instead of 97; 88% of all
      multiplications in the corpus are of these two kinds (data/dump0.txt count: 21,855 const, 38,268 variable, 7,604 general).
    * registers hold Taylor jets only; nl_jcomplete runs where an operation needs cell bounds (37% of registers).
    * unary operations evaluated once (v1 evaluated nl_tinvop/sqrt/atn twice: flag and body).
    * v2g: proved faster code equations (fused nl_bmul / nl_baddn / nl_bsubn, nl_nth without pair test, nl_jcomplete and
      nl_tcomp with shared subterms).
  Same theorems (digests equal to v1 on 12/12 so far), 139514/3: 21 s -> 9.2 s before v2g. Search mirror: csearch/nlsearch2.c.
  Deploy = checkpoint L5 as nlbase3, workers with --search-bin nlsearch2.
  Legacy fallback (src/nllegacy.ml: Solovyev's verifier driven from nlsrc pieces, pp 6) proves the dimension<6 records
  (49 done, ~6 s each); asn/acs records hang in it (>5 min for an 8 s archive record) - open; matan (105 records, 24.7
  archive-hours) needs a native instruction (planned v3) rather than legacy.
  7 records are absent from the native archive too (8831 11959 11966 13075 13077 13158 13504: 'sharp'/'find' cases); 5 seen
  so far fail here as well (search reaches depth 80 or reify 'find') - to investigate how production proves them.
- 03:43 v2 DEPLOYED. Base ckpt/nlbase3 (= nlbase2 + v2a..v2g + nllegacy + nlprof, fast equations switched on with nl_use_fast_eqs).
  Workers: python3 -I bin/nlfleet.py Vk nlbase3 data/queue1.jsonl --threads 3 --search-bin nlsearch2 --legacy
           --legacy-max-archive 120 --init src/init_v2b.ml        (V1..V4 since 03:28, V5 since 03:40, times from the fleet logs; STOP or STOP-Vk file = stop after job)
  v2 breadth test: 60/60 sources, theorem digests identical to v1 (results-v2test/).
  FIX (src/nlnorm.ml, loaded through init_v2b.ml): M_verifier_main.normalize_disj_result calls REAL_ARITH on
    (f1 v < 0 \/ ...) ==> (e1 < 0 \/ ...), which normalizes the whole polynomial bodies: 102 s and 211 s per record on
    prep-6601228004 (3 functions), seconds on every record. nl_normalize_disj_result: aconv test, else TAUT, else REAL_ARITH:
    0.17 s, same theorem.
  Search: csearch/nlsearch2 now also tries a one-step look-ahead rule (halve each candidate axis, keep the axis leaving the
    least excess upper bound); 'best' = fewest leaves of width / hess / look; on 23 dumped programs: width 11900, hess 11032,
    best-of-two 10137, look 9329 (-8%). Binary replaced atomically at 03:41 (date -r; old: csearch/nlsearch2.nolook).
  Measured: v2 costs 12-13 ms/leaf on the 161-instruction 139514 program (v1: 23-26), 18-23 ms/leaf on 250-270-instruction
    OXLZLEZ programs. Fleet rate soon after (bin/rate.py): ~200 archive terminals/s with 4-5 workers => ~30 h for the corpus.
  GC is not the bottleneck: the same 2.25M-product benchmark (src/bench1.ml) takes 4.5 s in the big session and 79-93 s in a
    cold core session of the dev runtime binary (8 GB / 4 GB heap) - the inherited checkpoint's binary has a much faster
    Kernel.compute than the dev runtime I can cold-start; do NOT rebuild the base from the dev runtime.
  Memory: 5 workers = 86 GB; machine shows 20 GB available with them (others use ~145 GB) - watch it.
- 04:22 VERSION 3 = v2 + matan + padding of low dimensions. All proved; base ckpt/nlbase4 (L6: nlbase3 + init_v2b + v2h + v3a..v3f).
    * src/v3a.ml, v3b.ml: PMatan instruction. matan x by its power series when the ball lies in (-1/8, 1/8) (13 and 14 terms,
      library remainders matan_abs1_bound / matan_real_derivative_abs1_bound), by atn(sqrt x)/sqrt x and the library derivative
      formula when the ball is positive; ddmatan from the library bound 0.65 (ball radius 714682558055 = ceil(0.65 * 2^40);
      my first constant was 100 too small and the prover refused it). Positive-only matan failed on 10 of 18 records
      (argument reaches 0 on the domain); the combined operation proves all 18.
    * src/v3c..v3f.ml are generated from v2c..v2f by renaming (see the generator calls in the transcript; datatype nlop3,
      constructors P*); v3 also uses NL_NTH4 (src/v2h.ml: register lookup four steps at a time).
    * src/v3g.ml: records with fewer than 6 variables are padded to real^6 with fresh variables bounded by [0,0]; the result
      is instantiated at 0. Same theorem digests as the legacy route (3 records compared). Loaded by workers as --init.
    * csearch/nlsearch3 (C, instruction U); proto/nlmirror3.py = big-integer Python mirror of v3 (reference; 108 random
      sub-cell evaluations identical to the C program incl. matan programs; proto/cmpc3.py).
  Workers now: nlfleet.py Vk nlbase4 data/queue1.jsonl --threads 3 --search-bin nlsearch3 --init src/v3g.ml (no --legacy:
  the legacy verifier hangs on asn/acs records). bin/swap.sh swaps a v2 worker to v3 at its job boundary.
  OPEN RECORDS (not provable by the checker as it is):
    15865 prep-QZECFIC wt0 sqrt8 /0: a reciprocal whose argument is 0 at the corner x1 = 8 (range [-2e-11, ..] on every cell
      at the corner), the other function is +0.0008 there; archive: 92 leaves, 122 s -> legacy.
    asn/acs (5 records, dimension 1-3): 7534, 8832, 15882, 15883, 15884 -> legacy hangs (>5 min for an 8 s record), open.
    7 records outside the standard native run (azure/results/Makefile filter-sharp + 2 constant ones):
      11959 11966 13075 13077 13158 (sharp) and 8831 13504 (nl_record fails with 'find': no variables).
  Observation: mid-rad squaring makes nl_tinvop fail when the operand's relative radius exceeds ~41% (V*V ball contains 0);
  only costs extra splits near the root.
- 05:28 VERSION 4 (src/v4a.ml, v4c.ml, v4d.ml, v4f.ml; proved in session V4, 0 errors; base ckpt/nlbase5):
    Cause found for the excess leaves on heavy sources: mid-rad products of WIDE balls. Experiment proto/tight.py (float model,
    reproduces the checker's leaf counts exactly: 745 on 139514/3) with interval hulls instead of ball products at the
    Hessian level: 139514/3 745 -> 409; 16608 (prep-8293089898/278, the largest record) 52122 -> 26231 (archive 27545).
    v4 takes the free part: second-derivative bounds of inv / sqrt / atn from products of the reciprocal ball
    (1/V^2 = (1/V)^2, ...) and an exact square nl_bsq, instead of reciprocals of ball products. Same cost per leaf.
    Exact C mirror csearch/nlsearch4 (width rule): 139514/3 745->679, OXLZLEZ 250->227, 7550003505 0 1 3: 3868->2097,
    7550003505 1 1 2: 690->423, 16608: 52122->35902 (best rule 34610). Programs and their semantics unchanged (nlop3).
    Still open (not done): exact-hull products in nl_tcomp (dd2*G_i*G_j, dd1*h) would give another 15-45% fewer leaves
    for ~10% more work per leaf (tight.py 'sites:w,cdh,cgg,pow').
  LONG CERTIFICATES: one list literal with 100k integers takes the REPL ~25 min to compile (16608 with v3: 49,953 leaves,
    prove 2157 s). v4f has nl_tok_add / nl_job_prove_buf; the driver sends pieces of 2000 tokens (--chunk-tokens 2000):
    16608 with v4: 34,610 leaves, prove 468 s (13.5 ms/leaf). Native HOL Light needed 32,676 s for this record.
  MEMORY: with 5 sessions (86 GB) the machine went into a stall around 05:10-05:25 (load average 228, swap full, my
    'sleep 100' took 17 min, fleet at 11 terminals/s). Rule: at most 4 sessions in total (workers + dev).
  Workers: python3 -I bin/nlfleet.py Vk nlbase5 data/queue1.jsonl --threads 3 --search-bin nlsearch4 --chunk-tokens 2000
           (bin/swap.sh Vk swaps a running worker at its job boundary after 'touch STOP-Vk').
- 05:47 v4 deployed on all 4 workers (nlbase5, nlsearch4, --chunk-tokens 2000). Leaves now below the archive count on the
  current sources (last 5 min: 48,296 leaves for 50,386 archive terminals). ~15 ms/leaf, ~170-200 terminals/s => ~30 h.
  Search heuristics are exhausted: optimal depth-2/3 subtrees (csearch/nlsearch5.c, rule opt) give <1% over look-ahead;
  stage 2 of the tightening (exact hull products in nl_tcomp) is not worth it: -20% leaves for +9..17% work per leaf.
  Records without variables (8831 prep-6096597438 a, 13504 prep-ZTGIJCF0): src/nlspec.ml (nl_record0, nl_job_dump0),
  driver option --dump-fn nl_job_dump0: both proved (1 leaf each).
  Legacy on acs: nl_job_legacy dies with an uncaught Not_found after 1 s (no marker; this was the 'hang'). The legacy
  evaluator tables are hash tables keyed by terms/strings; not investigated further.
  STILL OPEN (11 records):
    acs/asn (5): 15883 15884 15882 8832 7534  -> plan: native PAcs/PAsn through atn (ASN_ATN, ACS_ASN), templates
      NL_MK_ACS / NL_MK_ASN are already re-proved in nl4t.
    15865 prep-QZECFIC wt0 sqrt8: reciprocal of a quantity that is 0 at the corner x1 = 8 -> needs another idea / legacy.
    sharp (5): 13158 13077 11966 11959 13075: non-strict inequalities with equality at a point; natively proved by
      azure/flyspeck-nat/sharp_ineqs.hl (monotonicity lemmas + point values Sharp.*_SHARP + ordinary sub-cases).
      Plan: port the monotonicity lemmas; get the sign of the partial derivatives over the small cell from the jet's
      cell-wide gradient balls (nl_binv gives m_bounded_on_int (partial i f) ...).
- 06:18 special records, state (worker session V4 borrowed for this; V1-V3 keep the main queue):
    8831, 13504 (no variables): proved, src/nlspec.ml (see above).
    15883 15884 15882 (acs): proved by src/nlarc.ml + bin/arc.py: asn u / acs u are rewritten to atn forms
      (NL_ASN_SIDE, NL_ACS_SIDE), the checker proves the rewritten inequality and, for every argument u, u*u - 1 < 0
      on the domain (one more program each); arc_hhn needed its value (NL_ARC_HHN_ALT, production's proof): the
      'legacy hang' on these two was an uncaught Not_found for the constant arc_hhn.
    15865 (QZECFIC wt0 sqrt8): the failing reciprocal belongs to a term multiplied by m4 = &0 (delta_x4 of the edge-4
      dihedral is 0 at the corner). nlarc.ml now first rewrites with REAL_MUL_LZERO/RZERO/ADD_LID/RID (nl_zero_conv)
      and transfers the pass theorem back through the equations: proved, 264 leaves.
    8832 (sin, asn; 1 variable): proved by the legacy verifier (src/nllegacy2.ml = nllegacy with the fast
      normalization); formal verification 365 s for 12 leaves (native 2 s).
    7534 (sin, asn; 2 variables): legacy run started in V4 (src/test27.ml), result in live/test27.out.
    sharp (5): the Sharp module of the text formalization is not loaded in the session. Feasibility of the
      monotonicity route with the checker's own jets (proto/gradsign.py, v3 mirror over the whole box):
      13075 [4,2.01^2]^3: all three partials in [-0.0061,-0.0028]; 13158 [4,2.001^2]^6: all six in [-0.0208,-0.0205];
      11959 on [7.99,8]: partial in [0.0371,0.0373]. So: a reflected monotonicity test on one cell + the native
      increasing/decreasing lemmas + the point values (port of azure/flyspeck-nat/sharp_theorems.hl).
- 06:48 SHARP RECORDS DONE (11959 11966 13075 13077 13158), all five in 16 s of session time (bin/sharp.py V3 ...):
    src/nlsharp1.ml  reflected sign test of the six cell-wide gradient balls of the completed jet (nl_sgn, nl_gsgn,
                     nl_gtest4; soundness NL_GTEST_V4: diff2c_domain (nl_dom c) f and the sign of every partial on the
                     cell), the two pass lemmas of azure/flyspeck-nat/sharp_ineqs.hl (NL_DEC_PASS, NL_INC_PASS, from
                     Multivariate_taylor.partial_decreasing_left / partial_increasing_right) and their six-dimensional
                     one-coordinate forms (nl_peel_lemmas, nl_subpeel_lemmas).
    src/nlsharp2.ml  nl_record_term (record of any ineqm term), nl_grad_thm (one Kernel.compute call), nl_mono_thm
                     (six peel steps down to the corner point), nl_point_thm (value at the corner from the unexpanded
                     point theorem through the record's own expansion equations), nl_sharp_final, nl_mono_case.
    src/nlsharp3.ml  the point values: azure/flyspeck-nat/sharp_theorems.hl replayed unchanged behind a prelude that
                     binds azure's names to the text formalization's theorems (the definitions are identical);
                     verify_flyspeck_ineq 5 `&0 < &4 * pi - &20 * sol0` replaced by NL_SOL0_BOUND (interval evaluator).
                     Loads in 45 s (REAL_FIELD works in Candle here).
    src/nlsharp4.ml  the plans of the five records (native splits: #7.99, #2.001^2, #2.01^2), sub-boxes through the
                     ordinary checker (nl_term_dump / nl_term_prove), nl_sharp_combine (REAL_LE_TOTAL case splits,
                     no REAL_ARITH), nl_sharp_finish (aconv with the production target, hyps = 0, no axiom growth).
    bin/sharp.py     driver: sharp.py SESSION [--load] [GLOBAL ...]; certificates of the sub-boxes in certs/<g>_c<k>.tokens.
    Sub-boxes: 11959_c1 1 leaf; 13077_c1 41, _c2 32; 11966_c1.._c3 53 each.
  Bugs met: Candle needs (("a" ^ f x),y); a quoted template with `t = aj` leaves t polymorphic (annotate :real);
  h0 is a constant (do not use it as a variable name); REWRITE_TAC beta-reduces f y (use a lemma with ISPECL instead).
  Borrowing a worker session costs about a quarter of the fleet's rate (leaves/s x ms/leaf = 86-92% of the workers).
  ONLY 7534 is open among the special records (legacy run in V4, at the informal verification).
- 06:50 7534 proved by the legacy route (src/nllegacy2.ml; 1615 s of session time, native 8 s). ALL 13 SPECIAL RECORDS ARE
  PROVED: 8831 13504 (nlspec), 15882 15883 15884 15865 (nlarc), 8832 7534 (legacy), 11959 11966 13075 13077 13158 (sharp).
  results/ holds no non-proved entry. V3 and V4 are back on the main queue (bin/swap.sh); the rest is the fleet:
  python3 -I bin/nlfleet.py Vk nlbase5 data/queue1.jsonl --threads 3 --search-bin nlsearch4 --chunk-tokens 2000, k = 1..4.
- 07:45 Available memory rose to 60 GB (others' use fell to ~118 GB): fifth worker V5 started under bin/memguard.sh V5 24
  (kills V5's driver and session at once when MemAvailable < 24 GB, removes its stale lock, logs to runs/memguard.log).
  Without the guard the rule stays: four sessions.
- 13:07 UTC (19 Dec) Fleet 19,364 / 23,242 proved, 0 failed, 837 terminals/s, about 4 h left.  Memory guards re-layered
  while two tame-research sessions (TA, TB, 5 GB each; /project/flyspeck-candle-tame) run until 17:00 UTC:
  /project/flyspeck-candle-tame/bin/agentguard.sh stops TB below 22 GB available and TA below 21 GB;
  bin/memguard.sh V5 20 stops the fifth NL worker below 20 GB (was 24).  So the research sessions are shed before
  any NL worker.  Total of my processes: 5 x 17.6 GB + 2 x 5.3 GB, inside the 100 GB the user allowed.
- 13:35 UTC (19 Dec) VERSION CONTROL.  Until now nothing of this directory was in git.  The user expects regular pushes.
  Local branch claude/nl-v4-fleet-and-tame of /project/flyspeck-candle-project, in its own worktree
  /project/worktrees/flyspeck-candle-claude-nl-tame (based on the published origin/codex/nl-bounded-group83-v1, so it
  carries none of the previous worker's 65 unpublished commits): directories nl-fleet-v4/ and tame-candle/ are COPIES
  of the two work areas (rsync, then `git add <the two directories>`, commit).  First commit 17ebfc0.
  NOT PUSHED: this session has no GitHub credentials (git push --dry-run: "could not read Username").
  Not in the commit: ckpt/, live/, runs/, root0, root1, certs/ and results/ (to add when the fleet is done),
  ref/finals*.txt, compiled binaries, the agents' sp_* and rn_* files (to add when they have finished).
- 14:51 UTC (19 Dec) FIFTH WORKER LOST, ETA REVISED.  14:37 UTC available memory fell to 19 GB (other users; Shmem 64 GB,
  swap full): the research guard stopped TA and TB; both agents restarted their sessions at 14:49 and at 14:49:30
  bin/memguard.sh stopped V5 at 19 GB (its job was unlocked, nothing lost but the record in progress).  Fleet now
  V1-V4.  With four NL sessions and the two research sessions 25-31 GB are available; a fifth NL session would leave
  about 18 GB even WITHOUT the research sessions, so V5 stays off unless other users free memory (rule: >= 38 GB
  available before starting it, guard at 20).
  The "2.8 h left" projection of bin/rate.py was WRONG: it extrapolates in archive terminals at the current rate,
  and the families differ in certificate leaves per archive terminal.  Per family (finished records):
    prep-7550003505      0.43 leaves/terminal, 13.5 ms/leaf, search 27% of prove; left 1,964 records, 5.87M terminals
    prep-8293089898      only 16608 done (v3: 49,953 leaves; with v4 34,610 = 1.26 per terminal); left 332 records,
                         2.76M terminals
    prep-TSKAJXY-WKGUESB 1.43 leaves/terminal, 16.9 ms/leaf; left 53 records
  => about 12 + 14 + 1 = 27 worker-hours, i.e. about 6.8 h with four workers (5.4 h with five); the 8293089898 part
  rests on one record.  bin/eta.py prints a per-family estimate (its figure for 8293089898 is too high: it uses the
  v3 timing of 16608 stored in results/).

## FIFTH WORKER BACK, ON THE REVERSED QUEUE (2026-12-19 16:07 UTC)
- 22,036 of 23,242 proved, 0 not proved.  Family prep-7550003505 runs faster than the 14:50 estimate (1,146 records in
  76 minutes with four workers).
- Available memory 60 GB, so V5 restarted, on data/queue1r.jsonl (= queue1 reversed, same jobs, same locks/results):
  it starts with prep-8293089898, the family whose cost rests on one record, so its real cost per record is known early
  and the two ends meet.  Guard: bin/memguard.sh V5 20 6600.
- 8293089898 from record 16608 with v4: 540 s for 27,545 archive terminals -> remaining 2.76e6 terminals = about 15
  worker-hours if the ratio holds (eta.py's 62.7 uses the v3 result file of that record).
- 2026-12-19 16:10 UTC  CLOSING PLAN (when no record is missing):
  1. python3 -I bin/final.py --write        -> reports/final.tsv (global, source, index, status, route, leaves, digest)
  2. second, independent run of a random sample (repeat evidence; digests must equal the first run's, also for records
     first proved by checker versions v1-v3):
       python3 -I bin/mkreplayq.py 400 20261219 > data/queue_replay.jsonl
       python3 -I bin/nlreplay.py Rk nlbase5 data/queue_replay.jsonl --threads 3 --search-bin nlsearch4 \
           --chunk-tokens 2000 --results results-replay --locks locks-replay     (k = 1..5)
     bin/nlreplay.py = bin/nlfleet.py with the certificate directory certs-<results name> (does not touch certs/).
  3. sums so far (22,052 records): kernel proving 54.5 h, search 10.2 h; the archive's native HOL Light time for the
     same records is 7,783 h (all 23,235 archive records: 9,275 h).
  4. copy reports/, results/ and a certificate manifest into the git worktree, commit.
- Git: 17ebfc0 was pushed from the host (origin/claude/nl-v4-fleet-and-tame exists); the worktree's .git file now
  points at the host path, so inside the sandbox use
  git --git-dir=/project/flyspeck-candle-project/.git/worktrees/flyspeck-candle-claude-nl-tame --work-tree=. ...
  Second commit 2ed468f (local).
- 2026-12-19 17:11 UTC  V5 stopped again by its guard (17:11:24 UTC, available 18 GB; runs/memguard.log): other users' load rose by
  about 20 GB between 16:06 and 17:11.  Fleet = V1-V4, 22,837 proved, 405 left (286 of prep-8293089898), about
  11 worker-hours = 2.8 h.  V5 is not restarted (38 GB available without it, a restart would sit at its guard).
  New last-line guard bin/memguard.sh V4 8: stops ONE NL worker below 8 GB available, to avoid a stall like 05:10.
- 2026-12-19 17:16 UTC  44 GB available again: V5 restarted (reversed queue, guard 20).  The tame p = 1 session TC (5 GB, guard 21)
  also runs again; order of shedding: TC, V5, then (below 8 GB) V4.
  bin/report.py writes reports/REPORT.md + reports/final.tsv from the rows (tested at 22,874 proved).

## ALL 23,242 RECORDS PROVED (last result 2026-12-19T19:25:03Z; this note 2026-12-19 19:25 UTC)
- bin/final.py: records 23242  proved 23242  missing 0  not proved 0.
- The last four (13402-13405, prep-TSKAJXY-WKGUESB sym) were the rest of the job V5 held when the guard stopped it at
  14:49; the forward workers had passed that queue position, so one more worker run on V1 took them (19:18-19:25).
- Running now: second run of a random sample of 400 records in three FRESH sessions R1-R3 (bin/nlreplay.py,
  results-replay/, logs runs/results-replay-R*.log) and the mutation test bin/mutate.py V1 12 20261219
  (reports/mutation.tsv).  Then bin/report.py.
- 2026-12-19 19:52 UTC  CLOSED.  reports/REPORT.md (written by bin/report.py from the rows):
    records 23,242, proved 23,242, missing 0, not proved 0; first result 01:29:29Z, last 19:25:03Z (19 Dec);
    kernel proving 68.4 h, search 13.0 h; archive (native HOL Light) time of the same records 9,274.9 h (ratio 114);
    leaves 17,613,063 against 23,807,608 archive terminals (0.74) on the checker routes;
    second run of 400 random records in fresh sessions R1-R3: 400 with the same digest;
    mutation test (12 records x 3 certificates): truncated and one-leaf certificates refused, stored ones proved, 0
    unexpected.
  Archives: reports/results.jsonl.xz, reports/certs.tar.xz, reports/results-replay.jsonl, reports/final.tsv.
  All NL sessions are stopped (live/old/*.done.*).  NOT DONE (see the last section of REPORT.md): one session holding
  all theorems / the direct run's last action still imports the legacy archive; clean rebuild of the base; second
  run of the whole corpus and of the special routes.

## 2026-12-21 05:57 UTC  ONE SESSION FOR ALL OF FLYSPECK: what exists (asked by the user on 21 Dec)

Checked directly in restored sessions (queries src/onesess_query.ml, src/onesess_load_compute.ml, benchmark
src/onesess_bench.ml = 2.25 million products a*b DIV 2^40 through Kernel.compute, no NL definitions needed):
- THE FULL-BUILD SESSION EXISTS: /project/flyspeck-candle-runs/v415-action295-corrected-ledger-continuation-dev-001
  (previous worker, state after build action 295 of 297 actions numbered 0..296; linked as ckpt/direct295; restore:
  ROOT=/project/flyspeck-candle-runs/nonpromotable-dev-link-cc36ecadd-1109fdf-attempt-001 bin/live.sh start QD direct295,
  ready after 88 s by the session log).  Its answers (log live/old/QD.1797832283/log):
    QAX axioms=3
    QCONST the_kepler_conjecture yes
    QCONST the_nonlinear_inequalities yes
    QCONST import_tame_classification yes
    QCONST tame yes
    QCONST PlaneGraphs yes
    QCONST iso_fgraph yes
    QCONST tame_archive_lists yes
    QCONST archive yes
    QCONST deserialization yes
    QCONST Cexp_mul no
    QCONST cval_sum no
    QACTIONS events=296
    QLOADED files=336
    QDESER no deserialization axiom
    QMAIN hyps=0 |- import_tame_classification /\ the_nonlinear_inequalities
  So: 3 axioms, no deserialization axiom, every constant of the final statement, and the theorem
  The_kepler_conjecture.tame_nonlinear_imp_kepler_conjecture.  The last action (nonlinear/mk_all_ineq.hl) is what the
  previous worker ran with the legacy import (axiom `deserialization`, 4 axioms; post-296 checkpoint
  v421-action296-validation-recovery-dev-001; v419's time.txt: 3:11:28 elapsed, max RSS 18 GB).
- Kernel.compute is NOT loaded there, but `loads "/project/flyspeck-candle-nlwork/root1/candle/compute.ml"` works
  (45 s after the session was ready, axioms still 3; `loadt` does not exist in that session, and a
  relative path fails: the session's directory has no candle/).
- Arithmetic speed of Kernel.compute, same benchmark: full-build session 0.94 s, NL base nlbase5 0.73 s.
  So the full-build session has the fast arithmetic of the NL lineage (a cold core of the dev runtime needed 79-93 s
  for the NL benchmark that takes 4.5 s in the NL base, section of 19 Dec).
- MY NL BASE nlbase5 IS NOT A FULL BUILD: QACTIONS events=170, no constant import_tame_classification, no
  tame_archive_lists (log live/old/Q1.1797832560/log is the benchmark session; the query output is in the session before it).
  A replay of the certificates in the nlbase5 lineage would therefore NOT lead to the Kepler theorem in one session:
  the single-session work must be done in the full-build session.
NOT TRIED: loading Solovyev's theory, the previous worker's stock-base support files and my checker sources
(nl0 .. v4f) into the full-build session; running mk_all_ineq.hl with proved theorems in place of the import;
the tame scripts on Flyspeck's own constants there.
