(* Layer B, part 8: naturality of the face-only subdivision sdf under an injective renaming of the vertices.
   Purpose: the number of vertices of the new final face depends only on (length of the face, position of the start
   vertex, index pattern); it is then read off a finite table for the canonical faces [0..m-1]. *)

let omap = new_recursive_definition option_RECURSION
 `omap (f:A->B) NONE = NONE /\ omap f (SOME x) = SOME (f x)`;;

let NAT_SPLITPRE = prove
 (`!phi. (!a b:num. (phi a:num) = phi b <=> a = b)
         ==> !l c. x_splitpre (MAP phi l) (phi c) = MAP phi (x_splitpre l c)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[MAP; x_splitpre] THEN GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[MAP]);;

let NAT_SPLITPOST = prove
 (`!phi. (!a b:num. (phi a:num) = phi b <=> a = b)
         ==> !l c. x_splitpost (MAP phi l) (phi c) = MAP phi (x_splitpost l c)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[MAP; x_splitpost] THEN GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[MAP]);;

let MEM_MAP_INJ = prove
 (`!phi. (!a b:num. (phi a:num) = phi b <=> a = b) ==> !l x. MEM (phi x) (MAP phi l) <=> MEM x l`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[MAP; MEM]);;

let NAT_BETWN = prove
 (`!phi. (!a b:num. (phi a:num) = phi b <=> a = b)
         ==> !vs a b. betwn (MAP phi vs) (phi a) (phi b) = MAP phi (betwn vs a b)`,
  GEN_TAC THEN DISCH_TAC THEN REPEAT GEN_TAC THEN
  REWRITE_TAC[GSYM X_BETWEEN; x_between] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  ASM_SIMP_TAC[NAT_SPLITPRE; NAT_SPLITPOST; X_MEMN; MEM_MAP_INJ; X_APPN] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[MAP_APPEND]);;

let NAT_NEXTELEM = prove
 (`!phi. (!a b:num. (phi a:num) = phi b <=> a = b)
         ==> !l b x. nextElem (MAP phi l) (phi b) (phi x) = phi (nextElem l b x)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[MAP; nextElem] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[MAP_EQ_NIL] THEN
  STRUCT_CASES_TAC(ISPEC `t:num list` list_CASES) THEN REWRITE_TAC[MAP; HD; NOT_CONS_NIL]);;

let NAT_NEXTVERTEX = prove
 (`!phi. (!a b:num. (phi a:num) = phi b <=> a = b)
         ==> !vs b x. ~(vs = []) ==> nextVertex (MAP phi vs,b) (phi x) = phi (nextVertex (vs,b) x)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN REWRITE_TAC[NOT_CONS_NIL; nextVertex; MAP; HD] THEN
  REPEAT GEN_TAC THEN FIRST_ASSUM(fun th -> REWRITE_TAC[GSYM(CONJUNCT2 MAP); MATCH_MP NAT_NEXTELEM th]));;

let NAT_NEXTVERTICES = prove
 (`!phi. (!a b:num. (phi a:num) = phi b <=> a = b)
         ==> !k vs b x. ~(vs = []) ==> nextVertices (MAP phi vs,b) k (phi x) = phi (nextVertices (vs,b) k x)`,
  GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[nextVertices] THEN INDUCT_TAC THEN REWRITE_TAC[ITER] THEN
  REPEAT STRIP_TAC THEN ASM_SIMP_TAC[NAT_NEXTVERTEX]);;

let NAT_HIDEDUPSREC = prove
 (`!phi. (!a b:num. (phi a:num) = phi b <=> a = b)
         ==> !l a. hideDupsRec (phi a) (MAP phi l) = MAP (omap phi) (hideDupsRec a l)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[MAP; hideDupsRec] THEN GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[MAP; omap]);;

let NAT_IVL = prove
 (`!phi. (!a b:num. (phi a:num) = phi b <=> a = b)
         ==> !is vs b v. ~(vs = [])
               ==> indexToVertexList (MAP phi vs,b) (phi v) is = MAP (omap phi) (indexToVertexList (vs,b) v is)`,
  GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[indexToVertexList] THEN LIST_INDUCT_TAC THEN
  REWRITE_TAC[MAP; hideDups] THEN REPEAT STRIP_TAC THEN ASM_SIMP_TAC[NAT_NEXTVERTICES; MAP; omap; CONS_11] THEN
  SUBGOAL_THEN `MAP (\k. (phi:num->num) (nextVertices (vs,(b:bool)) k v)) t =
                MAP phi (MAP (\k. nextVertices (vs,b) k v) t)` SUBST1_TAC THENL
   [REWRITE_TAC[GSYM MAP_o; o_DEF]; ASM_SIMP_TAC[NAT_HIDEDUPSREC]]);;

let MAP_PHI_IOTA = prove
 (`!phi c0 c1. (!t. phi (c0 + t) = c1 + t) ==> !n j. MAP phi (iota (c0 + j) n) = iota (c1 + j) n`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN INDUCT_TAC THEN ASM_REWRITE_TAC[iota; MAP; GSYM ADD_SUC]);;

(* the second face of a split *)
let SPLIT_FACE_SND = prove
 (`!vs b u v ws. SND (split_face (vs,b) u v ws) = (APPEND [v] (APPEND (betwn vs v u) (APPEND [u] ws)),F)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[split_face; FACE] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[APPEND; GSYM APPEND_ASSOC]);;

let MAP_FACE2 = prove
 (`!(phi:num->num) a l1 u l2.
      APPEND [phi a] (APPEND (MAP phi l1) (APPEND [phi u] (MAP phi l2))) =
      MAP phi (APPEND [a] (APPEND l1 (APPEND [u] l2)))`,
  REWRITE_TAC[MAP_APPEND; MAP]);;

let NAT_SDF = prove
 (`!phi c0 c1.
      (!a b:num. (phi a:num) = phi b <=> a = b) /\ (!t. phi (c0 + t) = c1 + t)
      ==> !vos vs b u n j.
            ~(vs = [])
            ==> sdf (MAP phi vs,b) (c1 + j) (phi u) n (MAP (omap phi) vos) =
                (MAP phi (FST (sdf (vs,b) (c0 + j) u n vos)), SND (sdf (vs,b) (c0 + j) u n vos))`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN LIST_INDUCT_TAC THEN REWRITE_TAC[sdf; MAP] THEN REPEAT GEN_TAC THEN
  DISCH_TAC THEN
  STRUCT_CASES_TAC(ISPEC `h:num option` (cases "option")) THEN
  REWRITE_TAC[omap; option_DISTINCT; GSYM option_DISTINCT; THE_SOME] THENL
   [ASM_SIMP_TAC[]; ALL_TAC] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_SIMP_TAC[NAT_NEXTVERTEX] THEN
  COND_CASES_TAC THENL [ASM_SIMP_TAC[]; ALL_TAC] THEN
  REWRITE_TAC[SPLIT_FACE_SND; upt; ADD_SUB2] THEN
  MP_TAC(SPECL [`phi:num->num`; `c0:num`; `c1:num`] MAP_PHI_IOTA) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(fun th -> REWRITE_TAC[GSYM th]) THEN
  MP_TAC(SPEC `phi:num->num` NAT_BETWN) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(fun th -> REWRITE_TAC[th; MAP_FACE2]) THEN
  REWRITE_TAC[GSYM ADD_ASSOC] THEN FIRST_X_ASSUM MATCH_MP_TAC THEN REWRITE_TAC[APPEND; NOT_CONS_NIL]);;

print_endline "LAYB8_LOADED";;
