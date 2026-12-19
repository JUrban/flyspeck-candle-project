(* sp_layb14.ml -- Layer B, part 14 (speed work): the functions of src/sp_tame4.sx against those of tame2a-c, and the
   lemmas for the soundness of the faster worklist machine x_step4 / x_run4 (sp_layb15.ml).
   Load after checkpoint tproof6 (layb12, tame2c_gen, tabprop18), tame2d_gen.ml, layb13.ml, sp_tame4_gen.ml. *)

(* ---- 1. the subdivision with one splitFace per split ---- *)
let X_REPLSNOC = prove
 (`!l x y z. x_replsnoc l x y z = x_appf (x_replace l x [y]) [z]`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_replsnoc; x_replace] THEN
  TRY COND_CASES_TAC THEN ASM_REWRITE_TAC[x_appf]);;

let X_SPLITFACE4 = prove
 (`!g r1 r2 old ws. x_splitface4 g r1 r2 old ws = x_splitface g r1 r2 old ws`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_splitface4; x_splitface; X_REPLSNOC] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN
  COND_CASES_TAC THEN REWRITE_TAC[] THEN
  FIRST_X_ASSUM(SUBST_ALL_TAC o REWRITE_RULE[X_ISNILN]) THEN
  REWRITE_TAC[x_lenn; x_mapconst; x_hnew; X_APPC; X_APPN; APPEND_NIL; ADD_CLAUSES]);;

let X_SUBDIV4 = prove
 (`!vos g f u ws. x_subdiv4 vos g f u ws = x_subdiv vos g f u ws`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_subdiv4; x_subdiv] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[X_SPLITFACE4]);;

let X_SUBDIVFACE4 = prove
 (`!vos g f. x_subdivface4 vos g f = x_subdivface vos g f`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_subdivface4; x_subdivface; X_SUBDIV4]);;

(* ---- 2. the number of vertices of a child, from its pattern ---- *)
let CNT_MKFINAL = prove
 (`!f g. FST (SND (x_mkfinal f g)) = FST (SND g)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_mkfinal] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[]);;

let CNT_SPLITFACE = prove
 (`!g u v f ws. FST (SND (SND (x_splitface g u v f ws))) = FST (SND g) + x_lenn ws`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_splitface] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[]);;

let CNTV = prove
 (`!vos g f u ws. FST (SND (x_subdiv vos g f u ws)) = x_cntv vos (FST (SND g)) (x_lenn ws)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_subdiv; x_cntv; CNT_MKFINAL] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[] THENL
   [AP_TERM_TAC THEN REWRITE_TAC[X_LENN; X_APPN; LENGTH_APPEND; LENGTH] THEN ARITH_TAC;
    COND_CASES_TAC THEN ASM_REWRITE_TAC[CNT_SPLITFACE; x_lenn; ADD_CLAUSES] THEN
    FIRST_X_ASSUM(SUBST_ALL_TAC o REWRITE_RULE[X_ISNILN] o CONJUNCT2) THEN REWRITE_TAC[x_lenn; ADD_CLAUSES]]);;

let CNTVF = prove
 (`!vos g f. FST (SND (x_subdivface vos g f)) = x_cntvf vos (FST (SND g))`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_subdivface; x_cntvf; CNTV; x_lenn]);;

let X_GENPOLY4 = prove
 (`!en g f orb. x_genpoly4 en g f orb = FILTER (\c. ~(15 < FST (SND c))) (x_genpoly en g f orb)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_genpoly4; x_genpoly; FILTER] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN
  ASM_CASES_TAC `x_cue h g f orb` THEN ASM_REWRITE_TAC[FILTER; X_SUBDIVFACE4; CNTVF] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[]);;

let X_GENSIZES4 = prove
 (`!szs g f orb master lst.
      x_gensizes4 szs g f orb master lst = FILTER (\c. ~(15 < FST (SND c))) (x_gensizes szs g f orb master lst)`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_gensizes4; x_gensizes; FILTER; X_APPG; FILTER_APPEND; X_GENPOLY4]);;

(* ---- 6. minimal face and vertex ---- *)
let X_MINFACE4 = prove
 (`!l d. x_minface4 l d = x_minface l d`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_minface4; x_minface] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[]);;

let X_MINVERT4 = prove
 (`!l hs d. x_minvert4 l hs d = x_minvert l hs d`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_minvert4; x_minvert] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[]);;

let X_CHILDREN4 = prove
 (`!g szs. ~x_isnilf (x_nonfinals (FST g))
           ==> x_children4 g szs (x_minface (x_nonfinals (FST g)) ([],F)) =
               FILTER (\c. ~(15 < FST (SND c))) (x_children g szs)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN ASM_REWRITE_TAC[x_children4; x_children] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_MINVERT4; X_GENSIZES4]);;

