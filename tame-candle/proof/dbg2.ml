let tp_goal tm tac = let (_,gls,_) = tac ([],tm) in List.iter (fun (asl,w) -> print_endline ("GOAL " ^ string_of_term w); List.iter (fun (_,th) -> print_endline ("  ASM " ^ string_of_term (concl th))) asl) gls;;
tp_goal `!vos g f u n.
      ~(FST f = []) /\ u < LENGTH (heights g) /\
      ALL (\vo. ~(vo = NONE) ==> the vo < LENGTH (heights g)) vos
      ==> x_subdiv vos g f u (upt (countVertices g) (countVertices g + n)) = subdivFace0 g f u n vos`
 (LIST_INDUCT_TAC THEN REWRITE_TAC[x_subdiv; subdivFace0; X_MKFINAL; ALL] THEN REPEAT GEN_TAC THEN
  STRIP_TAC THEN
  STRUCT_CASES_TAC(ISPEC `h:num option` (cases "option")) THENL
   [REWRITE_TAC[X_ISNONE; X_APPN; X_LENN; LENGTH_UPT] THEN
    REWRITE_TAC[GSYM countVertices_def; GSYM UPT_SNOC] THEN
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  RULE_ASSUM_TAC(REWRITE_RULE[option_DISTINCT; GSYM option_DISTINCT; THE_SOME]) THEN
  REWRITE_TAC[X_ISNONE; x_getv; option_DISTINCT; GSYM option_DISTINCT; THE_SOME; X_ISNILN; UPT_NIL] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_SIMP_TAC[X_NEXTV] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(MP_TAC o SPECL [`g:graph`; `f:num list#bool`; `a:num`; `0`]) THEN
    ASM_REWRITE_TAC[ADD_CLAUSES; upt; SUB_REFL; iota];
    ALL_TAC] THEN
  MP_TAC(SPECL [`g:graph`; `u:num`; `a:num`; `f:num list#bool`;
                `upt (countVertices g) (countVertices g + n)`] X_SPLITFACE) THEN
  ASM_REWRITE_TAC[]);;
