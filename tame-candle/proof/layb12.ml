(* Layer B, part 12: soundness of the worklist machine with the size test, for every p <= 3, and the reduction of
   the classification statement to four runs (or to runs on the graphs of a frontier). *)

let inv3 = new_definition
 `inv3 p arch (st:(graph)list#((num#(num)list)list#(bool#num))) (st':(graph)list#((num#(num)list)list#(bool#num))) <=>
     (FST (SND (SND st')) ==> FST (SND (SND st)) /\
        (ALL (covered (garch arch) p) (FST st') ==> ALL (covered (garch arch) p) (FST st)))`;;

let INV3_REFL = prove
 (`!p arch st. inv3 p arch st st`,
  REWRITE_TAC[inv3]);;

let INV3_TRANS = prove
 (`!p arch a b c. inv3 p arch a b /\ inv3 p arch b c ==> inv3 p arch a c`,
  REWRITE_TAC[inv3] THEN REPEAT GEN_TAC THEN CONV_TAC TAUT);;

let STEP2_INV = prove
 (`!p st arch. p <= 3 ==> inv3 p arch st (x_step2 st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk:(graph)list`; `hs:(num#(num)list)list`; `ok:bool`; `cnt:num`; `arch:((num list)list)list`] THEN
  DISCH_TAC THEN REWRITE_TAC[x_step2] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_ISNILG] THEN
  ASM_CASES_TAC `~ok \/ (stk:(graph)list) = []` THEN ASM_REWRITE_TAC[INV3_REFL] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o REWRITE_RULE[DE_MORGAN_THM]) THEN
  MP_TAC(ISPEC `stk:(graph)list` list_CASES) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `g:graph` (X_CHOOSE_THEN `rest:(graph)list` SUBST_ALL_TAC)) THEN
  REWRITE_TAC[x_hdg; x_tlg; X_APPG] THEN
  COND_CASES_TAC THENL
   [ASM_REWRITE_TAC[inv3; ALL] THEN ASM_SIMP_TAC[X_PRUNED]; ALL_TAC] THEN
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
   [ASM_REWRITE_TAC[inv3; ALL; ALL_APPEND] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC KEPT_COVER THEN ASM_REWRITE_TAC[GSYM X_FINAL];
    REWRITE_TAC[inv3]]);;

let RUN2_INV = prove
 (`!p. p <= 3 ==> !fuel st arch. inv3 p arch st (x_run2 fuel st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_SIMP_TAC[x_run2; STEP2_INV] THEN REPEAT GEN_TAC THEN
  MATCH_MP_TAC INV3_TRANS THEN EXISTS_TAC `x_run2 t st (upt 3 (SUC (maxGon p))) arch` THEN ASM_REWRITE_TAC[]);;

(* a run that ends with stack stk': coverage of stk' (the frontier) gives coverage of the start graph *)
let COVER_PARTIAL = prove
 (`!p fuel g0 hs arch stk' hs' c.
      p <= 3 /\ x_run2 fuel ([g0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = (stk',hs',T,c) /\
      ALL (covered (garch arch) p) stk'
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN
  MP_TAC(SPEC `p:num` RUN2_INV) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`fuel:num list`; `([g0:graph],(hs:(num#(num)list)list),T,0)`; `arch:((num list)list)list`]) THEN
  ASM_REWRITE_TAC[inv3; ALL]);;

let COVER_FROM_RUN2 = prove
 (`!p fuel g0 hs arch hs' c.
      p <= 3 /\ x_run2 fuel ([g0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c)
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC COVER_PARTIAL THEN
  MAP_EVERY EXISTS_TAC [`fuel:num list`; `hs:(num#(num)list)list`; `[]:(graph)list`; `hs':(num#(num)list)list`; `c:num`] THEN
  ASM_REWRITE_TAC[ALL]);;

(* the classification statement from the coverage of the four seeds *)
let CLASSIFICATION = prove
 (`!arch. (!p. p <= 3 ==> covered (garch arch) p (Seed p))
          ==> !g. g IN PlaneGraphs /\ tame g ==> ?y. MEM y arch /\ iso_fgraph (fgraph g) y`,
  GEN_TAC THEN DISCH_THEN(MP_TAC o MATCH_MP MAIN_REDUCTION) THEN REWRITE_TAC[garch]);;

print_endline "LAYB12_LOADED";;
