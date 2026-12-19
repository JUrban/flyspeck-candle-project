(* Soundness of the pruning tests from mono alone: no final tame graph lies below a pruned node.
   Nothing here uses a structural invariant of generated graphs; the facts about the node itself (cert) are checked
   by computation on the node. *)

let MEM_IOTA = prove
 (`!n m v. MEM v (iota m n) <=> m <= v /\ v < m + n`,
  INDUCT_TAC THEN ASM_REWRITE_TAC[iota; MEM] THEN ARITH_TAC);;

let IN_VERTICES_SET2 = prove
 (`!g v. v IN vertices_set2 g <=> v < countVertices g`,
  REWRITE_TAC[vertices_set2; vertices_graph; upt; IN_SET_OF_LIST; MEM_IOTA] THEN ARITH_TAC);;

let FILTER_AND = prove
 (`!l (P:A->bool) Q. FILTER (\f. P f /\ Q f) l = FILTER Q (FILTER P l)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[FILTER] THEN REPEAT GEN_TAC THEN
  ASM_CASES_TAC `(P:A->bool) h` THEN ASM_REWRITE_TAC[FILTER]);;

let MONO_COUNT = prove
 (`!g h. mono g h ==> countVertices g <= countVertices h`,
  SIMP_TAC[mono]);;

let MONO_DEGREE = prove
 (`!g h v. mono g h /\ v < LENGTH (faceListAt g) ==> degree g v <= degree h v /\ except g v <= except h v`,
  REWRITE_TAC[mono; degree; except; facesAt; FILTER_AND] THEN REPEAT GEN_TAC THEN STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `v:num`) THEN ASM_REWRITE_TAC[fq] THEN STRIP_TAC THEN
  ASM_REWRITE_TAC[] THEN MATCH_MP_TAC LSUB_LENGTH THEN MATCH_MP_TAC LSUB_FILTER THEN
  ASM_REWRITE_TAC[]);;

let FACESAT_FINAL = prove
 (`!g h v. mono g h /\ v < LENGTH (faceListAt g) /\ ALL SND (facesAt g v) ==> facesAt h v = facesAt g v`,
  REWRITE_TAC[mono; facesAt] THEN REPEAT STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `v:num`) THEN ASM_REWRITE_TAC[fq] THEN SIMP_TAC[]);;

let VTYPE_EQ = prove
 (`!g h v. facesAt h v = facesAt g v
           ==> tri h v = tri g v /\ quad h v = quad g v /\ except h v = except g v /\
               vertextype h v = vertextype g v /\ degree h v = degree g v`,
  SIMP_TAC[tri; quad; except; vertextype; degree]);;

(* notame: more than 15 vertices, or a degree above the bound *)
let NOTAME_SOUND = prove
 (`!g h. mono g h /\ tame h
         ==> countVertices g <= 15 /\
             (!v. v < countVertices g /\ v < LENGTH (faceListAt g)
                  ==> degree g v <= (if except g v = 0 then 7 else 6))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[tame; tame10; tame11b; IN_VERTICES_SET2] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN STRIP_TAC THEN
  FIRST_ASSUM(ASSUME_TAC o MATCH_MP MONO_COUNT) THEN
  CONJ_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
  X_GEN_TAC `v:num` THEN STRIP_TAC THEN
  MP_TAC(SPECL [`g:graph`; `h:graph`; `v:num`] MONO_DEGREE) THEN ASM_REWRITE_TAC[] THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `v:num` o check (is_forall o concl)) THEN
  ANTS_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
  ASM_CASES_TAC `except g v = 0` THEN ASM_REWRITE_TAC[] THEN
  COND_CASES_TAC THEN ASM_ARITH_TAC);;

(* a final vertex of exceptional type and degree 6 keeps its type *)
let TAME12O_SOUND = prove
 (`!g h v. mono g h /\ tame h /\ v < countVertices g /\ v < LENGTH (faceListAt g) /\
           ALL SND (facesAt g v) /\ ~(except g v = 0) /\ degree g v = 6
           ==> vertextype g v = (5,0,1)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[tame; tame12o; IN_VERTICES_SET2] THEN STRIP_TAC THEN
  SUBGOAL_THEN `facesAt h v = facesAt g v` ASSUME_TAC THENL
   [MATCH_MP_TAC FACESAT_FINAL THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  FIRST_ASSUM(STRIP_ASSUME_TAC o MATCH_MP VTYPE_EQ) THEN
  FIRST_ASSUM(ASSUME_TAC o MATCH_MP MONO_COUNT) THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `v:num` o check (is_forall o concl)) THEN
  ASM_REWRITE_TAC[] THEN DISCH_THEN MATCH_MP_TAC THEN ASM_ARITH_TAC);;

(* ---- sums ---- *)

let SUMN_MAP_LE = prove
 (`!l (f:A->num) g. (!x. MEM x l ==> f x <= g x) ==> sumn (MAP f l) <= sumn (MAP g l)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[MAP; sumn; LE_REFL; MEM] THEN REPEAT STRIP_TAC THEN
  MATCH_MP_TAC LE_ADD2 THEN ASM_SIMP_TAC[]);;

