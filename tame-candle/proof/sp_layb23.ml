(* sp_layb23.ml -- the invariant of sp_layb18.ml / sp_layb22.ml WITHOUT the ok guard:
     inv7s p arch st st'  <=>  (coverage of the stack of st' gives coverage of the stack of st)
   holds for every step also when the machine stops (ok' = false): a stopped step returns its stack unchanged.  So a
   chunk that stops for lack of a hint is a valid chunk, and the run goes on from its stack with more hints
   (rn7_lemmas_s.ml).  The text is that of sp_layb18.ml (STEP7C_INV .. RUN7_INV) and sp_layb22.ml with inv7s for
   inv7; made by a script, do not edit.  Load after sp_layb22.ml.  No axioms; one definition. *)

(* ---- the invariant ---- *)
let inv7s = new_definition
 `inv7s p arch (st:(xgt7)list#((num#(num)list)list#(bool#num))) (st':(xgt7)list#((num#(num)list)list#(bool#num))) <=>
     (ALL (\e. covered (garch arch) p (FST e)) (FST st') ==> ALL (\e. covered (garch arch) p (FST e)) (FST st))`;;

let INV7S_REFL = prove
 (`!p arch st. inv7s p arch st st`,
  REWRITE_TAC[inv7s]);;

let INV7S_TRANS = prove
 (`!p arch a b c. inv7s p arch a b /\ inv7s p arch b c ==> inv7s p arch a c`,
  REWRITE_TAC[inv7s] THEN REPEAT GEN_TAC THEN CONV_TAC TAUT);;

(* a graph that is not pruned, with sizes ks for which expansion is sound *)
let STEP7C_INVS = prove
 (`!p arch g (tb:xtab) fsum rest hs cnt ks.
      p <= 3 /\
      (~finalGraph g /\ x_shapeok g ks /\ ALL (covered (garch arch) p) (x_children g ks)
       ==> covered (garch arch) p g)
      ==> inv7s p arch (CONS (g,tb,fsum) rest,hs,T,cnt)
                      (x_step7c g (CONS (g,tb,fsum) rest) rest hs cnt arch (x_nonfinals (FST g)) ks tb fsum)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN REWRITE_TAC[x_step7c] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_APPY; X_MINFACE4; X_SHAPEOK4] THEN
  COND_CASES_TAC THENL
   [COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv7s; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP NOT_TAME_SMALL o check (is_disj o concl)) THEN SIMP_TAC[];
      ALL_TAC] THEN
    COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv7s; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL; garch] THEN DISCH_TAC THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP X_FINDISO) THEN REWRITE_TAC[X_MAPFST];
      REWRITE_TAC[inv7s]];
    ALL_TAC] THEN
  COND_CASES_TAC THENL
   [ASM_REWRITE_TAC[inv7s; ALL; ALL_APPEND] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
    MATCH_MP_TAC CHILDREN7_COVER THEN MAP_EVERY EXISTS_TAC [`tb:xtab`; `fsum:num`] THEN ASM_REWRITE_TAC[];
    REWRITE_TAC[inv7s]]);;

let STEP7B_INVS = prove
 (`!p arch g (tb:xtab) fsum rest hs cnt vs.
      p <= 3
      ==> inv7s p arch (CONS (g,tb,fsum) rest,hs,T,cnt)
                      (x_step7b g (CONS (g,tb,fsum) rest) rest hs cnt (upt 3 (SUC (maxGon p))) arch
                                (x_nonfinals (FST g)) tb fsum vs)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[x_step7b] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_CERTPASS; X_RESTSUM5; CERTOK7; X_KEPT7; LB7; X_MINFACE4; X_KEPT4] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP PRUNE_SB) THEN ASM_REWRITE_TAC[inv7s; ALL]; ALL_TAC] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP PRUNE_VS2) THEN ASM_REWRITE_TAC[inv7s; ALL]; ALL_TAC] THEN
  MATCH_MP_TAC STEP7C_INVS THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
  MATCH_MP_TAC KEPT_COVER_VS THEN EXISTS_TAC `vs:num list` THEN ASM_REWRITE_TAC[]);;

let STEP7_INVS = prove
 (`!p st arch. p <= 3 ==> inv7s p arch st (x_step7 st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk:(xgt7)list`; `hs:(num#(num)list)list`; `ok:bool`; `cnt:num`; `arch:((num list)list)list`] THEN
  DISCH_TAC THEN REWRITE_TAC[x_step7] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_ISNILY] THEN
  ASM_CASES_TAC `~ok \/ (stk:(xgt7)list) = []` THEN ASM_REWRITE_TAC[INV7S_REFL] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o REWRITE_RULE[DE_MORGAN_THM]) THEN
  MP_TAC(ISPEC `stk:(xgt7)list` list_CASES) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `e:xgt7` (X_CHOOSE_THEN `rest:(xgt7)list` SUBST_ALL_TAC)) THEN
  SUBGOAL_THEN `?g (tb:xtab) fsum. (e:xgt7) = (g,tb,fsum)` STRIP_ASSUME_TAC THENL
   [MAP_EVERY EXISTS_TAC [`FST (e:xgt7)`; `FST (SND (e:xgt7))`; `SND (SND (e:xgt7))`] THEN REWRITE_TAC[PAIR];
    ALL_TAC] THEN
  FIRST_X_ASSUM SUBST_ALL_TAC THEN ASM_REWRITE_TAC[x_hdy; x_tly] THEN
  COND_CASES_TAC THENL
   [MATCH_MP_TAC STEP7C_INVS THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
    MATCH_MP_TAC ALLSIZES_COVER THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC STEP7B_INVS THEN ASM_REWRITE_TAC[]]);;

let RUN7_INVS = prove
 (`!p. p <= 3 ==> !fuel st arch. inv7s p arch st (x_run7 fuel st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_SIMP_TAC[x_run7; STEP7_INVS] THEN REPEAT GEN_TAC THEN
  MATCH_MP_TAC INV7S_TRANS THEN EXISTS_TAC `x_run7 t st (upt 3 (SUC (maxGon p))) arch` THEN ASM_REWRITE_TAC[]);;

let RUN7B_INVS = prove
 (`!p. p <= 3 ==> !fuel blk lim st arch. inv7s p arch st (x_run7b fuel blk lim st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN REWRITE_TAC[x_run7b] THENL
   [ASM_SIMP_TAC[RUN7_INVS]; ALL_TAC] THEN
  REPEAT GEN_TAC THEN CONV_TAC(DEPTH_CONV let_CONV) THEN COND_CASES_TAC THEN ASM_REWRITE_TAC[] THEN
  MATCH_MP_TAC INV7S_TRANS THEN EXISTS_TAC `x_run7b t blk lim st (upt 3 (SUC (maxGon p))) arch` THEN
  ASM_REWRITE_TAC[]);;

(* the shape of RUN7_INVS, for the run function x_run7w blk lim of any block fuel and limit *)
let RUN7W_INVS = prove
 (`!blk lim p. p <= 3 ==> !fuel st arch. inv7s p arch st (x_run7w blk lim fuel st (upt 3 (SUC (maxGon p))) arch)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[x_run7w] THEN ASM_SIMP_TAC[RUN7B_INVS]);;

print_endline ("SP_LAYB23_LOADED axioms=" ^ string_of_int (length (axioms())));;
