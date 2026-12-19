let X_GENPOLY = prove
 (`!en g f v.
      vok g f /\ hok g f /\ MEM v (FST f) /\
      ALL (\is. ~(is = []) /\ ALL (\k. k < LENGTH (FST f)) is) en
      ==> x_genpoly en g f (x_orbit (FST f) f v) =
          MAP (\vs. subdivFace g f vs)
              (MAP (\is. indexToVertexList f v is)
                   (FILTER (\is. ~containsDuplicateEdge g f v is) en))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_genpoly; FILTER; MAP; ALL] THEN REPEAT STRIP_TAC THEN
  MP_TAC(SPECL [`h:num list`; `g:graph`; `f:num list#bool`; `v:num`] X_CUE) THEN
  ASM_REWRITE_TAC[] THEN DISCH_THEN SUBST1_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPECL [`g:graph`; `f:num list#bool`; `v:num`]) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN SUBST1_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[MAP; CONS_11] THEN
  SUBGOAL_THEN `~(FST (f:num list#bool) = [])` ASSUME_TAC THENL
   [UNDISCH_TAC `vok g (f:num list#bool)` THEN SIMP_TAC[vok]; ALL_TAC] THEN
  ASM_SIMP_TAC[X_IVL] THEN MATCH_MP_TAC X_SUBDIVFACE THEN ASM_REWRITE_TAC[] THEN
  MATCH_MP_TAC IVL_SHAPE THEN ASM_REWRITE_TAC[]);;

print_endline "LAYB3FIX_LOADED";;
