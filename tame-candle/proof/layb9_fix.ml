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
      tabprop M /\ uniq vs /\ ALL (\x. x < c) vs /\ 1 <= LENGTH vs /\ LENGTH vs <= M /\ pv < LENGTH vs /\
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
