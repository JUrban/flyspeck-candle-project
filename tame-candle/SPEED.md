# Speed of the in-kernel tame-graph enumeration: what was measured, changed and proved

Written 2026-12-19 16:31 UTC (speed agent, session TA).  Everything below was done in Candle sessions restored from checkpoint
`tproof6`; no existing file in `src/` or `proof/` was edited; all new files have the prefix `sp_`.
`length (axioms())` is 3 after every file; no `new_constant`, no `mk_thm`.

## 1. Result in one table

Complete p = 0 run inside `Kernel.compute` (2^20 steps of fuel, hints and Tri archive of `hints0.ml`), every run
ending with `stack=0 hints_left=0 ok=1`.  "Reference pop" = a pop of the machine of `layb12` (488,424 for p = 0);
the new machines pop fewer graphs for the same search tree, so the fair figure is the last column.

| machine | proved by | seconds | graphs popped | ms per own pop | ms per reference pop |
|---|---|---|---|---|---|
| `c_run2` (layb12, the proved machine) | STEP2_INV .. COVER_FROM_RUN2 | 371.4 (NOTES.md: 376) | 488,424 | 0.760 | 0.760 |
| `c_run3` (tame2d + layb13, was untested) | X_STEP3, X_RUN3 (= x_run2) | 231.1, 231.2 | 488,424 | 0.473 | 0.473 |
| `c_run4` (sp_tame4) | STEP4_INV .. COVER_FROM_RUN4 | 125.5 | 406,245 | 0.309 | 0.257 |
| `c_run5` (sp_tame5) | STEP5_INV .. COVER_FROM_RUN5 | 111.2 | 406,245 | 0.274 | 0.228 |
| `c_run6` (sp_tame6) | STEP6_INV .. COVER_FROM_RUN6 | 90.0 | 322,945 | 0.279 | 0.184 |
| **`c_run7` (sp_tame7), recommended** | STEP7_INV .. COVER_FROM_RUN7 | 78.1, 74.5, 78.2; 67.7, 67.8; 70.5 | 322,945 | 0.21 - 0.24 | **0.139 - 0.160** |
| `c_run8` (sp_tame8), variant | STEP8_INV .. COVER_FROM_RUN8 | 81.5 | 322,945 | 0.252 | 0.167 |
| `c_run9` (sp_tame9), variant | STEP9_INV .. COVER_FROM_RUN9 | not run to the end (prefixes equal to `c_run7` within noise) | (as 7 on the prefixes) | | |
| `c_run10` (sp_tame10), variant | STEP10_INV .. COVER_FROM_RUN10 | 74.5 (back to back with 70.5 of `c_run7`) | 322,945 | 0.231 | 0.153 |

- **Speedup of `c_run7` on the complete p = 0 run, measured back to back in one session (`runs/sp_base.out`):
  `c_run7` 67.7 s, `c_run3` 231.2 s, `c_run2` 371.4 s, `c_run7` 67.8 s: 5.5x against the proved machine `c_run2`,
  3.4x against `c_run3`.**  With the slowest `c_run7` run of the day (78.2 s, other sessions): 4.7x and 3.0x.
  `c_run3` took 231.1 / 231.2 s in two sessions; `c_run7` 74.5 - 78.2 s in three earlier sessions and 67.7 / 67.8 / 70.5 s in
  the last two; prefixes of 15 s vary by +-10% (shared machine).
- p = 1, 2, 3 (prefixes only, section 5): 3.2 to 4.2 times less CPU time per reference pop than `c_run3` on the longest
  prefixes (0.08 - 0.13 ms per reference pop), i.e. about 5 times less than `c_run2` if its ratio to `c_run3` is as on
  p = 0.
- Each of `c_run4` .. `c_run8` and `c_run10` was bound to the theorem
  `|- covered (garch tri_archive) 0 (Seed 0)` (0 hypotheses, 3 axioms) through its own COVER_FROM_RUNn
  (`sp_cover_thm`, `sp_cover_thm6/7/8/10`; for `c_run7` again in the two fresh sessions of section 6).
- The pop counts 406,245 and 322,945 are exactly the counts predicted by the C reference (`ref/sp_enum5.c` ..
  `sp_enum7.c`, a copy of `tame_enum3.c` that counts the pops of all three kinds of machine).
- `layb13.ml` loaded without change: X_KEPT3, X_STEP3, X_RUN3 hold; `c_run3` on p = 0: 231.1 s, 488,424 pops.

## 2. What was measured first (profile of the old program)

Interpreter calibration (`src/sp_cal.sx`, 10^6 iterations each): a list iteration costs about 0.09 us (length),
0.13 us (append, split), 0.16 us (membership test); a `let` about 0.05 us.  So a pop of `c_run3` (473 us) is about
4,000 list iterations.

Pieces of the old program, microseconds per graph, on a sample of 179 graphs (the stacks after 2^12, 2^16 and 2^17 pops of
the p = 0 run), 256 repetitions (`src/sp_bench.sx`, `sp_bench2.sx`, `runs/sp_bench3.out`; +-2 us):

