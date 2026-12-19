(* Coverage skeleton: covered G p g = every final tame graph reachable from g satisfies G (G = "is in the archive up to
   isomorphism").  Rules: final node, step to all children, pruned node, skipped polygon size; and the reduction of
   the classification statement to covered G p (Seed p) for p <= 3. *)

let RTC_STUCK = prove
 (`!R. !a b:A. RTC R a b ==> (!y. ~R a y) ==> b = a`,
  GEN_TAC THEN MATCH_MP_TAC RTC_INDUCT THEN MESON_TAC[]);;

let RTC_CASES_L = prove
 (`!R (a:A) b. RTC R a b ==> a = b \/ ?c. R a c /\ RTC R c b`,
  GEN_TAC THEN
  SUBGOAL_THEN `!a b:A. RTC R a b ==> RTC R a b /\ (a = b \/ ?c. R a c /\ RTC R c b)`
   (fun th -> MESON_TAC[th]) THEN
  MATCH_MP_TAC RTC_INDUCT THEN MESON_TAC[RTC_RULES]);;

let covered = new_definition
 `covered (G:graph->bool) p g <=>
    !h. RTC (\x y. MEM y (next_plane p x)) g h /\ finalGraph h /\ tame h ==> G h`;;

let NEXT_PLANE_FINAL = prove
 (`!p g. finalGraph g ==> next_plane p g = []`,
  REWRITE_TAC[finalGraph; next_plane] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN SIMP_TAC[]);;

let COV_FINAL = prove
 (`!G p g. finalGraph g /\ (tame g ==> G g) ==> covered G p g`,
  REWRITE_TAC[covered] THEN REPEAT STRIP_TAC THEN
  SUBGOAL_THEN `h:graph = g` (fun th -> ASM_MESON_TAC[th]) THEN
  FIRST_X_ASSUM(MATCH_MP_TAC o MATCH_MP RTC_STUCK o check (fun th -> can (find_term (fun t -> t = `RTC:(graph->graph->bool)->graph->graph->bool`)) (concl th))) THEN
  ASM_SIMP_TAC[NEXT_PLANE_FINAL; MEM]);;

let COV_STEP = prove
 (`!G p g. ~finalGraph g /\ (!g'. MEM g' (next_plane p g) ==> covered G p g') ==> covered G p g`,
  REWRITE_TAC[covered] THEN REPEAT STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o MATCH_MP RTC_CASES_L o check (fun th -> can (find_term (fun t -> t = `RTC:(graph->graph->bool)->graph->graph->bool`)) (concl th))) THEN
  REWRITE_TAC[] THEN ASM_MESON_TAC[]);;

let COV_PRUNE = prove
 (`!G p g.
     (~(countVertices g <= 15) \/
      (?v. v < countVertices g /\ v < LENGTH (faceListAt g) /\
           ~(degree g v <= (if except g v = 0 then 7 else 6))) \/
      (?v. v < countVertices g /\ v < LENGTH (faceListAt g) /\ ALL SND (facesAt g v) /\
           ~(except g v = 0) /\ degree g v = 6 /\ ~(vertextype g v = (5,0,1))) \/
      (?vs. cert g vs /\ squanderTarget <= lbv g vs))
     ==> covered G p g`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[covered] THEN X_GEN_TAC `h:graph` THEN STRIP_TAC THEN
  MP_TAC(SPECL [`p:num`; `g:graph`; `h:graph`] PRUNE_THM) THEN ASM_REWRITE_TAC[] THEN
  ASM_MESON_TAC[NOT_LT]);;

(* ---- p >= 4: the final face of the seed persists and is too long ---- *)

let LENGTH_IOTA = prove
 (`!n m. LENGTH (iota m n) = n`,
  INDUCT_TAC THEN ASM_REWRITE_TAC[iota; LENGTH]);;

let SEED_FACES = prove
 (`!p. FILTER SND (faces (Seed p)) = [(upt 0 (p + 3),T)]`,
  GEN_TAC THEN REWRITE_TAC[seed_def; graphl; maxGon] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[G_SEL; FILTER]);;

