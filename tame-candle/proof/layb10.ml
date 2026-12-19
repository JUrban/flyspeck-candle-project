(* Layer B, part 10: the table.  x_tabms l cnt (computed by Kernel.compute) gives tabprop. *)

let SPLIT_FACE_SND2 = prove
 (`!f u v ws. SND (split_face f u v ws) = (APPEND [v] (APPEND (betwn (FST f) v u) (APPEND [u] ws)),F)`,
  REWRITE_TAC[FORALL_PAIR_THM; SPLIT_FACE_SND]);;

let X_SDF = prove
 (`!vos f c u n. ~(FST f = []) ==> x_sdf vos f c u (upt c (c + n)) = sdf f c u n vos`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_sdf; sdf] THEN REPEAT GEN_TAC THEN
  STRUCT_CASES_TAC(ISPEC `h:num option` (cases "option")) THEN
  REWRITE_TAC[option_DISTINCT; GSYM option_DISTINCT; THE_SOME] THEN DISCH_TAC THENL
   [REWRITE_TAC[X_ISNONE; X_APPN; X_LENN; LENGTH_UPT; GSYM UPT_SNOC] THEN
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  REWRITE_TAC[X_ISNONE; x_getv; X_ISNILN; UPT_NIL] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN ASM_SIMP_TAC[X_NEXTV] THEN
  COND_CASES_TAC THENL
   [FIRST_X_ASSUM(MP_TAC o SPECL [`f:num list#bool`; `c:num`; `a:num`; `0`]) THEN
    ASM_REWRITE_TAC[ADD_CLAUSES; upt; SUB_REFL; iota];
    ALL_TAC] THEN
  REWRITE_TAC[X_APPN; X_BETWEEN; X_LENN; LENGTH_UPT; SPLIT_FACE_SND2; APPEND] THEN
  FIRST_X_ASSUM(MP_TAC o SPECL
    [`(CONS (a:num) (APPEND (betwn (FST (f:num list#bool)) a u) (CONS u (upt c (c + n)))),F)`;
     `c + n:num`; `a:num`; `0`]) THEN
  REWRITE_TAC[NOT_CONS_NIL; ADD_CLAUSES; upt; SUB_REFL; iota; ADD_SUB2]);;

let X_SDFFACE = prove
 (`!vos f c. ~(vos = []) /\ ~(HD vos = NONE) /\ ~(FST f = [])
             ==> x_sdfface vos f c = sdf f c (the (HD vos)) 0 (TL vos)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[NOT_CONS_NIL; HD; TL; x_sdfface] THEN REPEAT GEN_TAC THEN
  STRUCT_CASES_TAC(ISPEC `h:num option` (cases "option")) THEN
  REWRITE_TAC[option_DISTINCT; GSYM option_DISTINCT; THE_SOME; x_getv] THEN DISCH_TAC THEN
  MP_TAC(SPECL [`t:(num option)list`; `f:num list#bool`; `c:num`; `a:num`; `0`] X_SDF) THEN
  ASM_REWRITE_TAC[ADD_CLAUSES; upt; SUB_REFL; iota]);;

let X_TABPAT = prove
 (`!en f c v i.
      ~(FST f = []) /\ ALL (\is. ~(is = []) /\ ALL (\k. k < LENGTH (FST f)) is) en /\
      x_tabpat en f c (x_orbit (FST f) f v) i
      ==> !is. MEM is en
               ==> LENGTH (FST (sdf f c (the (HD (indexToVertexList f v is))) 0
                                    (TL (indexToVertexList f v is)))) = i`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[MEM; ALL; x_tabpat] THEN REPEAT GEN_TAC THEN STRIP_TAC THEN
  GEN_TAC THEN STRIP_TAC THENL
   [FIRST_X_ASSUM SUBST_ALL_TAC THEN
    UNDISCH_TAC `x_lenn (FST (x_sdfface (x_ivl h (x_orbit (FST f) f v)) f c)) = i` THEN
    ASM_SIMP_TAC[X_IVL; X_LENN] THEN
    MP_TAC(SPECL [`h:num list`; `f:num list#bool`; `v:num`] IVL_HEAD) THEN ASM_REWRITE_TAC[] THEN
    STRIP_TAC THEN ASM_SIMP_TAC[X_SDFFACE];
    FIRST_X_ASSUM(MP_TAC o SPECL [`f:num list#bool`; `c:num`; `v:num`; `i:num`]) THEN
    ASM_REWRITE_TAC[] THEN DISCH_THEN MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]);;

