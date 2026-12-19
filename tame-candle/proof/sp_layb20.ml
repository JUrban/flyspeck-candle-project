(* sp_layb20.ml -- Layer B, part 20 (speed work): soundness of x_step9 / x_run9 (src/sp_tame9.sx): x_step7 with the
   degree test before makeFaceFinal, one scan for the remaining degree tests and the table entries, and the minimal
   vertex with one height lookup.  Load after sp_layb18.ml (sp_layb19.ml is not needed) and sp_tame9_gen.ml. *)

let MINVH = prove
 (`!l hs d. x_minvh l hs d = (x_minvert l hs d, x_nthn hs (x_minvert l hs d))`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_minvh; x_minvert] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_REWRITE_TAC[] THEN
  REPEAT(COND_CASES_TAC THEN ASM_REWRITE_TAC[]));;

(* ---- subdivision without the final makeFaceFinal ---- *)
let SUBDIVP = prove
 (`!vos g f u ws. x_mkfinal (SND (x_subdivp vos g f u ws)) (FST (x_subdivp vos g f u ws)) = x_subdiv vos g f u ws`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_subdivp; x_subdiv] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_SPLITFACE4] THEN
  REPEAT(COND_CASES_TAC THEN ASM_REWRITE_TAC[]));;

let SUBDIVFACEP = prove
 (`!vos g f. (if FST (x_subdivfacep vos g f)
              then x_mkfinal (SND (SND (x_subdivfacep vos g f))) (FST (SND (x_subdivfacep vos g f)))
              else FST (SND (x_subdivfacep vos g f))) = x_subdivface vos g f`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_subdivfacep; x_subdivface; SUBDIVP]);;

let NTHC_MAPREPLACE = prove
 (`!l x ys i. x_nthc (x_mapreplace l x ys) i = x_replace (x_nthc l i) x ys`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_mapreplace; x_nthc; x_replace] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[]);;

let LENF_REPLACE1 = prove
 (`!l x y. x_lenf (x_replace l x [y]) = x_lenf l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_replace; x_lenf] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[x_lenf; x_appf]);;

let FLS_MKFINAL = prove
 (`!f g. FST (SND (SND (x_mkfinal f g))) = x_mapreplace (FST (SND (SND g))) f [FST f,T]`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_mkfinal] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[]);;

let DEGBAD_COVER = prove
 (`!vos G p f1 g1. x_degbad vos (FST (SND (SND g1))) (FST (SND g1)) ==> covered G p (x_mkfinal f1 g1)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_degbad] THEN REPEAT STRIP_TAC THENL
   [MATCH_MP_TAC VBADAT_COVER THEN EXISTS_TAC `x_getv h` THEN
    ASM_REWRITE_TAC[CNT_MKFINAL; FLS_MKFINAL; NTHC_MAPREPLACE; x_vbad] THEN
    CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[LENF_REPLACE1] THEN
    DISJ1_TAC THEN ASM_REWRITE_TAC[] THEN
    UNDISCH_TAC `7 < x_lenf (x_nthc (FST (SND (SND (g1:graph)))) (x_getv h))` THEN ARITH_TAC;
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]);;

let DEGBADP_COVER = prove
 (`!vos g f G p.
      FST (x_subdivfacep vos g f) /\
      x_degbad vos (FST (SND (SND (FST (SND (x_subdivfacep vos g f)))))) (FST (SND (FST (SND (x_subdivfacep vos g f)))))
      ==> covered G p (x_subdivface vos g f)`,
  REPEAT STRIP_TAC THEN ONCE_REWRITE_TAC[GSYM SUBDIVFACEP] THEN ASM_REWRITE_TAC[] THEN
  MATCH_MP_TAC DEGBAD_COVER THEN EXISTS_TAC `vos:(num option)list` THEN ASM_REWRITE_TAC[]);;

