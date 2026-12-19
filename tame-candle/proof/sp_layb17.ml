(* sp_layb17.ml -- Layer B, part 17 (speed work): soundness of x_step6 / x_run6 (src/sp_tame6.sx): the worklist
   machine whose stack entries are pairs (graph, table) and which tests the degree conditions when a child is
   generated.  Load after sp_layb16.ml and sp_tame6_gen.ml. *)

new_type_abbrev("xtab",`:(num#num#(num)list)list`);;
new_type_abbrev("xgt",`:graph#(num#num#(num)list)list`);;

let X_APPX = prove
 (`!l m. x_appx l m = APPEND l m`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_appx; APPEND]);;
let X_ISNILX = prove
 (`!l. x_isnilx l <=> l = []`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_isnilx; NOT_CONS_NIL]);;

(* ---- the degree tests at one vertex ---- *)
let NTHC_OUT = prove
 (`!l i. ~(i < LENGTH l) ==> x_nthc l i = []`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_nthc; LENGTH] THEN GEN_TAC THEN
  STRUCT_CASES_TAC(SPEC `i:num` num_CASES) THEN REWRITE_TAC[LT_0; NOT_SUC; SUC_SUB1; LT_SUC] THEN
  ASM_SIMP_TAC[]);;

let VBAD_NIL = prove
 (`~x_vbad []`,
  REWRITE_TAC[x_vbad] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[x_lenf; ARITH]);;

let VBADAT_COVER = prove
 (`!G p c v. v < FST (SND c) /\ x_vbad (x_nthc (FST (SND (SND c))) v) ==> covered G p c`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN `v < LENGTH (faceListAt c)` ASSUME_TAC THENL
   [REWRITE_TAC[faceListAt] THEN
    ASM_CASES_TAC `v < LENGTH (FST (SND (SND (c:graph))))` THEN ASM_REWRITE_TAC[] THEN
    UNDISCH_TAC `x_vbad (x_nthc (FST (SND (SND (c:graph)))) v)` THEN ASM_SIMP_TAC[NTHC_OUT; VBAD_NIL];
    ALL_TAC] THEN
  SUBGOAL_THEN `x_nthc (FST (SND (SND (c:graph)))) v = facesAt c v` SUBST_ALL_TAC THENL
   [REWRITE_TAC[facesAt; faceListAt] THEN MATCH_MP_TAC X_NTHC THEN ASM_REWRITE_TAC[GSYM faceListAt]; ALL_TAC] THEN
  MATCH_MP_TAC COV_PRUNE THEN REWRITE_TAC[countVertices_def] THEN
  FIRST_X_ASSUM(DISJ_CASES_TAC o MATCH_MP VBAD) THENL
   [DISJ2_TAC THEN DISJ1_TAC THEN EXISTS_TAC `v:num` THEN POP_ASSUM MP_TAC THEN ASM_REWRITE_TAC[X_VDATA];
    DISJ2_TAC THEN DISJ2_TAC THEN DISJ1_TAC THEN EXISTS_TAC `v:num` THEN POP_ASSUM MP_TAC THEN
    ASM_REWRITE_TAC[X_VDATA; X_ALLFINAL; vertextype; PAIR_EQ] THEN SIMP_TAC[]]);;

let CHEAPAT_COVER = prove
 (`!vos G p c. x_cheapat vos (FST (SND (SND c))) (FST (SND c)) ==> covered G p c`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_cheapat] THEN REPEAT STRIP_TAC THENL
   [MATCH_MP_TAC VBADAT_COVER THEN EXISTS_TAC `x_getv h` THEN ASM_REWRITE_TAC[];
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]);;

(* ---- the children of x_step6 cover the children of the reference ---- *)
let GENPOLY6_COVER = prove
 (`!en g f orb (tb:xtab) G p.
      ALL (\e. covered G p (FST e)) (x_genpoly6 en g f orb tb) ==> ALL (covered G p) (x_genpoly en g f orb)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_genpoly6; x_genpoly; ALL] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_SUBDIVFACE4] THEN
  ASM_CASES_TAC `x_cue h g f orb` THEN ASM_REWRITE_TAC[] THEN
  REPEAT COND_CASES_TAC THEN REWRITE_TAC[ALL] THEN STRIP_TAC THEN
  FIRST_X_ASSUM(fun ih -> FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP ih)) THEN ASM_REWRITE_TAC[] THEN
  TRY(MATCH_MP_TAC CHEAP_COVER THEN ASM_REWRITE_TAC[CNTVF] THEN NO_TAC) THEN
  MATCH_MP_TAC CHEAPAT_COVER THEN EXISTS_TAC `x_ivl h orb` THEN ASM_REWRITE_TAC[]);;

let GENSIZES6_COVER = prove
 (`!szs g f orb master lst (tb:xtab) G p.
      ALL (\e. covered G p (FST e)) (x_gensizes6 szs g f orb master lst tb)
      ==> ALL (covered G p) (x_gensizes szs g f orb master lst)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_gensizes6; x_gensizes; ALL; X_APPX; X_APPG; ALL_APPEND] THEN
  STRIP_TAC THEN
  FIRST_X_ASSUM(fun ih -> FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP ih)) THEN
  FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP GENPOLY6_COVER) THEN ASM_REWRITE_TAC[]);;