| piece | us | remark |
|---|---|---|
| x_baddeg / x_bad12 | 26.7 / 10.1 | every pop |
| x_extab | 66.9 | x_exatv evaluated twice per final vertex, three counting passes each |
| x_exrec (rest of x_choose) | 62.6 | exponential recursion, `around` recomputed in every branch |
| x_certb / x_lbvx (without x_choose) | 28 / 8 | x_relfaces computed three times |
| x_shapeok / x_kept3 | 22.5 / 4.8 | per expanded graph |
| patterns of a graph with the duplicate-edge test, no subdivision | 53.5 | 3.3 patterns per graph |
| x_children | 323.8 | 3.3 children per graph: **82 us per child for the subdivision** |
| x_step3 | 425.8 | |

Subdivision (`src/sp_bench4.sx`, `runs/sp_bench4.out`): one x_splitface 19.5 us (29.5 with a new vertex),
x_mkfinal about 5-8 us, but x_subdivface with two splits 92.6 us: **x_subdiv evaluates x_splitface twice** (its two
projections are two argument expressions under call-by-value).

Kinds of pops, from the C reference (`ref/sp_enum4.c` .. `sp_enum7.c`):

| | p = 0 | p = 1 | p = 2 | p = 3 |
|---|---|---|---|---|
| pops of the reference machine | 488,424 | 238,745,781 | 2,612,584,165 | 1,061,388,896 |
| children with more than 15 vertices | 82,179 (16.8%) | 73,934,469 (31.0%) | 791,359,599 (30.3%) | 325,636,888 (30.7%) |
| children failing a degree test (tame11b / tame12o) | 83,300 (17.1%) | 29,036,388 (12.2%) | 392,749,715 (15.0%) | 143,517,787 (13.5%) |
| graphs pruned by the squander bound (not final) | 126,368 | 76,202,961 | 641,643,327 | 280,499,840 |
| graphs expanded | 185,894 | 58,467,188 | 683,593,163 | 277,018,224 |
| final visits needing a hint | 501 | 29,318 | 302,410 | 29,740 |

So 34% (p = 0) and 43-45% (p = 1, 2, 3) of the pops were children built completely only to fail the vertex-count or a degree
test at once, and the certificate (vertex choice, check, bound) was recomputed from scratch at every other pop.

After the first round of changes (deep sample: the 12 topmost stack entries at 24 moments of the run of `c_run4`,
`runs/sp_sample2.out`, us per graph): x_cheapbad 27 (old tests 37 on the first sample), x_choose4 69 (old x_choose 191
on this sample), x_certlb4 86, x_children4 61 per child (old 93), x_step4 291 (x_step3 492).  The profile of the
recommended machine is in section 7.

## 3. The changes, each with the theorem that justifies it

All statements are theorems of the session (0 hypotheses); full texts as printed: `runs/sp_thms.out`.
"Reference" always means the functions of tame2a-c, for which layb1-12 hold.

### sp_tame4.sx / sp_layb14.ml, sp_layb15.ml  (machine x_step4 / x_run4)
1. One splitFace per split; no copy of the per-vertex lists and heights when no vertex is added; replace + append in the
   face list in one pass.
   - `X_REPLSNOC |- !l x y z. x_replsnoc l x y z = x_appf (x_replace l x [y]) [z]`
   - `X_SPLITFACE4 |- !g r1 r2 old ws. x_splitface4 g r1 r2 old ws = x_splitface g r1 r2 old ws`
   - `X_SUBDIV4 |- !vos g f u ws. x_subdiv4 vos g f u ws = x_subdiv vos g f u ws`,
     `X_SUBDIVFACE4 |- !vos g f. x_subdivface4 vos g f = x_subdivface vos g f`
2. A child with more than 15 vertices is not generated: its vertex count is read off the pattern.
   - `CNTV |- !vos g f u ws. FST (SND (x_subdiv vos g f u ws)) = x_cntv vos (FST (SND g)) (x_lenn ws)`
   - `CNTVF |- !vos g f. FST (SND (x_subdivface vos g f)) = x_cntvf vos (FST (SND g))`
   - `X_GENPOLY4 |- !en g f orb. x_genpoly4 en g f orb = FILTER (\c. ~(15 < FST (SND c))) (x_genpoly en g f orb)`,
     X_GENSIZES4 (same for the size loop),
     `X_CHILDREN4 |- !g szs. ~x_isnilf (x_nonfinals (FST g)) ==> x_children4 g szs (x_minface (x_nonfinals (FST g)) ([],F)) = FILTER (\c. ~(15 < FST (SND c))) (x_children g szs)`
   - `FILTER_COVER |- !G p l. ALL (covered G p) (FILTER (\c. ~(15 < FST (SND c))) l) ==> ALL (covered G p) l`
3. The two degree tests in one pass, the face counts only for vertices of degree 6 or more.
   - `CHEAPBAD |- !fls v n. x_cheapbad fls v n ==> x_baddeg fls v n \/ x_bad12 fls v n`
   - `CHEAP_COVER |- !G p g. 15 < FST (SND g) \/ x_cheapbad (FST (SND (SND g))) 0 (FST (SND g)) ==> covered G p g`
