(* sp_layb19.ml -- Layer B, part 19 (speed work): soundness of x_step8 / x_run8 (src/sp_tame8.sx): x_step7 with the
   neighbour table for the duplicate-edge test and the shape condition without the second pattern enumeration.
   Load after sp_layb18.ml and sp_tame8_gen.ml. *)

(* ---- the neighbour table ---- *)
let ISNB_NEXTS = prove
 (`!fa a b. x_isnb fa a b = x_memn (x_nexts fa a) b`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_isnb; x_nexts; x_memn]);;

let NBFIND = prove
 (`!orb fls a b. x_nbfind (x_mknbl orb fls) a b fls = x_isnb (x_nthc fls a) a b`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_mknbl; x_nbfind] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[ISNB_NEXTS]);;

let X_DUPEDGE8 = prove
 (`!g f a b o2. x_dupedge8 g f a b (x_mknbl o2 (FST (SND (SND g)))) = x_dupedge g f a b`,
  REWRITE_TAC[x_dupedge8; x_dupedge; NBFIND]);;

let X_CUESND8 = prove
 (`!ws v g f orb o2. x_cuesnd8 ws v g f orb (x_mknbl o2 (FST (SND (SND g)))) = x_cuesnd ws v g f orb`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_cuesnd8; x_cuesnd; X_DUPEDGE8]);;

let X_CUE8 = prove
 (`!is g f orb o2. x_cue8 is g f orb (x_mknbl o2 (FST (SND (SND g)))) = x_cue is g f orb`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_cue8; x_cue; X_DUPEDGE8; X_CUESND8]);;

(* ---- the entries of the index patterns are below the face length: x_enoks holds without being computed ---- *)
let SINGLES_LT = prove
 (`!l m. ALL (\k. k < m) l ==> ALL (\is. ALL (\k. k < m) is) (x_singles l)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_singles; ALL] THEN REPEAT STRIP_TAC THEN ASM_SIMP_TAC[]);;

let DROP_LT = prove
 (`!l k m. ALL (\k. k < m) l ==> ALL (\k. k < m) (x_drop l k)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_drop; ALL] THEN REPEAT GEN_TAC THEN STRIP_TAC THEN
  COND_CASES_TAC THEN ASM_SIMP_TAC[ALL]);;

let SNOCS_LT = prove
 (`!r xs m. ALL (\k. k < m) r /\ ALL (\k. k < m) xs ==> ALL (\is. ALL (\k. k < m) is) (x_snocs r xs)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_snocs; ALL; X_APPN; ALL_APPEND] THEN REPEAT STRIP_TAC THEN ASM_SIMP_TAC[]);;

let ENUMAPPEND_LT = prove
 (`!iss master m. ALL (\is. ALL (\k. k < m) is) iss /\ ALL (\k. k < m) master
                  ==> ALL (\is. ALL (\k. k < m) is) (x_enumappend iss master)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_enumappend; ALL; X_APPU; ALL_APPEND] THEN REPEAT STRIP_TAC THENL
   [MATCH_MP_TAC SNOCS_LT THEN ASM_SIMP_TAC[DROP_LT]; ASM_SIMP_TAC[]]);;

let WRAP_LT = prove
 (`!iss lst m. ALL (\is. ALL (\k. k < m) is) iss /\ 0 < m /\ lst < m
               ==> ALL (\is. ALL (\k. k < m) is) (x_wrap iss lst)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_wrap; ALL; X_APPN; ALL_APPEND] THEN REPEAT STRIP_TAC THEN ASM_SIMP_TAC[]);;

let ENUM_LT = prove
 (`!inner master lst m. ALL (\k. k < m) master /\ 0 < m /\ lst < m
                        ==> ALL (\is. ALL (\k. k < m) is) (x_enum inner master lst)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN REWRITE_TAC[x_enum] THEN REPEAT COND_CASES_TAC THEN
  MATCH_MP_TAC WRAP_LT THEN ASM_REWRITE_TAC[] THEN
  REPEAT(MATCH_MP_TAC ENUMAPPEND_LT THEN ASM_REWRITE_TAC[]) THEN
  MATCH_MP_TAC SINGLES_LT THEN ASM_REWRITE_TAC[]);;

let ENOKS_LT = prove
 (`!szs master lst m. ALL (\k. k < m) master /\ 0 < m /\ lst < m ==> x_enoks szs master lst m`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_enoks; X_ENOK] THEN REPEAT STRIP_TAC THENL
   [MATCH_MP_TAC ENUM_LT THEN ASM_REWRITE_TAC[]; FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]);;