let X_SHAPEOK4 = prove
 (`!g ks. x_shapeok4 g ks (FST (x_minface (x_nonfinals (FST g)) ([],F))) = x_shapeok g ks`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_shapeok4; x_shapeok] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[]);;

(* ---- 3. the degree tests in one pass ---- *)
let VBAD_ARITH = prove
 (`!d c3 c4 c5 af.
     6 < d /\ (7 < d \/ ~(c5 = 0)) \/ d = 6 /\ af /\ ~(c5 = 0) /\ ~(c3 = 5 /\ c4 = 0 /\ c5 = 1)
     ==> ~(d <= (if c5 = 0 then 7 else 6)) \/ af /\ ~(c5 = 0) /\ d = 6 /\ ~(c3 = 5 /\ c4 = 0 /\ c5 = 1)`,
  REPEAT GEN_TAC THEN ASM_CASES_TAC `c5 = 0` THEN ASM_REWRITE_TAC[] THEN
  BOOL_CASES_TAC `af:bool` THEN REWRITE_TAC[] THEN ARITH_TAC);;

let VBAD = prove
 (`!fa. x_vbad fa ==> ~(x_lenf fa <= (if x_cnt5 fa = 0 then 7 else 6)) \/
                      x_allfinal fa /\ ~(x_cnt5 fa = 0) /\ x_lenf fa = 6 /\
                      ~(x_cnt3 fa = 5 /\ x_cnt4 fa = 0 /\ x_cnt5 fa = 1)`,
  GEN_TAC THEN REWRITE_TAC[x_vbad] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN MATCH_ACCEPT_TAC VBAD_ARITH);;

let CHEAPBAD = prove
 (`!fls v n. x_cheapbad fls v n ==> x_baddeg fls v n \/ x_bad12 fls v n`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_cheapbad; x_baddeg; x_bad12] THEN REPEAT GEN_TAC THEN STRIP_TAC THENL
   [FIRST_X_ASSUM(DISJ_CASES_TAC o MATCH_MP VBAD) THEN ASM_REWRITE_TAC[];
    FIRST_X_ASSUM(fun th -> FIRST_X_ASSUM(DISJ_CASES_TAC o MATCH_MP th)) THEN ASM_REWRITE_TAC[]]);;

let CHEAP_COVER = prove
 (`!G p g. 15 < FST (SND g) \/ x_cheapbad (FST (SND (SND g))) 0 (FST (SND g)) ==> covered G p g`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC X_PRUNED THEN REWRITE_TAC[x_pruned] THEN ASM_REWRITE_TAC[] THEN
  FIRST_X_ASSUM(DISJ_CASES_TAC o MATCH_MP CHEAPBAD) THEN ASM_REWRITE_TAC[]);;

let FILTER_COVER = prove
 (`!G p l. ALL (covered G p) (FILTER (\c. ~(15 < FST (SND c))) l) ==> ALL (covered G p) l`,
  GEN_TAC THEN GEN_TAC THEN LIST_INDUCT_TAC THEN REWRITE_TAC[FILTER; ALL] THEN
  ASM_CASES_TAC `15 < FST (SND (h:graph))` THEN ASM_REWRITE_TAC[ALL] THEN STRIP_TAC THEN ASM_SIMP_TAC[] THEN
  MATCH_MP_TAC CHEAP_COVER THEN ASM_REWRITE_TAC[]);;