4. The vertex set of the certificate by a faster search `x_choose4` (neighbours kept in the table, the table filtered
   instead of a growing deletion list, one recursive call for an entry without neighbours left).  **No theorem relates
   x_choose4 to x_choose and none is needed:** the certificate check is sound for every vertex set.
   - `PRUNE_VS |- !G p g vs. x_certb g vs /\ 15410 <= x_lbvx g vs ==> covered G p g`
   - `KEPT_COVER_VS |- !G p g vs. p <= 3 /\ ~finalGraph g /\ x_shapeok g (x_keptv g (upt 3 (SUC (maxGon p))) vs) /\ ALL (covered G p) (x_children g (x_keptv g (upt 3 (SUC (maxGon p))) vs)) ==> covered G p g`
     (x_keptv = x_kept with the vertex set as a parameter; the proof is the script of KEPT_COVER of layb11 with `vs`
     for `x_choose g`), KEPTV_CASES.
5. Certificate check and bound with the relevant faces computed once:
   `X_CERTLB4 |- !g vs. x_certlb4 g vs = (x_certb g vs, x_lbvx g vs)`.
6. Nonfinal faces and minimal face computed once per step; x_minface / x_minvert evaluate their recursive call twice,
   x_minface4 / x_minvert4 bind it: `X_MINFACE4 |- !l d. x_minface4 l d = x_minface l d`, `X_MINVERT4`,
   `X_SHAPEOK4 |- !g ks. x_shapeok4 g ks (FST (x_minface (x_nonfinals (FST g)) ([],F))) = x_shapeok g ks`.
7. The face conditions of the size test only when a size would be skipped:
   `X_KEPT4 |- !g szs vs. x_kept4 (FST (x_minface (x_nonfinals (FST g)) ([],F))) (FST (SND g)) szs (x_certb g vs) (x_lbvx g vs) = x_keptv g szs vs`,
   `KEPT_COVER4` (KEPT_COVER_VS for the filtered children).
- Soundness (form (b) of the brief: a direct proof of the invariant inv3 of layb12):
  `STEP4_INV |- !p st arch. p <= 3 ==> inv3 p arch st (x_step4 st (upt 3 (SUC (maxGon p))) arch)`, RUN4_INV,
  `COVER_PARTIAL4`, and
  `COVER_FROM_RUN4 |- !p fuel g0 hs arch hs' c. p <= 3 /\ x_run4 fuel ([g0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c) ==> covered (garch arch) p g0`.

### sp_tame5.sx / sp_layb16.ml  (x_step5 / x_run5 = x_step4 with a cheaper certificate check)
- `X_RESTSUM5 |- !fs aa. x_restsum5 fs aa = x_restsum fs aa` (face weight first; a triangle needs no membership test)
- `X_CNTSF |- !fa. x_cntsf fa = (x_cnt3 fa, x_cnt4 fa, x_cnt5 fa)` (three counts in one pass)
- `X_CERTPASS |- !vs fls n. x_certpass vs fls n (x_lenc fls) = (x_allvok vs fls n, x_relfaces vs fls, x_sumbound vs fls)`
- `X_CERTLB5 |- !g vs. x_certlb5 g vs = (x_certb g vs, x_lbvx g vs)`
- STEP5_INV, RUN5_INV, COVER_PARTIAL5, COVER_FROM_RUN5 (as for 4).

### sp_tame6.sx / sp_layb17.ml  (x_step6 / x_run6: stack entries are pairs (graph, table))
- The degree tests are made when a child is generated, at the vertices of its pattern only; a child that fails is not
  pushed (no test at the pop any more).
  `VBADAT_COVER |- !G p c v. v < FST (SND c) /\ x_vbad (x_nthc (FST (SND (SND c))) v) ==> covered G p c`,
  `CHEAPAT_COVER |- !vos G p c. x_cheapat vos (FST (SND (SND c))) (FST (SND c)) ==> covered G p c`.
- The table of the vertex-set search travels with the graph; a child's table is its parent's plus the entries of the
  pattern vertices that became final (advice, never trusted).
- The children are no longer related to the reference by an equation but by coverage:
  `GENPOLY6_COVER |- !en g f orb tb G p. ALL (\e. covered G p (FST e)) (x_genpoly6 en g f orb tb) ==> ALL (covered G p) (x_genpoly en g f orb)`,
  GENSIZES6_COVER, `CHILDREN6_COVER`.
- `inv6` (inv3 for stacks of pairs), `STEP6_INV |- !p st arch. p <= 3 ==> inv6 p arch st (x_step6 st (upt 3 (SUC (maxGon p))) arch)`,
  RUN6_INV, COVER_PARTIAL6,
  `COVER_FROM_RUN6 |- !p fuel g0 tb0 hs arch hs' c. p <= 3 /\ x_run6 fuel ([g0,tb0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c) ==> covered (garch arch) p g0`.