(* ---- the scan of the pattern vertices: its flag implies a failed degree test ---- *)
let SCANAT_COVER = prove
 (`!vs G p c (tb:xtab). FST (x_scanat vs (FST (SND (SND c))) (FST (SND c)) tb) ==> covered G p c`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_scanat] THEN REPEAT GEN_TAC THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_CNTSF] THEN
  ASM_CASES_TAC `x_allfinal (x_nthc (FST (SND (SND (c:graph)))) h)` THEN ASM_REWRITE_TAC[] THEN
  (COND_CASES_TAC THENL
    [REWRITE_TAC[] THEN MATCH_MP_TAC VBADAT_COVER THEN EXISTS_TAC `h:num` THEN
     ASM_REWRITE_TAC[x_vbad] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
     FIRST_X_ASSUM(STRIP_ASSUME_TAC o check (is_conj o concl)) THEN ASM_REWRITE_TAC[];
     REPEAT COND_CASES_TAC THEN ASM_REWRITE_TAC[] THEN TRY DISCH_TAC THEN
     TRY(FIRST_X_ASSUM MATCH_MP_TAC THEN EXISTS_TAC `tb:xtab` THEN ASM_REWRITE_TAC[])]));;

(* ---- the children of x_step9 cover the children of the reference ---- *)
let GENPOLY9_COVER = prove
 (`!en g f orb (tb:xtab) fsum G p.
      ALL (\e. covered G p (FST e)) (x_genpoly9 en g f orb tb fsum) ==> ALL (covered G p) (x_genpoly en g f orb)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_genpoly9; x_genpoly; ALL] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[SUBDIVFACEP] THEN
  ASM_CASES_TAC `x_cue h g f orb` THEN ASM_REWRITE_TAC[] THEN
  REPEAT COND_CASES_TAC THEN REWRITE_TAC[ALL] THEN STRIP_TAC THEN
  FIRST_X_ASSUM(fun ih -> FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP ih)) THEN ASM_REWRITE_TAC[] THEN
  TRY(MATCH_MP_TAC CHEAP_COVER THEN ASM_REWRITE_TAC[CNTVF] THEN NO_TAC) THEN
  TRY(MATCH_MP_TAC DEGBADP_COVER THEN ASM_REWRITE_TAC[] THEN NO_TAC) THEN
  MATCH_MP_TAC SCANAT_COVER THEN
  MAP_EVERY EXISTS_TAC [`x_patvs (x_ivl h orb) (FST (SND (g:graph)))`; `tb:xtab`] THEN ASM_REWRITE_TAC[]);;

let GENSIZES9_COVER = prove
 (`!szs g f orb master lst (tb:xtab) fsum G p.
      ALL (\e. covered G p (FST e)) (x_gensizes9 szs g f orb master lst tb fsum)
      ==> ALL (covered G p) (x_gensizes szs g f orb master lst)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_gensizes9; x_gensizes; ALL; X_APPY; X_APPG; ALL_APPEND] THEN
  STRIP_TAC THEN
  FIRST_X_ASSUM(fun ih -> FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP ih)) THEN
  FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP GENPOLY9_COVER) THEN ASM_REWRITE_TAC[]);;

let CHILDREN9_COVER = prove
 (`!g szs (tb:xtab) fsum G p.
      ~x_isnilf (x_nonfinals (FST g)) /\
      ALL (\e. covered G p (FST e)) (x_children9 g szs (x_minface (x_nonfinals (FST g)) ([],F)) tb fsum)
      ==> ALL (covered G p) (x_children g szs)`,
  REPEAT GEN_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 ASSUME_TAC MP_TAC) THEN
  ASM_REWRITE_TAC[x_children9; x_children] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[MINVH; GENSIZES9_COVER]);;

(* a graph that is not pruned, with sizes ks for which expansion is sound *)
let STEP9C_INV = prove
 (`!p arch g (tb:xtab) fsum rest hs cnt ks.
      p <= 3 /\
      (~finalGraph g /\ x_shapeok g ks /\ ALL (covered (garch arch) p) (x_children g ks)
       ==> covered (garch arch) p g)
      ==> inv7 p arch (CONS (g,tb,fsum) rest,hs,T,cnt)
                      (x_step9c g (CONS (g,tb,fsum) rest) rest hs cnt arch (x_nonfinals (FST g)) ks tb fsum)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN REWRITE_TAC[x_step9c] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_APPY; X_MINFACE4; X_SHAPEOK4] THEN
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
   [ASM_REWRITE_TAC[inv7; ALL; ALL_APPEND] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
    MATCH_MP_TAC CHILDREN9_COVER THEN MAP_EVERY EXISTS_TAC [`tb:xtab`; `fsum:num`] THEN ASM_REWRITE_TAC[];
    REWRITE_TAC[inv7]]);;

let STEP9B_INV = prove
 (`!p arch g (tb:xtab) fsum rest hs cnt vs.
      p <= 3
      ==> inv7 p arch (CONS (g,tb,fsum) rest,hs,T,cnt)
                      (x_step9b g (CONS (g,tb,fsum) rest) rest hs cnt (upt 3 (SUC (maxGon p))) arch
                                (x_nonfinals (FST g)) tb fsum vs)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[x_step9b] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_CERTPASS; X_RESTSUM5; CERTOK7; X_KEPT7; LB7; X_MINFACE4; X_KEPT4] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP PRUNE_SB) THEN ASM_REWRITE_TAC[inv7; ALL]; ALL_TAC] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP PRUNE_VS2) THEN ASM_REWRITE_TAC[inv7; ALL]; ALL_TAC] THEN
  MATCH_MP_TAC STEP9C_INV THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
  MATCH_MP_TAC KEPT_COVER_VS THEN EXISTS_TAC `vs:num list` THEN ASM_REWRITE_TAC[]);;