let SEED_BIG = prove
 (`!p h. 3 < p /\ RTC (\x y. MEM y (next_plane p x)) (Seed p) h ==> ~tame h`,
  REPEAT STRIP_TAC THEN FIRST_ASSUM(MP_TAC o MATCH_MP RTC_MONO) THEN
  REWRITE_TAC[mono; SEED_FACES] THEN STRIP_TAC THEN
  SUBGOAL_THEN `MEM (upt 0 (p + 3),T) (FILTER SND (faces h))` MP_TAC THENL
   [MATCH_MP_TAC LSUB_MEM THEN EXISTS_TAC `[(upt 0 (p + 3),T)]` THEN ASM_REWRITE_TAC[MEM]; ALL_TAC] THEN
  REWRITE_TAC[MEM_FILTER] THEN STRIP_TAC THEN UNDISCH_TAC `tame h` THEN
  REWRITE_TAC[tame; tame9a; FACES; IN_SET_OF_LIST] THEN
  DISCH_THEN(MP_TAC o SPEC `(upt 0 (p + 3),T)` o CONJUNCT1) THEN
  ASM_REWRITE_TAC[upt; LENGTH_IOTA] THEN ASM_ARITH_TAC);;

(* the classification statement from the four coverage theorems *)
let MAIN_REDUCTION = prove
 (`!G. (!p. p <= 3 ==> covered G p (Seed p)) ==> !g. g IN PlaneGraphs /\ tame g ==> G g`,
  GEN_TAC THEN DISCH_TAC THEN GEN_TAC THEN
  REWRITE_TAC[planeGraphs_def; IN_UNIONS; IN_IMAGE; IN_UNIV] THEN STRIP_TAC THEN
  UNDISCH_TAC `(g:graph) IN t` THEN ASM_REWRITE_TAC[planeGraphsP_def; IN_ELIM_THM] THEN
  REWRITE_TAC[RTranCl; IN; UNCURRY_DEF] THEN STRIP_TAC THEN
  ASM_CASES_TAC `x <= 3` THENL
   [FIRST_X_ASSUM(MP_TAC o SPEC `x:num`) THEN ASM_REWRITE_TAC[covered] THEN
    DISCH_THEN MATCH_MP_TAC THEN ASM_REWRITE_TAC[];
    MP_TAC(SPECL [`x:num`; `g:graph`] SEED_BIG) THEN ASM_REWRITE_TAC[GSYM NOT_LE]]);;

(* ---- the squander bound with one more final face (the polygon-size test) ---- *)