let IOTA_LT = prove
 (`!n. ~(n = 0) ==> ALL (\k. k < n) (iota 0 (SUC (n - 1 - 1))) /\ 0 < n /\ n - 1 < n`,
  GEN_TAC THEN REWRITE_TAC[GSYM ALL_MEM; MEM_IOTA] THEN ARITH_TAC);;

let SHAPEOK8 = prove
 (`!g ks. x_shapeok8 g (FST (x_minface (x_nonfinals (FST g)) ([],F))) ==> x_shapeok g ks`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_shapeok8; x_shapeok] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  STRIP_TAC THEN ASM_REWRITE_TAC[] THEN MATCH_MP_TAC ENOKS_LT THEN
  REWRITE_TAC[X_IOTAL; X_LENN; LENGTH; LENGTH_X_TLN] THEN MATCH_MP_TAC IOTA_LT THEN
  UNDISCH_TAC `~x_isniln (FST (x_minface (x_nonfinals (FST (g:graph))) ([],F)))` THEN
  REWRITE_TAC[X_ISNILN; LENGTH_EQ_NIL]);;

(* ---- the children of x_step8 cover the children of the reference ---- *)
let GENPOLY8_COVER = prove
 (`!en g f orb (tb:xtab) fsum o2 G p.
      ALL (\e. covered G p (FST e)) (x_genpoly8 en g f orb tb fsum (x_mknbl o2 (FST (SND (SND g))))) ==> ALL (covered G p) (x_genpoly en g f orb)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_genpoly8; x_genpoly; ALL] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_SUBDIVFACE4; X_CUE8] THEN
  ASM_CASES_TAC `x_cue h g f orb` THEN ASM_REWRITE_TAC[] THEN
  REPEAT COND_CASES_TAC THEN REWRITE_TAC[ALL] THEN STRIP_TAC THEN
  FIRST_X_ASSUM(fun ih -> FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP ih)) THEN ASM_REWRITE_TAC[] THEN
  TRY(MATCH_MP_TAC CHEAP_COVER THEN ASM_REWRITE_TAC[CNTVF] THEN NO_TAC) THEN
  MATCH_MP_TAC CHEAPAT_COVER THEN EXISTS_TAC `x_ivl h orb` THEN ASM_REWRITE_TAC[]);;

let GENSIZES8_COVER = prove
 (`!szs g f orb master lst (tb:xtab) fsum o2 G p.
      ALL (\e. covered G p (FST e)) (x_gensizes8 szs g f orb master lst tb fsum (x_mknbl o2 (FST (SND (SND g)))))
      ==> ALL (covered G p) (x_gensizes szs g f orb master lst)`,
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN REWRITE_TAC[x_gensizes8; x_gensizes; ALL; X_APPY; X_APPG; ALL_APPEND] THEN
  STRIP_TAC THEN
  FIRST_X_ASSUM(fun ih -> FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP ih)) THEN
  FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP GENPOLY8_COVER) THEN ASM_REWRITE_TAC[]);;

let CHILDREN8_COVER = prove
 (`!g szs (tb:xtab) fsum G p.
      ~x_isnilf (x_nonfinals (FST g)) /\
      ALL (\e. covered G p (FST e)) (x_children8 g szs (x_minface (x_nonfinals (FST g)) ([],F)) tb fsum)
      ==> ALL (covered G p) (x_children g szs)`,
  REPEAT GEN_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 ASSUME_TAC MP_TAC) THEN
  ASM_REWRITE_TAC[x_children8; x_children] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_MINVERT4; GENSIZES8_COVER]);;

(* a graph that is not pruned, with sizes ks for which expansion is sound *)
let STEP8C_INV = prove
 (`!p arch g (tb:xtab) fsum rest hs cnt ks.
      p <= 3 /\
      (~finalGraph g /\ x_shapeok g ks /\ ALL (covered (garch arch) p) (x_children g ks)
       ==> covered (garch arch) p g)
      ==> inv7 p arch (CONS (g,tb,fsum) rest,hs,T,cnt)
                      (x_step8c g (CONS (g,tb,fsum) rest) rest hs cnt arch (x_nonfinals (FST g)) ks tb fsum)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN REWRITE_TAC[x_step8c] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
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
    MATCH_MP_TAC CHILDREN8_COVER THEN MAP_EVERY EXISTS_TAC [`tb:xtab`; `fsum:num`] THEN ASM_REWRITE_TAC[];
    REWRITE_TAC[inv7]]);;

