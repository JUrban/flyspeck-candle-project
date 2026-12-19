let KEPT_COVER = prove
 (`!G p g. p <= 3 /\ ~finalGraph g /\ x_shapeok g (x_kept g (upt 3 (SUC (maxGon p)))) /\
           ALL (covered G p) (x_children g (x_kept g (upt 3 (SUC (maxGon p)))))
           ==> covered G p g`,
  REPEAT GEN_TAC THEN REWRITE_TAC[finalGraph] THEN STRIP_TAC THEN
  MATCH_MP_TAC COV_STEP THEN ASM_REWRITE_TAC[finalGraph] THEN X_GEN_TAC `g':graph` THEN
  REWRITE_TAC[next_plane] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[MEM_FLATTEN; MEM_MAP] THEN
  ABBREV_TAC `f = minimalFace (nonFinals g)` THEN ABBREV_TAC `v = minimalVertex g f` THEN
  ABBREV_TAC `szs = upt 3 (SUC (maxGon p))` THEN
  DISCH_THEN(X_CHOOSE_THEN `l:(graph)list` (CONJUNCTS_THEN2 (X_CHOOSE_THEN `i:num` STRIP_ASSUME_TAC) ASSUME_TAC)) THEN
  SUBGOAL_THEN `ALL (\i. 3 <= i /\ i <= 6) (szs:num list)` ASSUME_TAC THENL
   [EXPAND_TAC "szs" THEN MATCH_MP_TAC SIZES_OK THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  SUBGOAL_THEN `ALL (\i. 3 <= i /\ i <= 6) (x_kept g szs)` ASSUME_TAC THENL
   [DISJ_CASES_THEN (fun th -> REWRITE_TAC[try CONJUNCT1 th with Failure _ -> th])
      (SPECL [`g:graph`; `szs:num list`] KEPT_CASES) THEN
    ASM_SIMP_TAC[ALL_FILTER_IMP];
    ALL_TAC] THEN
  MP_TAC(SPECL [`g:graph`; `x_kept g szs`] X_CHILDREN_GEN) THEN ASM_REWRITE_TAC[] THEN DISCH_TAC THEN
  ASM_CASES_TAC `MEM (i:num) (x_kept g szs)` THENL
   [UNDISCH_TAC `ALL (covered G p) (x_children g (x_kept g szs))` THEN
    ASM_REWRITE_TAC[GSYM ALL_MEM; MEM_FLATTEN; MEM_MAP] THEN DISCH_THEN MATCH_MP_TAC THEN
    EXISTS_TAC `l:(graph)list` THEN ASM_REWRITE_TAC[] THEN EXISTS_TAC `i:num` THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  MP_TAC(SPECL [`g:graph`; `szs:num list`] KEPT_CASES) THEN
  DISCH_THEN(DISJ_CASES_THEN2 (fun th -> ASM_MESON_TAC[th]) STRIP_ASSUME_TAC) THEN
  UNDISCH_TAC `MEM (g':graph) l` THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `is:num list` (CONJUNCTS_THEN2 ASSUME_TAC SUBST1_TAC) o MATCH_MP GENPOLY_MEM) THEN
  SUBGOAL_THEN `x_minface (x_nonfinals (FST (g:graph))) ([],F) = f` ASSUME_TAC THENL
   [EXPAND_TAC "f" THEN REWRITE_TAC[minimalFace; X_NONFINALS] THEN
    REWRITE_TAC[GSYM faces; GSYM nonFinals] THEN MATCH_MP_TAC X_MINFACE THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  SUBGOAL_THEN `~(x_lbvx g (x_choose g) + squanderFace i < squanderTarget)` ASSUME_TAC THENL
   [UNDISCH_TAC `~MEM (i:num) (x_kept g szs)` THEN ASM_REWRITE_TAC[MEM_FILTER]; ALL_TAC] THEN
  SUBGOAL_THEN `3 <= i /\ i <= 6` STRIP_ASSUME_TAC THENL
   [UNDISCH_TAC `ALL (\i. 3 <= i /\ i <= 6) (szs:num list)` THEN REWRITE_TAC[GSYM ALL_MEM] THEN
    DISCH_THEN(MP_TAC o SPEC `i:num`) THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  FIRST_ASSUM(fun th -> if is_eq (concl th) && can (find_term (fun t -> t = `x_minface`)) (lhs (concl th))
                        then RULE_ASSUM_TAC(REWRITE_RULE[th; X_UNIQN; X_ALLBELOW; X_LENN; GSYM countVertices_def])
                        else NO_TAC) THEN
  MP_TAC(SPECL [`G:graph->bool`; `p:num`; `g:graph`; `i:num`; `is:num list`; `x_choose g`; `v:num`] SKIP_COVER) THEN
  ASM_REWRITE_TAC[] THEN DISCH_THEN MATCH_MP_TAC THEN
  EXPAND_TAC "v" THEN REWRITE_TAC[minimalVertex] THEN
  MATCH_MP_TAC MEM_MINIMAL_EL THEN REWRITE_TAC[GSYM LENGTH_EQ_NIL] THEN ASM_ARITH_TAC);;

print_endline "LAYB11FIX_LOADED";;
