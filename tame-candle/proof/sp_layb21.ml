(* sp_layb21.ml -- Layer B, part 21 (speed work): soundness of x_step10 / x_run10 (src/sp_tame10.sx) = x_step7 with
   the changes of sp_tame8.sx and sp_tame9.sx together.  The proofs are those of sp_layb19.ml / sp_layb20.ml combined.
   Load after sp_layb19.ml, sp_layb20.ml and sp_tame10_gen.ml. *)

let GENPOLY10_COVER = prove
 (`!en g f orb (tb:xtab) fsum o2 G p.
      ALL (\e. covered G p (FST e)) (x_genpoly10 en g f orb tb fsum (x_mknbl o2 (FST (SND (SND g))))) ==> ALL (covered G p) (x_genpoly en g f orb)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_genpoly10; x_genpoly; ALL] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[SUBDIVFACEP; X_CUE8] THEN
  ASM_CASES_TAC `x_cue h g f orb` THEN ASM_REWRITE_TAC[] THEN
  REPEAT COND_CASES_TAC THEN REWRITE_TAC[ALL] THEN STRIP_TAC THEN
  FIRST_X_ASSUM(fun ih -> FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP ih)) THEN ASM_REWRITE_TAC[] THEN
  TRY(MATCH_MP_TAC CHEAP_COVER THEN ASM_REWRITE_TAC[CNTVF] THEN NO_TAC) THEN
  TRY(MATCH_MP_TAC DEGBADP_COVER THEN ASM_REWRITE_TAC[] THEN NO_TAC) THEN
  MATCH_MP_TAC SCANAT_COVER THEN
  MAP_EVERY EXISTS_TAC [`x_patvs (x_ivl h orb) (FST (SND (g:graph)))`; `tb:xtab`] THEN ASM_REWRITE_TAC[]);;

let GENSIZES10_COVER = prove
 (`!szs g f orb master lst (tb:xtab) fsum o2 G p.
      ALL (\e. covered G p (FST e)) (x_gensizes10 szs g f orb master lst tb fsum (x_mknbl o2 (FST (SND (SND g)))))
      ==> ALL (covered G p) (x_gensizes szs g f orb master lst)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_gensizes10; x_gensizes; ALL; X_APPY; X_APPG; ALL_APPEND] THEN
  STRIP_TAC THEN
  FIRST_X_ASSUM(fun ih -> FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP ih)) THEN
  FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP GENPOLY10_COVER) THEN ASM_REWRITE_TAC[]);;

let CHILDREN10_COVER = prove
 (`!g szs (tb:xtab) fsum G p.
      ~x_isnilf (x_nonfinals (FST g)) /\
      ALL (\e. covered G p (FST e)) (x_children10 g szs (x_minface (x_nonfinals (FST g)) ([],F)) tb fsum)
      ==> ALL (covered G p) (x_children g szs)`,
  REPEAT GEN_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 ASSUME_TAC MP_TAC) THEN
  ASM_REWRITE_TAC[x_children10; x_children] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[MINVH; GENSIZES10_COVER]);;

(* a graph that is not pruned, with sizes ks for which expansion is sound *)
let STEP10C_INV = prove
 (`!p arch g (tb:xtab) fsum rest hs cnt ks.
      p <= 3 /\
      (~finalGraph g /\ x_shapeok g ks /\ ALL (covered (garch arch) p) (x_children g ks)
       ==> covered (garch arch) p g)
      ==> inv7 p arch (CONS (g,tb,fsum) rest,hs,T,cnt)
                      (x_step10c g (CONS (g,tb,fsum) rest) rest hs cnt arch (x_nonfinals (FST g)) ks tb fsum)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN REWRITE_TAC[x_step10c] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_APPY; X_MINFACE4] THEN
  COND_CASES_TAC THENL
   [COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv7; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP NOT_TAME_SMALL o check (is_disj o concl)) THEN SIMP_TAC[];
      ALL_TAC] THEN
    COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv7; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL; garch] THEN DISCH_TAC THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP X_FINDISO) THEN REWRITE_TAC[X_MAPFST];
      REWRITE_TAC[inv7]];
    ALL_TAC] THEN
  COND_CASES_TAC THENL
   [FIRST_ASSUM(ASSUME_TAC o SPEC `ks:num list` o MATCH_MP SHAPEOK8) THEN
    ASM_REWRITE_TAC[inv7; ALL; ALL_APPEND] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
    MATCH_MP_TAC CHILDREN10_COVER THEN MAP_EVERY EXISTS_TAC [`tb:xtab`; `fsum:num`] THEN ASM_REWRITE_TAC[];
    REWRITE_TAC[inv7]]);;

let STEP10B_INV = prove
 (`!p arch g (tb:xtab) fsum rest hs cnt vs.
      p <= 3
      ==> inv7 p arch (CONS (g,tb,fsum) rest,hs,T,cnt)
                      (x_step10b g (CONS (g,tb,fsum) rest) rest hs cnt (upt 3 (SUC (maxGon p))) arch
                                (x_nonfinals (FST g)) tb fsum vs)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[x_step10b] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_CERTPASS; X_RESTSUM5; CERTOK7; X_KEPT7; LB7; X_MINFACE4; X_KEPT4] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP PRUNE_SB) THEN ASM_REWRITE_TAC[inv7; ALL]; ALL_TAC] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP PRUNE_VS2) THEN ASM_REWRITE_TAC[inv7; ALL]; ALL_TAC] THEN
  MATCH_MP_TAC STEP10C_INV THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
  MATCH_MP_TAC KEPT_COVER_VS THEN EXISTS_TAC `vs:num list` THEN ASM_REWRITE_TAC[]);;

