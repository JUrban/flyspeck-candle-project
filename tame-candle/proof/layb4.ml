(* Layer B, part 4: the pruning tests of the typed program imply the hypotheses of COV_PRUNE / COV_FINAL. *)

let X_CNT3 = prove
 (`!fa. x_cnt3 fa = LENGTH (FILTER (\f. SND f /\ LENGTH (FST f) = 3) fa)`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_cnt3; FILTER; X_LENN; LENGTH] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[LENGTH] THEN ARITH_TAC);;

let X_CNT4 = prove
 (`!fa. x_cnt4 fa = LENGTH (FILTER (\f. SND f /\ LENGTH (FST f) = 4) fa)`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_cnt4; FILTER; X_LENN; LENGTH] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[LENGTH] THEN ARITH_TAC);;

let X_CNT5 = prove
 (`!fa. x_cnt5 fa = LENGTH (FILTER (\f. SND f /\ 5 <= LENGTH (FST f)) fa)`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_cnt5; FILTER; X_LENN; LENGTH] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[LENGTH] THEN ARITH_TAC);;

let X_ALLFINAL = prove
 (`!fa. x_allfinal fa <=> ALL SND fa`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_allfinal; ALL]);;

(* the vertex data of g at v, from the face list fa = facesAt g v *)
let X_VDATA = prove
 (`!g v. x_cnt3 (facesAt g v) = tri g v /\ x_cnt4 (facesAt g v) = quad g v /\
         x_cnt5 (facesAt g v) = except g v /\ x_lenf (facesAt g v) = degree g v`,
  REWRITE_TAC[X_CNT3; X_CNT4; X_CNT5; X_LENF; tri; quad; except; degree]);;