### sp_tame7.sx / sp_layb18.ml  (x_step7 / x_run7: stack entries (graph, (table, facesum)); RECOMMENDED)
- Advice est = (excess found by the search) + (sum of the weights of the final faces, updated at generation).  When
  est + weight of the largest polygon size is below the target, no certificate is computed and every size is generated:
  `ALLSIZES_COVER |- !G p g. p <= 3 /\ ~finalGraph g /\ x_shapeok g (upt 3 (SUC (maxGon p))) /\ ALL (covered G p) (x_children g (upt 3 (SUC (maxGon p)))) ==> covered G p g`.
- Otherwise the bound first: `PRUNE_SB |- !G p g vs. 15410 <= x_sumbound vs (FST (SND (SND g))) /\ x_certb g vs ==> covered G p g`
  (no rest sum when the vertex bounds alone reach the target), PRUNE_VS2, CERTOK7, LB7,
  `X_KEPT7 |- !fv n szs cp g lb. x_kept7 fv n szs cp g lb = x_kept4 fv n szs (x_certok7 cp g) lb`
  (validity of the certificate evaluated only where it decides something).
- The table of a child is extended at its pattern vertices only (x_patvs).
- `GENPOLY7_COVER`, `GENSIZES7_COVER`, `CHILDREN7_COVER`, STEP7C_INV, STEP7B_INV,
  `STEP7_INV |- !p st arch. p <= 3 ==> inv7 p arch st (x_step7 st (upt 3 (SUC (maxGon p))) arch)`, RUN7_INV,
  `COVER_PARTIAL7 |- !p fuel g0 tb0 fs0 hs arch stk' hs' c. p <= 3 /\ x_run7 fuel ([g0,tb0,fs0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = (stk',hs',T,c) /\ ALL (\e. covered (garch arch) p (FST e)) stk' ==> covered (garch arch) p g0`
  (a run cut at a frontier, for parallel sessions),
  `COVER_FROM_RUN7 |- !p fuel g0 tb0 fs0 hs arch hs' c. p <= 3 /\ x_run7 fuel ([g0,tb0,fs0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c) ==> covered (garch arch) p g0`.
  The start advice (tb0, fs0) is arbitrary in the theorem; the driver uses ([], squanderFace (p + 3)).

### sp_tame8.sx / sp_layb19.ml  (x_step8 / x_run8 = x_step7 with two more changes; no measurable gain, kept as a variant)
- Neighbours of the vertices of the subdivided face computed once per expanded graph when more than one polygon size is
  generated: `NBFIND |- !orb fls a b. x_nbfind (x_mknbl orb fls) a b fls = x_isnb (x_nthc fls a) a b`, X_DUPEDGE8,
  X_CUESND8, `X_CUE8 |- !is g f orb o2. x_cue8 is g f orb (x_mknbl o2 (FST (SND (SND g)))) = x_cue is g f orb`.
- The shape condition without the second enumeration of all index patterns (idea 4 of the brief):
  SINGLES_LT, DROP_LT, SNOCS_LT, ENUMAPPEND_LT, WRAP_LT, ENUM_LT,
  `ENOKS_LT |- !szs master lst m. ALL (\k. k < m) master /\ 0 < m /\ lst < m ==> x_enoks szs master lst m`,
  `SHAPEOK8 |- !g ks. x_shapeok8 g (FST (x_minface (x_nonfinals (FST g)) ([],F))) ==> x_shapeok g ks`.
- GENPOLY8_COVER, GENSIZES8_COVER, CHILDREN8_COVER, STEP8C_INV, STEP8B_INV, STEP8_INV, RUN8_INV, COVER_PARTIAL8,
  COVER_FROM_RUN8 (same statements as for 7 with x_run8).
- Timing against x_step7 is inside the noise: p = 0 complete 81.5 s against 67.7-78.2 s; 2^17-pop prefixes: p = 2
  28.3 / 25.8 s against 31.4 / 25.4 s, p = 3 24.2 / 27.4 s against 28.1 / 28.6 s.

### sp_tame9.sx / sp_layb20.ml  (x_step9 / x_run9 = x_step7 with three more changes; no measurable gain, kept as a variant)
- The degree test "more than 7 faces at a pattern vertex" before makeFaceFinal:
  `SUBDIVP |- !vos g f u ws. x_mkfinal (SND (x_subdivp vos g f u ws)) (FST (x_subdivp vos g f u ws)) = x_subdiv vos g f u ws`,
  SUBDIVFACEP, NTHC_MAPREPLACE, LENF_REPLACE1, FLS_MKFINAL, DEGBAD_COVER,
  `DEGBADP_COVER |- !vos g f G p. FST (x_subdivfacep vos g f) /\ x_degbad vos (FST (SND (SND (FST (SND (x_subdivfacep vos g f)))))) (FST (SND (FST (SND (x_subdivfacep vos g f))))) ==> covered G p (x_subdivface vos g f)`.
- The remaining degree tests and the table entries of the pattern vertices in one scan:
  `SCANAT_COVER |- !vs G p c tb. FST (x_scanat vs (FST (SND (SND c))) (FST (SND c)) tb) ==> covered G p c`.
- The minimal vertex with one height lookup per face vertex:
  `MINVH |- !l hs d. x_minvh l hs d = (x_minvert l hs d, x_nthn hs (x_minvert l hs d))`.
