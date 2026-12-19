(* Layer B, part 3b: x_children g [3] = next_plane 0 g *)
let ENUM_NONEMPTY = prove
 (`!inner outer. ALL (\is. ~(is = [])) (enumerator inner outer)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[enumerator] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[ALL_MAP; o_DEF; APPEND; NOT_CONS_NIL; ALL_T]);;

let UPT_3_0 = prove
 (`upt 3 (SUC (maxGon 0)) = [3]`,
  REWRITE_TAC[upt; maxGon] THEN CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[ONE; iota]);;

let X_CHILDREN0 = prove
 (`!g. x_shapeok g [3] ==> x_children g [3] = next_plane 0 g`,
  GEN_TAC THEN
  REWRITE_TAC[x_shapeok; x_children; next_plane; x_enoks; x_gensizes; UPT_3_0; MAP; flatten; APPEND_NIL;
              X_ISNILF; X_ISNILN; X_NONFINALS; X_APPG; X_LENN; X_LENC; X_ALLBELOW; X_ALLNONEMPTY; X_ENOK;
              nonFinals; faces; X_IOTAL; LENGTH; LENGTH_X_TLN] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[GSYM heights; GSYM faceListAt] THEN
  ABBREV_TAC `fs = FILTER (\f:num list#bool. ~SND f) (FST (g:graph))` THEN
  ASM_CASES_TAC `fs:(num list#bool)list = []` THEN ASM_REWRITE_TAC[] THEN
  ASM_SIMP_TAC[X_MINFACE; GSYM minimalFace] THEN
  ABBREV_TAC `f = minimalFace (fs:(num list#bool)list)` THEN
  REWRITE_TAC[ARITH_RULE `SUC (n - 1 - 1) = SUC (n - 2)`; X_ENUM3] THEN STRIP_TAC THEN
  SUBGOAL_THEN `x_minvert (FST (f:num list#bool)) (heights g) 0 = minimalVertex g f` SUBST1_TAC THENL
   [REWRITE_TAC[minimalVertex] THEN MATCH_MP_TAC X_MINVERT THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  ABBREV_TAC `v = minimalVertex g f` THEN
  SUBGOAL_THEN `MEM (v:num) (FST (f:num list#bool))` ASSUME_TAC THENL
   [EXPAND_TAC "v" THEN REWRITE_TAC[minimalVertex] THEN MATCH_MP_TAC MEM_MINIMAL_EL THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  MP_TAC(SPECL [`enumerator 3 (LENGTH (FST (f:num list#bool)))`; `g:graph`; `f:num list#bool`; `v:num`]
     X_GENPOLY) THEN
  ANTS_TAC THENL
   [ASM_REWRITE_TAC[vok; hok; GSYM AND_ALL; ENUM_NONEMPTY] THEN
    UNDISCH_TAC `ALL (\fa. ALL (\f:num list#bool. ~(FST f = [])) fa) (faceListAt g)` THEN
    UNDISCH_TAC `ALL (\v. v < LENGTH (faceListAt g)) (FST (f:num list#bool))` THEN
    REWRITE_TAC[GSYM ALL_MEM] THEN MESON_TAC[MEM_EL];
    DISCH_THEN SUBST1_TAC THEN REWRITE_TAC[generatePolygon] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
    REWRITE_TAC[]]);;

print_endline "LAYB3B_LOADED";;
