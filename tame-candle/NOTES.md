# Tame-graph classification natively in Candle: research notes

Started 2026-12-19T07:53Z at the user's request (side track beside the NL fleet; work area /project/flyspeck-candle-tame).

## What exists (read, not re-derived)
- Target: `|- import_tame_classification` = !g. PlaneGraphs g /\ tame g ==> ?y. y IN archive /\ iso_fgraph (fgraph g) y,
  the one remaining premise of the final Flyspeck theorem besides the nonlinear inequalities.
- Isabelle side: AFP Flyspeck-Tame 2014-08-28 (15,298 lines of theories; the enumeration is run by generated ML code,
  `eval`; for p = 1,2,3 the archive comparison is even skipped by default (cond_eval)).
  Isabelle2014 + the AFP entry are installed in /project/tools.
- Previous worker's lane (docs/Candle_tame_graph_reflection_plan_v2_2026-10-06.md in flyspeck-candle-project): replay of
  next_tame inside Kernel.compute + HOL reproof of the completeness theory. Nothing of the general proof was ported; the
  reflected enumerator disagreed with Isabelle (239 visits instead of 312,763 for p = 0) and the lane was parked.
- Scale (AFP ArchStat.thy): generated nodes 312,764 / 134,291,356 / 1,401,437,009 / 334,466,383 for p = 0..3
  (1.87e9 in all), final visits 501 / 27,050 / 301,560 / 19,120, classes 9 / 1,105 / 15,991 / 1,657.

## My reference enumerator
- ref/tame_enum.py: direct transcription of the AFP definitions (Graph, FaceDivision, Enumerator, Plane, Plane1, Tame,
  Generator, TameEnum). First run, p = 0: visited 312,763, final visits 501, next_tame0 children 322,944, retained
  312,762, maximum frontier 96 = the decoded Isabelle traversal of the previous worker's audit, in 56 s of Python
  (their Isabelle `value` run: 8 h).
- ref/tame_enum.c: C port (faces by position; 1.8-1.9 us per node). Identical to the Python transcription on p = 0
  (same counts, same 501 final graphs in the same order).
