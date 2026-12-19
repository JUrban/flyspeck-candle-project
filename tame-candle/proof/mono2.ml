(* Monotonicity of one generation step, part 2: graphs.  mono g g' holds for every next_plane step and needs no
   structural invariant of g. *)

let LSUB_MEM = prove
 (`!a b (x:A). lsub a b /\ MEM x a ==> MEM x b`,
  REWRITE_TAC[lsub] THEN REPEAT STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `\y:A. if y = x then 1 else 0`) THEN
  ONCE_REWRITE_TAC[TAUT `(p ==> q) <=> (~q ==> ~p)`] THEN
  REWRITE_TAC[GSYM SUMN_MAP_IND] THEN DISCH_TAC THEN ASM_REWRITE_TAC[LE] THEN
  ASM_REWRITE_TAC[SUMN_MAP_IND]);;

let fqs = new_definition
 `fqs (Fs:((A#bool)list)list) Fs' <=>
     LENGTH Fs' = LENGTH Fs /\ (!v. v < LENGTH Fs ==> fq (EL v Fs) (EL v Fs'))`;;

let FQS_TRANS = prove
 (`!a b c:((A#bool)list)list. fqs a b /\ fqs b c ==> fqs a c`,
  REWRITE_TAC[fqs] THEN REPEAT STRIP_TAC THENL
   [ASM_MESON_TAC[]; MATCH_MP_TAC FQ_TRANS THEN EXISTS_TAC `EL v (b:((A#bool)list)list)` THEN ASM_MESON_TAC[]]);;

let FQS_RFA = prove
 (`!ns (x:(A)list#bool) y ys Fs. ~SND x ==> fqs Fs (replacefacesAt ns x (CONS y ys) Fs)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[fqs] THEN MATCH_MP_TAC FQ_REPLACEFACESAT THEN
  ASM_REWRITE_TAC[LENGTH] THEN ARITH_TAC);;

let mono = new_definition
 `mono (g:graph) (g':graph) <=>
     countVertices g <= countVertices g' /\
     LENGTH (faceListAt g) <= LENGTH (faceListAt g') /\
     lsub (FILTER SND (faces g)) (FILTER SND (faces g')) /\
     (!v. v < LENGTH (faceListAt g) ==> fq (EL v (faceListAt g)) (EL v (faceListAt g')))`;;

let MONO_REFL = prove
 (`!g. mono g g`,
  REWRITE_TAC[mono; LE_REFL; LSUB_REFL; FQ_REFL]);;

let MONO_TRANS = prove
 (`!a b c. mono a b /\ mono b c ==> mono a c`,
  REWRITE_TAC[mono] THEN REPEAT STRIP_TAC THENL
   [ASM_MESON_TAC[LE_TRANS]; ASM_MESON_TAC[LE_TRANS]; ASM_MESON_TAC[LSUB_TRANS];
    MATCH_MP_TAC FQ_TRANS THEN EXISTS_TAC `EL v (faceListAt b)` THEN
    ASM_MESON_TAC[LTE_TRANS]]);;

let TRIPLE_SURJ = prove
 (`!t:A#B#C. ?a b c. t = (a,b,c)`,
  MESON_TAC[PAIR_SURJECTIVE]);;

let SPLITFACE_PROPS = prove
 (`!g ram1 ram2 oldF newVs f1 f2 g'.
     splitFace g ram1 ram2 oldF newVs = (f1,f2,g') ==> ~SND f2 /\ (~SND oldF ==> mono g g')`,
  REPEAT GEN_TAC THEN REWRITE_TAC[splitFace; split_face; FACE] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[PAIR_EQ] THEN
  DISCH_THEN(CONJUNCTS_THEN2 (SUBST1_TAC o SYM) (CONJUNCTS_THEN2 (SUBST1_TAC o SYM) (SUBST1_TAC o SYM))) THEN
  REWRITE_TAC[] THEN DISCH_TAC THEN REWRITE_TAC[mono; G_SEL; LE_ADD] THEN
  ABBREV_TAC `F1 = (APPEND (REVERSE newVs) (APPEND [ram1] (APPEND (betwn (FST (oldF:num list#bool)) ram1 ram2) [ram2])),F)` THEN
  ABBREV_TAC `F2 = (APPEND (APPEND [ram2] (APPEND (betwn (FST (oldF:num list#bool)) ram2 ram1) [ram1])) newVs,F)` THEN
  SUBGOAL_THEN `~SND (F1:num list#bool) /\ ~SND (F2:num list#bool)` STRIP_ASSUME_TAC THENL
   [EXPAND_TAC "F1" THEN EXPAND_TAC "F2" THEN REWRITE_TAC[]; ALL_TAC] THEN
  SUBGOAL_THEN
   `fqs (faceListAt g)
        (replacefacesAt [ram2] oldF [F1; F2]
          (replacefacesAt [ram1] oldF [F2; F1]
            (replacefacesAt (betwn (FST oldF) ram2 ram1) oldF [F2]
              (replacefacesAt (betwn (FST oldF) ram1 ram2) oldF [F1] (faceListAt g)))))`
   MP_TAC THENL
   [ASM_MESON_TAC[FQS_RFA; FQS_TRANS]; ALL_TAC] THEN
  REWRITE_TAC[fqs] THEN STRIP_TAC THEN
  ASM_REWRITE_TAC[LENGTH_APPEND; LE_ADD; FILTER_APPEND; FILTER; APPEND_NIL] THEN
  ASM_SIMP_TAC[EL_APPEND] THEN
  MP_TAC(ISPECL [`faces g`; `oldF:num list#bool`; `[F2:num list#bool]`; `SND:num list#bool->bool`]
     FILTER_REPLACE_SAME) THEN
  ASM_REWRITE_TAC[ALL] THEN DISCH_THEN(fun th -> REWRITE_TAC[th; LSUB_REFL]));;

