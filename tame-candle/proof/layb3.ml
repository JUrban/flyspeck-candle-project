(* Layer B, part 3: generation.  x_children g [3] = next_plane 0 g under the run-time shape check. *)

let ITER_ALT = prove
 (`!n (f:A->A) x. ITER (SUC n) f x = ITER n f (f x)`,
  INDUCT_TAC THEN REPEAT GEN_TAC THENL
   [REWRITE_TAC[ITER]; ONCE_REWRITE_TAC[ITER] THEN ASM_REWRITE_TAC[]]);;

let X_ORBIT_NTH = prove
 (`!l f v k. ~(FST f = []) /\ k < LENGTH l ==> x_nthn (x_orbit l f v) k = nextVertices f k v`,
  REWRITE_TAC[nextVertices] THEN LIST_INDUCT_TAC THEN REWRITE_TAC[LENGTH; CONJUNCT1 LT] THEN REPEAT GEN_TAC THEN
  STRUCT_CASES_TAC(SPEC `k:num` num_CASES) THEN
  REWRITE_TAC[x_orbit; x_nthn; NOT_SUC; SUC_SUB1; LT_SUC; ITER] THEN STRIP_TAC THEN
  ASM_SIMP_TAC[X_NEXTV] THEN REWRITE_TAC[GSYM ITER_ALT; ITER]);;

let X_MAPNTH = prove
 (`!is l f v. ~(FST f = []) /\ ALL (\k. k < LENGTH l) is
              ==> x_mapnth is (x_orbit l f v) = MAP (\k. nextVertices f k v) is`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_mapnth; MAP; ALL] THEN REPEAT STRIP_TAC THEN
  ASM_SIMP_TAC[X_ORBIT_NTH]);;

let X_HIDEDUPSREC = prove
 (`!l a. x_hidedupsrec l a = hideDupsRec a l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_hidedupsrec; hideDupsRec]);;

let X_HIDEDUPS = prove
 (`!l. x_hidedups l = hideDups l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_hidedups; hideDups; X_HIDEDUPSREC]);;

let X_IVL = prove
 (`!is l f v. ~(FST f = []) /\ ALL (\k. k < LENGTH l) is
              ==> x_ivl is (x_orbit l f v) = indexToVertexList f v is`,
  SIMP_TAC[x_ivl; indexToVertexList; X_MAPNTH; X_HIDEDUPS]);;

let X_DIRLEN = prove
 (`!f a b. x_dirlen f a b = directedLength f a b`,
  REWRITE_TAC[x_dirlen; directedLength; X_LENN; X_BETWEEN]);;

let X_ISNB = prove
 (`!fa a b. ALL (\f. ~(FST f = [])) fa ==> (x_isnb fa a b <=> MEM b (MAP (\f. nextVertex f a) fa))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_isnb; MAP; MEM; ALL] THEN REPEAT STRIP_TAC THEN ASM_SIMP_TAC[X_NEXTV]);;

let X_DUPEDGE = prove
 (`!g f a b. a < LENGTH (faceListAt g) /\ ALL (\f. ~(FST f = [])) (EL a (faceListAt g))
             ==> (x_dupedge g f a b <=> duplicateEdge g f a b)`,
  REWRITE_TAC[x_dupedge; duplicateEdge; neighbors; facesAt; IN_SET_OF_LIST; X_DIRLEN; faceListAt] THEN
  REPEAT STRIP_TAC THEN ASM_SIMP_TAC[X_NTHC; X_ISNB]);;

(* next vertices stay on the face *)
let MEM_HD = prove
 (`!l:A list. ~(l = []) ==> MEM (HD l) l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[NOT_CONS_NIL; HD; MEM]);;

let MEM_NEXTELEM = prove
 (`!l (b:A) x. MEM (nextElem l b x) l \/ nextElem l b x = b`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[nextElem; MEM] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THENL
   [COND_CASES_TAC THEN ASM_SIMP_TAC[MEM_HD]; ASM_MESON_TAC[]]);;

let MEM_NEXTVERTEX = prove
 (`!f v. ~(FST f = []) ==> MEM (nextVertex f v) (FST f)`,
  REWRITE_TAC[FORALL_PAIR_THM; nextVertex] THEN REPEAT STRIP_TAC THEN
  MP_TAC(ISPECL [`p1:num list`; `HD (p1:num list)`; `v:num`] MEM_NEXTELEM) THEN
  ASM_MESON_TAC[MEM_HD]);;

let MEM_NEXTVERTICES = prove
 (`!k f v. ~(FST f = []) /\ MEM v (FST f) ==> MEM (nextVertices f k v) (FST f)`,
  REWRITE_TAC[nextVertices] THEN INDUCT_TAC THEN REWRITE_TAC[ITER] THEN SIMP_TAC[MEM_NEXTVERTEX]);;