- ref/iso_check.py: canonical forms of plane graphs (all start darts, both orientations). Finals against the Flyspeck
  archive (formal_graph/archive/*.ML; 9 / 1,253 / 16,080 / 2,373 graphs = 19,715):
    p = 0:  501 final visits ->  9 classes = the 9 Tri graphs, none missing, none unreached.
    p = 1:  29,318 final visits -> 1,253 classes = the 1,253 Quad graphs, none missing, none unreached.
- Counts with the final constants (the AFP ArchStat figures are from older constants):
    p = 0: visited 312,763, finals 501.
    p = 1: visited 134,699,467, finals 29,318, next_tame0 children 135,774,923 (C: 236 s).
    p = 3: visited 585,521,903, finals 29,740 (C: 870 s).   p = 2: running.
  Largest graphs seen before the notame filter: 19 vertices, 26 faces, face length 16, degree 9.

## The enumeration inside Kernel.compute (08:13)
- src/gen.py: generator from a small first-order language (s-expressions) to HOL definitions over cval: plain
  definitions and primitive recursion over the pair structure of the first argument (define by constructor clauses; the
  code equation f l .. = Cexp_if (Cexp_ispair l) STEP BASE is proved by cases). Fuel is a shared binary tree
  (mkfuel of a list of length d has 2^d leaves), so there is no recursion over numbers anywhere.
- src/tame.sx (60 functions, about 230 lines): next_tame transcribed from the AFP definitions with lists as pairs;
  src/tame_cv.ml is generated. All definitions and code equations load without change (30 s).
- Session: a cold start of the FAST runtime binary works with a small heap:
    RT=/project/flyspeck-candle-runs/nonpromotable-dev-link-cc36ecadd-1109fdf-attempt-001, ROOT=nlwork/root1 (root0 with
    that binary's config_enc_str.txt), bin/mkckpt.sh tcore4g 4096 900 src/core.ml -> ckpt/tcore4g (core HOL + compute,
    139 s to build, 5 GB RSS). Live session T1 = live.sh start T1 tcore4g with ROOT=root1.
- Results (src/test1..3.ml): after 256 / 4,096 / 32,768 steps the four counters equal the reference's.
  COMPLETE p = 0: |- tg_main 0 (19 zeros) master outs = (empty stack, 312763, 501, 322944, 312762) in 129 s
  = 0.41 ms per visited state (unoptimised, faithful list code; includes 211,525 idle fuel steps).
  The previous lane's reflected enumerator stopped after 239 visits; its first benchmark cost ~2 ms per child.
    p = 3:  29,740 final visits -> 2,373 classes = the 2,373 Hex graphs, none missing, none unreached.
  (p = 2 enumeration still running in C when this was written: ref/count2.out, finals in ref/finals2.txt; then
   python3 -I ref/iso_check.py ref/finals2.txt .../formal_graph/archive/Pent.ML.)

## Assessment (first pass)
- The in-kernel computation is feasible. Faithful list code: 0.41 ms per state; states with the final constants:
  0.3M + 134.7M + (p = 2: roughly 2-2.5e9, pending) + 585.5M. Unoptimised that is about two weeks in ONE session
  (one closed theorem needs one kernel); a small 5 GB session is enough for the computation itself.
  Levers: cheaper data layout (per-vertex counts kept in the graph, squander bound not recomputed), each needing an
  equivalence proof; a factor 3 looks reachable.
- The general proof is the larger half: of the AFP entry's 15,298 lines about 13,000 are needed (FaceDivisionProps 4,942,
  Invariants 2,826, ListAux 1,122, ScoreProps 725, PlaneProps 680, GeneratorProps 537, GraphProps 437, EnumeratorProps
  429, LowerBound 297, ...); Worklist, Tries, Maps, Arch*, most of PlaneGraphIso are not (final graphs are matched to the
  archive by checked vertex maps). Flyspeck's HOL side has the definitions (tame_defs2.hl) but proves the other
  direction (hypermap -> PlaneGraphs); nothing of the completeness argument exists in HOL Light.
- Glue: typed HOL specification = Flyspeck's constants (next_plane, PlaneGraphs, tame, archive, iso_fgraph), refinement
  to the cval program (the generator can emit both sides), hint checking for the ~350,000 final visits.
- 08:36 p = 2 finished in C (2,179 s): visited 1,401,467,106, finals 302,410, next_tame0 children 1,428,474,850,
  maximum frontier 2,747. TOTAL with the final constants: 2,122,001,239 visited states, 361,969 final visits
  (0.31M + 134.70M + 1,401.47M + 585.52M). At 0.41 ms per state: 10 days in one session, unoptimised.
  Archive check of the p = 2 finals against Pent.ML started (ref/iso_check.py, result in the task output / rerun).
- 08:40 In-kernel prefixes of p = 1, 2, 3 (2^15 states each, src/test4.ml): counters equal the C reference
  (p=1 33318/33161, p=2 one final, 33710/33410, p=3 34668/34078); 0.31 / 0.27 / 0.25 ms per state.
- Where the time goes (src/bench.sx, src/test5.ml; a 14-vertex graph from the p = 0 search, 4,096 repetitions):
    squanderLowerBound 84 us, notame 38 us, makeFaceFinal 12 us, one candidate (duplicate-edge test + subdivFace)
    133 us, all of next_tame0 372 us, with the final filter 402 us.
  So subdivFace/splitFace dominates (sequential mapAt/replace over the per-vertex face lists, two between's), then the
  squander bound recomputed at every state. A one-pass face-list update, notame on the changed vertices only and a
  cheaper bound would plausibly bring a state to ~0.1-0.15 ms (3-4 days for the 2.12e9 states); each needs an
  equivalence proof against the Flyspeck definitions, some under the distinct-vertices invariant.
- The HOL Light definitions (tame_defs2.hl: splitFace, subdivFace0, generatePolygon, next_plane, planeGraphsP,
  PlaneGraphs = UNIONS over ALL p) are faithful transcriptions of the AFP ones; for p >= 4 the seed's final face has
  7 or more vertices, so no descendant is tame (tame9a) - a small lemma, no computation.
- 08:56 p = 2 archive check (ref/iso_check.py finals2.txt Pent.ML): finals 302410  classes 16080  | archive graphs 16080  classes 16080  | finals not in the archive 0  archive classes not reached 0

## Certifying enumeration: a light proof design (11:25 UTC, 19 Dec)
Question: must the 13,000 Isabelle lines (invariants of the generation, FaceDivisionProps, ScoreProps, LowerBound) be
ported?  Answer so far: NO.  Flyspeck's PlaneGraphs is defined with the canonical generator next_plane (minimal face,
minimal vertex) itself, so completeness = "every pruned branch has no final tame descendant".  All pruning tests are
justified by facts that are MONOTONE along next_plane steps for purely syntactic reasons (no invariant of the graph):
  - FILTER SND (faces g) only gains elements (splitFace replaces a nonfinal face by nonfinal faces: the final part of
    the list is literally unchanged; makeFaceFinal inserts one final face);
  - the face list at a vertex whose faces are all final never changes (replace of an absent element is the identity);
  - countVertices, the length of every per-vertex list and its final part only grow.
Facts about the node itself that the Isabelle proof derives from invariants (faces at separated vertices are different
faces of the graph, ...) are CHECKED on the node by the kernel computation instead (a certificate: the chosen vertex
set, its relevant face lists pairwise different and members of the face list).
PROVED in Candle (session T1 = ckpt tcore4g + proof/defs.ml, standalone copies of the Flyspeck definitions;
proof/mono1.ml, mono2.ml, mono3.ml, about 330 lines, every lemma went through):
  NEXT_PLANE_MONO  |- MEM g' (next_plane p g) ==> mono g g'
  RTC_MONO         |- RTC (\x y. MEM y (next_plane p x)) g h ==> mono g h
  PRUNE_THM        |- RTC (..) g h /\ tame h ==>
                        countVertices g <= 15 /\
                        (!v. v < countVertices g /\ v < LENGTH (faceListAt g)
                             ==> degree g v <= (if except g v = 0 then 7 else 6)) /\
                        (!v. .. ALL SND (facesAt g v) /\ ~(except g v = 0) /\ degree g v = 6
                             ==> vertextype g v = (5,0,1)) /\
                        (!vs. cert g vs ==> lbv g vs < squanderTarget)
  (cert g vs: every v in vs is below countVertices, all its faces final, except = 0 or type (5,0,1); the relevant
   face lists (all faces at v / its triangles) flattened are duplicate-free and members of faces g.
   lbv g vs = sum of the vertex bounds + squanderFace over the final faces outside those lists.)
Reference check of the run-time conditions on the whole search tree (ref/tame_enum2.c = tame_enum.c + checks; output
ref/cert<p>.out): certificate valid, lbv = the AFP squanderLowerBound at every use, faces pairwise different, final
face of every generated child has exactly i vertices:
  p = 0: 0 failures in 312,763 states (126,368 states need a certificate).
  p = 1: 0 failures in 134,699,467 states (117,276,563 need a certificate, 8.6 faces each on average; the size test
         skips 976,681,686 index patterns and generates 268,995,109).
  p = 2, 3: running (cert2.out, cert3.out).
Still to do for the full theorem (all of it syntactic or computational, none of it needs the Isabelle invariants):
  (a) the size test (skip polygon size i when bound + squanderFace i reaches the target): needs "the new final face
      has i vertices".  Plan: the final face depends only on (face, counter, pattern) (a face-only recursion sdf),
      a naturality lemma under an injective renaming (uniq (FST f), vertices below countVertices: checked on the node),
      and a finite table for the canonical faces [0..m-1], m <= 16, by Kernel.compute.  Checking every skipped
      pattern at run time instead would cost about +50% (skipped patterns are 3.6 x the generated ones for p = 1).
  (b) coverage induction: covered p g := every final tame h reachable from g is in the archive up to iso; rules
      prune / final / step; p >= 4 by the persistent final face of the seed (tame9a).
  (c) refinement: the cval program computes the HOL functions (mechanical, about 60 functions).
  (d) final graphs: checked vertex map into the archive (iso_fgraph), 361,969 final visits.
Cost estimate of the certifying run: about 0.4 ms per state (0.31 + certificate + face checks) => about 240 CPU-hours
for the 2.12e9 states.  The tree can be cut at a frontier and the subtrees proved in parallel sessions (5 GB each) at
the same evidence standard as the NL records (theorems from parallel sessions); ONE closed theorem in one session
would still take about 10 days unoptimised.
- 11:34 UTC Coverage skeleton PROVED too (proof/mono4.ml; session checkpoint nlwork/ckpt/tproof1 = tcore4g + defs + mono1..4,
  restart: ROOT=nlwork/root1 nlwork/bin/live.sh start T1 tproof1; 3 axioms, no hypotheses):
    covered G p g <=> !h. RTC (\x y. MEM y (next_plane p x)) g h /\ finalGraph h /\ tame h ==> G h
    MAIN_REDUCTION |- (!p. p <= 3 ==> covered G p (Seed p)) ==> (!g. g IN PlaneGraphs /\ tame g ==> G g)
                      (p >= 4 by SEED_BIG: the seed's final face of p + 3 vertices persists, tame9a)
    COV_FINAL      |- finalGraph g /\ (tame g ==> G g) ==> covered G p g
    COV_STEP       |- ~finalGraph g /\ (!g'. MEM g' (next_plane p g) ==> covered G p g') ==> covered G p g
    COV_PRUNE      |- (more than 15 vertices \/ a degree above the bound \/ a final exceptional vertex of degree 6
                       and wrong type \/ ?vs. cert g vs /\ squanderTarget <= lbv g vs) ==> covered G p g
    POLY_SKIP      |- ~SND f /\ MEM f (faces g) /\ cert g vs /\ squanderTarget <= lbv g vs + squanderFace
                        (LENGTH (FST (sdf f (countVertices g) (the (HD vos)) 0 (TL vos))))
                      ==> covered G p (subdivFace g f vos)      (sdf = the face-only recursion of subdivFace0)
  So the whole mathematical content of the completeness proof is about 600 lines here.  With G h := ?y. y IN archive
  /\ iso_fgraph (fgraph h) y, MAIN_REDUCTION's conclusion is import_tame_classification.
  Flyspeck's definitions for the last step: iso_fgraph g1 g2 = ?phi. is_iso phi g1 g2; is_pr_Hom compares the sets
  of rotation classes (IMAGE (__cong)) of the mapped faces; archive = set_of_list tame_archive_lists.
  Candle note: an ML name with a capital first letter and a lower-case second one (Seed, PlaneGraphs) is read as a
  constructor ("Undefined constructor"): bind such theorems to lower-case names.
  A tactic that loops (MESON on a wrong subgoal) blocks the session for good: restart from the checkpoint.
  NEXT (staged, each stage leaves files): (2) a typed first-order executable specification in HOL (x_ functions) with
  its soundness from the COV rules; (3) generator gen2.py: typed DSL -> HOL definition + cval definition + refinement
  theorem c_f (enc x) = enc (x_f x) by a uniform tactic (encoders pushed to the leaves); (4) iso check + archive;
  (5) the complete p = 0 theorem as a demonstrator (312,763 states, minutes of Kernel.compute).
- 12:02 UTC TYPED LAYER (the route to an actual theorem; the earlier untyped src/tame.sx stays as the speed reference):
  src/gen2.py: typed first-order DSL -> x_NAME (typed HOL definition), c_NAME (cval definition + code equation) and
  r_NAME |- c_NAME (enc x..) = enc (x_NAME x..), proved by ONE uniform tactic (proof/enc.ml: encoders en_bool, en_list,
  en_prod, en_opt and rules that push an encoder to the leaves; PURE_REWRITE + REFL).  src/tame2a.sx (generation, 65
  functions) and src/tame2b.sx (certificate, isomorphism test, worklist machine x_step / x_run, 56 functions): all 121
  definitions and refinement theorems went through without a single manual proof.
  VALIDATION (proof/drv.ml, run0b.ml): c_run for p = 0 with 2^20 steps inside Kernel.compute: 238 s, final state
  stack empty, all 501 hints consumed (ref/mkhints.py: archive index + vertex map per final graph, checked in the
  kernel by x_findiso), ok = 1, 488,424 graphs popped = ref/count_pops.py (independent Python count: 488,424).
  Layer B (hand proofs, typed world, proof/layb1.ml layb2.ml layb3.ml layb3b.ml): the x_ functions are the Flyspeck
  functions: replace, mapAt, betwn, nextElem, splitFace, makeFaceFinal, subdivFace0, subdivFace, indexToVertexList,
  duplicateEdge, containsDuplicateEdge, enumerator 3, generatePolygon, minimalFace/Vertex and
     X_CHILDREN0 |- x_shapeok g [3] ==> x_children g [3] = next_plane 0 g
  (x_shapeok = run-time check that EL / HD are meaningful at this node: face nonempty, its vertices below the lengths
  of heights and faceListAt, per-vertex face lists hold nonempty faces, index patterns below the face length).
  Session checkpoint: nlwork/ckpt/tproof3 (= tproof2 + tame2a_gen + tame2b_gen + hints0 + drv + layb1..3b).
  Reference: p = 3 certifying C run finished: 0 failures in 585,521,903 states; the size test skips 26.1e9 patterns
  against 1.16e9 generated ones, so the static "new face has i vertices" lemma is needed for p >= 2 (run-time
  checking of skipped patterns is out of the question there).

## RESULT (12:10 UTC, 19 Dec): the complete p = 0 case is a theorem in Candle
  tame_p0  |- !g. g IN planeGraphsP 0 /\ tame g ==> ?y. MEM y tri_archive /\ iso_fgraph (fgraph g) y
  (0 hypotheses, the 3 standard axioms; session T1, checkpoint nlwork/ckpt/tproof4;
   tri_archive = the 9 graphs of formal_graph/archive/Tri.ML.)
How it is put together (load order: defs mono1 mono2 mono3 mono4 enc tame2a_gen tame2b_gen hints0 drv run0b layb1 layb2
layb3 layb3b layb4 layb5 layb6 final0 final0b; all in proof/, the _gen files from src/gen2.py):
  1. mono1..4 (720 lines): pruning soundness and the coverage rules, from monotonicity alone (see above).
  2. gen2.py + tame2a.sx + tame2b.sx: typed program x_run and its cval twin c_run, 121 refinement theorems, automatic.
  3. layb1..6 (955 lines): the typed functions are Flyspeck's functions; x_pruned g ==> covered G p g (X_PRUNED);
     ISOTEST_SOUND |- x_isotest f1 f2 ph ==> iso_fgraph f1 f2 (rotation classes: ROTATE_INV, CONG_ROT; injectivity
     from a duplicate-free map list); STEP_INV / RUN_INV: every step of the worklist machine keeps "if still ok then
     coverage of the new stack gives coverage of the old one"; COVER_FROM_RUN; CLASSIFY0.
  4. final0/final0b: Kernel.compute on c_run (2^20 steps, 238 s) |- c_run .. = (empty stack, no hints left, 1, 488424);
     r_run and the encodings of the inputs (PURE_REWRITE_CONV with the push rules) turn it into
     x_run fuel ([Seed 0], hints, T, 0) [3] tri_archive = ([], [], T, 488424); injectivity of the encoder; done.
Hand-written in total: about 1,750 lines of proof + 290 lines of program + the 400-line generator.
WHAT IS NOT DONE / CAVEATS
  - The definitions are textual copies of Flyspeck's (proof/defs.ml, differences D1-D5 listed there; iso part in
    layb5.ml) in a small core session, not Flyspeck's constants in the session that has loaded Flyspeck.  To integrate:
    replay the scripts there (MAP/FILTER vs the ssreflect map/filter, C_EL, sumn need one bridging rewrite each) and
    use tame_archive_lists instead of tri_archive.
  - p = 1, 2, 3 need (a) X_ENUM for inner = 4, 5, 6 and x_children for general p (easy, POWER unfolding);
    (b) the size test: POLY_SKIP is proved, missing is "the new final face has i vertices" without run-time work
    (naturality of the face-only recursion sdf under an injective renaming + a table for the canonical faces
    [0..m-1]; plan above); (c) the computation: about 0.5-0.8 ms per state with the typed program as it is, i.e.
    300-470 CPU-hours for 2.12e9 states, or one session for 2-3 weeks; parallel 5 GB sessions give per-subtree
    theorems (covered G p g_i) that a final session can only take as hypotheses, like the NL conjunction.
  - Speed: the typed program is a faithful transcription (ITER-free orbit table, no other optimisation); every
    optimisation is one more Layer B lemma.
- 12:24 UTC Towards p = 1, 2, 3 (checkpoint nlwork/ckpt/tproof5 = tproof4 + layb7 layb8 layb9 tame2c_gen layb10 tab2):
  layb7: X_ENUM |- 3 <= inner /\ inner <= 6 ==> x_enum inner (iota 0 (SUC (outer - 2))) (outer - 1) = enumerator inner
         outer (POWER unfolded), X_GENSIZES (the size loop is flatten (MAP (\i. generatePolygon i v f g) szs)).
  layb8: naturality of betwn, nextElem, nextVertices, hideDups, indexToVertexList and of the face-only subdivision
         sdf under an injective renaming phi with phi (c0 + t) = c1 + t (NAT_SDF).
  layb9: SDF_LENGTH |- tabprop M /\ uniq vs /\ ALL (\x. x < c) vs /\ 3 <= LENGTH vs /\ LENGTH vs <= M /\ pv < LENGTH vs
         /\ 3 <= i /\ i <= 6 /\ MEM is (enumerator i (LENGTH vs)) ==> LENGTH (FST (sdf (vs,F) c (the (HD vos)) 0
         (TL vos))) = i   with vos = indexToVertexList (vs,F) (EL pv vs) is   (renaming rphi vs c of [0..m-1]).
  src/tame2c.sx (11 functions, generated like the others): x_sdf, the table check x_tabms, and the worklist step
         with the size test (x_kept, x_step2, x_run2).
  layb10 + tab2: the table check for faces of 3..18 vertices, every start vertex, every pattern of the sizes 3..6,
         run by Kernel.compute in 14 s, gives   tabprop18 |- tabprop 18.
  (For faces of 1 vertex the claim is false, hence the bound 3; x_kept only skips sizes when the face has 3..18
   distinct vertices below countVertices and the certificate is valid, otherwise it generates every size.)
  LEFT for p >= 1: soundness of x_step2 (POLY_SKIP + SDF_LENGTH + X_GENSIZES), then the runs.
  Candle trap: REWRITE_TAC[GSYM (CONJUNCT1 MAP)] loops (every [] becomes MAP f []); the session must be restarted.

## PROOF SIDE COMPLETE FOR ALL p (12:29 UTC, 19 Dec; checkpoint nlwork/ckpt/tproof6)
  layb11: X_CHILDREN_GEN (x_children g ks = the size loop of next_plane, for any ks of sizes 3..6 under x_shapeok),
          SKIP_COVER (a child of a skipped size is covered: POLY_SKIP + SDF_LENGTH + tabprop18 + X_LBVX),
          KEPT_COVER |- p <= 3 /\ ~finalGraph g /\ x_shapeok g (x_kept g szs) /\ ALL (covered G p) (x_children g
                        (x_kept g szs)) ==> covered G p g          (szs = upt 3 (SUC (maxGon p)))
  layb12: STEP2_INV, RUN2_INV (inv3 = inv2 with p), and
    COVER_FROM_RUN2 |- p <= 3 /\ x_run2 fuel ([g0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c)
                       ==> covered (garch arch) p g0
    COVER_PARTIAL   |- p <= 3 /\ x_run2 fuel ([g0],hs,T,0) (..) arch = (stk',hs',T,c) /\ ALL (covered (garch arch) p)
                       stk' ==> covered (garch arch) p g0      (a run cut at a frontier = the stack)
    CLASSIFICATION  |- (!p. p <= 3 ==> covered (garch arch) p (Seed p))
                       ==> !g. g IN PlaneGraphs /\ tame g ==> ?y. MEM y arch /\ iso_fgraph (fgraph g) y
  So import_tame_classification (for these copies of the definitions) is reduced to FOUR KERNEL RUNS of c_run2
  (p = 0, 1, 2, 3) with their isomorphism hints; everything else is proved.  Small lemma still to add when the
  runs use one archive per p: covered (garch a) p g ==> covered (garch (APPEND a b)) p g (monotone in the archive).
  Proof sizes now: mono1-4 720, enc 146, layb1-12 about 1,900 lines; programs tame2a/b/c.sx 350 lines.
  COST: p = 0 took 238 s for 488,424 pops (0.49 ms per pop).  Pops for p = 1, 3 are being counted by
  ref/tame_enum3 (pops<p>.out); expect a few hundred CPU-hours for all p with the program as it is (x_pruned and
  x_kept each recompute the vertex choice, certificate and bound; sharing them and cheaper duplicate-edge tests
  are the obvious first optimisations, each a small change of Layer B).
- 12:38 UTC The size-test machine is validated and bound to a theorem for p = 0:
  c_run2, 2^20 steps: stack empty, 0 hints left, ok, 488,424 pops (376 s = 0.77 ms per pop: x_kept recomputes
  the certificate that x_pruned already computed);  proof/final2.ml: tg_cover_thm p d hints arch known  (general:
  seed and size-list theorems for the concrete p, encodings, r_run2, injectivity, COVER_FROM_RUN2) gives
     cover_p0 |- covered (garch <Tri archive>) 0 (Seed 0)        (0 hypotheses).
  Reference, certifying C run, ALL FOUR p: 0 failures (p = 2: 1,401,467,106 states, 28.4e9 skipped patterns against
  2.88e9 generated).
  Pops of the machine (ref/tame_enum3, = 1 + all generated children of expanded nodes): p = 0: 488,424;
  p = 1: 238,745,781 (1.77 per visited state); p = 3: running (ref/pops3.out).
  => cost with the program as it is: p = 1 about 32-51 CPU-hours (0.49-0.77 ms per pop), all p about 500-800
  CPU-hours; sharing the certificate between x_pruned and x_kept and cheaper duplicate-edge tests should halve it.
  ref/mkhints.py now writes the archive in chunks of 20 graphs (one long ML list literal compiles for many minutes);
  proof/hints1.ml = hints for the 29,318 final visits of p = 1 against Quad.ML (1,253 graphs, all hit).
- 13:06 UTC p = 1 first attempt (run2b.ml in T1, 4 GB heap): all 29,318 hints + 1,253 archive graphs as one input term:
  2^12 pops took 57 s (fixed cost of the big input term), the following 2^16 call killed the session ("Program exited
  with nonzero exit code": heap).  So the big runs need a chunk protocol with hints per chunk (and care with the
  archive term).  Pops: p = 3: 1,061,388,896.
  With the user's leave two Fable agents work until 17:00 UTC: (A) speed of the machine (session TA, files sp_*,
  report SPEED.md), (B) run infrastructure: chunks, hints per chunk, resume, frontier splitting, validation on p = 0
  and a p = 1 prefix (session TB, files rn_*, report RUNS.md).  bin/agentguard.sh stops TB below 26 GB and TA below
  25 GB available memory (the NL guard acts at 24 GB).  My own session T1 is gone (not restarted, to save memory).
- 13:26 UTC Fidelity of the copied definitions, checked mechanically (audit/cmpdefs.py): the 94 definitions of
  proof/defs.ml and of the isomorphism part of proof/layb5.ml were compared with the definitions of the same constants
  in Flyspeck's tame_defs.hl, tame_defs2.hl, import_tame_classification.hl, hypermap.hl after removing only the
  documented differences (new_definition', map/filter -> MAP/FILTER, overloaded `vertices` -> FST, (#!# h x) ->
  EL x h, ((~=) a b) -> ~(a = b), whitespace and parentheses): 92 identical, 0 different, 2 without a counterpart in
  those files: sumn and flatten, which Flyspeck takes from jHOLLight/Examples/seq-compiled.hl as `sumn = foldr (+) 0`
  and `flatten = foldr cat []` (mine are the corresponding recursion equations; one bridging lemma each).
  ITER, RTC (HOL Light library there) are not covered by the script.  The comparison ignores parentheses, so it
  relies on the text having been copied (it was).
  Flyspeck's archive: tame_archive_lists is built in tame/good_list_archive.hl from Archive_all.tame_list
  (formal_graph/archive/archive_all.ml, 19,715 entries); Tri/Quad/Pent/Hex.ML were generated from it
  (make_archive.hl).  audit/cmparch.py compares the collections (result below when it has run).
- 13:26 UTC audit/cmparch.py: archive_all.ml has 19,715 distinct entries and is, literally (same face lists, same
  order), Tri.ML ++ Quad.ML ++ Pent.ML ++ Hex.ML: positions 0-8, 9-1261, 1262-17341, 17342-19714.  So
  tame_archive_lists = APPEND tri (APPEND quad (APPEND pent hex)) for the four per-case lists, and the per-case
  coverage theorems combine through "covered is monotone in the archive list".
- 13:35 UTC (19 Dec) VERSION CONTROL.  Until now nothing of this directory was in git.  The user expects regular pushes.
  Local branch claude/nl-v4-fleet-and-tame of /project/flyspeck-candle-project, in its own worktree
  /project/worktrees/flyspeck-candle-claude-nl-tame (based on the published origin/codex/nl-bounded-group83-v1, so it
  carries none of the previous worker's 65 unpublished commits): directories nl-fleet-v4/ and tame-candle/ are COPIES
  of the two work areas (rsync, then `git add <the two directories>`, commit).  First commit 17ebfc0.
  NOT PUSHED: this session has no GitHub credentials (git push --dry-run: "could not read Username").
  Not in the commit: ckpt/, live/, runs/, root0, root1, certs/ and results/ (to add when the fleet is done),
  ref/finals*.txt, compiled binaries, the agents' sp_* and rn_* files (to add when they have finished).

## AGENTS' RESULTS (2026-12-19 16:33 UTC; both agents finished, sessions TA and TB stopped)
- Speed agent: SPEED.md.  New proved machine c_run7 (src/sp_tame7.sx, proof/sp_layb18.ml: STEP7_INV, RUN7_INV,
  COVER_PARTIAL7, COVER_FROM_RUN7; stack entries (graph,(table,facesum)), the last two are unproved advice).  Complete
  p = 0 run 67.7 s against 371.4 s of c_run2 (5.5x), 322,945 pops instead of 488,424; p = 1,2,3 prefixes 0.08-0.13 ms
  per reference pop.  Estimate for all p: 105-110 CPU-hours (p = 1: 8.6, p = 3: 24-31, p = 2: 71), an extrapolation
  from prefixes of 0.04-0.7% of the trees.  Final checkpoint tspeed7; load order in SPEED.md section 6.
  Traps it found: a run that returns a stack of several thousand graphs kills the 4 GB session (use c_runcnt7 or cut
  where the stack is small); proof/hints1.ml with 20 graphs per statement loads too slowly (one statement per graph:
  ref/sp_mkhints_reduced.py); proof/final2.ml's GSYM sizes_th rewrite mangles the archive for p = 0 (sp_final.ml is
  the corrected driver).
- Run agent: RUNS.md.  Chunked runs with resume (bin/rn_drive.py, proof/rn_driver.ml, rn_lemmas.ml, rn_sub.ml): a chunk
  gets only the top stack segment and only the archive graphs its hints use; "time slices" = parallel pieces whose
  start stacks come from the C reference as untrusted data.  p = 0 theorem rebuilt from chunks; p = 1: 109 chunks of
  2^16 pops (6,287,681 of 238,745,781) equal to the reference, partial theorem rn_thm_p1run in checkpoint
  trun_p1run_end109.  Only c_run2 was exercised (the run function is the parameter rn_runfn).
  Hints and archives ready: proof/rn_hints2.ml, rn_hints3.ml, rn_arch2s.ml, rn_arch3s.ml (string format).
  p = 2 reference pops: 2,612,584,165.
- NOT YET DONE: the driver of RUNS.md with the machine of SPEED.md (c_run7 has another stack format); no complete
  kernel run for p >= 1.
- Git: commit c7b1f53 on claude/nl-v4-fleet-and-tame (local; without the large generated files proof/rn_hints2.ml,
  rn_hints3.ml, rn_arch2s.ml, runs/rn/*_start.txt and the compiled reference programs).

## FAST MACHINE + CHUNKED DRIVER JOINED; p = 1 RUN STARTED (2026-12-19 16:49 UTC)
- proof/rn7_lemmas.ml (rn_eng7, cvall7, RN7_CHUNK_GEN: the chunk lemma of rn_lemmas.ml for entries of type xgt7 and
  inv7) and proof/rn7_driver.ml (rn_driver.ml renamed rn_ -> rn7_, entries (graph,(table,facesum)); plus rn7_start,
  rn7_step, rn7_state, rn7_finish).  Both loaded without error at the first attempt (runs/rn7_load.log).
- bin/rn7_run.py: driver WITHOUT a reference table.  Every chunk gets more hints than it can use; the unused ones
  come back (the chunk theorem holds for any hint list), consumed = given - left, kept in the session (rn7_hpos).
  A chunk that stops with ok = 0 and no hint left is repeated with four times as many hints.
- Base checkpoint trun7_base = trun_base3 + the 15 files of SPEED.md section 6 up to sp_final7.ml + rn7_lemmas.ml +
  rn7_driver.ml.
- Tests (runs/rn7/p0test, p0cut): complete p = 0 in 20 chunks of 2^14 pops, and in 21 chunks of 2^15 with cuts
  (limit 32, top 16): both end with
    RN7RESULT hyps=0 axioms=3 hpos=501 pops=322945 |- covered (garch tri_archive) 0 (Seed 0)
  (322,945 = the C reference's count for this machine; 501 of 501 hints).  Per-call overhead about 2 s.
- p = 1 RUN: bin/rn7_run.py p1 --p 1 --hints proof/hints1.ml --arch-enc '!rn_arch_enc_p1' --d 18 --limit 1024
  --m 512 --give 512 --ckpt-seconds 1800   (session TC, log runs/rn7/p1/nohup.out and drive.log, progress.tsv;
  checkpoints ckpt/trun7_p1_<k>).  Expected at the end: pops 135,774,924, hints 29,318, about 8-9 hours.
  THE SAME COMMAND RESUMES the run (it restores the last checkpoint when the session is gone).
  Guard: bin/sessguard.sh TC 21 (stops the session below 21 GB available; the driver itself pauses below 22).
- 2026-12-19 17:05 UTC  p = 1 run STOPPED BY THE MEMORY GUARD at 17:04:52 UTC (available 20 GB; other users' load rose by about 15 GB)
  after 11 chunks = 2,883,584 pops, 3,077 hints, all ok; no checkpoint had been made yet, so the run starts again.
  Not restarted while five NL workers run and less than 33 GB is available.
  Measured on those chunks (runs/rn7/p1/progress.tsv): about 58 s per 2^18 pops + 0.045 s per hint used + 0.02 s per
  hint GIVEN (encoding by rewriting).  bin/rn7_run.py now supplies start value + twice the largest use of the last
  three chunks (was four times the last use), and a restore from the base checkpoint starts the run again.
- 2026-12-19 17:26 UTC  Second p = 1 attempt was shed at 17:25:10 UTC after 8 chunks, again before its first checkpoint (other users'
  memory bursts come every 10-20 minutes while five NL workers run).  Now SUPERVISED:
    MIN_START=30 GUARD=21 bin/rn7_supervise.sh p1 --p 1 --hints proof/hints1.ml --arch-enc '!rn_arch_enc_p1' --d 18
        --limit 1024 --m 512 --give 384 --ckpt-seconds 900 --chunk-timeout 600
  It starts the driver when 30 GB have been available for two minutes, stops session TC and the driver below 21 GB,
  and starts again from the last checkpoint; it ends when the run is finished, on a real driver failure (exit 2) or
  when runs/rn7/p1/STOP exists.  Log runs/rn7/p1/supervise.log.  Earlier attempts: progress.attempt1.tsv, .attempt2.tsv
  (identical numbers chunk for chunk: 77, 195, 284, ... hints).
- 2026-12-19 18:20 UTC  proof/rn7_fast.ml: fast encoding theorem for a chunk's hint list (three proved equations instantiated, a few
  inferences per number, instead of PURE_REWRITE_CONV at 20 ms per GIVEN hint).  It re-defines rn7_chunk / rn7_step
  only (no ref), so it may be sent to a session that holds a run; it switches itself on only if it gives the same
  theorem as the old conversion on a test list (line RN7FAST on).  Chunks 30-32: 70, 68, 61 s with 1,002 / 682 hints
  given (before: 90-95 s).  The driver sends it at every start: option --load proof/rn7_fast.ml.
  The supervisor did its job at 18:13:36 UTC (shed at 20 GB, restarted 18:17:56 from trun7_p1_25).
  Supervisor restarted with --load at 2026-12-19 18:20 UTC (same command + --load proof/rn7_fast.ml).

## p = 3 TEST, BIG-SESSION TEST, 16 GB REBUILD (2026-12-19 20:44 UTC)
- p = 3 prefix through bin/rn7_run.py (runs/rn7/p3test, session TD from trun7_base, d = 17): chunk 1 = 131,072 pops,
  20 hints (= the C reference's count), stack 1,143; chunk 2 KILLED THE SESSION inside compute after 40 s
  ("Program exited with nonzero exit code" between RNT a and RNT b): the top segment of 512 entries grows to
  thousands of entries within one chunk and the result term does not fit the 4 GB heap (SPEED.md saw the same).
  So p = 3 (max stack 7,313) and p = 2 (2,747) need a bigger heap; p = 1 (651) is fine in 4 GB.
- Tried: is Kernel.compute faster in the big NL-lineage session (nlbase5, 16 GB heap, full Flyspeck loaded)?
  NO: complete p = 0 run of c_run7 there 91.1 s (small session 67.7 s).  The 20x of the NL notes was arithmetic.
  For that test the generated files needed one change: the pattern variables tgt / tgh / tgk (tgt is a real
  constant of Flyspeck: 1.541) renamed to tgxt / tgxh / tgxk (copies in runs/big/); with that enc.ml and all
  *_gen.ml files load in the full Flyspeck session without error (runs/big_load.log).  To do in src/gen2.py when
  the development is moved to Flyspeck's own constants.
- Running: runs/rebuild16.sh = cold core tcore16g (16 GB heap, fast runtime binary, root1) + every file of the
  development in order (defs .. layb12, final2, rn_*, the 15 files of SPEED.md, rn7_*) -> checkpoint trun7_base16.
  First replay of the whole development from a cold start in one go.  Log runs/rebuild16.log.
- ONE CLOSED THEOREM needs all four runs in the SAME session (a theorem cannot move between sessions): p = 1 now
  runs in TC (4 GB lineage); a later p = 3 / p = 2 run in a 16 GB session is another session.  Either accept one
  theorem per session (as for NL), or run p = 0, 1, 3, 2 one after the other in the 16 GB session (about 1 min +
  9 h + 36 h + 86 h at the measured 0.23 ms per pop) and then apply CLASSIFICATION (needs the small lemma: covered
  is monotone in the archive, or one archive constant for all p).
- 2026-12-19 21:05 UTC  REBUILD FROM A COLD CORE DONE (runs/rebuild16.log): tcore16g + 51 files, about 5 minutes of loading, every file
  ends with its marker, no exception, REBUILD16 axioms=3; checkpoint trun7_base16 (3.0 GB file, session RSS 17 GB).
  Two old driver files end with lines that need the result of an earlier run of the old machine (final0.ml: a
  diagnostic with string_of_bool; final2.ml: cover_p0 from !tg_last2): the rebuild uses runs/rebuild/final0.ml and
  final2.ml = those files without these lines.  runs/rebuild16.sh (START_AT=<file> resumes in the live session).
- proof/rn7_arch.ml loaded there at the first attempt: GARCH_MONO, COVERED_ARCH_MONO,
    CLASSIFICATION4 |- (!y. MEM y a0 ==> MEM y arch) /\ .. /\ (!y. MEM y a3 ==> MEM y arch) /\
                       covered (garch a0) 0 (Seed 0) /\ .. /\ covered (garch a3) 3 (Seed 3)
                       ==> !g. g IN PlaneGraphs /\ tame g ==> ?y. MEM y arch /\ iso_fgraph (fgraph g) y
  (four runs, each with the archive of its own p, give the classification for any archive containing the four).
- Complete p = 0 in the 16 GB session (runs/rn7/p0b16): same RN7RESULT line (322,945 pops, 501 hints), but
  0.31 ms per pop against 0.21 in the 4 GB sessions: A BIG HEAP IS SLOWER (the 91 s of the nlbase5 test was the
  heap, not Flyspeck).  So p = 3 / p = 2 in 16 GB sessions cost about 48 h / 116 h in one session each.
  IDEA NOT DONE (would keep p = 3 / p = 2 in 4 GB sessions at full speed): a run function that stops stepping when
  the stack segment is longer than a limit (checked once per block of 2^7 steps), so that a chunk never returns
  thousands of entries; needs 3 small DSL functions, RUN7C_INV by INV7_TRANS, and the chunk lemma with two more
  arguments.
- Running: runs/rn7/p3test16 = 8 chunks of p = 3 in the 16 GB session (the 4 GB session died in chunk 2).
- 2026-12-19 21:09 UTC  p = 3 IN THE 16 GB SESSION PASSES where the 4 GB session died (runs/rn7/p3test16, 8 chunks, d = 17):
  chunk 2 returned a stack of 6,214 entries (the count of SPEED.md) and the run went on; 800,999 pops and 108 hints
  in 242 s = 0.30 ms per pop -> about 47 h for the 563.8e6 pops of p = 3 in one such session.  Session TF stopped;
  base checkpoint trun7_base16 is ready:
    MIN_START=40 GUARD=21 bin/rn7_supervise.sh p3 --p 3 --hints proof/rn_hints3.ml --arch-enc '!rn_arch_enc_p3'
        --base trun7_base16 --d 18 --limit 1024 --m 512 --give 256 --ckpt-seconds 1800 --chunk-timeout 900
        --load proof/rn7_fast.ml            (the supervisor's session name is TC: use another work area copy or
                                             add a --session option to bin/rn7_supervise.sh before running two)
  NOT STARTED: waits for the user's word (multi-day run).  p = 2 also needs proof/rn_arch2s.ml (Pent, 16,080
  graphs, never loaded) and, in plain archive mode, passes the whole archive to every call.

## 2026-12-20 00:55 UTC  GO-AHEAD FOR p = 3 AND p = 2; BLOCK-WISE RUN FUNCTION, OVERHEADS, 8 GB BASE

User (20 Dec): start p = 3 and p = 2, one theorem per session; NL follow-up (single-session replay) waits until
tame is done.

CORRECTION of an earlier claim: "a 16 GB heap is 45% slower" was WRONG.  The same 14 chunks of p = 3 (runs/rn7/p3m4
4 GB, p3m16 16 GB, identical protocol): 197.1 s against 179.8 s, the big heap is 9% FASTER.  The earlier figure
compared runs with different per-chunk costs (hint literals).  So the heap size is chosen for safety, not speed.

What was built and measured (all tested on complete p = 0 runs, same RN7RESULT line every time:
hyps=0 axioms=3 hpos=501 pops=322945 |- covered (garch tri_archive) 0 (Seed 0)):
- src/sp_tame11.sx -> proof/sp_tame11_gen.ml: x_longer7, x_stop7, x_run7b, x_run7w.  x_run7b = x_run7 in blocks of
  2^b steps; after a block the run returns when ok = false, the stack segment is empty, or it has more than `lim`
  entries.  proof/sp_layb22.ml: RUN7B_INV, RUN7W_INV (inv7; the early-return test plays no role).
  The chunk lemma RN7_CHUNK_GEN is used unchanged with crun := c_run7w BLK LIM, xrun := x_run7w blk lim
  (proof/rn7_bounded.ml: rn7_bounded b lim arch_enc).  d of rn7_step then counts BLOCKS.
- proof/sp_layb23.ml: inv7s = inv7 WITHOUT the ok guard (a stopped step returns its stack unchanged): STEP7C_INVS ..
  RUN7W_INVS, text of sp_layb18/22 with inv7s (script-made).  proof/rn7_lemmas_s.ml: RN7_CHUNK_GEN_S, the result's ok
  flag arbitrary.  So a chunk that stops because its hints are used up is a VALID chunk; the driver goes on with
  more hints (rn7_bounded_s, driver flag --okany).  A stop with hints left (a wrong hint) is still a failure.
- proof/rn7_hstr.ml: hints of a chunk as one string (rn7_step_s).  An ML list literal cost the REPL 17.5 ms per GIVEN
  hint (fit on the p = 1 run: 44.1 s + 0.0175 s per given + 0.059 s per used hint per 2^18 pops; 16% of its time).
- proof/rn7_opt.ml: (a) rn7_list_enc, list encodings by halving (the old encoders did one TRANS per element whose
  middle term holds the rest of the list: quadratic; the Pent archive of 16,080 graphs was still being encoded after
  50 minutes by rn_def_arch, rn7_def_arch does it in 21 s; fast encoder checked equal to the old one on the Hex
  archive); quotations moved out of function bodies (a quotation is PARSED at every evaluation: 34 parses = 5 ms per
  hint); (b) rn7_eqs: only the 127 of 207 code equations that the run function reaches; (c) rn7_cut with
  rn7_halving: a top segment above the limit is halved until it fits; (d) rn7_arch_fun (archive as a function
  constant with a code equation) is NOT used: an equation with the Hex archive as right-hand side costs 3.8 s in
  EVERY compute call (measured, runs/rn7/opt_test4.ml), the literal inside the term 0.46 s.
- Where a chunk's time goes (runs/rn7/timing_chunk.ml, p = 3, 4 GB): every kernel step compares whole terms; about
  1 ms per stack entry and pass (an entry of p = 3 is about 5,400 term nodes), about 3 ms per entry given to a chunk
  and 5 ms per entry returned.  Fixed cost per chunk now about 0.5 s (p = 0), plus the archive literal (Hex 0.5 s,
  Pent about 3 s + traversals).  So: LONG chunks, small segments at chunk boundaries.
- ref/sp_sim7.c, ref/sp_sim7h.c (from sp_enum6.c): simulation of the driver's chunk protocol on the pops of machine
  7 (SIMCFG="b,d,mlim,limit,m[,halve];..").  It reproduces the kernel runs exactly: p0cut 21 chunks, p0bnd 764,
  p0opt 113 (all three predicted before or checked after the run).  Results: ref/sim{1,2,3}.out (fixed cut),
  ref/simh{2,3}.out (halving).  p = 3, whole run, fixed cut 1024/512 without early return: 2,268 chunks of 2^18 pops,
  1.13 million entries in and out (9% overhead), largest returned segment 6,214 entries.  A SINGLE step can push
  about 2,000 graphs (largest returned segment with lim = 768 and blocks of 32 steps: 2,797).
- Heap: a 4 GB session survived a returned segment of 2,638 entries with 7,000 entries in frames (p3m4), and died
  at about 6,000 (p3test).  Runs use 8 GB sessions (9.5 GB resident): runs/rebuild8.sh = from-scratch replay of the
  development (54 files, 4.5 minutes, 3 axioms) + sp_layb23, rn7_lemmas_s, rn7_opt, the Pent archive
  (runs/rebuild/rn_arch2f.ml = rn_arch2s.ml with rn7_def_arch): checkpoint trun7_base8 (quad, hex and pent archives,
  206 code equations).
- bin/rn7_run.py: --blk B --mlim L (block-wise function), --okany, --hint-strings, --halve, --retune.
  bin/rn7_supervise2.sh = rn7_supervise.sh with the session name in SESSION.

## 2026-12-20 01:03 UTC  THE p = 3 AND p = 2 RUNS ARE STARTED (8 GB sessions from trun7_base8)

Three supervised runs beside each other (resume = the same command again; never two supervisors for one run):
- p = 1: session TC (4 GB, plain machine c_run7, started 19 Dec), runs/rn7/p1.
- p = 3: session TP3, runs/rn7/p3:
    SESSION=TP3 MIN_START=30 GUARD=19 bin/rn7_supervise2.sh p3 --p 3 --hints proof/rn_hints3.ml
      --arch-enc '!rn_arch_enc_p3' --session TP3 --base trun7_base8 --blk 7 --d 15 --mlim 2048 --limit 256 --m 128
      --halve --okany --give 512 --hint-strings --ckpt-seconds 2700 --chunk-timeout 14400 --min-avail 19
- p = 2: session TP2, runs/rn7/p2:
    SESSION=TP2 MIN_START=30 GUARD=17 bin/rn7_supervise2.sh p2 --p 2 --hints proof/rn_hints2.ml
      --arch-enc '!rn_arch_enc_p2' --session TP2 --base trun7_base8 --blk 7 --d 15 --mlim 2048 --limit 1024 --m 512
      --retune --okany --give 1024 --hint-strings --ckpt-seconds 2700 --chunk-timeout 14400 --min-avail 17
A chunk is at most 2^15 blocks of 2^7 steps = 2^22 pops (about 15 minutes); it returns earlier when its stack
segment is empty, has more than 2048 entries after a block, or the hints given are used up.  Why these values: the
simulator (ref/sim3.out, simh3.out, simh2.out) and the cost model of the section above; p = 3 has long stretches
with thousands of small sibling subtrees (halving cut, small segments), p = 2 pays about 4 s per chunk for the Pent
archive literal (few, long chunks; fixed cut).  The memory guards shed in the order p1 (21 GB), p3 (19), p2 (17).
Expected ends: p = 3 563,760,178 pops / 29,740 hints; p = 2 1,349,200,701 pops / 302,410 hints (C reference).
Checkpoints: ckpt/trun7_p3_<k>, ckpt/trun7_p2_<k> every 45 minutes (about 1.3-2 GB each, not deleted by anything).

## 2026-12-20 01:48 UTC  FIRST HOUR OF THE TWO RUNS; CHECKPOINT RESTORE CHECKED

- p = 2: first chunk 4,194,304 pops and 517 hints in 849.3 s = 0.2025 ms per pop, everything included.  Chunk 4
  used all 2,058 hints given and stopped (ok = 0, no hint left): taken as a valid chunk (RN7_CHUNK_GEN_S), chunk 5
  went on with 5,140 hints.  No chunk is thrown away for hints any more.
- p = 3: 0.203 ms per pop over 20 chunks after the first million pops (the burst region at the start: 0.31).
- p = 1 (plain machine, 4 GB): 0.195 ms per pop.
- First checkpoint of p = 3: ckpt/trun7_p3_83 (1.3 GB, 88 s).  RESTORE CHECKED: a spare session started from it
  answers RN7STATE p=3 k=83 hpos=2847 pops=13877488 stack=2511 segs=4, okany=1 halving=1 limit=256 axioms=3,
  the state of the run after chunk 83.
- Simulation of p = 3, whole run (ref/simh3.out), with the cost model of the section above: the chosen kind of
  setting (halving, limit 256, lim 2048) at 2^20 pops per chunk: 1,224 chunks, 3.4% overhead; the run uses 2^22.
- At these rates: p = 3 about 32 h of stepping, p = 2 about 76 h, plus checkpoints (about 90 s every 45 minutes).

## 2026-12-20 02:33 UTC  p = 1 IS PROVED (the quadrilateral case)

    RN7RESULT hyps=0 axioms=3 hpos=29318 pops=135774924 |- covered (garch quad_archive) 1 (Seed 1)
    RN7TAME   hyps=0 axioms=3 |- !g. g IN planeGraphsP 1 /\ tame g ==> (?y. MEM y quad_archive /\ iso_fgraph (fgraph g) y)

- runs/rn7/p1 (session TC, 4 GB, plain machine c_run7, chunks of 2^18 pops): 518 chunks, last result 2026-12-20T02:29:41Z.
  135,774,924 pops = the C reference's count for this machine; 29,318 of 29,318 hints consumed; quad_archive = the
  1,253 archive graphs the hints point to (a defined constant).  The three axioms are the standard ones (infinity,
  choice, eta), printed by the session (runs/rn7/p1_check.ml).
- Time: 8.11 h from the last (re)start of the driver (2026-12-19T18:23:15Z) to the result; sum of the chunk times of all 524 rows of
  progress.tsv 8.38 h (rows of chunks that were run again after a memory shed included); 32 checkpoints, 1640 s;
  1 memory shed under the supervisor (18:13 UTC; two earlier attempts on 19 Dec were shed before their first
  checkpoint, section "supervised run"), 2 chunks repeated for lack of hints.
- proof/rn7_final.ml: CLASSIFYP |- covered (garch arch) p (Seed p) ==> !g. g IN planeGraphsP p /\ tame g ==> ?y. MEM y
  arch /\ iso_fgraph (fgraph g) y  (CLASSIFY0 of layb6.ml for any p) and rn7_classify (): the second line above.
- Checkpoint trun7_p1_final = the session after rn7_finish and rn7_classify.  RESTORE CHECKED: a spare session started
  from it prints both theorems (runs/rn7/final_check.ml).  Session TC is stopped.
- To do the same at the end of p = 3 and p = 2: send proof/rn7_final.ml and `rn7_classify ();;` to the session,
  checkpoint it as trun7_p<k>_final, check the restore.

## 2026-12-20 11:47 UTC  PARALLEL PARTS: p = 3 AND p = 2 CUT AT A CHECKPOINT AND RUN IN CLONED SESSIONS

The user asked (20 Dec): "if there is enough ram you could parallelize the p=2 run more?".  Done for p = 2 and p = 3,
without touching the two sequential runs (they keep going as the one-session results; under memory pressure they are
the first to be stopped by their supervisors and resume by themselves when memory is free again).

METHOD (proof/rn7_slice.ml; no new axiom, no new definition, no new lemma: only the frame rules of rn7_driver.ml).
The machine works its stack top-down and never looks below the entry it works on, so consecutive stack entries can
be run on their own.  From ONE checkpoint of a run:
1. LINK.  A clone of the checkpoint cuts the stack into K consecutive parts (`rn7_make_link [[n1; ..; nK]]`, one
   list per frame) and proves, with E s = cvall7 (\e. covered (garch ARCH) p (FST e)) s for the cval literal s,
       |- E part_1 ==> E part_2 ==> ... ==> E part_K ==> covered (garch ARCH) p (Seed p)       (no hypotheses)
   The session is checkpointed: the LINK CHECKPOINT.
2. PARTS.  Every part runs in its own clone of the link checkpoint (`rn7_part_start NAME j pops hpos`: the part is
   the only frame, with the identity as its up theorem) with the same driver, run function and chunk rule as the
   sequential run.  A finished part leaves |- E part_j (no hypotheses); `rn7_part_finish ()` checks that this is
   literally antecedent j of the link that the same session holds (aconv), and prints RN7PART .. proved=1.
3. The statement of the run follows from the link and the K part theorems by K modus ponens steps ACROSS sessions
   (K + 1 kernel theorems in K + 1 checkpoints) - the same kind of evidence as the NL records.  The one-session
   theorem still comes from the sequential run.
4. A part that is one heavy entry is CUT AGAIN: its clone runs one chunk of exactly 2^14 steps (bin/rn7_exact.py:
   rn7_bounded_s 14 2048, one block, so no early return) and is cut the same way: sub-link
       |- E sub_1 ==> ... ==> E sub_r ==> E <the heavy part>.
The hints and counters of a part are DATA from the C reference: ref/sp_front7b.c (FRONT=N) lists, for the stack
after N pops, the pop count and hint count at which every entry is finished (and the same for the frontier 2^14
pops into every heavy entry, recursively).  A part session counts in the whole run's numbers (pop counter and hint
position set at its start), so its end is compared with the reference: every finished part so far ended at exactly
the reference's pop count and hint count.  A wrong offset makes a chunk fail (ok = 0 with hints left), never a
wrong theorem.
Checks of the reference against the kernel runs before cutting: p = 2 after 144,213,513 pops: stack 786, hints
73,017; after 159,725,405: 973, 76,179; p = 3 after 166,422,722: 1,006, 17,288; after 183,335,332: 489, 17,630 -
all equal to the rows of the sequential runs' progress.tsv; totals at the end of the passes 1,349,200,701 /
302,410 (p = 2) and 563,760,178 / 29,740 (p = 3).

TESTS on p = 0 (same morning, production settings: block-wise function, stop-tolerant rule, hint strings):
- runs/rn7/p0L: a run stopped after 45 chunks (84,841 pops, stack 59 in 4 frames), link with 6 parts
  (`rn7_make_link [[16]; [20]; [11]; [8; 1; 3]];;`), parts p0La1..6 each in its own clone: 6 of 6 proved and ended as the reference.
- second level: part 5 (one entry, 94,419 pops) after one exact chunk of 128 steps (stack 55), sub-link with
  6 parts (`rn7_make_link [[16]; [27; 1; 2; 1; 8]];;`), parts p0Ly1..6: 6 of 6 proved and ended as the reference.
  (These six ran one after the other in ONE session: the first version of the scheduler did not pass the session
  name to the driver.  Found at the first p = 3 launch, where five drivers met that p = 0 session and stopped at
  once with "session holds a run with p=0"; fixed in bin/rn7_pool.py, records in runs/rn7/old_failed_1.)

p = 3: link checkpoint trun7_p3L_link, made from trun7_p3_331 (183,335,332 pops, 489 entries in frames 131 + 358;
380,424,846 pops left; largest entry 85,603,451).
    RN7LINK parts=5 entries=489 hyps=0 axioms=3 pops=183335332 hpos=17630 from=seed goal=covered (garch hex_archive) 3 (Seed 3)
    p3a1   entries    0..130  ( 131)  pops     371,633  from   183,335,332 to   183,706,965  hints   17630..17697  
    p3a2   entries  131..171  (  41)  pops 120,001,270  from   183,706,965 to   303,708,235  hints   17697..26460  
    p3a3   entries  172..368  ( 197)  pops 112,755,012  from   303,708,235 to   416,463,247  hints   26460..27587  
    p3a4   entries  369..373  (   5)  pops 106,590,973  from   416,463,247 to   523,054,220  hints   27587..29516  
    p3a5   entries  374..488  ( 115)  pops  40,705,958  from   523,054,220 to   563,760,178  hints   29516..29740  

p = 2: link checkpoint trun7_p2L_link, made from trun7_p2_109 (159,725,405 pops, 973 entries in one frame;
1,189,475,296 pops left; the top 816 entries hold 3.1% of it, one entry 20.0%).
    RN7LINK parts=11 entries=973 hyps=0 axioms=3 pops=159725405 hpos=76179 from=seed goal=covered (garch pent_archive) 2 (Seed 2)
    p2a1   entries    0..815  ( 816)  pops  36,450,735  from   159,725,405 to   196,176,140  hints   76179..81555  
    p2a2   entries  816..816  (   1)  pops 126,455,175  from   196,176,140 to   322,631,315  hints   81555..145719 
    p2a3   entries  817..857  (  41)  pops 126,493,104  from   322,631,315 to   449,124,419  hints  145719..169080 
    p2a4   entries  858..891  (  34)  pops 117,323,806  from   449,124,419 to   566,448,225  hints  169080..216981 
    p2a5   entries  892..896  (   5)  pops 126,818,377  from   566,448,225 to   693,266,602  hints  216981..231845 
    p2a6   entries  897..939  (  43)  pops 112,233,627  from   693,266,602 to   805,500,229  hints  231845..265987 
    p2a7   entries  940..941  (   2)  pops  71,362,448  from   805,500,229 to   876,862,677  hints  265987..265987 
    p2a8   entries  942..942  (   1)  pops  66,361,588  from   876,862,677 to   943,224,265  hints  265987..265987 
    p2a9   entries  943..943  (   1)  pops 237,853,740  from   943,224,265 to 1,181,078,005  hints  265987..288526   CUT AGAIN (below)
    p2a10  entries  944..952  (   9)  pops  77,598,568  from 1,181,078,005 to 1,258,676,573  hints  288526..288526 
    p2a11  entries  953..972  (  20)  pops  90,524,128  from 1,258,676,573 to 1,349,200,701  hints  288526..302410 
  part p2a9 cut again: sub-link checkpoint trun7_p2a9_link = the part after one chunk of 16,384 steps (943,240,649
  pops, 1,009 entries, as the reference's sub-frontier):
    RN7LINK parts=4 entries=1009 hyps=0 axioms=3 pops=943240649 hpos=265987 from=p2a9 goal=E <part p2a9>
    p2b1   entries    0..827  ( 828)  pops  52,285,538  from   943,240,649 to   995,526,187  hints  265987..272033 
    p2b2   entries  828..838  (  11)  pops  60,775,023  from   995,526,187 to 1,056,301,210  hints  272033..279516 
    p2b3   entries  839..933  (  95)  pops  64,592,705  from 1,056,301,210 to 1,120,893,915  hints  279516..286626 
    p2b4   entries  934..1008 (  75)  pops  60,184,090  from 1,120,893,915 to 1,181,078,005  hints  286626..288526 
Leaf parts: p = 3 5 (largest 120,001,270 pops), p = 2 14 (largest 126,818,377).

RUNNING THEM: bin/rn7_pool.py runs/rn7/parts/jobs.txt 9 34 (one line per part: run, session, GUARD, MIN_START,
driver options; largest first; at most 9 at a time and a new one only with 34 GB available).  Each part is a normal
supervised run (bin/rn7_supervise3.sh + bin/rn7_run2.py --part ..): checkpoints trun7_<part>_<k> every 45 minutes,
resumes from them; a finished part's session is stopped, its last checkpoint holds the theorem.
    python3 -I bin/rn7_parts_status.py runs/rn7/parts/jobs.txt       # state, rate and expected end of every part
RESUME after a crash of everything: the same pool command again (finished parts are skipped).
Files: proof/rn7_slice.ml, bin/rn7_run2.py, bin/rn7_supervise3.sh, bin/rn7_pool.py, bin/rn7_parts_plan.py,
bin/rn7_parts_cmds.py, bin/rn7_exact.py, bin/rn7_parts_status.py, ref/sp_front7.c, ref/sp_front7b.c; listings
ref/front2.out, front2b.out, front3.out, front3b.out; plans and link outputs in runs/rn7/p3L, p2L, p2a9L.
Memory: every clone of an 8 GB session is 9.2 GB resident.  With nine parts and the two sequential sessions about
36 GB were left available at 11:46 UTC; the sequential p = 3 session was stopped by its supervisor at 11:43:05
(17 GB available while a link session was also up), 25 s after its checkpoint trun7_p3_391; it resumes by itself
when 30 GB are available for two minutes.
- The sequential p = 3 run is PAUSED (parts have priority for the memory): its supervisor tried to restart the
  session beside nine parts, so I ended it with runs/rn7/p3/STOP (supervise.log: STOP file at 11:49:06Z).  Nothing is
  lost: checkpoint trun7_p3_391 (213,202,165 pops).  To resume when the parts are done: remove the STOP file and run
  the p3 supervisor command of the section "THE p = 3 AND p = 2 RUNS ARE STARTED" again.  The sequential p = 2 run
  (session TP2) keeps running.

## 2026-12-20 17:56 UTC  p = 3 IS PROVED BY PARTS (link + 5 part theorems, in 6 checkpoints)

All five parts of the p = 3 link are finished.  Check of the records against each other
(`python3 -I bin/rn7_parts_verify.py 3 563760178 29740 runs/rn7/p3L trun7_p3L_link p3a1 p3a2 p3a3 p3a4 p3a5`, exit 0):
    LINK p3L  (checkpoint trun7_p3L_link)
      RN7LINK parts=5 entries=489 hyps=0 axioms=3 pops=183335332 hpos=17630 from=seed goal=covered (garch hex_archive) 3 (Seed 3)
      part      j entries       hash    start_pops    hints      end_pops    hints  checks
      p3a1      1     131  535821504     183335332    17630     183706965    17697  proved, all checks hold
      p3a2      2      41  759047936     183706965    17697     303708235    26460  proved, all checks hold
      p3a3      3     197  539721024     303708235    26460     416463247    27587  proved, all checks hold
      p3a4      4       5  128582402     416463247    27587     523054220    29516  proved, all checks hold
      p3a5      5     115  357003838     523054220    29516     563760178    29740  proved, all checks hold
      p3L: 5 of 5 parts proved; chain 183335332/17630 -> 563760178/29740 complete
    ALL CHECKS HOLD: p = 3 is proved by the link and its parts (theorems in separate sessions)
What the check covers: the link has no hypotheses and 3 axioms; every part session was restored from the link
checkpoint, started as part j with the entries and hash of antecedent j, at the reference's pops/hints; its result
line is RN7PART .. proved=1 hyps=0 axioms=3 (inside the session: the statement of the part theorem is aconv to
antecedent j of the link theorem the session holds); it ended at the reference's pops/hints; the parts' pop
ranges follow each other without a gap from the cut (183,335,332) to the end of the run (563,760,178 pops,
29,740 hints = all hints of proof/rn_hints3.ml).
So:  covered (garch hex_archive) 3 (Seed 3)  follows by five modus ponens steps from six kernel theorems that live
in six checkpoints (trun7_p3L_link and the last checkpoint of every part, below).  It is NOT one kernel theorem:
that is still the job of the sequential p = 3 run (resumed, see below).
Times (from the parts' own logs):
    p3a1   11:13:34 -> 11:15:36   0.03 h  pops     371,633  0.328 ms/pop  restores 1  last checkpoint trun7_p3a1_1
    p3a2   11:07:33 -> 16:54:42   5.79 h  pops 120,001,270  0.174 ms/pop  restores 1  last checkpoint trun7_p3a2_127
    p3a3   11:09:03 -> 16:31:49   5.38 h  pops 112,755,012  0.172 ms/pop  restores 1  last checkpoint trun7_p3a3_107
    p3a4   11:10:33 -> 15:55:47   4.75 h  pops 106,590,973  0.161 ms/pop  restores 1  last checkpoint trun7_p3a4_64
    p3a5   11:12:04 -> 13:05:04   1.88 h  pops  40,705,958  0.167 ms/pop  restores 1  last checkpoint trun7_p3a5_14
    5 parts: 380,424,846 pops; first start 2026-12-20T11:07:33Z, last end 2026-12-20T16:54:42Z: 5.79 h wall; sum of the parts 17.84 session hours
- Sequential p = 3 run: a waiter (background task of the session) removes runs/rn7/p3/STOP and starts the p3
  supervisor again as soon as the pool log shows "started p2a1" (the last queued part; a slot is free from then
  on).  It continues from trun7_p3_391 (213,202,165 of 563,760,178 pops).  If the session died before that: remove
  the STOP file by hand and run the supervisor command.
- New tools: bin/rn7_parts_verify.py (the check above; for p = 2:
  `python3 -I bin/rn7_parts_verify.py 2 1349200701 302410 runs/rn7/p2L trun7_p2L_link p2a1 p2a2 p2a3 p2a4 p2a5 p2a6 p2a7 p2a8 p2a9@p2a9L@trun7_p2a9_link@p2b1,p2b2,p2b3,p2b4 p2a10 p2a11`),
  bin/rn7_parts_times.py.  runs/rn7/p2a9L/exact.out = the RN7 lines of the sub-link session's transcript
  (nlwork/live/old/TL2.1797767138/log): part start as antecedent 9, the chunk of 16,384 steps, the sub-link.
- The restore check of every last part checkpoint is in the next section (done for p = 3 and p = 2 together).

## 2026-12-20 21:34 UTC  p = 2 IS PROVED BY PARTS (link + sub-link + 14 part theorems); ALL PART CHECKPOINTS RESTORE-CHECKED

The pool ended: `2026-12-20T21:10:22Z pool end: finished 19, failed 0 []`.
Check of the records against each other (bin/rn7_parts_verify.py, command in the section before; exit 0):
    LINK p2L  (checkpoint trun7_p2L_link)
      RN7LINK parts=11 entries=973 hyps=0 axioms=3 pops=159725405 hpos=76179 from=seed goal=covered (garch pent_archive) 2 (Seed 2)
      part      j entries       hash    start_pops    hints      end_pops    hints  checks
      p2a1      1     816  606295536     159725405    76179     196176140    81555  proved, all checks hold
      p2a2      2       1  401362547     196176140    81555     322631315   145719  proved, all checks hold
      p2a3      3      41    6091357     322631315   145719     449124419   169080  proved, all checks hold
      p2a4      4      34  986507141     449124419   169080     566448225   216981  proved, all checks hold
      p2a5      5       5  355795974     566448225   216981     693266602   231845  proved, all checks hold
      p2a6      6      43  512207889     693266602   231845     805500229   265987  proved, all checks hold
      p2a7      7       2  611680824     805500229   265987     876862677   265987  proved, all checks hold
      p2a8      8       1  347379669     876862677   265987     943224265   265987  proved, all checks hold
      p2a9      9       1  458887971     943224265   265987    1181078005   288526  HEAVY: one chunk of 16384 steps, then cut again (below)
    LINK p2a9 cut again  (checkpoint trun7_p2a9_link)
      RN7LINK parts=4 entries=1009 hyps=0 axioms=3 pops=943240649 hpos=265987 from=p2a9 goal=E <part p2a9>
      part      j entries       hash    start_pops    hints      end_pops    hints  checks
      p2b1      1     828  710345472     943240649   265987     995526187   272033  proved, all checks hold
      p2b2      2      11  296608858     995526187   272033    1056301210   279516  proved, all checks hold
      p2b3      3      95  779166098    1056301210   279516    1120893915   286626  proved, all checks hold
      p2b4      4      75  824207622    1120893915   286626    1181078005   288526  proved, all checks hold
      p2a9 cut again: 4 of 4 parts proved; chain 943240649/265987 -> 1181078005/288526 complete
      p2a10    10       9  887530424    1181078005   288526    1258676573   288526  proved, all checks hold
      p2a11    11      20  740127648    1258676573   288526    1349200701   302410  proved, all checks hold
      p2L: 11 of 11 parts proved; chain 159725405/76179 -> 1349200701/302410 complete
    ALL CHECKS HOLD: p = 2 is proved by the link and its parts (theorems in separate sessions)
The heavy entry (part 9, 237,853,740 pops) is covered by its own session's chunk of exactly 16,384 steps and the
sub-link  |- E p2b1 ==> E p2b2 ==> E p2b3 ==> E p2b4 ==> E <part 9>  (checkpoint trun7_p2a9_link).
So:  covered (garch pent_archive) 2 (Seed 2)  follows by modus ponens from 16 kernel theorems in 16 checkpoints:
the link, the sub-link and 14 part theorems.  NOT one kernel theorem: that stays the sequential p = 2 run's job.
Times (from the parts' own logs; no part session was ever stopped by its memory guard):
    p2a1   18:22:51 -> 20:17:41   1.91 h  pops  36,450,735  0.189 ms/pop  restores 1  last checkpoint trun7_p2a1_19
    p2a2   11:40:45 -> 18:39:08   6.97 h  pops 126,455,175  0.199 ms/pop  restores 1  last checkpoint trun7_p2a2_37
    p2a3   11:39:14 -> 18:18:52   6.66 h  pops 126,493,104  0.190 ms/pop  restores 1  last checkpoint trun7_p2a3_75
    p2a4   11:42:15 -> 18:00:07   6.30 h  pops 117,323,806  0.193 ms/pop  restores 1  last checkpoint trun7_p2a4_33
    p2a5   11:37:45 -> 18:11:16   6.56 h  pops 126,818,377  0.186 ms/pop  restores 1  last checkpoint trun7_p2a5_86
    p2a6   11:48:05 -> 17:40:15   5.87 h  pops 112,233,627  0.188 ms/pop  restores 1  last checkpoint trun7_p2a6_41
    p2a7   16:35:54 -> 20:14:52   3.65 h  pops  71,362,448  0.184 ms/pop  restores 1  last checkpoint trun7_p2a7_18
    p2a8   16:58:56 -> 20:22:09   3.39 h  pops  66,361,588  0.184 ms/pop  restores 1  last checkpoint trun7_p2a8_16
    p2b1   18:20:51 -> 21:08:14   2.79 h  pops  52,285,538  0.192 ms/pop  restores 1  last checkpoint trun7_p2b1_44
    p2b2   18:01:50 -> 21:06:32   3.08 h  pops  60,775,023  0.182 ms/pop  restores 1  last checkpoint trun7_p2b2_29
    p2b3   17:44:39 -> 20:53:04   3.14 h  pops  64,592,705  0.175 ms/pop  restores 1  last checkpoint trun7_p2b3_19
    p2b4   18:04:09 -> 20:56:08   2.87 h  pops  60,184,090  0.171 ms/pop  restores 1  last checkpoint trun7_p2b4_31
    p2a10  15:59:51 -> 19:43:41   3.73 h  pops  77,598,568  0.173 ms/pop  restores 1  last checkpoint trun7_p2a10_20
    p2a11  13:12:21 -> 17:57:40   4.76 h  pops  90,524,128  0.189 ms/pop  restores 1  last checkpoint trun7_p2a11_39
    14 parts: 1,189,458,912 pops; first start 2026-12-20T11:37:45Z, last end 2026-12-20T21:08:14Z: 9.51 h wall; sum of the parts 61.67 session hours
(+ the 16,384 steps of the heavy entry's first chunk = 1,189,475,296 pops, the work below the cut.)

RESTORE CHECK of every link and last part checkpoint (bin/rn7_parts_recheck.py: one spare session at a time,
runs/rn7/recheck/recheck.ml; outputs runs/rn7/recheck/<checkpoint>.out; summary by bin/rn7_parts_recheck_sum.py,
exit 0).  Each restored part session still holds its part theorem (no hypotheses, aconv to antecedent j of the
link it holds - tested again in the session) and the link with the same antecedent hashes and goal as the link
checkpoint; the sub-link's goal is aconv to the part that its session was started as (part 9 of the p = 2 link,
hash 458887971 in both link outputs):
    link trun7_p3L_link (5 antecedents)
      trun7_p3L_link     link checkpoint: held by seed, goal covered (garch hex_archive) 3 (Seed 3): ok
      trun7_p3a1_1       part p3a1   j=1: hyps=0 is_antecedent=1 hash=535821504 end pops=183706965 hints=17697; holds the link (same 5 hashes, goal covered (garch hex_archive) 3 (Seed 3)): ok
      trun7_p3a2_127     part p3a2   j=2: hyps=0 is_antecedent=1 hash=759047936 end pops=303708235 hints=26460; holds the link (same 5 hashes, goal covered (garch hex_archive) 3 (Seed 3)): ok
      trun7_p3a3_107     part p3a3   j=3: hyps=0 is_antecedent=1 hash=539721024 end pops=416463247 hints=27587; holds the link (same 5 hashes, goal covered (garch hex_archive) 3 (Seed 3)): ok
      trun7_p3a4_64      part p3a4   j=4: hyps=0 is_antecedent=1 hash=128582402 end pops=523054220 hints=29516; holds the link (same 5 hashes, goal covered (garch hex_archive) 3 (Seed 3)): ok
      trun7_p3a5_14      part p3a5   j=5: hyps=0 is_antecedent=1 hash=357003838 end pops=563760178 hints=29740; holds the link (same 5 hashes, goal covered (garch hex_archive) 3 (Seed 3)): ok
    link trun7_p2L_link (11 antecedents)
      trun7_p2L_link     link checkpoint: held by seed, goal covered (garch pent_archive) 2 (Seed 2): ok
      trun7_p2a1_19      part p2a1   j=1: hyps=0 is_antecedent=1 hash=606295536 end pops=196176140 hints=81555; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
      trun7_p2a2_37      part p2a2   j=2: hyps=0 is_antecedent=1 hash=401362547 end pops=322631315 hints=145719; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
      trun7_p2a3_75      part p2a3   j=3: hyps=0 is_antecedent=1 hash=6091357 end pops=449124419 hints=169080; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
      trun7_p2a4_33      part p2a4   j=4: hyps=0 is_antecedent=1 hash=986507141 end pops=566448225 hints=216981; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
      trun7_p2a5_86      part p2a5   j=5: hyps=0 is_antecedent=1 hash=355795974 end pops=693266602 hints=231845; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
      trun7_p2a6_41      part p2a6   j=6: hyps=0 is_antecedent=1 hash=512207889 end pops=805500229 hints=265987; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
      trun7_p2a7_18      part p2a7   j=7: hyps=0 is_antecedent=1 hash=611680824 end pops=876862677 hints=265987; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
      trun7_p2a8_16      part p2a8   j=8: hyps=0 is_antecedent=1 hash=347379669 end pops=943224265 hints=265987; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
      antecedent 9: cut again, see its own link
      trun7_p2a10_20     part p2a10  j=10: hyps=0 is_antecedent=1 hash=887530424 end pops=1258676573 hints=288526; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
      trun7_p2a11_39     part p2a11  j=11: hyps=0 is_antecedent=1 hash=740127648 end pops=1349200701 hints=302410; holds the link (same 11 hashes, goal covered (garch pent_archive) 2 (Seed 2)): ok
    link trun7_p2a9_link (4 antecedents)
      trun7_p2a9_link    link checkpoint: held by p2a9, goal E<hash=458887971> (aconv to the session's own part): ok
      trun7_p2b1_44      part p2b1   j=1: hyps=0 is_antecedent=1 hash=710345472 end pops=995526187 hints=272033; holds the link (same 4 hashes, goal E<hash=458887971>): ok
      trun7_p2b2_29      part p2b2   j=2: hyps=0 is_antecedent=1 hash=296608858 end pops=1056301210 hints=279516; holds the link (same 4 hashes, goal E<hash=458887971>): ok
      trun7_p2b3_19      part p2b3   j=3: hyps=0 is_antecedent=1 hash=779166098 end pops=1120893915 hints=286626; holds the link (same 4 hashes, goal E<hash=458887971>): ok
      trun7_p2b4_31      part p2b4   j=4: hyps=0 is_antecedent=1 hash=824207622 end pops=1181078005 hints=288526; holds the link (same 4 hashes, goal E<hash=458887971>): ok
    3 link checkpoints and 19 part checkpoints restored and checked; 0 not ok

STATE OF THE FOUR CASES: p = 0 and p = 1 one kernel theorem each (checkpoints tproof4 / trun7_p1_final);
p = 3 and p = 2 proved by parts (above and the section before).  The one-session theorems for p = 3 and p = 2
come from the sequential runs, which keep going (last rows of their progress.tsv): p3 2026-12-20T21:27:25Z chunk 433 pops 248,448,325 of 563,760,178;
p2 2026-12-20T21:32:58Z chunk 204 pops 338,905,787 of 1,349,200,701.
- Sequential p = 3 run after the pause (all lines of runs/rn7/p3/supervise.log since the waiter removed the STOP file):
    2026-12-20T18:25:43Z starting the driver (available 32G)
    2026-12-20T19:08:37Z available 18G < 19: session TP3 and the driver stopped
    2026-12-20T19:08:37Z driver exit 143 (shed=1)
    2026-12-20T19:26:27Z starting the driver (available 31G)
    2026-12-20T19:45:48Z available 18G < 19: session TP3 and the driver stopped
    2026-12-20T19:45:48Z driver exit 143 (shed=1)
    2026-12-20T19:48:08Z starting the driver (available 36G)
  (3 starts, 2 stops by its own memory guard (18 GB available, guard 19), each while the parts still filled the
  memory; every restart restores the last checkpoint, so the work since that checkpoint is repeated.)
- Sequential p = 2 run while the parts ran (all lines of runs/rn7/p2/supervise.log since 11:00 UTC 20 Dec): 3 stops by
  its own memory guard (guard 17), each followed by a restart from its last checkpoint:
    2026-12-20T13:06:59Z available 15G < 17: session TP2 and the driver stopped
    2026-12-20T13:07:00Z driver exit 143 (shed=1)
    2026-12-20T13:10:20Z starting the driver (available 35G)
    2026-12-20T13:15:38Z available 16G < 17: session TP2 and the driver stopped
    2026-12-20T13:15:38Z driver exit 143 (shed=1)
    2026-12-20T13:20:29Z starting the driver (available 35G)
    2026-12-20T19:16:24Z available 16G < 17: session TP2 and the driver stopped
    2026-12-20T19:16:24Z driver exit 143 (shed=1)
    2026-12-20T19:26:14Z starting the driver (available 34G)

## 2026-12-21 05:08 UTC  REPORT.md: how the tame part was done (written to be pushed)

The user asked on 21 Dec for a report about the tame work that can be pushed now.
- REPORT.md is GENERATED: the text is REPORT.in.md, with {{key}} places; bin/tame_report.py fills them from the
  run records (runs/rn7/*), the reference outputs (ref/*.out), the audit outputs and, for single measurements of
  19-20 Dec, from the lines of this file and SPEED.md that recorded them.  It runs bin/rn7_parts_verify.py for
  p = 3 and p = 2 and stops unless both end with exit 0.  Again:  python3 -I bin/tame_report.py
- TO DO when a one-session run ends: do the closing steps, then change the wording about that run in
  REPORT.in.md (sections 1, 8 and 10; the table of the summary is made in the script: F['table_status']) and
  run the script again.
- audit/cmparch.out and audit/cmpdefs.out: outputs of the two audit scripts, run again for the report.  Their last
  lines:  "identical after normalisation: 92   different: 0   without a source definition: 2"  and  "ML files total 19715 ; same multiset of face lists as archive_all: True".
  (audit/cmparch.py takes several minutes: it rebuilds a set inside a loop.)
- In the git copy only (xz -9 of files of this directory that were left out of git for their size):
  proof/rn_hints2.ml.xz, proof/rn_hints3.ml.xz, proof/rn_arch2s.ml.xz, runs/rebuild/rn_arch2f.ml.xz.
- Records of the one-session runs p3 and p2 (drive.log, nohup.out, progress.tsv, state.json, supervise.log) are in
  the git copy from now on, as snapshots of runs that are still going.

## 2026-12-21 10:07 UTC  PORT TO FLYSPECK'S OWN CONSTANTS (for the one-session Kepler proof), directory port/

Context: /project/flyspeck-candle-nlwork/onesess/NOTES.md (main session K = the full Flyspeck build; the NL replay
runs there now; the tame runs come after it, in the same session).  Development in a SPARE session KP
(onesess/spare.sh KP 16, restored from ckpt/ksnl_0), never in K.
- port/kssig.ml: signature of a theorem = MD5 of a prefix encoding (constants and free variables with types, bound
  variables as de Bruijn indices), independent of printer, parser and bound names.
- port/fsbridge.ml TAKES THE PLACE OF proof/defs.ml: every ML name that defs.ml binds (port/defs_names.txt, 87)
  is bound to a theorem about Flyspeck's own constant: 81 are Module.NAME rewritten with map = MAP, filter = FILTER
  (proved there), C_EL and not_equal; ITER, sumn, flatten are proved in the forms of defs.ml (Flyspeck: sumn =
  foldr (+) 0, flatten = foldr cat []); RTC_RULES and RTC_INDUCT are the library's (alpha-equivalent); RTC_CASES is
  proved in defs.ml's form (the library's is another statement; no proof file uses it).  No definition, no axiom.
- CHECK: port/defs_sigs.ml prints the signature of each of the names; small tame session (trun7_base8,
  port/defs_sigs.ref.out) against KP (port/defs_sigs.KP.out): 87 names, 87 with the same signature, 0 different.
  So the proofs start from the same premises in both sessions.
- Session facts (port/q_port*.ml): the default type of x + 1 is num there too; Flyspeck's tame_archive_lists
  (Good_list_archive.archive_const_def) is a literal list of 19715 graphs whose numbers are Arith_num digits
  (D14 _0, printed '14; Arith_num.NUM_TO_NUMERAL_CONV gives |- NUM200 '14 = 14); archive = set_of_list
  tame_archive_lists; import_tame_classification <=> !g. PlaneGraphs g /\ tame g ==> ?y. y IN archive /\ iso_fgraph
  (fgraph g) y.  formal_graph/archive/archive_all.ml is Tri ++ Quad ++ Pent ++ Hex in this order (checked by script).
- port/mkfiles.py writes port/files/<name>.ml for the 60 files of port/ORDER (source and md5 in that file): the
  proof files, with the pattern variables tgt/tgh/tgk of nine generated files renamed (tgt is a Flyspeck constant).
  port/load_port.sh SESSION [START_AT] sends them in order and stops at the first error (log port/load_port.log,
  outputs port/out/).
- 2026-12-21 10:40 UTC  FIRST PASS IN KP (port/load_port.first.log): all 60 files went through; the only problems were names:
  (1) omap (layb8.ml) is already a constant of Flyspeck (Ssrfun.omap, same meaning): the definition is replaced by
      a proof of its two equations (port/patches/layb8.1.old/.new, applied by mkfiles.py);
  (2) the variable lim in quotations of sp_layb22.ml / sp_layb23.ml is Flyspeck's constant lim: renamed to tgxlim
      inside quotations only (lim is also an ML parameter and part of the driver's marker "lim=");
  (3) rn7_opt.ml needs RUN7W_INVS of sp_layb23.ml: it now comes after sp_layb23 and rn7_lemmas_s in port/ORDER.
  port/scan_clashes.py (constants of KP minus constants of the small session, against the identifiers of all
  quotations) finds no other clash ("graph" is a type abbreviation in the quotations).
- ARCHIVES (port/arch_bridge.ml): Flyspeck's literal is converted number by number (LIST_CONV three deep with a
  table |- D_k _0 = k from Arith_num.NUM_THM and NUM_TO_NUMERAL_CONV): about 2 s for the 19715 graphs.
  LESSON AGAIN: in Candle a TRANS, and REWR_CONV's check of its instance, cost time proportional to the terms
  (no shortcut for identical subterms).  My first split proof (REWR_CONV of APPEND along the spine) did not end
  in 9 minutes; the second builds |- APPEND [e1;..;en] l = e1 :: .. :: en :: l with free l by halving
  (ks_app_lit, the method of rn7_list_enc in proof/rn7_opt.ml).
- port/ks_cov.ml: ks_cov_add () keeps the result of a finished run by p; ks_tame_thm () gives
  |- import_tame_classification from the four results, CLASSIFICATION4 and KS_ARCH_MEM; ks_kepler_thm nl gives
  |- the_kepler_conjecture.  With ks_cov_assume := true (tests) missing results are assumptions.
- port/port_all.sh SESSION = the whole port into a fresh full-build session (bridge, 87 signatures, 60 files,
  archives); CLEAN REHEARSAL running in a new KP (log port/port_all.log).
- 2026-12-21 10:54 UTC  CLEAN REHEARSAL PASSED (port/port_all.log, a fresh KP restored from ksnl_0):
    2026-12-21T10:40:04Z KP begin
    2026-12-21T10:40:06Z KP definition signatures: 87 names, same 87, different 0
    2026-12-21T10:53:35Z KP 60 proof files loaded
    2026-12-21T10:53:47Z KP arch_bridge: 12 s, error lines 0; KSARCH std: graphs=19715 hyps=0;KSARCH split: hyps=0 ;KSARCH_LOADED axioms=3;
    2026-12-21T10:53:47Z KP port complete
  60 of 60 proof files with "error lines 0" (port/load_port.log); the first pass is port/load_port.first.log.
  KS_ARCH_SPLIT holds: Flyspeck's tame_archive_lists is literally tri ++ quad ++ pent ++ hex of the proof files
  (same graphs, same order), so the runs can use their own archives and hints unchanged.
- SHAPE OF THE END, checked in KP with the five missing facts as assumptions (port/final_shape_test.ml):
    the_nonlinear_inequalities, covered (garch hex_archive) 3 (Seed 3), covered (garch pent_archive) 2 (Seed 2),
    covered (garch quad_archive) 1 (Seed 1), covered (garch tri_archive) 0 (Seed 0)  |-  the_kepler_conjecture
  (ks_kepler_thm; 3 axioms).  So in the full-build session the Kepler conjecture is reduced by a kernel theorem
  to the NL theorem of the last build action and the four seed runs.
- For the runs in the one session: bin/rn7_run2.py (= rn7_run.py + --root, --keep-result, a send that notices a
  dead session, a liveness check after each checkpoint) and bin/rn7_supervise3.sh (= rn7_supervise2.sh for it;
  exit 6 after three deaths at one checkpoint).  rn7_run.py / rn7_supervise2.sh are untouched (TP2, TP3 use them).
  Test running: complete p = 0 in KP (runs/rn7/kp0, runs/rn7/kp0.out).

## 2026-12-21 11:20 UTC  p = 3 IS ONE KERNEL THEOREM (small session TP3, run runs/rn7/p3)

- 2026-12-21T11:16:38Z RN7RESULT hyps=0 axioms=3 hpos=29740 pops=563760178 |- covered (garch hex_archive) 3 (Seed 3)
  hints consumed 29740 of 29740; chunks 677 lines in drive.log (with repeats after restores), last chunk number 650; driver starts 5, memory-guard stops 3 (runs/rn7/p3/supervise.log).
- proof/rn7_final.ml + runs/rn7/classify.ml in the same session (runs/rn7/p3/classify.out):
    RN7TAME hyps=0 axioms=3 |- forall g.
    g IN planeGraphsP 3 /\ tame g
    ==> (exists y.
    MEM y hex_archive /\ iso_fgraph (fgraph g) y)
- Checkpoints: trun7_p3_650 (the driver's, after rn7_finish) and trun7_p3_final (after the classification
  statement; 1416965812 bytes).  Restore check: see the next line.
- RESTORE CHECKED (2026-12-21 11:31 UTC): a spare session started from trun7_p3_final prints both theorems and the state
  (runs/rn7/final_check.ml, output runs/rn7/p3/final_check.out):
    FINALCHECK result hyps=0 |- covered (garch hex_archive) 3 (Seed 3)
    FINALCHECK tame hyps=0 axioms=3
    |- forall g.
    g IN planeGraphsP 3 /\ tame g
    MEM y hex_archive /\
    RN7STATE p=3 k=650 hpos=29740 pops=563760178 stack=0 segs=0
  Session TP3 is stopped.  The one-session p = 2 run (TP2) continues.
- CONSECUTIVE RUNS IN ONE FULL-BUILD SESSION (KP, after the complete p = 0 run; runs/rn7/kp1, kp3, kp2; driver
  bin/rn7_run2.py with --max-chunks; runs/rn7/kp_compare.out):
    kp3 against p3: 4 chunks, same (k, pops, hints, stack, segs) in 4; seconds original 73.9, here 106.5 (ratio 1.44)
    kp2 against p2: 2 chunks, same (k, pops, hints, stack, segs) in 2; seconds original 1246.7, here 1403.0 (ratio 1.13)
    
  So a new rn7_start after a finished run works, and the port reproduces the small-session runs chunk for chunk.
  The times were measured while five sessions of mine were computing; p = 0 alone gave 118.0 s against 116.0 s.
  KP is stopped; its checkpoint trun7_kp0_20 (ksnl_0 + port + the p = 0 result) is kept.