- GENPOLY9_COVER, GENSIZES9_COVER, CHILDREN9_COVER, STEP9C_INV, STEP9B_INV, STEP9_INV, RUN9_INV, COVER_PARTIAL9,
  COVER_FROM_RUN9 (statements as for 7 with x_run9).  Loads after sp_layb18.ml (sp_layb19.ml not needed):
  `proof/sp_tame9_gen.ml`, `proof/sp_layb20.ml`, `proof/sp_final9.ml` (`sp_go9`, `sp_cover_thm9`); all proved,
  axioms 3.  Interleaved 2^16-pop prefixes: p = 0: 15.9 / 13.8 s against 15.5 / 13.4 s of `c_run7`; p = 1: 15.0 / 16.5 s
  against 18.7 / 15.6 s; same stacks and hints at the end.  No complete run and no cover theorem was made with it.

### sp_tame10.sx / sp_layb21.ml  (x_step10 / x_run10 = x_step7 with the changes of 8 and 9 together; variant)
- Nothing new: GENPOLY10_COVER, GENSIZES10_COVER, CHILDREN10_COVER, STEP10C_INV, STEP10B_INV, STEP10_INV, RUN10_INV,
  COVER_PARTIAL10, COVER_FROM_RUN10 (statements as for 7 with x_run10); `proof/sp_tame10_gen.ml`, `sp_layb21.ml`,
  `sp_final10.ml` (`sp_go10`, `sp_cover_thm10`), after sp_layb19.ml and sp_layb20.ml.  All proved, axioms 3.
- Machines 7, 8, 9, 10 cannot be told apart by timing on this machine (section 5): the variants are in the repository
  as proved alternatives, not as improvements.  `c_run10` was run to the end on p = 0 with its cover theorem (74.5 s,
  322,945 pops, in the last fresh session); `c_run9` only on prefixes.

## 4. What is proved and what is only measured

Proved (machine-checked, 3 axioms): everything in section 3; in particular for every p <= 3 a finished run of
`x_run4` .. `x_run10` from the seed gives `covered (garch arch) p (Seed p)`, exactly as COVER_FROM_RUN2 does for
`x_run2`, and CLASSIFICATION of layb12 applies unchanged.  For p = 0 the theorem
`covered (garch tri_archive) 0 (Seed 0)` was derived from the complete run of each of `c_run4`, `c_run5`, `c_run6`, `c_run7`, `c_run8` and `c_run10` (not `c_run9`).

NOT proved, and not needed for soundness (a failure can only make a run stop with ok = 0 or pop more graphs, never
accept a wrong one).  They are what makes the new machines consume the SAME hints in the same order as the reference:
- x_choose4 / x_exr return the vertex set of x_choose (same recursion and tie-breaking, written differently);
- a child that fails a degree test fails it at a vertex of its pattern;
- the travelling table equals the table computed from scratch (x_extab4) at every pop;
- est equals x_lbvx whenever the certificate is valid.
Evidence: (1) p = 0 complete in the kernel: all 501 hints consumed in order, 322,945 pops = the C prediction.
(2) C reference with the last three claims checked at every node (`ref/sp_enum7.c`: the pattern test and the table in
the line `advice:`, est against the certified bound in `bound_mismatch` of the line `certifying:`; the first claim is
not in the C model, which has its own search):
p = 0 complete: 0 mismatches in 322,945 tables and 406,244 pattern tests;
**p = 1 complete: 0 mismatches in 135,774,924 tables and 164,811,311 pattern tests** (`ref/sp_adv1.out`);
**p = 3 complete: 0 mismatches in 563,760,178 tables and 735,752,007 pattern tests** (`ref/sp_adv3.out`);
**p = 2 complete: 0 mismatches in 1,349,200,701 tables and 1,821,224,565 pattern tests** (`ref/sp_adv2.out`);
bound_mismatch = 0 in all four.
(3) Kernel prefixes with hints (reduced hint files `runs/sp_hints1r.ml`, `sp_hints2r.ml`, `sp_hints3r.ml`, made by
`ref/sp_mkhints_reduced.py` from the first final graphs of `ref/finals<p>.txt`): the number of hints consumed equals
the number the C reference gives at that pop, for every machine 6 - 10 that was run:
p = 1: 14 hints after 2^17 pops, 77 after 2^18 pops (`c_run8`; = 425,692 reference pops);
p = 1 again with 500 hints (`runs/sp_hints1r2.ml`): 344 hints after 2^20 pops of `c_run7` (= 1,653,455 reference pops);
p = 2: 10 hints after 2^17 pops (= 249,463 reference pops), ok = 1 after 2^19 pops (60 hints by the C count, 150 given);
p = 3: 20 hints after 2^17 pops (= 205,753 reference pops), ok = 1 after 2^19 pops (94 hints by the C count, 150 given).
No complete kernel run for p >= 1 was made (hours).

## 5. What the changes give for p = 1, 2, 3

Pops (C reference, lines `pops:` of `ref/sp_adv1.out`, `sp_adv2.out`, `sp_adv3.out`):

