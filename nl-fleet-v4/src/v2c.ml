(* ========================================================================== *)
(* v2c: straight-line programs, version 2 (instructions OScale and OMulV,     *)
(* registers hold Taylor jets), the interpreter, its soundness and the        *)
(* single-cell check.                                                         *)
(* ========================================================================== *)

let nlop_INDUCT,nlop_RECURSION = define_type
 "nlop = OConst real num num num | OVar num | OAdd num num | OSub num num |
         OMul num num | ONeg num | OInv num | OSqrt num | OAtn num |
         OScale real num num num num | OMulV num num";;

let nl_fsem2 = define
 `(nl_fsem2 (OConst k p n r) (fs:(real^6->real)list) = (\x:real^6. k)) /\
  (nl_fsem2 (OVar j) fs = (\x. x$j)) /\
  (nl_fsem2 (OAdd i j) fs = (\x. EL i fs x + EL j fs x)) /\
  (nl_fsem2 (OSub i j) fs = (\x. EL i fs x - EL j fs x)) /\
  (nl_fsem2 (OMul i j) fs = (\x. EL i fs x * EL j fs x)) /\
  (nl_fsem2 (ONeg i) fs = (\x. --(EL i fs x))) /\
  (nl_fsem2 (OInv i) fs = (\x. inv (EL i fs x))) /\
  (nl_fsem2 (OSqrt i) fs = (\x. sqrt (EL i fs x))) /\
  (nl_fsem2 (OAtn i) fs = (\x. atn (EL i fs x))) /\
  (nl_fsem2 (OScale k p n r i) fs = (\x. k * EL i fs x)) /\
  (nl_fsem2 (OMulV j i) fs = (\x. x$j * EL i fs x))`;;

let nl_frun2 = define
 `(nl_frun2 [] (fs:(real^6->real)list) = fs) /\
  (nl_frun2 (CONS ins rest) fs = nl_frun2 rest (CONS (nl_fsem2 ins fs) fs))`;;

let nl_wf2 = define
 `(nl_wf2 (OConst k p n r) (m:num) <=>
     abs (k * &nl_sc - (&p - &n)) <= &r) /\
  (nl_wf2 (OVar j) m <=> 1 <= j /\ j <= 6) /\
  (nl_wf2 (OAdd i j) m <=> i < m /\ j < m) /\
  (nl_wf2 (OSub i j) m <=> i < m /\ j < m) /\
  (nl_wf2 (OMul i j) m <=> i < m /\ j < m) /\
  (nl_wf2 (ONeg i) m <=> i < m) /\
  (nl_wf2 (OInv i) m <=> i < m) /\
  (nl_wf2 (OSqrt i) m <=> i < m) /\
  (nl_wf2 (OAtn i) m <=> i < m) /\
  (nl_wf2 (OScale k p n r i) m <=>
     abs (k * &nl_sc - (&p - &n)) <= &r /\ i < m) /\
  (nl_wf2 (OMulV j i) m <=> (1 <= j /\ j <= 6) /\ i < m)`;;

let nl_wfprog2 = define
 `(nl_wfprog2 [] (m:num) <=> T) /\
  (nl_wfprog2 (CONS ins rest) m <=> nl_wf2 ins m /\ nl_wfprog2 rest (SUC m))`;;

