(* sp_layb16.ml -- Layer B, part 16 (speed work): the cheaper certificate check certlb5 of src/sp_tame5.sx is the
   pair (x_certb, x_lbvx), and the soundness of x_step5 / x_run5 (the proof of sp_layb15.ml with X_CERTLB5).
   Load after sp_layb15.ml and sp_tame5_gen.ml. *)

let X_RESTSUM5 = prove
 (`!fs aa. x_restsum5 fs aa = x_restsum fs aa`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_restsum5; x_restsum] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[] THEN
  ASM_CASES_TAC `SND (h:num list#bool)` THEN ASM_REWRITE_TAC[] THEN
  ASM_CASES_TAC `x_memf aa h` THEN ASM_REWRITE_TAC[COND_ID] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[ADD_CLAUSES]);;

let X_CNTSF = prove
 (`!fa. x_cntsf fa = (x_cnt3 fa, x_cnt4 fa, x_cnt5 fa)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_cntsf; x_cnt3; x_cnt4; x_cnt5] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[] THEN
  ASM_CASES_TAC `SND (h:num list#bool)` THEN ASM_REWRITE_TAC[] THEN
  ASM_CASES_TAC `x_lenn (FST (h:num list#bool)) = 3` THEN ASM_REWRITE_TAC[ARITH] THEN
  ASM_CASES_TAC `x_lenn (FST (h:num list#bool)) = 4` THEN ASM_REWRITE_TAC[ARITH] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[]);;

let X_CERTPASS = prove
 (`!vs fls n. x_certpass vs fls n (x_lenc fls) = (x_allvok vs fls n, x_relfaces vs fls, x_sumbound vs fls)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN
  REWRITE_TAC[x_certpass; x_allvok; x_relfaces; x_sumbound; x_cvokf; x_crelf; x_cboundf] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[X_CNTSF]);;

let X_CERTLB5 = prove
 (`!g vs. x_certlb5 g vs = (x_certb g vs, x_lbvx g vs)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_certlb5; x_certb; x_lbvx] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_CERTPASS; X_RESTSUM5]);;

let STEP5_INV = prove
 (`!p st arch. p <= 3 ==> inv3 p arch st (x_step5 st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk:(graph)list`; `hs:(num#(num)list)list`; `ok:bool`; `cnt:num`; `arch:((num list)list)list`] THEN
  DISCH_TAC THEN REWRITE_TAC[x_step5; x_step5b] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_ISNILG] THEN
  ASM_CASES_TAC `~ok \/ (stk:(graph)list) = []` THEN ASM_REWRITE_TAC[INV3_REFL] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o REWRITE_RULE[DE_MORGAN_THM]) THEN
  MP_TAC(ISPEC `stk:(graph)list` list_CASES) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `g:graph` (X_CHOOSE_THEN `rest:(graph)list` SUBST_ALL_TAC)) THEN
  REWRITE_TAC[x_hdg; x_tlg; X_APPG; X_CERTLB5; X_MINFACE4; X_SHAPEOK4; X_KEPT4] THEN
  COND_CASES_TAC THENL
   [ASM_REWRITE_TAC[inv3; ALL] THEN ASM_SIMP_TAC[CHEAP_COVER]; ALL_TAC] THEN
  COND_CASES_TAC THENL
   [ASM_REWRITE_TAC[inv3; ALL] THEN
    MP_TAC(SPECL [`garch arch`; `p:num`; `g:graph`; `x_choose4 g`] PRUNE_VS) THEN ASM_REWRITE_TAC[] THEN
    SIMP_TAC[];
    ALL_TAC] THEN
  COND_CASES_TAC THENL
   [COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv3; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP NOT_TAME_SMALL o check (is_disj o concl)) THEN SIMP_TAC[];
      ALL_TAC] THEN
    COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv3; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL; garch] THEN DISCH_TAC THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP X_FINDISO) THEN REWRITE_TAC[X_MAPFST];
      REWRITE_TAC[inv3]];
    ALL_TAC] THEN
  COND_CASES_TAC THENL
   [ASM_SIMP_TAC[X_CHILDREN4] THEN ASM_REWRITE_TAC[inv3; ALL; ALL_APPEND] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC KEPT_COVER4 THEN EXISTS_TAC `x_choose4 g` THEN ASM_REWRITE_TAC[GSYM X_FINAL];
    REWRITE_TAC[inv3]]);;

let RUN5_INV = prove
 (`!p. p <= 3 ==> !fuel st arch. inv3 p arch st (x_run5 fuel st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_SIMP_TAC[x_run5; STEP5_INV] THEN REPEAT GEN_TAC THEN
  MATCH_MP_TAC INV3_TRANS THEN EXISTS_TAC `x_run5 t st (upt 3 (SUC (maxGon p))) arch` THEN ASM_REWRITE_TAC[]);;

(* a run that ends with stack stk': coverage of stk' (the frontier) gives coverage of the start graph *)
let COVER_PARTIAL5 = prove
 (`!p fuel g0 hs arch stk' hs' c.
      p <= 3 /\ x_run5 fuel ([g0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = (stk',hs',T,c) /\
      ALL (covered (garch arch) p) stk'
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN
  MP_TAC(SPEC `p:num` RUN5_INV) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`fuel:num list`; `([g0:graph],(hs:(num#(num)list)list),T,0)`; `arch:((num list)list)list`]) THEN
  ASM_REWRITE_TAC[inv3; ALL]);;

let COVER_FROM_RUN5 = prove
 (`!p fuel g0 hs arch hs' c.
      p <= 3 /\ x_run5 fuel ([g0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c)
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC COVER_PARTIAL5 THEN
  MAP_EVERY EXISTS_TAC [`fuel:num list`; `hs:(num#(num)list)list`; `[]:(graph)list`; `hs':(num#(num)list)list`; `c:num`] THEN
  ASM_REWRITE_TAC[ALL]);;

print_endline ("SP_LAYB16_LOADED axioms=" ^ string_of_int (length (axioms())));;