(* the side conditions of one node: vok = the faces at the vertices of f can be walked, hok = heights are there *)
let vok = new_definition
 `vok (g:graph) (f:num list#bool) <=> ~(FST f = []) /\
              ALL (\a. a < LENGTH (faceListAt g) /\ ALL (\f'. ~(FST f' = [])) (EL a (faceListAt g))) (FST f)`;;

let hok = new_definition
 `hok (g:graph) (f:num list#bool) <=> ALL (\a. a < LENGTH (heights g)) (FST f)`;;

let DUP_ORB = prove
 (`!g f v i j. vok g f /\ MEM v (FST f) /\ i < LENGTH (FST f) /\ j < LENGTH (FST f)
               ==> (x_dupedge g f (x_nthn (x_orbit (FST f) f v) i) (x_nthn (x_orbit (FST f) f v) j) <=>
                    duplicateEdge g f (nextVertices f i v) (nextVertices f j v))`,
  REWRITE_TAC[vok; GSYM ALL_MEM] THEN REPEAT STRIP_TAC THEN ASM_SIMP_TAC[X_ORBIT_NTH] THEN
  MATCH_MP_TAC X_DUPEDGE THEN REWRITE_TAC[GSYM ALL_MEM] THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `nextVertices f i v`) THEN ASM_SIMP_TAC[MEM_NEXTVERTICES]);;

let ALL_HD = prove
 (`!l (P:A->bool). ALL P l /\ ~(l = []) ==> P (HD l)`,
  LIST_INDUCT_TAC THEN SIMP_TAC[ALL; NOT_CONS_NIL; HD]);;