| p | reference machine | x_step4/5 | x_step6 .. x_step10 |
|---|---|---|---|
| 0 | 488,424 | 406,245 | 322,945 |
| 1 | 238,745,781 | 164,811,312 | 135,774,924 |
| 3 | 1,061,388,896 | 735,752,008 | 563,760,178 |
| 2 | 2,612,584,165 | 1,821,224,566 | 1,349,200,701 |
| all | 3,913,207,266 | 2,722,194,131 | 2,049,058,748 |

Kernel prefixes, CPU ms per reference pop (the reference-pop equivalent of a prefix of a new machine is taken from
the C reference, lines `prefix6:`; reduced hint files; +-10%):

| p | `c_run3` | `c_run7` | `c_run8` / `c_run9` / `c_run10` | `c_run3` / `c_run7` |
|---|---|---|---|---|
| 0 (complete run) | 0.473 | 0.139 - 0.160 | 0.167 (8) | 3.0 - 3.4 |
| 1 (2^17 pops = 210,542 ref.) | 0.383 (first 2^17 ref. pops) | 0.138, 0.140, 0.171 | 0.130 (10) | 2.2 - 2.8 |
| 1 (2^20 pops = 1,653,455 ref.; 212.5 s) | 0.423 (first 2^20 ref. pops; 443.2 s) | 0.129 | | 3.3 |
| 2 (2^17 pops = 249,463 ref.) | 0.314 (first 2^17 ref. pops) | 0.102, 0.126 | 0.104, 0.114 (8); 0.112 (9); 0.102, 0.109 (10) | 2.5 - 3.1 |
| 2 (2^19 pops = 985,806 ref.; 96.4 s, `c_runcnt7`) | (as above) | 0.098 | | 3.2 |
| 3 (2^17 pops = 205,753 ref.) | 0.377 (first 2^17 ref. pops) | 0.137, 0.139 | 0.118, 0.133 (8); 0.135 (9); 0.127, 0.136 (10) | 2.7 |
| 3 (2^18 pops = 536,017 ref.; 56.0 s, `c_runcnt7`) | 0.334 (first 2^18 ref. pops; 87.5 s) | 0.105 | | 3.2 |
| 3 (2^19 pops = 1,229,393 ref.; 98.2 s, `c_runcnt7`) | (as above) | 0.080 | | 4.2 |

(seconds: `runs/sp_p23b.out`, `runs/sp_r10a.out`, and the TGRUN / SPMARK lines of all my sessions in
`runs/sp_marks_session1.txt` .. `sp_marks_session9.txt`; the `c_run3` prefix covers fewer
reference pops than the prefixes of the new machines, so the last column compares neighbouring, not identical, parts of
the tree.)

**A run that is not finished must not return a large stack: the session dies.**  Four prefix runs of p = 3 ended with
`Program exited with nonzero exit code` in the session log (no theorem, the session is gone; `runs/sp_marks_session5.txt`
.. `8.txt`): `c_run7` with 2^20 steps after 200 s; `c_run7` with 2^18 steps after 61 s and, repeated in the plain
checkpoint tspeed7, after 59 s; `c_run3` with 2^19 steps after 338 s (its 2^18 steps before that: 87.5 s, stack 3,612
graphs, fine).  The memory guard was not involved.  Diagnosis (`src/sp_cnt.sx`: `c_runcnt7` = `c_run7` returning only
stack length, ok and pops; `runs/sp_marks_session9.txt`): the computation itself is fine,
p = 3: 2^18 pops in 56.0 s (stack 6,214 at the end), 2^19 pops in 98.2 s (stack 5,818); p = 2: 2^19 pops in 96.4 s
(stack 629); all ok = 1.  So the session dies when the state of several thousand graphs is returned; I take it to
be the construction of the result term of `compute` (the theorem `c_run7 .. = <state>`) in the 4 GB CakeML heap of the
tcore4g lineage, but did not examine it further: 3,612 graphs of `c_run3` still worked, 6,214 entries of `c_run7` did
not.  Consequences: a finished run (empty stack) is not affected; a run cut at a frontier for COVER_PARTIAL7 must be
cut where the stack is small (maximal stack in the C reference: new machines p = 3: 7,313, p = 2: 2,747, p = 1: 651;
reference machine p = 3: 10,807, p = 1: 748), or the session needs a larger heap; prefix measurements for p = 3 should
use `c_runcnt7`.

`c_run2` is 1.6 times slower than `c_run3` on p = 0 (371 s against 231 s); if that ratio holds, the speedup against
the proved machine is 5 or more for every p.

Cost estimate with `c_run7` from the longest prefixes: p = 1: 238.7e6 reference pops x 0.129 ms = 8.6 CPU-hours (was
32-51); p = 3: 1,061e6 x 0.08-0.105 ms = 24-31 CPU-hours; p = 2: 2,612.6e6 x 0.098 ms = 71 CPU-hours (or 1,349.2e6 own pops
x 0.184 ms = 69); all p about 105-110 CPU-hours (about 830 with `c_run2` and 510 with `c_run3` at their p = 0 rates for
the 3.91e9 reference pops).  The prefixes are 0.04% (p = 2), 0.12% (p = 3) and 0.7% (p = 1) of the trees, so these are extrapolations.
With COVER_PARTIAL7 the tree can be cut at a frontier and run in parallel sessions as before (see the warning above
about the size of the returned stack).

