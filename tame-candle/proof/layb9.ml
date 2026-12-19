(* Layer B, part 9: the new final face has i vertices (SDF_LENGTH), from the naturality of sdf and a table for the
   canonical faces (tabprop M, established by Kernel.compute for a concrete M). *)

let tabprop = new_definition
 `tabprop M <=>
    !m pv i is. 3 <= m /\ m <= M /\ pv < m /\ 3 <= i /\ i <= 6 /\ MEM is (enumerator i m)
       ==> LENGTH (FST (sdf (iota 0 m,F) m (the (HD (indexToVertexList (iota 0 m,F) pv is))) 0
                            (TL (indexToVertexList (iota 0 m,F) pv is)))) = i`;;

let MAP_IOTA_SHIFT = prove
 (`!n m (f:num->A). MAP f (iota (SUC m) n) = MAP (\k. f (SUC k)) (iota m n)`,
  INDUCT_TAC THEN ASM_REWRITE_TAC[iota; MAP]);;

let MAP_EL_IOTA = prove
 (`!l:A list. MAP (\k. EL k l) (iota 0 (LENGTH l)) = l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[LENGTH; iota; MAP; EL; HD; CONS_11] THEN
  ASM_REWRITE_TAC[MAP_IOTA_SHIFT; EL; TL]);;

let rphi = new_definition
 `rphi (vs:num list) c = \k. if k < LENGTH vs then EL k vs else c + (k - LENGTH vs)`;;

let UNIQ_EL = prove
 (`!l i j. uniq l /\ i < LENGTH l /\ j < LENGTH l /\ EL i l = EL j (l:num list) ==> i = j`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC UNIQ_NTH THEN EXISTS_TAC `l:num list` THEN ASM_SIMP_TAC[X_NTHN]);;

let RPHI_INJ = prove
 (`!vs c. uniq vs /\ ALL (\x. x < c) vs ==> !a b. rphi vs c a = rphi vs c b <=> a = b`,
  REPEAT GEN_TAC THEN REWRITE_TAC[GSYM ALL_MEM; rphi] THEN STRIP_TAC THEN REPEAT GEN_TAC THEN
  EQ_TAC THENL [ALL_TAC; SIMP_TAC[]] THEN
  ASM_CASES_TAC `a < LENGTH (vs:num list)` THEN ASM_CASES_TAC `b < LENGTH (vs:num list)` THEN
  ASM_REWRITE_TAC[] THENL
   [ASM_MESON_TAC[UNIQ_EL];
    FIRST_X_ASSUM(MP_TAC o SPEC `EL a (vs:num list)`) THEN ASM_SIMP_TAC[MEM_EL] THEN ARITH_TAC;
    FIRST_X_ASSUM(MP_TAC o SPEC `EL b (vs:num list)`) THEN ASM_SIMP_TAC[MEM_EL] THEN ARITH_TAC;
    ASM_ARITH_TAC]);;

let RPHI_SHIFT = prove
 (`!vs c t. rphi vs c (LENGTH vs + t) = c + t`,
  REWRITE_TAC[rphi; ADD_SUB2; ARITH_RULE `~(m + t < m:num)`]);;

let RPHI_MAP = prove
 (`!vs c. MAP (rphi vs c) (iota 0 (LENGTH vs)) = vs`,
  REPEAT GEN_TAC THEN GEN_REWRITE_TAC RAND_CONV [GSYM MAP_EL_IOTA] THEN MATCH_MP_TAC MAP_EQ THEN
  REWRITE_TAC[GSYM ALL_MEM; MEM_IOTA; rphi; ADD_CLAUSES] THEN SIMP_TAC[]);;

let HT_OMAP = prove
 (`!l (f:A->B). ~(l = []) /\ ~(HD l = NONE)
                ==> the (HD (MAP (omap f) l)) = f (the (HD l)) /\ TL (MAP (omap f) l) = MAP (omap f) (TL l)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[NOT_CONS_NIL; HD; TL; MAP] THEN GEN_TAC THEN
  STRUCT_CASES_TAC(ISPEC `h:A option` (cases "option")) THEN
  REWRITE_TAC[omap; THE_SOME; option_DISTINCT; GSYM option_DISTINCT]);;