let CHILDREN6_COVER = prove
 (`!g szs (tb:xtab) G p.
      ~x_isnilf (x_nonfinals (FST g)) /\
      ALL (\e. covered G p (FST e)) (x_children6 g szs (x_minface (x_nonfinals (FST g)) ([],F)) tb)
      ==> ALL (covered G p) (x_children g szs)`,
  REPEAT GEN_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 ASSUME_TAC MP_TAC) THEN
  ASM_REWRITE_TAC[x_children6; x_children] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_MINVERT4; GENSIZES6_COVER]);;

(* ---- the invariant of the machine with pairs on the stack ---- *)
let inv6 = new_definition
 `inv6 p arch (st:(xgt)list#((num#(num)list)list#(bool#num))) (st':(xgt)list#((num#(num)list)list#(bool#num))) <=>
     (FST (SND (SND st')) ==> FST (SND (SND st)) /\
        (ALL (\e. covered (garch arch) p (FST e)) (FST st') ==> ALL (\e. covered (garch arch) p (FST e)) (FST st)))`;;

let INV6_REFL = prove
 (`!p arch st. inv6 p arch st st`,
  REWRITE_TAC[inv6]);;

let INV6_TRANS = prove
 (`!p arch a b c. inv6 p arch a b /\ inv6 p arch b c ==> inv6 p arch a c`,
  REWRITE_TAC[inv6] THEN REPEAT GEN_TAC THEN CONV_TAC TAUT);;

let STEP6_INV = prove
 (`!p st arch. p <= 3 ==> inv6 p arch st (x_step6 st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk:(xgt)list`; `hs:(num#(num)list)list`; `ok:bool`; `cnt:num`; `arch:((num list)list)list`] THEN
  DISCH_TAC THEN REWRITE_TAC[x_step6] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_ISNILX] THEN
  ASM_CASES_TAC `~ok \/ (stk:(xgt)list) = []` THEN ASM_REWRITE_TAC[INV6_REFL] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o REWRITE_RULE[DE_MORGAN_THM]) THEN
  MP_TAC(ISPEC `stk:(xgt)list` list_CASES) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `e:xgt` (X_CHOOSE_THEN `rest:(xgt)list` SUBST_ALL_TAC)) THEN
  REWRITE_TAC[x_hdx; x_tlx; X_APPX] THEN
  ABBREV_TAC `g:graph = FST (e:xgt)` THEN ABBREV_TAC `tb:xtab = SND (e:xgt)` THEN
  ABBREV_TAC `vs = SND (x_exr (tb:xtab) tb)` THEN
  REWRITE_TAC[X_CERTLB5; X_MINFACE4; X_SHAPEOK4; X_KEPT4] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP PRUNE_VS) THEN ASM_REWRITE_TAC[inv6; ALL];
    ALL_TAC] THEN
  COND_CASES_TAC THENL
   [COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv6; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP NOT_TAME_SMALL o check (is_disj o concl)) THEN SIMP_TAC[];
      ALL_TAC] THEN
    COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv6; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL; garch] THEN DISCH_TAC THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP X_FINDISO) THEN REWRITE_TAC[X_MAPFST];
      REWRITE_TAC[inv6]];
    ALL_TAC] THEN
  COND_CASES_TAC THENL
   [ASM_REWRITE_TAC[inv6; ALL; ALL_APPEND] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC KEPT_COVER_VS THEN EXISTS_TAC `vs:num list` THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
    MATCH_MP_TAC CHILDREN6_COVER THEN EXISTS_TAC `tb:xtab` THEN ASM_REWRITE_TAC[];
    REWRITE_TAC[inv6]]);;

let RUN6_INV = prove
 (`!p. p <= 3 ==> !fuel st arch. inv6 p arch st (x_run6 fuel st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_SIMP_TAC[x_run6; STEP6_INV] THEN REPEAT GEN_TAC THEN
  MATCH_MP_TAC INV6_TRANS THEN EXISTS_TAC `x_run6 t st (upt 3 (SUC (maxGon p))) arch` THEN ASM_REWRITE_TAC[]);;

(* a run that ends with stack stk': coverage of the graphs of stk' (the frontier) gives coverage of the start graph *)
let COVER_PARTIAL6 = prove
 (`!p fuel g0 (tb0:xtab) hs arch stk' hs' c.
      p <= 3 /\ x_run6 fuel ([g0,tb0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = (stk',hs',T,c) /\
      ALL (\e. covered (garch arch) p (FST e)) stk'
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN
  MP_TAC(SPEC `p:num` RUN6_INV) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`fuel:num list`; `([(g0:graph),(tb0:xtab)],(hs:(num#(num)list)list),T,0)`; `arch:((num list)list)list`]) THEN
  ASM_REWRITE_TAC[inv6; ALL]);;

let COVER_FROM_RUN6 = prove
 (`!p fuel g0 (tb0:xtab) hs arch hs' c.
      p <= 3 /\ x_run6 fuel ([g0,tb0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c)
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC COVER_PARTIAL6 THEN
  MAP_EVERY EXISTS_TAC [`fuel:num list`; `tb0:xtab`; `hs:(num#(num)list)list`; `[]:(xgt)list`; `hs':(num#(num)list)list`; `c:num`] THEN
  ASM_REWRITE_TAC[ALL]);;

print_endline ("SP_LAYB17_LOADED axioms=" ^ string_of_int (length (axioms())));;