## 6. Files, load order, checkpoints

Load order in a session restored from `tproof6`:

    proof/tame2d_gen.ml  proof/layb13.ml  proof/sp_drv.ml
    proof/sp_tame4_gen.ml  proof/sp_layb14.ml  proof/sp_layb15.ml  proof/sp_final.ml
    proof/sp_tame5_gen.ml  proof/sp_layb16.ml
    proof/sp_tame6_gen.ml  proof/sp_layb17.ml  proof/sp_final6.ml
    proof/sp_tame7_gen.ml  proof/sp_layb18.ml  proof/sp_final7.ml          <- enough for the recommended machine c_run7
    proof/sp_tame8_gen.ml  proof/sp_layb19.ml  proof/sp_final8.ml          (variants)
    proof/sp_tame9_gen.ml  proof/sp_layb20.ml  proof/sp_final9.ml
    proof/sp_tame10_gen.ml proof/sp_layb21.ml  proof/sp_final10.ml

Validated in fresh sessions: `runs/sp_fresh.sh` (the first 18 files, log `runs/sp_fresh.log`, then the complete p = 0
run of `c_run7`: 78.2 s, 322,945 pops, `sp_cover7_p0 |- covered (garch tri_archive) 0 (Seed 0)`, hyps 0, axioms 3;
checkpoint tspeed5) and `runs/sp_fresh2.sh` (all 24 files, log `runs/sp_fresh2.log`, then the complete p = 0 runs of `c_run10` (74.5 s) and
`c_run7` (70.5 s), both 322,945 pops, with `sp_cover10_p0` and `sp_cover7_p0`, both
`|- covered (garch tri_archive) 0 (Seed 0)`, hyps 0, axioms 3; then the reduced hint data; checkpoint tspeed7).
Every file ends with its `_LOADED` line, no exception, `axioms=3`; all files together load in about 80 s.
`runs/sp_thms.ml` and `runs/sp_thms2.ml` print the statements of section 3 into `runs/sp_thms.out`.

Checkpoints (nlwork/ckpt):
- **tspeed7 = the final checkpoint**: tproof6 + all 24 files + `sp_cover7_p0`, `sp_cover10_p0` + the reduced hint data
  for p = 1, 2, 3; made by `runs/sp_fresh2.sh` in a fresh session;
- tspeed5 = tproof6 + the first 18 files + `sp_cover7_p0` + the reduced p = 1 hint data;
  tspeed6 = tspeed5 + reduced p = 2, 3 hint data + the files of 9 and 10 (session that made the last measurements);
- earlier: tspeed1 (through sp_layb15, with benchmark functions), tspeed2 (step 5), tspeed3 (step 6), tspeed4 (step 7).

Use: `sp_go7 p d hints arch` runs `c_run7` with 2^d steps and prints a TGRUN line (result in `!sp_last`);
`sp_cover_thm7 p d hints arch (!sp_last)` gives `covered (garch <arch>) p (Seed p)`.  Same with 6, 8, 9, 10;
`sp_go tag `c_run4` p d hints arch` and `sp_cover_thm r_run4 COVER_FROM_RUN4 p d hints arch known` for the machines
with a plain stack.  Reduced hint data for prefix runs: `!sp_hints_ref_p1` / `!sp_arch_ref_p1` (120 hints, 99 archive
graphs), `..._p2` (150 hints, 134 graphs of Pent.ML), `..._p3` (150 hints, 97 graphs of Hex.ML); larger files, not in
the checkpoint: `runs/sp_hints1r2.ml` (500 hints, 165 graphs), `runs/sp_hints3r2.ml` (500 hints, 369 graphs).

New files:
- programs: `src/sp_tame4.sx` .. `sp_tame10.sx` (each starts with a comment that says what it changes);
  generated: `proof/sp_tame4_gen.ml` .. `sp_tame10_gen.ml` (gen2.py unchanged, 99 functions, all refinement theorems
  automatic);
- proofs: `proof/sp_layb14.ml` .. `sp_layb21.ml` (1,184 lines, much of it the step proof repeated per machine; no proof needed
  a second attempt);
- drivers: `proof/sp_drv.ml`, `sp_final.ml` (= final2.ml generic in the machine), `sp_final6.ml` .. `sp_final10.ml`;
- benchmarks (not needed for the load): `src/sp_bench.sx`, `sp_bench2.sx`, `sp_bench4.sx`, `sp_bench5.sx`,
  `sp_bench7.sx`, `sp_cal.sx` with `proof/sp_bench*_gen.ml`, `sp_cal_gen.ml`; scripts and outputs in `runs/sp_*`;
