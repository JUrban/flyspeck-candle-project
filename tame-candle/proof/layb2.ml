(* Layer B, part 2: face division.  x_splitface, x_mkfinal, x_subdiv, x_subdivface are splitFace, makeFaceFinal,
   subdivFace0, subdivFace (under the side conditions that make EL and HD meaningful). *)

let SETFINAL_ALT = prove
 (`!f. setFinal f = (FST f,T)`,
  REWRITE_TAC[FORALL_PAIR_THM; setFinal]);;

let THE_SOME = prove
 (`!x:A. the (SOME x) = x`,
  GEN_TAC THEN REWRITE_TAC[the; option_INJ] THEN MATCH_MP_TAC SELECT_UNIQUE THEN MESON_TAC[]);;

let X_ISNONE = prove
 (`(x_isnone NONE <=> T) /\ (!x. x_isnone (SOME x) <=> F)`,
  REWRITE_TAC[x_isnone]);;

let IOTA_SNOC = prove
 (`!n m. iota m (SUC n) = APPEND (iota m n) [m + n]`,
  INDUCT_TAC THEN GEN_TAC THENL
   [REWRITE_TAC[iota; APPEND; ADD_CLAUSES];
    ONCE_REWRITE_TAC[iota] THEN ASM_REWRITE_TAC[APPEND; ADD_CLAUSES]]);;

let UPT_SNOC = prove
 (`!c n. upt c (c + SUC n) = APPEND (upt c (c + n)) [c + n]`,
  REWRITE_TAC[upt; ADD_SUB2; IOTA_SNOC]);;

let IOTA_NIL = prove
 (`!n m. iota m n = [] <=> n = 0`,
  INDUCT_TAC THEN REWRITE_TAC[iota; NOT_CONS_NIL; NOT_SUC]);;

let UPT_NIL = prove
 (`!c n. upt c (c + n) = [] <=> n = 0`,
  REWRITE_TAC[upt; ADD_SUB2; IOTA_NIL]);;

let LENGTH_UPT = prove
 (`!c n. LENGTH (upt c (c + n)) = n`,
  REWRITE_TAC[upt; ADD_SUB2; LENGTH_IOTA]);;

let X_MKFINAL = prove
 (`!f g. x_mkfinal f g = makeFaceFinal f g`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[x_mkfinal; makeFaceFinal; makeFaceFinalFaceList; GRAPH; faces; countVertices_def; faceListAt; heights;
              SETFINAL_ALT] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_REPLACE; X_MAPREPLACE]);;

let X_SPLITFACE = prove
 (`!g ram1 ram2 old ws.
      ram1 < LENGTH (heights g) /\ ram2 < LENGTH (heights g)
      ==> x_splitface g ram1 ram2 old ws =
          (FST (SND (splitFace g ram1 ram2 old ws)), SND (SND (splitFace g ram1 ram2 old ws)))`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[x_splitface; splitFace; split_face; FACE; GRAPH; faces; countVertices_def; faceListAt; heights;
              heightsNewVertices] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN STRIP_TAC THEN
  ASM_SIMP_TAC[X_NTHN] THEN
  REWRITE_TAC[X_APPF; X_APPN; X_APPC; X_REPLACE; X_MAPAT; X_MAPCONST; X_LENN; X_HNEW; X_REVAPP; X_BETWEEN;
              upt; SUB_0; APPEND; GSYM APPEND_ASSOC]);;

(* what the induction over the vertex list needs to know about one split *)
let SPLITFACE_SHAPE = prove
 (`!g ram1 ram2 oldF newVs f1 f2 g'.
     splitFace g ram1 ram2 oldF newVs = (f1,f2,g')
     ==> ~(FST f2 = []) /\ LENGTH (heights g) <= LENGTH (heights g')`,
  REPEAT GEN_TAC THEN REWRITE_TAC[splitFace; split_face; FACE] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[PAIR_EQ] THEN
  DISCH_THEN(CONJUNCTS_THEN2 (SUBST1_TAC o SYM) (CONJUNCTS_THEN2 (SUBST1_TAC o SYM) (SUBST1_TAC o SYM))) THEN
  REWRITE_TAC[G_SEL; APPEND; NOT_CONS_NIL; LENGTH_APPEND; LE_ADD]);;

let ALL_THE_MONO = prove
 (`!l a b. a <= b /\ ALL (\vo. ~(vo = NONE) ==> the vo < a) l
           ==> ALL (\vo. ~(vo = NONE) ==> the vo < b) (l:(num option)list)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[ALL] THEN REPEAT STRIP_TAC THENL
   [ASM_MESON_TAC[LTE_TRANS]; ASM_MESON_TAC[]]);;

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