let SUMN_FILTER_LE = prove
 (`!l (P:A->bool) w. sumn (MAP w (FILTER P l)) <= sumn (MAP w l)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[FILTER; MAP; sumn; LE_REFL] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THEN REWRITE_TAC[MAP; sumn; LE_ADD_LCANCEL] THEN ASM_REWRITE_TAC[] THEN
  MATCH_MP_TAC LE_TRANS THEN EXISTS_TAC `sumn (MAP (w:A->num) t)` THEN ASM_REWRITE_TAC[LE_ADDR]);;

let SUMN_FILTER_SPLIT = prove
 (`!l (P:A->bool) w. sumn (MAP w l) = sumn (MAP w (FILTER P l)) + sumn (MAP w (FILTER (\x. ~P x) l))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[FILTER; MAP; sumn; ADD_CLAUSES] THEN REPEAT GEN_TAC THEN
  FIRST_X_ASSUM(fun th -> GEN_REWRITE_TAC (LAND_CONV o RAND_CONV) [SPECL [`P:A->bool`; `w:A->num`] th]) THEN
  ASM_CASES_TAC `(P:A->bool) h` THEN ASM_REWRITE_TAC[MAP; sumn] THEN ARITH_TAC);;

let SUMN_FILTER_DISJ = prove
 (`!l (P:A->bool) Q w.
     (!x. ~(P x /\ Q x))
     ==> sumn (MAP w (FILTER (\x. P x \/ Q x) l)) = sumn (MAP w (FILTER P l)) + sumn (MAP w (FILTER Q l))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[FILTER; MAP; sumn; ADD_CLAUSES] THEN REPEAT STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPECL [`P:A->bool`; `Q:A->bool`; `w:A->num`]) THEN ASM_REWRITE_TAC[] THEN
  DISCH_TAC THEN
  ASM_CASES_TAC `(P:A->bool) h` THEN ASM_CASES_TAC `(Q:A->bool) h` THEN ASM_REWRITE_TAC[MAP; sumn] THENL
   [ASM_MESON_TAC[]; ARITH_TAC; ARITH_TAC]);;

let SUMN_FILTER_EQ_GE = prove
 (`!l (a:A) w. MEM a l ==> w a <= sumn (MAP w (FILTER (\x. x = a) l))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[MEM; FILTER] THEN REPEAT GEN_TAC THEN
  ASM_CASES_TAC `h:A = a` THEN ASM_REWRITE_TAC[MAP; sumn; LE_ADD] THEN
  ASM_MESON_TAC[]);;

let uniq = define `(uniq ([]:A list) <=> T) /\ (uniq (CONS (x:A) s) <=> ~MEM x s /\ uniq s)`;;

