(* Layer B, part 6: soundness of the worklist machine for p = 0.
   garch arch h = h is in the archive up to isomorphism; inv2 st st' = if st' is still ok then st was ok and coverage of
   the stack of st' gives coverage of the stack of st. *)

let garch = new_definition
 `garch (arch:((num list)list)list) (h:graph) <=> ?y. MEM y arch /\ iso_fgraph (fgraph h) y`;;

let inv2 = new_definition
 `inv2 arch (st:(graph)list#((num#(num)list)list#(bool#num))) (st':(graph)list#((num#(num)list)list#(bool#num))) <=>
     (FST (SND (SND st')) ==> FST (SND (SND st)) /\
        (ALL (covered (garch arch) 0) (FST st') ==> ALL (covered (garch arch) 0) (FST st)))`;;

let INV2_REFL = prove
 (`!arch st. inv2 arch st st`,
  REWRITE_TAC[inv2]);;

let INV2_TRANS = prove
 (`!arch a b c. inv2 arch a b /\ inv2 arch b c ==> inv2 arch a c`,
  REWRITE_TAC[inv2] THEN REPEAT GEN_TAC THEN CONV_TAC TAUT);;

let STEP_INV = prove
 (`!st arch. inv2 arch st (x_step st [3] arch)`,
  REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk:(graph)list`; `hs:(num#(num)list)list`; `ok:bool`; `cnt:num`; `arch:((num list)list)list`] THEN
  REWRITE_TAC[x_step] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_ISNILG] THEN
  ASM_CASES_TAC `~ok \/ (stk:(graph)list) = []` THEN ASM_REWRITE_TAC[INV2_REFL] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o REWRITE_RULE[DE_MORGAN_THM]) THEN
  MP_TAC(ISPEC `stk:(graph)list` list_CASES) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `g:graph` (X_CHOOSE_THEN `rest:(graph)list` SUBST_ALL_TAC)) THEN
  REWRITE_TAC[x_hdg; x_tlg; X_APPG] THEN
  COND_CASES_TAC THENL
   [ASM_REWRITE_TAC[inv2; ALL] THEN ASM_SIMP_TAC[X_PRUNED]; ALL_TAC] THEN
  COND_CASES_TAC THENL
   [COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv2; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP NOT_TAME_SMALL o check (is_disj o concl)) THEN SIMP_TAC[];
      ALL_TAC] THEN
    COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv2; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL; garch] THEN DISCH_TAC THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP X_FINDISO) THEN REWRITE_TAC[X_MAPFST];
      REWRITE_TAC[inv2]];
    ALL_TAC] THEN
  COND_CASES_TAC THENL
   [ASM_REWRITE_TAC[inv2; ALL; ALL_APPEND] THEN ASM_SIMP_TAC[X_CHILDREN0] THEN STRIP_TAC THEN
    ASM_REWRITE_TAC[] THEN MATCH_MP_TAC COV_STEP THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
    REWRITE_TAC[ALL_MEM; ETA_AX] THEN ASM_REWRITE_TAC[];
    REWRITE_TAC[inv2]]);;

let RUN_INV = prove
 (`!fuel st arch. inv2 arch st (x_run fuel st [3] arch)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_run; STEP_INV] THEN REPEAT GEN_TAC THEN
  MATCH_MP_TAC INV2_TRANS THEN EXISTS_TAC `x_run t st [3] arch` THEN ASM_REWRITE_TAC[]);;

let COVER_FROM_RUN = prove
 (`!fuel hs arch hs' c.
      x_run fuel ([Seed 0],hs,T,0) [3] arch = ([],hs',T,c) ==> covered (garch arch) 0 (Seed 0)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN
  MP_TAC(SPECL [`fuel:num list`; `([Seed 0],(hs:(num#(num)list)list),T,0)`; `arch:((num list)list)list`] RUN_INV) THEN
  ASM_REWRITE_TAC[inv2; ALL]);;

let CLASSIFY0 = prove
 (`!arch. covered (garch arch) 0 (Seed 0)
          ==> !g. g IN planeGraphsP 0 /\ tame g ==> ?y. MEM y arch /\ iso_fgraph (fgraph g) y`,
  GEN_TAC THEN REWRITE_TAC[covered; planeGraphsP_def; IN_ELIM_THM] THEN
  REWRITE_TAC[RTranCl; IN; UNCURRY_DEF; garch] THEN MESON_TAC[]);;

print_endline "LAYB6_LOADED";;