let STEP9_INV = prove
 (`!p st arch. p <= 3 ==> inv7 p arch st (x_step9 st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk:(xgt7)list`; `hs:(num#(num)list)list`; `ok:bool`; `cnt:num`; `arch:((num list)list)list`] THEN
  DISCH_TAC THEN REWRITE_TAC[x_step9] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_ISNILY] THEN
  ASM_CASES_TAC `~ok \/ (stk:(xgt7)list) = []` THEN ASM_REWRITE_TAC[INV7_REFL] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o REWRITE_RULE[DE_MORGAN_THM]) THEN
  MP_TAC(ISPEC `stk:(xgt7)list` list_CASES) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `e:xgt7` (X_CHOOSE_THEN `rest:(xgt7)list` SUBST_ALL_TAC)) THEN
  SUBGOAL_THEN `?g (tb:xtab) fsum. (e:xgt7) = (g,tb,fsum)` STRIP_ASSUME_TAC THENL
   [MAP_EVERY EXISTS_TAC [`FST (e:xgt7)`; `FST (SND (e:xgt7))`; `SND (SND (e:xgt7))`] THEN REWRITE_TAC[PAIR];
    ALL_TAC] THEN
  FIRST_X_ASSUM SUBST_ALL_TAC THEN ASM_REWRITE_TAC[x_hdy; x_tly] THEN
  COND_CASES_TAC THENL
   [MATCH_MP_TAC STEP9C_INV THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
    MATCH_MP_TAC ALLSIZES_COVER THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC STEP9B_INV THEN ASM_REWRITE_TAC[]]);;

let RUN9_INV = prove
 (`!p. p <= 3 ==> !fuel st arch. inv7 p arch st (x_run9 fuel st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_SIMP_TAC[x_run9; STEP9_INV] THEN REPEAT GEN_TAC THEN
  MATCH_MP_TAC INV7_TRANS THEN EXISTS_TAC `x_run9 t st (upt 3 (SUC (maxGon p))) arch` THEN ASM_REWRITE_TAC[]);;

(* a run that ends with stack stk': coverage of the graphs of stk' (the frontier) gives coverage of the start graph;
   the advice (tb0, fs0) of the start graph is arbitrary *)
let COVER_PARTIAL9 = prove
 (`!p fuel g0 (tb0:xtab) fs0 hs arch stk' hs' c.
      p <= 3 /\ x_run9 fuel ([g0,tb0,fs0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = (stk',hs',T,c) /\
      ALL (\e. covered (garch arch) p (FST e)) stk'
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN
  MP_TAC(SPEC `p:num` RUN9_INV) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`fuel:num list`; `([(g0:graph),(tb0:xtab),(fs0:num)],(hs:(num#(num)list)list),T,0)`; `arch:((num list)list)list`]) THEN
  ASM_REWRITE_TAC[inv7; ALL]);;

let COVER_FROM_RUN9 = prove
 (`!p fuel g0 (tb0:xtab) fs0 hs arch hs' c.
      p <= 3 /\ x_run9 fuel ([g0,tb0,fs0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c)
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC COVER_PARTIAL9 THEN
  MAP_EVERY EXISTS_TAC [`fuel:num list`; `tb0:xtab`; `fs0:num`; `hs:(num#(num)list)list`; `[]:(xgt7)list`; `hs':(num#(num)list)list`; `c:num`] THEN
  ASM_REWRITE_TAC[ALL]);;

print_endline ("SP_LAYB20_LOADED axioms=" ^ string_of_int (length (axioms())));;