let UNIQ_SUB_SUM = prove
 (`!s B (w:A->num). uniq s /\ (!x. MEM x s ==> MEM x B)
                    ==> sumn (MAP w s) <= sumn (MAP w (FILTER (\x. MEM x s) B))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[MAP; sumn; LE_0; uniq; MEM] THEN REPEAT STRIP_TAC THEN
  MP_TAC(ISPECL [`B:A list`; `\x:A. x = h`; `\x:A. MEM x t`; `w:A->num`] SUMN_FILTER_DISJ) THEN
  REWRITE_TAC[] THEN ANTS_TAC THENL [ASM_MESON_TAC[]; DISCH_THEN SUBST1_TAC] THEN
  MATCH_MP_TAC LE_ADD2 THEN CONJ_TAC THENL
   [MATCH_MP_TAC SUMN_FILTER_EQ_GE THEN ASM_SIMP_TAC[];
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_SIMP_TAC[]]);;

let SUMN_MAP_FLATTEN = prove
 (`!ls (w:A->num). sumn (MAP w (flatten ls)) = sumn (MAP (\l. sumn (MAP w l)) ls)`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[flatten; MAP; sumn; MAP_APPEND; SUMN_APPEND]);;

(* ---- the lower-bound certificate ---- *)

let crel = new_definition
 `crel g v = if except g v = 0 then facesAt g v else FILTER triangle (facesAt g v)`;;

let cbound = new_definition
 `cbound g v = if except g v = 0 then squanderVertex (tri g v) (quad g v) else excessTCount`;;

let cvok = new_definition
 `cvok g v <=> v < countVertices g /\ v < LENGTH (faceListAt g) /\ ALL SND (facesAt g v) /\
               (except g v = 0 \/ vertextype g v = (5,0,1))`;;

let cert = new_definition
 `cert g vs <=> ALL (cvok g) vs /\ uniq (flatten (MAP (crel g) vs)) /\
                ALL (\f. MEM f (faces g)) (flatten (MAP (crel g) vs))`;;

let lbv = new_definition
 `lbv g vs = sumn (MAP (cbound g) vs) +
             sumn (MAP (\f. squanderFace (LENGTH (FST f)))
                       (FILTER (\f. ~MEM f (flatten (MAP (crel g) vs))) (FILTER SND (faces g))))`;;

let VERTEX_BOUND = prove
 (`!g h w v. mono g h /\ admissible' w h /\ cvok g v ==> cbound g v <= sumn (MAP w (crel g v))`,
  REWRITE_TAC[cvok; admissible'] THEN REPEAT GEN_TAC THEN
  DISCH_THEN(REPEAT_TCL CONJUNCTS_THEN ASSUME_TAC) THEN
  SUBGOAL_THEN `facesAt h v = facesAt g v` ASSUME_TAC THENL
   [MATCH_MP_TAC FACESAT_FINAL THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  FIRST_ASSUM(STRIP_ASSUME_TAC o MATCH_MP VTYPE_EQ) THEN
  SUBGOAL_THEN `v IN vertices_set2 h` ASSUME_TAC THENL
   [REWRITE_TAC[IN_VERTICES_SET2] THEN FIRST_ASSUM(MP_TAC o MATCH_MP MONO_COUNT) THEN ASM_ARITH_TAC;
    ALL_TAC] THEN
  REWRITE_TAC[cbound; crel] THEN ASM_CASES_TAC `except g v = 0` THEN ASM_REWRITE_TAC[] THENL
   [UNDISCH_TAC `admissible2 w h` THEN REWRITE_TAC[admissible2; ETA_AX] THEN
    DISCH_THEN(MP_TAC o SPEC `v:num`) THEN ASM_REWRITE_TAC[];
    SUBGOAL_THEN `vertextype g v = (5,0,1)` ASSUME_TAC THENL [ASM_MESON_TAC[]; ALL_TAC] THEN
    UNDISCH_TAC `admissible3 w h` THEN REWRITE_TAC[admissible3; ETA_AX; GE] THEN
    DISCH_THEN(MP_TAC o SPEC `v:num`) THEN ASM_REWRITE_TAC[]]);;

let MEM_CREL = prove
 (`!g v f. MEM f (crel g v) ==> MEM f (facesAt g v)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[crel] THEN COND_CASES_TAC THEN SIMP_TAC[MEM_FILTER]);;

let CERT_SOUND = prove
 (`!g h w vs. mono g h /\ admissible' w h /\ cert g vs ==> lbv g vs <= sumn (MAP w (faces h))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[cert; lbv] THEN
  ABBREV_TAC `aa = flatten (MAP (crel g) vs)` THEN
  ABBREV_TAC `ff = FILTER SND (faces g)` THEN STRIP_TAC THEN
  MATCH_MP_TAC LE_TRANS THEN EXISTS_TAC `sumn (MAP (w:num list#bool->num) ff)` THEN CONJ_TAC THENL
   [ALL_TAC;
    MATCH_MP_TAC LE_TRANS THEN EXISTS_TAC `sumn (MAP (w:num list#bool->num) (FILTER SND (faces h)))` THEN
    REWRITE_TAC[SUMN_FILTER_LE] THEN EXPAND_TAC "ff" THEN
    UNDISCH_TAC `mono g h` THEN SIMP_TAC[mono; lsub]] THEN
  SUBST1_TAC(ISPECL [`ff:(num list#bool)list`; `\x:num list#bool. MEM x aa`; `w:num list#bool->num`]
     SUMN_FILTER_SPLIT) THEN
  REWRITE_TAC[] THEN MATCH_MP_TAC LE_ADD2 THEN CONJ_TAC THENL
   [MATCH_MP_TAC LE_TRANS THEN EXISTS_TAC `sumn (MAP (w:num list#bool->num) aa)` THEN CONJ_TAC THENL
     [EXPAND_TAC "aa" THEN REWRITE_TAC[SUMN_MAP_FLATTEN; GSYM MAP_o] THEN
      MATCH_MP_TAC SUMN_MAP_LE THEN REWRITE_TAC[o_THM] THEN REPEAT STRIP_TAC THEN
      MATCH_MP_TAC VERTEX_BOUND THEN EXISTS_TAC `h:graph` THEN ASM_REWRITE_TAC[] THEN
      ASM_MESON_TAC[ALL_MEM];
      MATCH_MP_TAC UNIQ_SUB_SUM THEN ASM_REWRITE_TAC[] THEN X_GEN_TAC `f:num list#bool` THEN
      DISCH_TAC THEN EXPAND_TAC "ff" THEN REWRITE_TAC[MEM_FILTER] THEN CONJ_TAC THENL
       [UNDISCH_TAC `MEM (f:num list#bool) aa` THEN EXPAND_TAC "aa" THEN
        REWRITE_TAC[MEM_FLATTEN; MEM_MAP] THEN STRIP_TAC THEN
        SUBGOAL_THEN `cvok g x` MP_TAC THENL [ASM_MESON_TAC[ALL_MEM]; ALL_TAC] THEN
        REWRITE_TAC[cvok; GSYM ALL_MEM] THEN ASM_MESON_TAC[MEM_CREL];
        ASM_MESON_TAC[ALL_MEM]]];
    MATCH_MP_TAC SUMN_MAP_LE THEN X_GEN_TAC `f:num list#bool` THEN REWRITE_TAC[MEM_FILTER] THEN
    STRIP_TAC THEN
    UNDISCH_TAC `admissible' w h` THEN REWRITE_TAC[admissible'; admissible1; FACES; IN_SET_OF_LIST] THEN
    DISCH_THEN(MATCH_MP_TAC o CONJUNCT1) THEN
    SUBGOAL_THEN `MEM (f:num list#bool) (FILTER SND (faces h))` MP_TAC THENL
     [MATCH_MP_TAC LSUB_MEM THEN EXISTS_TAC `ff:(num list#bool)list` THEN ASM_REWRITE_TAC[] THEN
      EXPAND_TAC "ff" THEN UNDISCH_TAC `mono g h` THEN SIMP_TAC[mono];
      SIMP_TAC[MEM_FILTER]]]);;

(* the squander bound: a node whose certified bound reaches the target has no final tame descendant *)
let LB_SOUND = prove
 (`!g h vs. mono g h /\ tame h /\ cert g vs ==> lbv g vs < squanderTarget`,
  REWRITE_TAC[tame; tame13a; ETA_AX] THEN REPEAT STRIP_TAC THEN
  MATCH_MP_TAC LET_TRANS THEN EXISTS_TAC `sumn (MAP (w:num list#bool->num) (faces h))` THEN
  ASM_REWRITE_TAC[] THEN MATCH_MP_TAC CERT_SOUND THEN ASM_REWRITE_TAC[]);;

(* the three pruning theorems over the generation relation itself *)
let PRUNE_THM = prove
 (`!p g h. RTC (\x y. MEM y (next_plane p x)) g h /\ tame h
           ==> countVertices g <= 15 /\
               (!v. v < countVertices g /\ v < LENGTH (faceListAt g)
                    ==> degree g v <= (if except g v = 0 then 7 else 6)) /\
               (!v. v < countVertices g /\ v < LENGTH (faceListAt g) /\ ALL SND (facesAt g v) /\
                    ~(except g v = 0) /\ degree g v = 6 ==> vertextype g v = (5,0,1)) /\
               (!vs. cert g vs ==> lbv g vs < squanderTarget)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN FIRST_ASSUM(ASSUME_TAC o MATCH_MP RTC_MONO) THEN
  REWRITE_TAC[CONJ_ASSOC] THEN REPEAT CONJ_TAC THENL
   [ASM_MESON_TAC[NOTAME_SOUND]; ASM_MESON_TAC[NOTAME_SOUND];
    REPEAT STRIP_TAC THEN MATCH_MP_TAC TAME12O_SOUND THEN EXISTS_TAC `h:graph` THEN ASM_REWRITE_TAC[];
    REPEAT STRIP_TAC THEN MATCH_MP_TAC LB_SOUND THEN EXISTS_TAC `h:graph` THEN ASM_REWRITE_TAC[]]);;

print_endline "MONO3_LOADED";;