(* a scan over the per-vertex lists with the vertex number *)
let SCAN_LEMMA = prove
 (`!(Q:A->bool) sc.
      (!v n. sc [] v n <=> F) /\ (!h t v n. sc (CONS h t) v n <=> v < n /\ Q h \/ sc t (v + 1) n)
      ==> !l v n. sc l v n ==> ?i. i < LENGTH l /\ v + i < n /\ Q (EL i l)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[] THEN REPEAT GEN_TAC THEN
  STRIP_TAC THENL
   [EXISTS_TAC `0` THEN ASM_REWRITE_TAC[LENGTH; LT_0; ADD_CLAUSES; EL; HD];
    FIRST_X_ASSUM(fun th -> FIRST_X_ASSUM(MP_TAC o MATCH_MP th)) THEN
    DISCH_THEN(X_CHOOSE_THEN `i:num` STRIP_ASSUME_TAC) THEN EXISTS_TAC `SUC i` THEN
    ASM_REWRITE_TAC[LENGTH; LT_SUC; EL; TL] THEN ASM_ARITH_TAC]);;

let X_BADDEG = prove
 (`!g. x_baddeg (faceListAt g) 0 (countVertices g)
       ==> ?v. v < countVertices g /\ v < LENGTH (faceListAt g) /\
               ~(degree g v <= (if except g v = 0 then 7 else 6))`,
  GEN_TAC THEN
  MP_TAC(ISPECL [`\h. ~(x_lenf h <= (if x_cnt5 h = 0 then 7 else 6))`; `x_baddeg`] SCAN_LEMMA) THEN
  REWRITE_TAC[x_baddeg] THEN DISCH_THEN(fun th -> DISCH_THEN(MP_TAC o MATCH_MP th)) THEN
  REWRITE_TAC[ADD_CLAUSES; GSYM facesAt; X_VDATA] THEN MESON_TAC[]);;

let X_BAD12 = prove
 (`!g. x_bad12 (faceListAt g) 0 (countVertices g)
       ==> ?v. v < countVertices g /\ v < LENGTH (faceListAt g) /\ ALL SND (facesAt g v) /\
               ~(except g v = 0) /\ degree g v = 6 /\ ~(vertextype g v = 5,0,1)`,
  GEN_TAC THEN
  MP_TAC(ISPECL [`\h. x_allfinal h /\ ~(x_cnt5 h = 0) /\ x_lenf h = 6 /\
                      ~(x_cnt3 h = 5 /\ x_cnt4 h = 0 /\ x_cnt5 h = 1)`; `x_bad12`] SCAN_LEMMA) THEN
  REWRITE_TAC[x_bad12] THEN DISCH_THEN(fun th -> DISCH_THEN(MP_TAC o MATCH_MP th)) THEN
  REWRITE_TAC[ADD_CLAUSES; GSYM facesAt; X_VDATA; X_ALLFINAL; vertextype; PAIR_EQ] THEN MESON_TAC[]);;

let X_LOWDEG = prove
 (`!g. x_lowdeg (faceListAt g) 0 (countVertices g)
       ==> ?v. v < countVertices g /\ v < LENGTH (faceListAt g) /\ degree g v < 3`,
  GEN_TAC THEN
  MP_TAC(ISPECL [`\h. x_lenf h < 3`; `x_lowdeg`] SCAN_LEMMA) THEN
  REWRITE_TAC[x_lowdeg] THEN DISCH_THEN(fun th -> DISCH_THEN(MP_TAC o MATCH_MP th)) THEN
  REWRITE_TAC[ADD_CLAUSES; GSYM facesAt; X_VDATA] THEN MESON_TAC[]);;

let X_SQFACE = prove
 (`!n. x_sqface n = squanderFace n`,
  REWRITE_TAC[x_sqface; squanderFace; squanderTarget]);;

let X_SQVERTEX = prove
 (`!p q. x_sqvertex p q = squanderVertex p q`,
  REWRITE_TAC[x_sqvertex; squanderVertex; squanderTarget]);;

let X_TRIS = prove
 (`!fa. x_tris fa = FILTER triangle fa`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_tris; FILTER; triangle; X_LENN]);;

let X_CRELF = prove
 (`!g v. x_crelf (facesAt g v) = crel g v`,
  REWRITE_TAC[x_crelf; crel; X_VDATA; X_TRIS]);;

let X_CBOUNDF = prove
 (`!g v. x_cboundf (facesAt g v) = cbound g v`,
  REWRITE_TAC[x_cboundf; cbound; X_VDATA; X_SQVERTEX; excessTCount]);;

let X_CVOKF = prove
 (`!g v. v < countVertices g /\ v < LENGTH (faceListAt g) /\ x_cvokf (facesAt g v) <=> cvok g v`,
  REWRITE_TAC[x_cvokf; cvok; X_VDATA; X_ALLFINAL; vertextype; PAIR_EQ]);;

let X_ALLVOK = prove
 (`!vs g. x_allvok vs (faceListAt g) (countVertices g)
          ==> ALL (cvok g) vs /\ ALL (\v. v < LENGTH (faceListAt g)) vs`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_allvok; ALL; X_LENC] THEN REPEAT GEN_TAC THEN STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `g:graph`) THEN ASM_REWRITE_TAC[] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
  REWRITE_TAC[GSYM X_CVOKF] THEN ASM_REWRITE_TAC[facesAt] THEN ASM_SIMP_TAC[GSYM X_NTHC]);;

let X_RELFACES = prove
 (`!vs g. ALL (\v. v < LENGTH (faceListAt g)) vs
          ==> x_relfaces vs (faceListAt g) = flatten (MAP (crel g) vs)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_relfaces; ALL; MAP; flatten; X_APPF] THEN REPEAT STRIP_TAC THEN
  ASM_SIMP_TAC[X_NTHC; GSYM facesAt; X_CRELF]);;

let X_SUMBOUND = prove
 (`!vs g. ALL (\v. v < LENGTH (faceListAt g)) vs
          ==> x_sumbound vs (faceListAt g) = sumn (MAP (cbound g) vs)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_sumbound; ALL; MAP; sumn] THEN REPEAT STRIP_TAC THEN
  ASM_SIMP_TAC[X_NTHC; GSYM facesAt; X_CBOUNDF]);;

let X_MEMF = prove
 (`!l x. x_memf l x <=> MEM x l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_memf; MEM]);;