let MAKEFACEFINAL_MONO = prove
 (`!f g. ~SND f ==> mono g (makeFaceFinal f g)`,
  REPEAT STRIP_TAC THEN
  REWRITE_TAC[makeFaceFinal; makeFaceFinalFaceList; mono; G_SEL; LE_REFL; LENGTH_MAP] THEN
  CONJ_TAC THENL
   [MATCH_MP_TAC LSUB_FILTER_REPLACE THEN ASM_REWRITE_TAC[];
    REPEAT STRIP_TAC THEN ASM_SIMP_TAC[EL_MAP] THEN MATCH_MP_TAC FQ_REPLACE THEN
    ASM_REWRITE_TAC[LENGTH] THEN ARITH_TAC]);;

let SUBDIVFACE0_MONO = prove
 (`!vos g f u n. ~SND f ==> mono g (subdivFace0 g f u n vos)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[subdivFace0] THENL
   [SIMP_TAC[MAKEFACEFINAL_MONO]; ALL_TAC] THEN
  REPEAT STRIP_TAC THEN COND_CASES_TAC THENL [ASM_SIMP_TAC[]; ALL_TAC] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN COND_CASES_TAC THENL [ASM_SIMP_TAC[]; ALL_TAC] THEN
  W(fun (asl,w) ->
      let tm = find_term (fun t -> can (term_match [] `splitFace g a b f ws`) t) w in
      STRIP_ASSUME_TAC(ISPEC tm TRIPLE_SURJ)) THEN
  ASM_REWRITE_TAC[] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  FIRST_X_ASSUM(MP_TAC o MATCH_MP SPLITFACE_PROPS) THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
  MATCH_MP_TAC MONO_TRANS THEN EXISTS_TAC `c:graph` THEN ASM_SIMP_TAC[]);;

let MEM_FLATTEN = prove
 (`!ls (x:A). MEM x (flatten ls) <=> ?l. MEM l ls /\ MEM x l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[flatten; MEM; MEM_APPEND] THEN MESON_TAC[]);;

let MEM_MINIMAL_EL = prove
 (`!l (m:A->num). ~(l = []) ==> MEM (minimal_el m l) l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[minimal_el; NOT_CONS_NIL; MEM] THEN GEN_TAC THEN
  COND_CASES_TAC THEN REWRITE_TAC[] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  COND_CASES_TAC THEN ASM_SIMP_TAC[]);;

let NEXT_PLANE_MONO = prove
 (`!p g g'. MEM g' (next_plane p g) ==> mono g g'`,
  REPEAT GEN_TAC THEN REWRITE_TAC[next_plane] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  COND_CASES_TAC THEN REWRITE_TAC[MEM; MEM_FLATTEN; MEM_MAP; generatePolygon] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN STRIP_TAC THEN
  UNDISCH_TAC `MEM (g':graph) l` THEN ASM_REWRITE_TAC[MEM_MAP] THEN STRIP_TAC THEN
  ASM_REWRITE_TAC[subdivFace] THEN MATCH_MP_TAC SUBDIVFACE0_MONO THEN
  MP_TAC(ISPECL [`nonFinals g`; `LENGTH o (FST:num list # bool -> num list)`] MEM_MINIMAL_EL) THEN
  ASM_REWRITE_TAC[minimalFace] THEN SIMP_TAC[nonFinals; MEM_FILTER]);;

let RTC_MONO = prove
 (`!p g h. RTC (\x y. MEM y (next_plane p x)) g h ==> mono g h`,
  GEN_TAC THEN MATCH_MP_TAC RTC_INDUCT THEN REWRITE_TAC[MONO_REFL; NEXT_PLANE_MONO] THEN
  MESON_TAC[MONO_TRANS]);;

print_endline "MONO2_LOADED";;