let STEP10_INV = prove
 (`!p st arch. p <= 3 ==> inv7 p arch st (x_step10 st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk:(xgt7)list`; `hs:(num#(num)list)list`; `ok:bool`; `cnt:num`; `arch:((num list)list)list`] THEN
  DISCH_TAC THEN REWRITE_TAC[x_step10] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_ISNILY] THEN
  ASM_CASES_TAC `~ok \/ (stk:(xgt7)list) = []` THEN ASM_REWRITE_TAC[INV7_REFL] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o REWRITE_RULE[DE_MORGAN_THM]) THEN
  MP_TAC(ISPEC `stk:(xgt7)list` list_CASES) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `e:xgt7` (X_CHOOSE_THEN `rest:(xgt7)list` SUBST_ALL_TAC)) THEN
  SUBGOAL_THEN `?g (tb:xtab) fsum. (e:xgt7) = (g,tb,fsum)` STRIP_ASSUME_TAC THENL
   [MAP_EVERY EXISTS_TAC [`FST (e:xgt7)`; `FST (SND (e:xgt7))`; `SND (SND (e:xgt7))`] THEN REWRITE_TAC[PAIR];
    ALL_TAC] THEN
  FIRST_X_ASSUM SUBST_ALL_TAC THEN ASM_REWRITE_TAC[x_hdy; x_tly] THEN
  COND_CASES_TAC THENL
   [MATCH_MP_TAC STEP10C_INV THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
    MATCH_MP_TAC ALLSIZES_COVER THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC STEP10B_INV THEN ASM_REWRITE_TAC[]]);;

let RUN10_INV = prove
 (`!p. p <= 3 ==> !fuel st arch. inv7 p arch st (x_run10 fuel st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_SIMP_TAC[x_run10; STEP10_INV] THEN REPEAT GEN_TAC THEN
  MATCH_MP_TAC INV7_TRANS THEN EXISTS_TAC `x_run10 t st (upt 3 (SUC (maxGon p))) arch` THEN ASM_REWRITE_TAC[]);;

(* a run that ends with stack stk': coverage of the graphs of stk' (the frontier) gives coverage of the start graph;
   the advice (tb0, fs0) of the start graph is arbitrary *)
let COVER_PARTIAL10 = prove
 (`!p fuel g0 (tb0:xtab) fs0 hs arch stk' hs' c.
      p <= 3 /\ x_run10 fuel ([g0,tb0,fs0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = (stk',hs',T,c) /\
      ALL (\e. covered (garch arch) p (FST e)) stk'
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN
  MP_TAC(SPEC `p:num` RUN10_INV) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`fuel:num list`; `([(g0:graph),(tb0:xtab),(fs0:num)],(hs:(num#(num)list)list),T,0)`; `arch:((num list)list)list`]) THEN
  ASM_REWRITE_TAC[inv7; ALL]);;

let COVER_FROM_RUN10 = prove
 (`!p fuel g0 (tb0:xtab) fs0 hs arch hs' c.
      p <= 3 /\ x_run10 fuel ([g0,tb0,fs0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c)
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC COVER_PARTIAL10 THEN
  MAP_EVERY EXISTS_TAC [`fuel:num list`; `tb0:xtab`; `fs0:num`; `hs:(num#(num)list)list`; `[]:(xgt7)list`; `hs':(num#(num)list)list`; `c:num`] THEN
  ASM_REWRITE_TAC[ALL]);;

print_endline ("SP_LAYB21_LOADED axioms=" ^ string_of_int (length (axioms())));;