(* ---- 4./5. the certificate: sound for EVERY vertex set vs ---- *)
let PRUNE_VS = prove
 (`!G p g vs. x_certb g vs /\ 15410 <= x_lbvx g vs ==> covered G p g`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC COV_PRUNE THEN REPEAT DISJ2_TAC THEN
  EXISTS_TAC `vs:num list` THEN FIRST_X_ASSUM(STRIP_ASSUME_TAC o MATCH_MP X_CERTB) THEN
  ASM_REWRITE_TAC[squanderTarget] THEN ASM_MESON_TAC[X_LBVX]);;

let X_CERTLB4 = prove
 (`!g vs. x_certlb4 g vs = (x_certb g vs, x_lbvx g vs)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_certlb4; x_certb; x_lbvx] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[]);;

(* ---- 7. the kept sizes for an arbitrary vertex set (KEPT_CASES / KEPT_COVER of layb11 with vs for x_choose g) ---- *)
let KEPTV_CASES = prove
 (`!g szs vs.
      x_keptv g szs vs = szs \/
      x_keptv g szs vs = FILTER (\i. x_lbvx g vs + squanderFace i < squanderTarget) szs /\
      x_certb g vs /\
      x_uniqn (FST (x_minface (x_nonfinals (FST g)) ([],F))) /\
      x_allbelow (FST (x_minface (x_nonfinals (FST g)) ([],F))) (FST (SND g)) /\
      3 <= x_lenn (FST (x_minface (x_nonfinals (FST g)) ([],F))) /\
      x_lenn (FST (x_minface (x_nonfinals (FST g)) ([],F))) <= 18`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_keptv] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[X_KEEPSIZES]);;

let KEPT_COVER_VS = prove
 (`!G p g vs. p <= 3 /\ ~finalGraph g /\ x_shapeok g (x_keptv g (upt 3 (SUC (maxGon p))) vs) /\
           ALL (covered G p) (x_children g (x_keptv g (upt 3 (SUC (maxGon p))) vs))
           ==> covered G p g`,
  REPEAT GEN_TAC THEN REWRITE_TAC[finalGraph] THEN STRIP_TAC THEN
  MATCH_MP_TAC COV_STEP THEN ASM_REWRITE_TAC[finalGraph] THEN X_GEN_TAC `g':graph` THEN
  REWRITE_TAC[next_plane] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[MEM_FLATTEN; MEM_MAP] THEN
  ABBREV_TAC `f = minimalFace (nonFinals g)` THEN ABBREV_TAC `v = minimalVertex g f` THEN
  ABBREV_TAC `szs = upt 3 (SUC (maxGon p))` THEN
  DISCH_THEN(X_CHOOSE_THEN `l:(graph)list` (CONJUNCTS_THEN2 (X_CHOOSE_THEN `i:num` STRIP_ASSUME_TAC) ASSUME_TAC)) THEN
  SUBGOAL_THEN `ALL (\i. 3 <= i /\ i <= 6) (szs:num list)` ASSUME_TAC THENL
   [EXPAND_TAC "szs" THEN MATCH_MP_TAC SIZES_OK THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  SUBGOAL_THEN `ALL (\i. 3 <= i /\ i <= 6) (x_keptv g szs vs)` ASSUME_TAC THENL
   [DISJ_CASES_THEN (fun th -> REWRITE_TAC[try CONJUNCT1 th with Failure _ -> th])
      (SPECL [`g:graph`; `szs:num list`; `vs:num list`] KEPTV_CASES) THEN
    ASM_SIMP_TAC[ALL_FILTER_IMP];
    ALL_TAC] THEN
  MP_TAC(SPECL [`g:graph`; `x_keptv g szs vs`] X_CHILDREN_GEN) THEN ASM_REWRITE_TAC[] THEN DISCH_TAC THEN
  ASM_CASES_TAC `MEM (i:num) (x_keptv g szs vs)` THENL
   [UNDISCH_TAC `ALL (covered G p) (x_children g (x_keptv g szs vs))` THEN
    ASM_REWRITE_TAC[GSYM ALL_MEM; MEM_FLATTEN; MEM_MAP] THEN DISCH_THEN MATCH_MP_TAC THEN
    EXISTS_TAC `l:(graph)list` THEN ASM_REWRITE_TAC[] THEN EXISTS_TAC `i:num` THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  MP_TAC(SPECL [`g:graph`; `szs:num list`; `vs:num list`] KEPTV_CASES) THEN
  DISCH_THEN(DISJ_CASES_THEN2 (fun th -> ASM_MESON_TAC[th]) STRIP_ASSUME_TAC) THEN
  UNDISCH_TAC `MEM (g':graph) l` THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `is:num list` (CONJUNCTS_THEN2 ASSUME_TAC SUBST1_TAC) o MATCH_MP GENPOLY_MEM) THEN
  SUBGOAL_THEN `x_minface (x_nonfinals (FST (g:graph))) ([],F) = f` ASSUME_TAC THENL
   [EXPAND_TAC "f" THEN REWRITE_TAC[minimalFace; X_NONFINALS] THEN
    REWRITE_TAC[GSYM faces; GSYM nonFinals] THEN MATCH_MP_TAC X_MINFACE THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  SUBGOAL_THEN `~(x_lbvx g ((vs:num list)) + squanderFace i < squanderTarget)` ASSUME_TAC THENL
   [UNDISCH_TAC `~MEM (i:num) (x_keptv g szs vs)` THEN ASM_REWRITE_TAC[MEM_FILTER]; ALL_TAC] THEN
  SUBGOAL_THEN `3 <= i /\ i <= 6` STRIP_ASSUME_TAC THENL
   [UNDISCH_TAC `ALL (\i. 3 <= i /\ i <= 6) (szs:num list)` THEN REWRITE_TAC[GSYM ALL_MEM] THEN
    DISCH_THEN(MP_TAC o SPEC `i:num`) THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  FIRST_ASSUM(fun th -> if is_eq (concl th) && can (find_term (fun t -> t = `x_minface`)) (lhs (concl th))
                        then RULE_ASSUM_TAC(REWRITE_RULE[th; X_UNIQN; X_ALLBELOW; X_LENN; GSYM countVertices_def])
                        else NO_TAC) THEN
  MP_TAC(SPECL [`G:graph->bool`; `p:num`; `g:graph`; `i:num`; `is:num list`; `vs:num list`; `v:num`] SKIP_COVER) THEN
  ASM_REWRITE_TAC[] THEN DISCH_THEN MATCH_MP_TAC THEN
  EXPAND_TAC "v" THEN REWRITE_TAC[minimalVertex] THEN
  MATCH_MP_TAC MEM_MINIMAL_EL THEN REWRITE_TAC[GSYM LENGTH_EQ_NIL] THEN ASM_ARITH_TAC);;

let X_KEPT4 = prove
 (`!g szs vs. x_kept4 (FST (x_minface (x_nonfinals (FST g)) ([],F))) (FST (SND g)) szs (x_certb g vs) (x_lbvx g vs)
              = x_keptv g szs vs`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_kept4; x_keptv] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REPEAT(COND_CASES_TAC THEN ASM_REWRITE_TAC[COND_ID]));;

let KEPT_COVER4 = prove
 (`!G p g vs. p <= 3 /\ ~finalGraph g /\ x_shapeok g (x_keptv g (upt 3 (SUC (maxGon p))) vs) /\
              ALL (covered G p)
                  (FILTER (\c. ~(15 < FST (SND c))) (x_children g (x_keptv g (upt 3 (SUC (maxGon p))) vs)))
              ==> covered G p g`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC KEPT_COVER_VS THEN EXISTS_TAC `vs:num list` THEN ASM_REWRITE_TAC[] THEN
  MATCH_MP_TAC FILTER_COVER THEN ASM_REWRITE_TAC[]);;

print_endline "SP_LAYB14_LOADED";;