let nl_enc2 = define
 `(nl_enc2 (OConst k p n r) =
     Cexp_pair (Cexp_num 0)
       (Cexp_pair (Cexp_pair (Cexp_num p) (Cexp_num n)) (Cexp_num r))) /\
  (nl_enc2 (OVar j) = Cexp_pair (Cexp_num 1) (Cexp_num j)) /\
  (nl_enc2 (OAdd i j) =
     Cexp_pair (Cexp_num 2) (Cexp_pair (Cexp_num i) (Cexp_num j))) /\
  (nl_enc2 (OSub i j) =
     Cexp_pair (Cexp_num 3) (Cexp_pair (Cexp_num i) (Cexp_num j))) /\
  (nl_enc2 (OMul i j) =
     Cexp_pair (Cexp_num 4) (Cexp_pair (Cexp_num i) (Cexp_num j))) /\
  (nl_enc2 (ONeg i) = Cexp_pair (Cexp_num 5) (Cexp_num i)) /\
  (nl_enc2 (OInv i) = Cexp_pair (Cexp_num 6) (Cexp_num i)) /\
  (nl_enc2 (OSqrt i) = Cexp_pair (Cexp_num 7) (Cexp_num i)) /\
  (nl_enc2 (OAtn i) = Cexp_pair (Cexp_num 8) (Cexp_num i)) /\
  (nl_enc2 (OScale k p n r i) =
     Cexp_pair (Cexp_num 9)
       (Cexp_pair (Cexp_pair (Cexp_pair (Cexp_num p) (Cexp_num n)) (Cexp_num r))
                  (Cexp_num i))) /\
  (nl_enc2 (OMulV j i) =
     Cexp_pair (Cexp_num 10) (Cexp_pair (Cexp_num j) (Cexp_num i)))`;;

let nl_encp2 = define
 `(nl_encp2 [] = Cexp_num 0) /\
  (nl_encp2 (CONS ins rest) = Cexp_pair (nl_enc2 ins) (nl_encp2 rest))`;;

(* ---- registers -------------------------------------------------------------- *)

let nl_regs2_ok = define
 `(nl_regs2_ok (c:cval) ([]:(real^6->real)list) (rs:cval) <=> T) /\
  (nl_regs2_ok c (CONS f fs) rs <=>
     nl_kok c f (Cexp_fst rs) /\ nl_regs2_ok c fs (Cexp_snd rs))`;;

let NL_NTH_OK2 = prove
 (`!c fs rs i. nl_regs2_ok c fs rs /\ i < LENGTH fs
               ==> nl_kok c (EL i fs) (nl_nth rs (Cexp_num i))`,
  GEN_TAC THEN LIST_INDUCT_TAC THEN REWRITE_TAC[LENGTH; LT] THEN
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `rs:cval` THEN
  REWRITE_TAC[nl_nth; NL_KOK_GARBAGE; nl_regs2_ok; cexp_fst_def; cexp_snd_def;
              NL_IF_EQ_NUM; cexp_sub_def] THEN
  SPEC_TAC (`i:num`,`i:num`) THEN INDUCT_TAC THENL
   [REWRITE_TAC[EL; HD] THEN SIMP_TAC[];
    REWRITE_TAC[NOT_SUC; EL; TL; ARITH_RULE `SUC i - 1 = i`;
                ARITH_RULE `SUC i = SUC n \/ SUC i < SUC n <=> i < SUC n`] THEN
    REWRITE_TAC[LT_SUC; ARITH_RULE `SUC i = SUC n <=> i = n`] THEN
    STRIP_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[] THEN
    ASM_ARITH_TAC]);;

(* ---- one instruction --------------------------------------------------------- *)

let nl_step2 = new_definition
 `nl_step2 (c:cval) (ins:cval) (regs:cval) =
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
      (nl_kinv c (nl_nth regs (Cexp_snd ins)))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 7))
      (nl_ksqrt c (nl_nth regs (Cexp_snd ins)))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 8))
      (nl_katn c (nl_nth regs (Cexp_snd ins)))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 9))
      (nl_kscale (Cexp_fst (Cexp_snd ins))
                 (nl_nth regs (Cexp_snd (Cexp_snd ins))))
      (nl_kmulv c (Cexp_fst (Cexp_snd ins))
                  (nl_nth regs (Cexp_snd (Cexp_snd ins)))))))))))))`;;