let CERT_CORE = prove
 (`!g h w vs. mono g h /\ admissible' w h /\ cert g vs
              ==> lbv g vs <= sumn (MAP w (FILTER SND (faces g)))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[cert; lbv] THEN
  ABBREV_TAC `aa = flatten (MAP (crel g) vs)` THEN
  ABBREV_TAC `ff = FILTER SND (faces g)` THEN STRIP_TAC THEN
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

let LB_SOUND2 = prove
 (`!g h vs fn. mono g h /\ tame h /\ cert g vs /\
               lsub (CONS fn (FILTER SND (faces g))) (FILTER SND (faces h))
               ==> lbv g vs + squanderFace (LENGTH (FST fn)) < squanderTarget`,
  REWRITE_TAC[tame; tame13a; ETA_AX] THEN REPEAT STRIP_TAC THEN
  MP_TAC(SPECL [`g:graph`; `h:graph`; `w:num list#bool->num`; `vs:num list`] CERT_CORE) THEN
  ASM_REWRITE_TAC[] THEN
  MP_TAC(ISPECL [`faces h`; `SND:num list#bool->bool`; `w:num list#bool->num`] SUMN_FILTER_LE) THEN
  UNDISCH_TAC `lsub (CONS (fn:num list#bool) (FILTER SND (faces g))) (FILTER SND (faces h))` THEN
  DISCH_THEN(fun th -> MP_TAC(SPEC `w:num list#bool->num` (REWRITE_RULE[lsub] th)) THEN
                       MP_TAC(MATCH_MP LSUB_MEM (CONJ th (prove(`MEM (fn:num list#bool) (CONS fn (FILTER SND (faces g)))`, REWRITE_TAC[MEM]))))) THEN
  REWRITE_TAC[MEM_FILTER; MAP; sumn] THEN STRIP_TAC THEN
  UNDISCH_TAC `admissible' w h` THEN REWRITE_TAC[admissible'; admissible1; FACES; IN_SET_OF_LIST] THEN
  DISCH_THEN(MP_TAC o SPEC `fn:num list#bool` o CONJUNCT1) THEN ASM_REWRITE_TAC[] THEN
  ASM_ARITH_TAC);;

(* ---- the final face of a child: a recursion on the face alone ---- *)

let sdf = new_recursive_definition list_RECURSION
  `sdf (f:num list#bool) (c:num) (u:num) (n:num) [] = f /\
   sdf f c u n (vo :: vos) =
      if (vo = NONE) then sdf f c u (SUC n) vos else
        (let v = the vo in
           if (nextVertex f u = v /\ n = 0) then sdf f c v 0 vos
           else sdf (SND (split_face f u v (upt c (c + n)))) (c + n) v 0 vos)`;;

let SETFINAL = prove
 (`!f. SND (setFinal f) /\ FST (setFinal f) = FST f`,
  REWRITE_TAC[FORALL_PAIR_THM; setFinal]);;

let MEM_REPLACE_NEW = prove
 (`!l (x:A) y. MEM x l ==> MEM y (replace x [y] l)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[MEM; replace] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[MEM; APPEND] THEN ASM_MESON_TAC[]);;

let REPLACE_GAIN = prove
 (`!l (x:A) y P. MEM x l /\ ~P x /\ P y ==> lsub (CONS y (FILTER P l)) (FILTER P (replace x [y] l))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[MEM; replace] THEN REPEAT GEN_TAC THEN
  ASM_CASES_TAC `h:A = x` THENL
   [ASM_REWRITE_TAC[] THEN STRIP_TAC THEN ASM_REWRITE_TAC[FILTER; APPEND; LSUB_REFL];
    ALL_TAC] THEN
  ASM_REWRITE_TAC[] THEN
  SUBGOAL_THEN `~(x:A = h)` (fun th -> REWRITE_TAC[th]) THENL [ASM_MESON_TAC[]; ALL_TAC] THEN
  STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPECL [`x:A`; `y:A`; `P:A->bool`]) THEN ASM_REWRITE_TAC[] THEN
  REWRITE_TAC[FILTER] THEN COND_CASES_TAC THEN REWRITE_TAC[lsub; MAP; sumn] THEN
  MATCH_MP_TAC MONO_FORALL THEN GEN_TAC THEN ARITH_TAC);;

