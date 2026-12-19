let X_SUBDIV = prove
 (`!vos g f u n.
      ~(FST f = []) /\ u < LENGTH (heights g) /\
      ALL (\vo. ~(vo = NONE) ==> the vo < LENGTH (heights g)) vos
      ==> x_subdiv vos g f u (upt (countVertices g) (countVertices g + n)) = subdivFace0 g f u n vos`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_subdiv; subdivFace0; X_MKFINAL; ALL] THEN REPEAT GEN_TAC THEN
  STRUCT_CASES_TAC(ISPEC `h:num option` (cases "option")) THEN
  REWRITE_TAC[option_DISTINCT; GSYM option_DISTINCT; THE_SOME] THEN STRIP_TAC THENL
   [REWRITE_TAC[X_ISNONE; X_APPN; X_LENN; LENGTH_UPT] THEN
    REWRITE_TAC[GSYM countVertices_def; GSYM UPT_SNOC] THEN
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  REWRITE_TAC[X_ISNONE; x_getv; option_DISTINCT; GSYM option_DISTINCT; THE_SOME; X_ISNILN; UPT_NIL] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_SIMP_TAC[X_NEXTV] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(MP_TAC o SPECL [`g:graph`; `f:num list#bool`; `a:num`; `0`]) THEN
    ASM_REWRITE_TAC[ADD_CLAUSES; upt; SUB_REFL; iota];
    ALL_TAC] THEN
  MP_TAC(SPECL [`g:graph`; `u:num`; `a:num`; `f:num list#bool`;
                `upt (countVertices g) (countVertices g + n)`] X_SPLITFACE) THEN
  ASM_REWRITE_TAC[] THEN DISCH_THEN SUBST1_TAC THEN
  W(fun (asl,w) ->
      let tm = find_term (fun t -> can (term_match [] `splitFace g a b f ws`) t) w in
      STRIP_ASSUME_TAC(ISPEC tm TRIPLE_SURJ)) THEN
  ASM_REWRITE_TAC[] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  FIRST_ASSUM(STRIP_ASSUME_TAC o MATCH_MP SPLITFACE_SHAPE) THEN
  FIRST_X_ASSUM(MP_TAC o SPECL [`c:graph`; `b:num list#bool`; `a:num`; `0`]) THEN
  REWRITE_TAC[ADD_CLAUSES; upt; SUB_REFL; iota] THEN DISCH_THEN MATCH_MP_TAC THEN
  ASM_REWRITE_TAC[] THEN CONJ_TAC THENL
   [ASM_MESON_TAC[LTE_TRANS];
    MATCH_MP_TAC ALL_THE_MONO THEN EXISTS_TAC `LENGTH (heights g)` THEN ASM_REWRITE_TAC[]]);;

let X_SUBDIVFACE = prove
 (`!vos g f.
      ~(vos = []) /\ ~(HD vos = NONE) /\ ~(FST f = []) /\ the (HD vos) < LENGTH (heights g) /\
      ALL (\vo. ~(vo = NONE) ==> the vo < LENGTH (heights g)) (TL vos)
      ==> x_subdivface vos g f = subdivFace g f vos`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[NOT_CONS_NIL; HD; TL; x_subdivface; subdivFace] THEN
  REPEAT GEN_TAC THEN STRUCT_CASES_TAC(ISPEC `h:num option` (cases "option")) THEN
  REWRITE_TAC[option_DISTINCT; GSYM option_DISTINCT; THE_SOME; x_getv] THEN STRIP_TAC THEN
  MP_TAC(SPECL [`t:(num option)list`; `g:graph`; `f:num list#bool`; `a:num`; `0`] X_SUBDIV) THEN
  ASM_REWRITE_TAC[ADD_CLAUSES; upt; SUB_REFL; iota]);;

print_endline "LAYB2_LOADED";;