let IVL_HEAD = prove
 (`!is f v. ~(is = []) ==> ~(indexToVertexList f v is = []) /\ ~(HD (indexToVertexList f v is) = NONE)`,
  LIST_INDUCT_TAC THEN
  REWRITE_TAC[NOT_CONS_NIL; indexToVertexList; MAP; hideDups; HD; option_DISTINCT; GSYM option_DISTINCT]);;

let RPHI_EL = prove
 (`!vs c pv. pv < LENGTH vs ==> rphi vs c pv = EL pv vs`,
  SIMP_TAC[rphi]);;

let SDF_TRANSFER = prove
 (`!phi c0 c1 vs0 pv is.
      (!a b:num. (phi a:num) = phi b <=> a = b) /\ (!t. phi (c0 + t) = c1 + t) /\ ~(vs0 = []) /\ ~(is = [])
      ==> LENGTH (FST (sdf (MAP phi vs0,F) c1 (the (HD (indexToVertexList (MAP phi vs0,F) (phi pv) is))) 0
                           (TL (indexToVertexList (MAP phi vs0,F) (phi pv) is)))) =
          LENGTH (FST (sdf (vs0,F) c0 (the (HD (indexToVertexList (vs0,F) pv is))) 0
                           (TL (indexToVertexList (vs0,F) pv is))))`,
  REPEAT STRIP_TAC THEN ASM_SIMP_TAC[NAT_IVL] THEN
  MP_TAC(ISPECL [`is:num list`; `(vs0:num list,F)`; `pv:num`] IVL_HEAD) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(fun th -> REWRITE_TAC[MATCH_MP HT_OMAP th]) THEN
  MP_TAC(SPECL [`phi:num->num`; `c0:num`; `c1:num`] NAT_SDF) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`TL (indexToVertexList (vs0,F) pv is)`; `vs0:num list`; `F`;
                             `the (HD (indexToVertexList (vs0,F) pv is))`; `0`; `0`]) THEN
  ASM_REWRITE_TAC[ADD_CLAUSES] THEN DISCH_THEN SUBST1_TAC THEN REWRITE_TAC[LENGTH_MAP]);;

let SDF_LENGTH = prove
 (`!M vs c pv i is.
      tabprop M /\ uniq vs /\ ALL (\x. x < c) vs /\ 3 <= LENGTH vs /\ LENGTH vs <= M /\ pv < LENGTH vs /\
      3 <= i /\ i <= 6 /\ MEM is (enumerator i (LENGTH vs))
      ==> LENGTH (FST (sdf (vs,F) c (the (HD (indexToVertexList (vs,F) (EL pv vs) is))) 0
                           (TL (indexToVertexList (vs,F) (EL pv vs) is)))) = i`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN `~(LENGTH (vs:num list) = 0)` ASSUME_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
  SUBGOAL_THEN `~(is:num list = [])` ASSUME_TAC THENL
   [MP_TAC(SPECL [`i:num`; `LENGTH (vs:num list)`] ENUM_NONEMPTY) THEN REWRITE_TAC[GSYM ALL_MEM] THEN
    ASM_MESON_TAC[];
    ALL_TAC] THEN
  MP_TAC(SPECL [`rphi vs c`; `LENGTH (vs:num list)`; `c:num`; `iota 0 (LENGTH (vs:num list))`; `pv:num`;
                `is:num list`] SDF_TRANSFER) THEN
  ASM_SIMP_TAC[RPHI_INJ; RPHI_SHIFT; RPHI_MAP; IOTA_NIL; RPHI_EL] THEN DISCH_THEN SUBST1_TAC THEN
  UNDISCH_TAC `tabprop M` THEN REWRITE_TAC[tabprop] THEN DISCH_THEN MATCH_MP_TAC THEN ASM_REWRITE_TAC[]);;

print_endline "LAYB9_LOADED";;