let X_TABSIZE = prove
 (`!i vs v is.
      3 <= i /\ i <= 6 /\ ~(vs = []) /\
      x_tabsize i (vs,F) (LENGTH vs) (x_orbit vs (vs,F) v) (iota 0 (SUC (LENGTH vs - 2))) (LENGTH vs - 1) /\
      MEM is (enumerator i (LENGTH vs))
      ==> LENGTH (FST (sdf (vs,F) (LENGTH vs) (the (HD (indexToVertexList (vs,F) v is))) 0
                           (TL (indexToVertexList (vs,F) v is)))) = i`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_tabsize; X_ENOK] THEN STRIP_TAC THEN
  MP_TAC(SPECL [`enumerator i (LENGTH (vs:num list))`; `(vs:num list,F)`; `LENGTH (vs:num list)`; `v:num`; `i:num`]
     X_TABPAT) THEN
  REWRITE_TAC[] THEN ANTS_TAC THENL
   [ASM_REWRITE_TAC[GSYM AND_ALL; ENUM_NONEMPTY] THEN
    MP_TAC(SPECL [`i:num`; `LENGTH (vs:num list)`] X_ENUM) THEN ASM_REWRITE_TAC[] THEN
    DISCH_THEN(SUBST_ALL_TAC o SYM) THEN ASM_REWRITE_TAC[];
    DISCH_THEN MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]);;

let X_TABV = prove
 (`!vs v i is.
      ~(vs = []) /\ x_tabv vs v /\ 3 <= i /\ i <= 6 /\ MEM is (enumerator i (LENGTH vs))
      ==> LENGTH (FST (sdf (vs,F) (LENGTH vs) (the (HD (indexToVertexList (vs,F) v is))) 0
                           (TL (indexToVertexList (vs,F) v is)))) = i`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_tabv] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[X_LENN; X_IOTAL; LENGTH; LENGTH_X_TLN; ARITH_RULE `SUC (n - 1 - 1) = SUC (n - 2)`] THEN
  STRIP_TAC THEN MATCH_MP_TAC X_TABSIZE THEN ASM_REWRITE_TAC[] THEN
  SUBGOAL_THEN `i = 3 \/ i = 4 \/ i = 5 \/ i = 6` MP_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
  STRIP_TAC THEN ASM_REWRITE_TAC[]);;

let X_TABVS = prove
 (`!l vs. x_tabvs l vs ==> !v. MEM v l ==> x_tabv vs v`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_tabvs; MEM] THEN REPEAT STRIP_TAC THENL
   [ASM_REWRITE_TAC[]; ASM_MESON_TAC[]]);;

let X_TABMS = prove
 (`!l cnt. x_tabms l cnt
           ==> !k. k < LENGTH l ==> x_tabvs (iota 0 (LENGTH cnt + k)) (iota 0 (LENGTH cnt + k))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_tabms; LENGTH; CONJUNCT1 LT; X_IOTAL] THEN REPEAT GEN_TAC THEN
  STRIP_TAC THEN GEN_TAC THEN STRUCT_CASES_TAC(SPEC `k:num` num_CASES) THEN
  ASM_REWRITE_TAC[ADD_CLAUSES; LT_SUC] THEN DISCH_TAC THEN
  FIRST_X_ASSUM(fun th -> FIRST_X_ASSUM(MP_TAC o MATCH_MP th)) THEN
  DISCH_THEN(MP_TAC o SPEC `n:num`) THEN ASM_REWRITE_TAC[LENGTH; ADD_CLAUSES]);;

let EN_BOOL_TRUE = prove
 (`!b. en_bool b = Cexp_num 1 <=> b`,
  GEN_TAC THEN REWRITE_TAC[en_bool; CV_INJ] THEN BOOL_CASES_TAC `b:bool` THEN REWRITE_TAC[ARITH]);;

(* faces of 3 .. 2 + LENGTH l vertices *)
let TABPROP_FROM_RUN = prove
 (`!l. x_tabms l [0;0;0] ==> tabprop (LENGTH l + 2)`,
  GEN_TAC THEN DISCH_THEN(ASSUME_TAC o MATCH_MP X_TABMS) THEN REWRITE_TAC[tabprop] THEN
  REPEAT STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `m - 3`) THEN
  ANTS_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
  REWRITE_TAC[LENGTH] THEN
  SUBGOAL_THEN `SUC (SUC (SUC 0)) + m - 3 = m` SUBST1_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
  DISCH_THEN(MP_TAC o SPEC `pv:num` o MATCH_MP X_TABVS) THEN
  ASM_REWRITE_TAC[MEM_IOTA; ADD_CLAUSES; LE_0] THEN DISCH_TAC THEN
  MP_TAC(SPECL [`iota 0 m`; `pv:num`; `i:num`; `is:num list`] X_TABV) THEN
  ASM_REWRITE_TAC[LENGTH_IOTA; IOTA_NIL] THEN DISCH_THEN MATCH_MP_TAC THEN ASM_ARITH_TAC);;

print_endline "LAYB10_LOADED";;