let X_CUESND = prove
 (`!ws g f v v0. vok g f /\ MEM v (FST f) /\ ALL (\k. k < LENGTH (FST f)) ws
      ==> (x_cuesnd ws v0 g f (x_orbit (FST f) f v) <=>
           containsUnacceptableEdgeSnd (\i j. duplicateEdge g f (nextVertices f i v) (nextVertices f j v)) v0 ws)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_cuesnd; containsUnacceptableEdgeSnd; ALL] THEN REPEAT GEN_TAC THEN
  REWRITE_TAC[X_ISNILN; X_HDOR] THEN
  ASM_CASES_TAC `t:num list = []` THEN ASM_REWRITE_TAC[] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN STRIP_TAC THEN
  SUBGOAL_THEN `HD (t:num list) < LENGTH (FST (f:num list#bool))` ASSUME_TAC THENL
   [MP_TAC(ISPECL [`t:num list`; `\k. k < LENGTH (FST (f:num list#bool))`] ALL_HD) THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  MP_TAC(SPECL [`g:graph`; `f:num list#bool`; `v:num`; `h:num`; `HD (t:num list)`] DUP_ORB) THEN
  ASM_REWRITE_TAC[] THEN DISCH_THEN SUBST1_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPECL [`g:graph`; `f:num list#bool`; `v:num`; `h:num`]) THEN
  ASM_REWRITE_TAC[] THEN DISCH_THEN SUBST1_TAC THEN REWRITE_TAC[]);;

let X_CUE = prove
 (`!is g f v. vok g f /\ MEM v (FST f) /\ ALL (\k. k < LENGTH (FST f)) is
      ==> (x_cue is g f (x_orbit (FST f) f v) <=> containsDuplicateEdge g f v is)`,
  REWRITE_TAC[containsDuplicateEdge] THEN
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_cue; containsUnacceptableEdge; ALL] THEN REPEAT GEN_TAC THEN
  REWRITE_TAC[X_ISNILN; X_HDOR] THEN
  ASM_CASES_TAC `t:num list = []` THEN ASM_REWRITE_TAC[] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN STRIP_TAC THEN
  SUBGOAL_THEN `HD (t:num list) < LENGTH (FST (f:num list#bool))` ASSUME_TAC THENL
   [MP_TAC(ISPECL [`t:num list`; `\k. k < LENGTH (FST (f:num list#bool))`] ALL_HD) THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  MP_TAC(SPECL [`g:graph`; `f:num list#bool`; `v:num`; `h:num`; `HD (t:num list)`] DUP_ORB) THEN
  ASM_REWRITE_TAC[] THEN DISCH_THEN SUBST1_TAC THEN
  MP_TAC(SPECL [`t:num list`; `g:graph`; `f:num list#bool`; `v:num`; `h:num`] X_CUESND) THEN
  ASM_REWRITE_TAC[] THEN DISCH_THEN SUBST1_TAC THEN REWRITE_TAC[]);;

(* shape of an index-to-vertex list *)
let HIDEDUPSREC_ALL = prove
 (`!l (a:num) P. ALL P l ==> ALL (\vo. ~(vo = NONE) ==> P (the vo)) (hideDupsRec a l)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[hideDupsRec; ALL] THEN REPEAT STRIP_TAC THEN
  COND_CASES_TAC THEN ASM_SIMP_TAC[ALL; option_DISTINCT; GSYM option_DISTINCT; THE_SOME]);;

let IVL_SHAPE = prove
 (`!is g f v. ~(is = []) /\ ~(FST f = []) /\ MEM v (FST f) /\ hok g f
      ==> ~(indexToVertexList f v is = []) /\ ~(HD (indexToVertexList f v is) = NONE) /\
          the (HD (indexToVertexList f v is)) < LENGTH (heights g) /\
          ALL (\vo. ~(vo = NONE) ==> the vo < LENGTH (heights g)) (TL (indexToVertexList f v is))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[NOT_CONS_NIL; indexToVertexList; MAP; hideDups; HD; TL;
                                   option_DISTINCT; GSYM option_DISTINCT; THE_SOME; hok] THEN
  REPEAT GEN_TAC THEN STRIP_TAC THEN
  SUBGOAL_THEN `!k. nextVertices f k v < LENGTH (heights g)` ASSUME_TAC THENL
   [GEN_TAC THEN UNDISCH_TAC `ALL (\a. a < LENGTH (heights g)) (FST (f:num list#bool))` THEN
    REWRITE_TAC[GSYM ALL_MEM] THEN DISCH_THEN MATCH_MP_TAC THEN ASM_SIMP_TAC[MEM_NEXTVERTICES];
    ALL_TAC] THEN
  ASM_REWRITE_TAC[] THEN
  MP_TAC(ISPECL [`MAP (\k. nextVertices f k v) t`; `nextVertices f h v`; `\a. a < LENGTH (heights g)`]
     HIDEDUPSREC_ALL) THEN
  REWRITE_TAC[] THEN DISCH_THEN MATCH_MP_TAC THEN ASM_REWRITE_TAC[ALL_MAP; o_DEF; ALL_T]);;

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

let X_NONFINALS = prove
 (`!l. x_nonfinals l = FILTER (\f. ~SND f) l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_nonfinals; FILTER] THEN
  ASM_CASES_TAC `SND (h:num list#bool)` THEN ASM_REWRITE_TAC[]);;

let X_MINFACE = prove
 (`!l d. ~(l = []) ==> x_minface l d = minimal_el (LENGTH o FST) l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[NOT_CONS_NIL; x_minface; minimal_el; X_ISNILF] THEN GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  ASM_SIMP_TAC[X_LENN; o_THM]);;

let X_MINVERT = prove
 (`!l g d. ~(l = []) /\ ALL (\v. v < LENGTH (heights g)) l
           ==> x_minvert l (heights g) d = minimal_el (height g) l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[NOT_CONS_NIL; x_minvert; minimal_el; X_ISNILN; ALL] THEN
  REPEAT GEN_TAC THEN STRIP_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  FIRST_X_ASSUM(MP_TAC o SPECL [`g:graph`; `d:num`]) THEN ASM_REWRITE_TAC[] THEN DISCH_THEN SUBST1_TAC THEN
  SUBGOAL_THEN `minimal_el (height g) t < LENGTH (heights g)` ASSUME_TAC THENL
   [UNDISCH_TAC `ALL (\v. v < LENGTH (heights g)) t` THEN REWRITE_TAC[GSYM ALL_MEM] THEN
    DISCH_THEN MATCH_MP_TAC THEN ASM_SIMP_TAC[MEM_MINIMAL_EL];
    ASM_SIMP_TAC[X_NTHN; height]]);;

(* the enumerator for triangles *)
let X_SINGLES = prove
 (`!l. x_singles l = MAP (\i. [i]) l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_singles; MAP]);;

let X_WRAP = prove
 (`!iss lst. x_wrap iss lst = MAP (\is. APPEND [0] (APPEND is [lst])) iss`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_wrap; MAP; X_APPN; APPEND]);;

let X_ENUM3 = prove
 (`!outer. x_enum 3 (iota 0 (SUC (outer - 2))) (outer - 1) = enumerator 3 outer`,
  GEN_TAC THEN REWRITE_TAC[x_enum; enumerator; SUB_REFL; POWER; I_THM; enumBase; upt; SUB_0; X_SINGLES; X_WRAP] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[SUB_REFL; POWER; I_THM]);;

(* the run-time checks as predicates *)
let X_ALLBELOW = prove
 (`!l m. x_allbelow l m <=> ALL (\v. v < m) l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_allbelow; ALL]);;

let X_NONEMPTYFACES = prove
 (`!fa. x_nonemptyfaces fa <=> ALL (\f. ~(FST f = [])) fa`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_nonemptyfaces; ALL; X_ISNILN]);;

let X_ALLNONEMPTY = prove
 (`!fls. x_allnonempty fls <=> ALL (\fa. ALL (\f. ~(FST f = [])) fa) fls`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_allnonempty; ALL; X_NONEMPTYFACES]);;

let X_ENOK = prove
 (`!en m. x_enok en m <=> ALL (\is. ALL (\k. k < m) is) en`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_enok; ALL; X_ALLBELOW]);;

print_endline "LAYB3_LOADED";;