let SPLITFACE_PROPS2 = prove
 (`!g ram1 ram2 oldF newVs f1 f2 g'.
     splitFace g ram1 ram2 oldF newVs = (f1,f2,g')
     ==> f2 = SND (split_face oldF ram1 ram2 newVs) /\
         countVertices g' = countVertices g + LENGTH newVs /\
         (~SND oldF ==> FILTER SND (faces g') = FILTER SND (faces g)) /\
         (MEM oldF (faces g) ==> MEM f2 (faces g'))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[splitFace; split_face; FACE] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[PAIR_EQ] THEN
  DISCH_THEN(CONJUNCTS_THEN2 (SUBST1_TAC o SYM) (CONJUNCTS_THEN2 (SUBST1_TAC o SYM) (SUBST1_TAC o SYM))) THEN
  REWRITE_TAC[G_SEL; MEM_APPEND] THEN CONJ_TAC THENL
   [DISCH_TAC THEN REWRITE_TAC[FILTER_APPEND; FILTER; APPEND_NIL] THEN
    MATCH_MP_TAC FILTER_REPLACE_SAME THEN ASM_REWRITE_TAC[ALL];
    SIMP_TAC[MEM_REPLACE_NEW]]);;

let SUBDIV_FINAL_FACE = prove
 (`!vos g f u n.
     ~SND f /\ MEM f (faces g)
     ==> lsub (CONS (setFinal (sdf f (countVertices g) u n vos)) (FILTER SND (faces g)))
              (FILTER SND (faces (subdivFace0 g f u n vos)))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[subdivFace0; sdf] THENL
   [REPEAT STRIP_TAC THEN REWRITE_TAC[makeFaceFinal; makeFaceFinalFaceList; G_SEL] THEN
    MATCH_MP_TAC REPLACE_GAIN THEN ASM_REWRITE_TAC[SETFINAL];
    ALL_TAC] THEN
  REPEAT STRIP_TAC THEN COND_CASES_TAC THENL [ASM_SIMP_TAC[]; ALL_TAC] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN COND_CASES_TAC THENL [ASM_SIMP_TAC[]; ALL_TAC] THEN
  W(fun (asl,w) ->
      let tm = find_term (fun t -> can (term_match [] `splitFace g a b f ws`) t) w in
      STRIP_ASSUME_TAC(ISPEC tm TRIPLE_SURJ)) THEN
  ASM_REWRITE_TAC[] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  FIRST_ASSUM(MP_TAC o MATCH_MP SPLITFACE_PROPS2) THEN
  FIRST_X_ASSUM(MP_TAC o MATCH_MP SPLITFACE_PROPS) THEN ASM_REWRITE_TAC[] THEN
  REWRITE_TAC[upt; LENGTH_IOTA; ADD_SUB2] THEN REPEAT STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPECL [`c:graph`; `b:num list#bool`; `the (h:num option)`; `0`]) THEN
  ASM_REWRITE_TAC[] THEN ASM_MESON_TAC[]);;

(* a child whose new final face pushes the certified bound to the target has no final tame descendant *)
let POLY_SKIP = prove
 (`!G p g f vos vs.
     ~SND f /\ MEM f (faces g) /\ cert g vs /\
     squanderTarget <= lbv g vs + squanderFace (LENGTH (FST (sdf f (countVertices g) (the (HD vos)) 0 (TL vos))))
     ==> covered G p (subdivFace g f vos)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[covered] THEN X_GEN_TAC `h:graph` THEN STRIP_TAC THEN
  FIRST_ASSUM(ASSUME_TAC o MATCH_MP RTC_MONO) THEN
  MP_TAC(SPECL [`TL (vos:(num option)list)`; `g:graph`; `f:num list#bool`; `the (HD (vos:(num option)list))`; `0`]
     SUBDIVFACE0_MONO) THEN
  MP_TAC(SPECL [`TL (vos:(num option)list)`; `g:graph`; `f:num list#bool`; `the (HD (vos:(num option)list))`; `0`]
     SUBDIV_FINAL_FACE) THEN
  ASM_REWRITE_TAC[GSYM subdivFace] THEN REPEAT DISCH_TAC THEN
  MP_TAC(SPECL [`g:graph`; `h:graph`; `vs:num list`;
                `setFinal (sdf f (countVertices g) (the (HD (vos:(num option)list))) 0 (TL vos))`] LB_SOUND2) THEN
  REWRITE_TAC[SETFINAL] THEN ANTS_TAC THENL
   [ASM_REWRITE_TAC[] THEN CONJ_TAC THENL
     [ASM_MESON_TAC[MONO_TRANS];
      MATCH_MP_TAC LSUB_TRANS THEN EXISTS_TAC `FILTER SND (faces (subdivFace g f vos))` THEN
      ASM_REWRITE_TAC[] THEN UNDISCH_TAC `mono (subdivFace g f vos) h` THEN SIMP_TAC[mono]];
    ASM_REWRITE_TAC[GSYM NOT_LE]]);;

print_endline "MONO4_LOADED";;
