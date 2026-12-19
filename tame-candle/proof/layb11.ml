(* Layer B, part 11: the worklist step with the polygon-size test (x_step2) is sound for every p <= 3. *)

let X_KEEPSIZES = prove
 (`!szs lb. x_keepsizes szs lb = FILTER (\i. lb + squanderFace i < squanderTarget) szs`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_keepsizes; FILTER; X_SQFACE; squanderTarget]);;

let VOK_FROM_SHAPE = prove
 (`!g f. ~(FST f = []) /\ ALL (\v. v < LENGTH (faceListAt g)) (FST f) /\
         ALL (\fa. ALL (\f:num list#bool. ~(FST f = [])) fa) (faceListAt g)
         ==> vok g (f:num list#bool)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[vok; GSYM AND_ALL] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
  UNDISCH_TAC `ALL (\fa. ALL (\f:num list#bool. ~(FST f = [])) fa) (faceListAt g)` THEN
  UNDISCH_TAC `ALL (\v. v < LENGTH (faceListAt g)) (FST (f:num list#bool))` THEN
  REWRITE_TAC[GSYM ALL_MEM] THEN MESON_TAC[MEM_EL]);;

let X_CHILDREN_GEN = prove
 (`!g ks. ALL (\i. 3 <= i /\ i <= 6) ks /\ ~(nonFinals g = []) /\ x_shapeok g ks
          ==> x_children g ks =
              flatten (MAP (\i. generatePolygon i (minimalVertex g (minimalFace (nonFinals g)))
                                                (minimalFace (nonFinals g)) g) ks)`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[x_shapeok; x_children; X_ISNILF; X_ISNILN; X_NONFINALS; X_LENN; X_LENC; X_ALLBELOW; X_ALLNONEMPTY;
              nonFinals; faces; X_IOTAL; LENGTH; LENGTH_X_TLN] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[GSYM heights; GSYM faceListAt] THEN
  ABBREV_TAC `fs = FILTER (\f:num list#bool. ~SND f) (FST (g:graph))` THEN
  DISCH_THEN(CONJUNCTS_THEN2 ASSUME_TAC (CONJUNCTS_THEN2 ASSUME_TAC MP_TAC)) THEN
  ASM_SIMP_TAC[X_MINFACE; GSYM minimalFace] THEN
  ABBREV_TAC `f = minimalFace (fs:(num list#bool)list)` THEN
  REWRITE_TAC[ARITH_RULE `SUC (n - 1 - 1) = SUC (n - 2)`] THEN STRIP_TAC THEN
  SUBGOAL_THEN `x_minvert (FST (f:num list#bool)) (heights g) 0 = minimalVertex g f` SUBST1_TAC THENL
   [REWRITE_TAC[minimalVertex] THEN MATCH_MP_TAC X_MINVERT THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  MATCH_MP_TAC X_GENSIZES THEN ASM_REWRITE_TAC[hok] THEN CONJ_TAC THENL
   [MATCH_MP_TAC VOK_FROM_SHAPE THEN ASM_REWRITE_TAC[];
    REWRITE_TAC[minimalVertex] THEN MATCH_MP_TAC MEM_MINIMAL_EL THEN ASM_REWRITE_TAC[]]);;

let FALSE_FLAG = prove
 (`!f:A#bool. ~SND f ==> (FST f,F) = f`,
  REWRITE_TAC[FORALL_PAIR_THM] THEN SIMP_TAC[PAIR_EQ]);;

(* a child of a skipped polygon size is covered *)
let SKIP_COVER = prove
 (`!G p g i is vs v.
      ~(nonFinals g = []) /\ x_certb g vs /\
      uniq (FST (minimalFace (nonFinals g))) /\
      ALL (\x. x < countVertices g) (FST (minimalFace (nonFinals g))) /\
      3 <= LENGTH (FST (minimalFace (nonFinals g))) /\ LENGTH (FST (minimalFace (nonFinals g))) <= 18 /\
      3 <= i /\ i <= 6 /\ MEM is (enumerator i (LENGTH (FST (minimalFace (nonFinals g))))) /\
      ~(x_lbvx g vs + squanderFace i < squanderTarget) /\
      MEM v (FST (minimalFace (nonFinals g)))
      ==> covered G p (subdivFace g (minimalFace (nonFinals g))
                                  (indexToVertexList (minimalFace (nonFinals g)) v is))`,
  REPEAT GEN_TAC THEN ABBREV_TAC `f = minimalFace (nonFinals g)` THEN STRIP_TAC THEN
  SUBGOAL_THEN `~SND (f:num list#bool) /\ MEM f (faces g)` STRIP_ASSUME_TAC THENL
   [MP_TAC(ISPECL [`nonFinals g`; `LENGTH o (FST:num list#bool->num list)`] MEM_MINIMAL_EL) THEN
    ASM_REWRITE_TAC[GSYM minimalFace] THEN SIMP_TAC[nonFinals; MEM_FILTER];
    ALL_TAC] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o MATCH_MP X_CERTB) THEN
  UNDISCH_TAC `MEM (v:num) (FST (f:num list#bool))` THEN REWRITE_TAC[MEM_EXISTS_EL] THEN
  DISCH_THEN(X_CHOOSE_THEN `pv:num` STRIP_ASSUME_TAC) THEN
  MATCH_MP_TAC POLY_SKIP THEN EXISTS_TAC `vs:num list` THEN ASM_REWRITE_TAC[] THEN
  MP_TAC(SPECL [`18`; `FST (f:num list#bool)`; `countVertices g`; `pv:num`; `i:num`; `is:num list`] SDF_LENGTH) THEN
  ASM_SIMP_TAC[tabprop18; FALSE_FLAG] THEN DISCH_THEN SUBST1_TAC THEN
  MP_TAC(SPECL [`g:graph`; `vs:num list`] X_LBVX) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(SUBST1_TAC o SYM) THEN ASM_REWRITE_TAC[GSYM NOT_LT]);;

let KEPT_CASES = prove
 (`!g szs.
      x_kept g szs = szs \/
      x_kept g szs = FILTER (\i. x_lbvx g (x_choose g) + squanderFace i < squanderTarget) szs /\
      x_certb g (x_choose g) /\
      x_uniqn (FST (x_minface (x_nonfinals (FST g)) ([],F))) /\
      x_allbelow (FST (x_minface (x_nonfinals (FST g)) ([],F))) (FST (SND g)) /\
      3 <= x_lenn (FST (x_minface (x_nonfinals (FST g)) ([],F))) /\
      x_lenn (FST (x_minface (x_nonfinals (FST g)) ([],F))) <= 18`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_kept] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[X_KEEPSIZES]);;

let GENPOLY_MEM = prove
 (`!i v f g g'. MEM g' (generatePolygon i v f g)
                ==> ?is. MEM is (enumerator i (LENGTH (FST f))) /\ g' = subdivFace g f (indexToVertexList f v is)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[generatePolygon] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[MEM_MAP; MEM_FILTER] THEN MESON_TAC[]);;

let ALL_FILTER_IMP = prove
 (`!l (P:A->bool) Q. ALL P l ==> ALL P (FILTER Q l)`,
  REWRITE_TAC[GSYM ALL_MEM; MEM_FILTER] THEN MESON_TAC[]);;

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

print_endline "LAYB11_LOADED";;