let NL_STEP_OK2 = prove
 (`!c ins fs rs. nl_wf2 ins (LENGTH fs) /\ nl_regs2_ok c fs rs
                 ==> nl_kok c (nl_fsem2 ins fs) (nl_step2 c (nl_enc2 ins) rs)`,
  GEN_TAC THEN MATCH_MP_TAC nlop_INDUCT THEN REPEAT CONJ_TAC THEN
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_wf2; nl_fsem2; nl_step2; nl_enc2; cexp_fst_def; cexp_snd_def;
              NL_IF_EQ_NUM] THEN
  CONV_TAC NUM_REDUCE_CONV THEN STRIP_TAC THENL
   [MATCH_MP_TAC NL_KCONST THEN
    ASM_REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM];
    MATCH_MP_TAC NL_KVAR THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KADD THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THEN
    MATCH_MP_TAC NL_NTH_OK2 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KSUB THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THEN
    MATCH_MP_TAC NL_NTH_OK2 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KMUL THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THEN
    MATCH_MP_TAC NL_NTH_OK2 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KNEG THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK2 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KINV THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK2 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KSQRT THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK2 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KATN THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK2 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KSCALE THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THENL
     [ASM_REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM];
      MATCH_MP_TAC NL_NTH_OK2 THEN ASM_REWRITE_TAC[]];
    MATCH_MP_TAC NL_KMULV THEN REWRITE_TAC[ETA_AX] THEN
    ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC NL_NTH_OK2 THEN ASM_REWRITE_TAC[]]);;

(* ---- whole programs ----------------------------------------------------------- *)

let nl_run2 = define
 `(nl_run2 (c:cval) (Cexp_num k) (regs:cval) = regs) /\
  (nl_run2 c (Cexp_pair ins rest) regs =
     nl_run2 c rest (Cexp_pair (nl_step2 c ins regs) regs))`;;

let NL_RUN_OK2 = prove
 (`!c prog fs rs.
     nl_wfprog2 prog (LENGTH fs) /\ nl_regs2_ok c fs rs
     ==> nl_regs2_ok c (nl_frun2 prog fs) (nl_run2 c (nl_encp2 prog) rs)`,
  GEN_TAC THEN LIST_INDUCT_TAC THENL
   [SIMP_TAC[nl_wfprog2; nl_frun2; nl_encp2; nl_run2]; ALL_TAC] THEN
  REWRITE_TAC[nl_wfprog2; nl_frun2; nl_encp2; nl_run2] THEN
  REPEAT STRIP_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN
  ASM_REWRITE_TAC[LENGTH; nl_regs2_ok; cexp_fst_def; cexp_snd_def] THEN
  MATCH_MP_TAC NL_STEP_OK2 THEN ASM_REWRITE_TAC[]);;

(* ---- the single-cell check ------------------------------------------------------ *)

let nl_ketok = new_definition
 `nl_ketok (c:cval) (j:cval) =
    nl_and (Cexp_fst j)
      (nl_bnegtest (Cexp_fst (Cexp_snd (nl_jcomplete c (Cexp_snd j)))))`;;

let nl_cellok2 = new_definition
 `nl_cellok2 (c:cval) (prog:cval) =
    nl_ketok c (Cexp_fst (nl_run2 c prog (Cexp_num 0)))`;;

let NL_CELLOK_V2 = prove
 (`!c prog f rest.
     nl_wfprog2 prog 0 /\ nl_frun2 prog [] = CONS f rest /\
     nl_true (nl_cellok2 c (nl_encp2 prog))
     ==> !x. x IN interval [nl_dom c] ==> f x < &0`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_cellok2; nl_ketok; NL_TRUE_AND] THEN
  STRIP_TAC THEN
  MP_TAC (SPECL [`c:cval`; `prog:nlop list`; `[]:(real^6->real)list`;
                 `Cexp_num 0`] NL_RUN_OK2) THEN
  ASM_REWRITE_TAC[LENGTH; nl_regs2_ok; nl_kok] THEN
  DISCH_THEN (MP_TAC o MATCH_MP NL_JCOMPLETE o CONJUNCT1) THEN
  REWRITE_TAC[nl_binv; Multivariate_taylor.m_bounded_on_int; NL_IV] THEN
  STRIP_TAC THEN X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN
  MATCH_MP_TAC NL_BNEGTEST THEN
  EXISTS_TAC `Cexp_fst (Cexp_snd (nl_jcomplete c (Cexp_snd (Cexp_fst
                (nl_run2 c (nl_encp2 prog) (Cexp_num 0))))))` THEN
  ASM_SIMP_TAC[]);;

print_endline "V2C_LOADED";;