- reference: `ref/sp_enum4.c` (kinds of pops), `sp_enum5.c`, `sp_enum6.c` (pops of the three kinds of machine, prefix
  tables, hints consumed), `sp_enum7.c` (+ the advice checks), `sp_enum8.c` (+ search calls, enumerated patterns and
  minimal-face length along a prefix); outputs `ref/sp_pops1.out`, `sp_adv1.out`, `sp_adv2.out`, `sp_adv3.out`;
  `ref/sp_mkhints_reduced.py` (reduced hint files, one ML statement per graph).

Things found on the way:
- `proof/final2.ml` folds the size list with `PURE_ONCE_REWRITE_RULE [GSYM sizes_th]` over the whole theorem; for
  p = 0 that also rewrites every sublist `[3]` inside the archive (`[0;2;3]` becomes `0 :: 2 :: upt 3 (SUC (maxGon 0))`),
  so `GSYM tri_archive` no longer matches.  The theorem is still true, only not in the stated form; `sp_final.ml`
  rewrites at the two positions only.
- `proof/hints1.ml` as written (20 archive graphs per statement) did not finish its first statement in 3.5 minutes in my
  session (I had to restart it); with one graph and one hint per statement, 99 graphs and 120 hints load in 15 s.
- A prefix run that returns a stack of several thousand graphs kills the session (section 5); `src/sp_cnt.sx` /
  `proof/sp_cnt_gen.ml` (`c_runcnt7`, loads after sp_layb18.ml; `sp_cnt7 p d hints arch` in `runs/sp_p3cnt.ml`) returns
  counters only.  Not in checkpoint tspeed7.
- The memory guard stopped session TA once (14:37:51 UTC by `runs/agentguard.log`, available 19 GB) in the middle of
  the baseline runs; nothing was lost but those runs, which were repeated after the restart from tspeed5.
- The C runs with the advice checks take 5 / 42 / 85 minutes for p = 1 / 3 / 2 (`ref/sp_enum7 <p> -`).

## 7. Where the time goes now and what I would do next

Pieces of `x_step7`, microseconds per stack entry, on 288 stack entries of the p = 0 run of `c_run7` (the 12 topmost
entries at 24 moments), 300-600 repetitions (`src/sp_bench7.sx`, `runs/sp_bench7.out`):

| piece | us | share of the run (58% of the pops are expanded, 42% need the certificate) |
|---|---|---|
| x_step7 | 245 | |
| nonfinal faces + minimal face | 5 | 2% |
| x_exr (vertex-set search on the travelling table; advice) | 35 | 14% |
| x_certlb5 (only where the advice says a certificate is needed) | 53 | 9% |
| x_shapeok4 (per expanded graph) | 21 | 5% |
| x_children7 (per expanded graph, 2.6 children pushed) | 317 | 75% (the shares are estimates from this sample; they add up to 105%) |
| ... index patterns with vertex-count and duplicate-edge tests | 65 | 15% |
| ... subdivision x_subdivface4 (47 per child) | 138 | 33% |
| ... degree test at the pattern vertices and table of the child (44 per pushed child) | 114 | 27% |

The differences between machines 7, 8, 9 and 10 (each expected to save 5-10% of some row) are below the timing noise of
this machine (+-10% on 30 s prefixes): on 2^17-pop prefixes of p = 1, 2, 3 every one of them was once the fastest.  To
go on with small steps a deterministic cost measure is needed (for example a count of list iterations in a model of
the DSL), not wall time.

1. The data layout is the remaining factor (C needs 1.6 us per state, the kernel now about 140 us per reference pop).
   Per-vertex lists of whole faces make every split and every makeFaceFinal copy 15 lists.  A layout with face
   numbers in the per-vertex lists and one face table needs "the faces of a graph are pairwise different" as a
   maintained invariant of the machine (a forward invariant next to inv7) and an abstraction function to the Flyspeck
   graph in the coverage lemmas (GENPOLY7_COVER is already stated up to coverage, so only the abstraction of a child
   has to equal x_subdivface).  This is the step that could give another factor 3 to 5; several days of proof.
2. The advice side (x_exr 14%, table of the child about 15%) needs no proof at all: reuse the parent's search result
   when the child's table did not change, a deletion pass that reports whether it deleted (x_exr compares two lengths
   now), neighbours restricted to table vertices.  Perhaps 10% together.
3. Degree test before the subdivision: 17% (p = 0) / 12% (p = 1) of the children are built only to fail the degree
   test.  Needs: the face list of a split end vertex grows (a lemma on x_mapat / x_updrep / x_replace lengths, about
   10 small list inductions).  Expected 5-8%.
4. Duplicate-edge test by index arithmetic on the orbit (idea 6 of the brief; needs uniqueness of the face vertices,
   which x_kept already checks when it skips): part of the 15% of the pattern row.
5. `x_allnonempty` (scan of all per-vertex lists at every expanded graph, most of the 5% of x_shapeok4) is a syntactic
   invariant of the generation (new faces are nonempty by construction); as a maintained invariant it costs nothing.
6. For the long runs: cut the tree with COVER_PARTIAL7 and run subtrees in parallel sessions; generate the p = 2, 3
   hints with one statement per graph.
7. Not done from the brief's list: idea 8 (archive lookup; final visits are 0.01% of the pops).