let X_UNIQF = prove
 (`!l. x_uniqf l <=> uniq l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_uniqf; uniq; X_MEMF]);;

let X_ALLMEMF = prove
 (`!l fs. x_allmemf l fs <=> ALL (\f. MEM f fs) l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_allmemf; ALL; X_MEMF]);;

let X_RESTSUM = prove
 (`!fs aa. x_restsum fs aa =
           sumn (MAP (\f. squanderFace (LENGTH (FST f))) (FILTER (\f. ~MEM f aa) (FILTER SND fs)))`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_restsum; FILTER; MAP; sumn; X_MEMF; X_SQFACE; X_LENN] THEN
  GEN_TAC THEN ASM_CASES_TAC `SND (h:num list#bool)` THEN ASM_REWRITE_TAC[FILTER] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[MAP; sumn]);;

let X_CERTB = prove
 (`!g vs. x_certb g vs ==> cert g vs /\ ALL (\v. v < LENGTH (faceListAt g)) vs`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_certb; cert; GSYM faceListAt; GSYM countVertices_def; GSYM faces] THEN
  STRIP_TAC THEN FIRST_X_ASSUM(STRIP_ASSUME_TAC o MATCH_MP X_ALLVOK) THEN
  ASM_SIMP_TAC[GSYM X_RELFACES; GSYM X_UNIQF; GSYM X_ALLMEMF]);;

let X_LBVX = prove
 (`!g vs. ALL (\v. v < LENGTH (faceListAt g)) vs ==> x_lbvx g vs = lbv g vs`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[x_lbvx; lbv; GSYM faceListAt; GSYM faces] THEN
  ASM_SIMP_TAC[X_SUMBOUND; X_RELFACES; X_RESTSUM]);;

let X_LBPRUNE = prove
 (`!g. x_lbprune g ==> ?vs. cert g vs /\ squanderTarget <= lbv g vs`,
  GEN_TAC THEN REWRITE_TAC[x_lbprune] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN STRIP_TAC THEN
  EXISTS_TAC `x_choose g` THEN FIRST_X_ASSUM(STRIP_ASSUME_TAC o MATCH_MP X_CERTB) THEN
  ASM_REWRITE_TAC[squanderTarget] THEN ASM_MESON_TAC[X_LBVX]);;

(* a pruned node is covered *)
let X_PRUNED = prove
 (`!G p g. x_pruned g ==> covered G p g`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_pruned; GSYM faceListAt; GSYM countVertices_def] THEN
  DISCH_TAC THEN MATCH_MP_TAC COV_PRUNE THEN
  FIRST_X_ASSUM(REPEAT_TCL DISJ_CASES_THEN ASSUME_TAC) THENL
   [DISJ1_TAC THEN ASM_REWRITE_TAC[NOT_LE];
    DISJ2_TAC THEN DISJ1_TAC THEN ASM_SIMP_TAC[X_BADDEG];
    DISJ2_TAC THEN DISJ2_TAC THEN DISJ1_TAC THEN ASM_SIMP_TAC[X_BAD12];
    DISJ2_TAC THEN DISJ2_TAC THEN DISJ2_TAC THEN ASM_SIMP_TAC[X_LBPRUNE]]);;

(* final graphs *)
let X_FINAL = prove
 (`!g. x_isnilf (x_nonfinals (FST g)) <=> finalGraph g`,
  REWRITE_TAC[X_ISNILF; X_NONFINALS; finalGraph; nonFinals; faces]);;

let NOT_TAME_SMALL = prove
 (`!g. FST (SND g) < 13 \/ x_lowdeg (FST (SND (SND g))) 0 (FST (SND g)) ==> ~tame g`,
  GEN_TAC THEN REWRITE_TAC[GSYM faceListAt; GSYM countVertices_def; tame; tame10; tame11a; IN_VERTICES_SET2] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN STRIP_TAC THENL
   [ASM_ARITH_TAC;
    FIRST_X_ASSUM(MP_TAC o MATCH_MP X_LOWDEG) THEN MESON_TAC[NOT_LE]]);;

print_endline "LAYB4_LOADED";;
