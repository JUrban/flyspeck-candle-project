(* ========================================================================== *)
(* v4c: the version-3 interpreter with the version-4 unary operations         *)
(* (nl_kinv2, nl_ksqrt2, nl_katn2).  Programs, their real semantics and       *)
(* their encodings are those of version 3 (nlop3, nl_fsem3, nl_enc3, ...).    *)
(* Generated from v3c.ml by renaming.                                         *)
(* ========================================================================== *)

(* ---- one instruction --------------------------------------------------------- *)

let nl_step4 = new_definition
 `nl_step4 (c:cval) (ins:cval) (regs:cval) =
    Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 0))
      (nl_kconst (Cexp_snd ins))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 1))
      (nl_kvar c (Cexp_snd ins))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 2))
      (nl_kadd (nl_nth regs (Cexp_fst (Cexp_snd ins)))
               (nl_nth regs (Cexp_snd (Cexp_snd ins))))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 3))
      (nl_ksub (nl_nth regs (Cexp_fst (Cexp_snd ins)))
               (nl_nth regs (Cexp_snd (Cexp_snd ins))))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 4))
      (nl_kmul c (nl_nth regs (Cexp_fst (Cexp_snd ins)))
                 (nl_nth regs (Cexp_snd (Cexp_snd ins))))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 5))
      (nl_kneg (nl_nth regs (Cexp_snd ins)))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 6))
      (nl_kinv2 c (nl_nth regs (Cexp_snd ins)))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 7))
      (nl_ksqrt2 c (nl_nth regs (Cexp_snd ins)))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 8))
      (nl_katn2 c (nl_nth regs (Cexp_snd ins)))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 9))
      (nl_kscale (Cexp_fst (Cexp_snd ins))
                 (nl_nth regs (Cexp_snd (Cexp_snd ins))))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 10))
      (nl_kmulv c (Cexp_fst (Cexp_snd ins))
                  (nl_nth regs (Cexp_snd (Cexp_snd ins))))
      (nl_kmat c (nl_nth regs (Cexp_snd ins)))))))))))))`;;

let NL_STEP_OK4 = prove
 (`!c ins fs rs. nl_wf3 ins (LENGTH fs) /\ nl_regs3_ok c fs rs
                 ==> nl_kok c (nl_fsem3 ins fs) (nl_step4 c (nl_enc3 ins) rs)`,
  GEN_TAC THEN MATCH_MP_TAC nlop3_INDUCT THEN REPEAT CONJ_TAC THEN
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_wf3; nl_fsem3; nl_step4; nl_enc3; cexp_fst_def; cexp_snd_def;
              NL_IF_EQ_NUM] THEN
  CONV_TAC NUM_REDUCE_CONV THEN STRIP_TAC THENL
   [MATCH_MP_TAC NL_KCONST THEN
    ASM_REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM];
    MATCH_MP_TAC NL_KVAR THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KADD THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KSUB THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KMUL THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KNEG THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KINV2 THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KSQRT2 THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KATN2 THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KSCALE THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THENL
     [ASM_REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM];
      MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[]];
    MATCH_MP_TAC NL_KMULV THEN REWRITE_TAC[ETA_AX] THEN
    ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KMAT THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[]]);;

(* ---- whole programs ----------------------------------------------------------- *)

let nl_run4 = define
 `(nl_run4 (c:cval) (Cexp_num k) (regs:cval) = regs) /\
  (nl_run4 c (Cexp_pair ins rest) regs =
     nl_run4 c rest (Cexp_pair (nl_step4 c ins regs) regs))`;;

let NL_RUN_OK4 = prove
 (`!c prog fs rs.
     nl_wfprog3 prog (LENGTH fs) /\ nl_regs3_ok c fs rs
     ==> nl_regs3_ok c (nl_frun3 prog fs) (nl_run4 c (nl_encp3 prog) rs)`,
  GEN_TAC THEN LIST_INDUCT_TAC THENL
   [SIMP_TAC[nl_wfprog3; nl_frun3; nl_encp3; nl_run4]; ALL_TAC] THEN
  REWRITE_TAC[nl_wfprog3; nl_frun3; nl_encp3; nl_run4] THEN
  REPEAT STRIP_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN
  ASM_REWRITE_TAC[LENGTH; nl_regs3_ok; cexp_fst_def; cexp_snd_def] THEN
  MATCH_MP_TAC NL_STEP_OK4 THEN ASM_REWRITE_TAC[]);;

(* ---- the single-cell check ------------------------------------------------------ *)

let nl_ketok3 = new_definition
 `nl_ketok3 (c:cval) (j:cval) =
    nl_and (Cexp_fst j)
      (nl_bnegtest (Cexp_fst (Cexp_snd (nl_jcomplete c (Cexp_snd j)))))`;;

let nl_cellok4 = new_definition
 `nl_cellok4 (c:cval) (prog:cval) =
    nl_ketok3 c (Cexp_fst (nl_run4 c prog (Cexp_num 0)))`;;

let NL_CELLOK_V4 = prove
 (`!c prog f rest.
     nl_wfprog3 prog 0 /\ nl_frun3 prog [] = CONS f rest /\
     nl_true (nl_cellok4 c (nl_encp3 prog))
     ==> !x. x IN interval [nl_dom c] ==> f x < &0`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_cellok4; nl_ketok3; NL_TRUE_AND] THEN
  STRIP_TAC THEN
  MP_TAC (SPECL [`c:cval`; `prog:nlop3 list`; `[]:(real^6->real)list`;
                 `Cexp_num 0`] NL_RUN_OK4) THEN
  ASM_REWRITE_TAC[LENGTH; nl_regs3_ok; nl_kok] THEN
  DISCH_THEN (MP_TAC o MATCH_MP NL_JCOMPLETE o CONJUNCT1) THEN
  REWRITE_TAC[nl_binv; Multivariate_taylor.m_bounded_on_int; NL_IV] THEN
  STRIP_TAC THEN X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN
  MATCH_MP_TAC NL_BNEGTEST THEN
  EXISTS_TAC `Cexp_fst (Cexp_snd (nl_jcomplete c (Cexp_snd (Cexp_fst
                (nl_run4 c (nl_encp3 prog) (Cexp_num 0))))))` THEN
  ASM_SIMP_TAC[]);;

print_endline "V4C_LOADED";;