let STEP8B_INV = prove
 (`!p arch g (tb:xtab) fsum rest hs cnt vs.
      p <= 3
      ==> inv7 p arch (CONS (g,tb,fsum) rest,hs,T,cnt)
                      (x_step8b g (CONS (g,tb,fsum) rest) rest hs cnt (upt 3 (SUC (maxGon p))) arch
                                (x_nonfinals (FST g)) tb fsum vs)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[x_step8b] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_CERTPASS; X_RESTSUM5; CERTOK7; X_KEPT7; LB7; X_MINFACE4; X_KEPT4] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP PRUNE_SB) THEN ASM_REWRITE_TAC[inv7; ALL]; ALL_TAC] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(ASSUME_TAC o MATCH_MP PRUNE_VS2) THEN ASM_REWRITE_TAC[inv7; ALL]; ALL_TAC] THEN
  MATCH_MP_TAC STEP8C_INV THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
  MATCH_MP_TAC KEPT_COVER_VS THEN EXISTS_TAC `vs:num list` THEN ASM_REWRITE_TAC[]);;

let STEP8_INV = prove
 (`!p st arch. p <= 3 ==> inv7 p arch st (x_step8 st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk:(xgt7)list`; `hs:(num#(num)list)list`; `ok:bool`; `cnt:num`; `arch:((num list)list)list`] THEN
  DISCH_TAC THEN REWRITE_TAC[x_step8] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_ISNILY] THEN
  ASM_CASES_TAC `~ok \/ (stk:(xgt7)list) = []` THEN ASM_REWRITE_TAC[INV7_REFL] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o REWRITE_RULE[DE_MORGAN_THM]) THEN
  MP_TAC(ISPEC `stk:(xgt7)list` list_CASES) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `e:xgt7` (X_CHOOSE_THEN `rest:(xgt7)list` SUBST_ALL_TAC)) THEN
  SUBGOAL_THEN `?g (tb:xtab) fsum. (e:xgt7) = (g,tb,fsum)` STRIP_ASSUME_TAC THENL
   [MAP_EVERY EXISTS_TAC [`FST (e:xgt7)`; `FST (SND (e:xgt7))`; `SND (SND (e:xgt7))`] THEN REWRITE_TAC[PAIR];
    ALL_TAC] THEN
  FIRST_X_ASSUM SUBST_ALL_TAC THEN ASM_REWRITE_TAC[x_hdy; x_tly] THEN
  COND_CASES_TAC THENL
   [MATCH_MP_TAC STEP8C_INV THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
    MATCH_MP_TAC ALLSIZES_COVER THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC STEP8B_INV THEN ASM_REWRITE_TAC[]]);;

let RUN8_INV = prove
 (`!p. p <= 3 ==> !fuel st arch. inv7 p arch st (x_run8 fuel st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_SIMP_TAC[x_run8; STEP8_INV] THEN REPEAT GEN_TAC THEN
  MATCH_MP_TAC INV7_TRANS THEN EXISTS_TAC `x_run8 t st (upt 3 (SUC (maxGon p))) arch` THEN ASM_REWRITE_TAC[]);;

(* a run that ends with stack stk': coverage of the graphs of stk' (the frontier) gives coverage of the start graph;
   the advice (tb0, fs0) of the start graph is arbitrary *)
let COVER_PARTIAL8 = prove
 (`!p fuel g0 (tb0:xtab) fs0 hs arch stk' hs' c.
      p <= 3 /\ x_run8 fuel ([g0,tb0,fs0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = (stk',hs',T,c) /\
      ALL (\e. covered (garch arch) p (FST e)) stk'
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN
  MP_TAC(SPEC `p:num` RUN8_INV) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`fuel:num list`; `([(g0:graph),(tb0:xtab),(fs0:num)],(hs:(num#(num)list)list),T,0)`; `arch:((num list)list)list`]) THEN
  ASM_REWRITE_TAC[inv7; ALL]);;

let COVER_FROM_RUN8 = prove
 (`!p fuel g0 (tb0:xtab) fs0 hs arch hs' c.
      p <= 3 /\ x_run8 fuel ([g0,tb0,fs0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c)
      ==> covered (garch arch) p g0`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC COVER_PARTIAL8 THEN
  MAP_EVERY EXISTS_TAC [`fuel:num list`; `tb0:xtab`; `fs0:num`; `hs:(num#(num)list)list`; `[]:(xgt7)list`; `hs':(num#(num)list)list`; `c:num`] THEN
  ASM_REWRITE_TAC[ALL]);;

print_endline ("SP_LAYB19_LOADED axioms=" ^ string_of_int (length (axioms())));;
