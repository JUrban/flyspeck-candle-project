let tp_try tm tac = try tp_goal tm tac with Failure s -> print_endline ("TACFAIL " ^ s);;
let kc_tm = `!G p g. p <= 3 /\ ~finalGraph g /\ x_shapeok g (x_kept g (upt 3 (SUC (maxGon p)))) /\
           ALL (covered G p) (x_children g (x_kept g (upt 3 (SUC (maxGon p)))))
           ==> covered G p g`;;
let kc_t1 =
  REPEAT GEN_TAC THEN REWRITE_TAC[finalGraph] THEN STRIP_TAC THEN
  MATCH_MP_TAC COV_STEP THEN ASM_REWRITE_TAC[finalGraph] THEN X_GEN_TAC `g':graph` THEN
  REWRITE_TAC[next_plane] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[MEM_FLATTEN; MEM_MAP] THEN
  ABBREV_TAC `f = minimalFace (nonFinals g)` THEN ABBREV_TAC `v = minimalVertex g f` THEN
  ABBREV_TAC `szs = upt 3 (SUC (maxGon p))` THEN
  DISCH_THEN(X_CHOOSE_THEN `l:(graph)list` (CONJUNCTS_THEN2 (X_CHOOSE_THEN `i:num` STRIP_ASSUME_TAC) ASSUME_TAC));;
print_endline "STAGE1";;
tp_try kc_tm kc_t1;;
let kc_t2 = kc_t1 THEN
  SUBGOAL_THEN `ALL (\i. 3 <= i /\ i <= 6) (szs:num list)` ASSUME_TAC THENL
   [EXPAND_TAC "szs" THEN MATCH_MP_TAC SIZES_OK THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  SUBGOAL_THEN `ALL (\i. 3 <= i /\ i <= 6) (x_kept g szs)` ASSUME_TAC THENL
   [DISJ_CASES_THEN (fun th -> REWRITE_TAC[try CONJUNCT1 th with Failure _ -> th])
      (SPECL [`g:graph`; `szs:num list`] KEPT_CASES) THEN
    ASM_SIMP_TAC[ALL_FILTER_IMP];
    ALL_TAC] THEN
  MP_TAC(SPECL [`g:graph`; `x_kept g szs`] X_CHILDREN_GEN) THEN ASM_REWRITE_TAC[] THEN DISCH_TAC;;
print_endline "STAGE2";;
tp_try kc_tm kc_t2;;
