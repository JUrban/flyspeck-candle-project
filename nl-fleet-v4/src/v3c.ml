(* ========================================================================== *)
(* v2c: straight-line programs, version 2 (instructions PScale and PMulV,     *)
(* registers hold Taylor jets), the interpreter, its soundness and the        *)
(* single-cell check.                                                         *)
(* ========================================================================== *)

let nlop3_INDUCT,nlop3_RECURSION = define_type
 "nlop3 = PConst real num num num | PVar num | PAdd num num | PSub num num |
         PMul num num | PNeg num | PInv num | PSqrt num | PAtn num |
         PScale real num num num num | PMulV num num |
         PMatan num";;

let nl_fsem3 = define
 `(nl_fsem3 (PConst k p n r) (fs:(real^6->real)list) = (\x:real^6. k)) /\
  (nl_fsem3 (PVar j) fs = (\x. x$j)) /\
  (nl_fsem3 (PAdd i j) fs = (\x. EL i fs x + EL j fs x)) /\
  (nl_fsem3 (PSub i j) fs = (\x. EL i fs x - EL j fs x)) /\
  (nl_fsem3 (PMul i j) fs = (\x. EL i fs x * EL j fs x)) /\
  (nl_fsem3 (PNeg i) fs = (\x. --(EL i fs x))) /\
  (nl_fsem3 (PInv i) fs = (\x. inv (EL i fs x))) /\
  (nl_fsem3 (PSqrt i) fs = (\x. sqrt (EL i fs x))) /\
  (nl_fsem3 (PAtn i) fs = (\x. atn (EL i fs x))) /\
  (nl_fsem3 (PScale k p n r i) fs = (\x. k * EL i fs x)) /\
  (nl_fsem3 (PMulV j i) fs = (\x. x$j * EL i fs x)) /\
  (nl_fsem3 (PMatan i) fs = (\x. matan (EL i fs x)))`;;

let nl_frun3 = define
 `(nl_frun3 [] (fs:(real^6->real)list) = fs) /\
  (nl_frun3 (CONS ins rest) fs = nl_frun3 rest (CONS (nl_fsem3 ins fs) fs))`;;

let nl_wf3 = define
 `(nl_wf3 (PConst k p n r) (m:num) <=>
     abs (k * &nl_sc - (&p - &n)) <= &r) /\
  (nl_wf3 (PVar j) m <=> 1 <= j /\ j <= 6) /\
  (nl_wf3 (PAdd i j) m <=> i < m /\ j < m) /\
  (nl_wf3 (PSub i j) m <=> i < m /\ j < m) /\
  (nl_wf3 (PMul i j) m <=> i < m /\ j < m) /\
  (nl_wf3 (PNeg i) m <=> i < m) /\
  (nl_wf3 (PInv i) m <=> i < m) /\
  (nl_wf3 (PSqrt i) m <=> i < m) /\
  (nl_wf3 (PAtn i) m <=> i < m) /\
  (nl_wf3 (PScale k p n r i) m <=>
     abs (k * &nl_sc - (&p - &n)) <= &r /\ i < m) /\
  (nl_wf3 (PMulV j i) m <=> (1 <= j /\ j <= 6) /\ i < m) /\
  (nl_wf3 (PMatan i) m <=> i < m)`;;

let nl_wfprog3 = define
 `(nl_wfprog3 [] (m:num) <=> T) /\
  (nl_wfprog3 (CONS ins rest) m <=> nl_wf3 ins m /\ nl_wfprog3 rest (SUC m))`;;

let nl_enc3 = define
 `(nl_enc3 (PConst k p n r) =
     Cexp_pair (Cexp_num 0)
       (Cexp_pair (Cexp_pair (Cexp_num p) (Cexp_num n)) (Cexp_num r))) /\
  (nl_enc3 (PVar j) = Cexp_pair (Cexp_num 1) (Cexp_num j)) /\
  (nl_enc3 (PAdd i j) =
     Cexp_pair (Cexp_num 2) (Cexp_pair (Cexp_num i) (Cexp_num j))) /\
  (nl_enc3 (PSub i j) =
     Cexp_pair (Cexp_num 3) (Cexp_pair (Cexp_num i) (Cexp_num j))) /\
  (nl_enc3 (PMul i j) =
     Cexp_pair (Cexp_num 4) (Cexp_pair (Cexp_num i) (Cexp_num j))) /\
  (nl_enc3 (PNeg i) = Cexp_pair (Cexp_num 5) (Cexp_num i)) /\
  (nl_enc3 (PInv i) = Cexp_pair (Cexp_num 6) (Cexp_num i)) /\
  (nl_enc3 (PSqrt i) = Cexp_pair (Cexp_num 7) (Cexp_num i)) /\
  (nl_enc3 (PAtn i) = Cexp_pair (Cexp_num 8) (Cexp_num i)) /\
  (nl_enc3 (PScale k p n r i) =
     Cexp_pair (Cexp_num 9)
       (Cexp_pair (Cexp_pair (Cexp_pair (Cexp_num p) (Cexp_num n)) (Cexp_num r))
                  (Cexp_num i))) /\
  (nl_enc3 (PMulV j i) =
     Cexp_pair (Cexp_num 10) (Cexp_pair (Cexp_num j) (Cexp_num i))) /\
  (nl_enc3 (PMatan i) = Cexp_pair (Cexp_num 11) (Cexp_num i))`;;

let nl_encp3 = define
 `(nl_encp3 [] = Cexp_num 0) /\
  (nl_encp3 (CONS ins rest) = Cexp_pair (nl_enc3 ins) (nl_encp3 rest))`;;

(* ---- registers -------------------------------------------------------------- *)

let nl_regs3_ok = define
 `(nl_regs3_ok (c:cval) ([]:(real^6->real)list) (rs:cval) <=> T) /\
  (nl_regs3_ok c (CONS f fs) rs <=>
     nl_kok c f (Cexp_fst rs) /\ nl_regs3_ok c fs (Cexp_snd rs))`;;

let NL_NTH_OK3 = prove
 (`!c fs rs i. nl_regs3_ok c fs rs /\ i < LENGTH fs
               ==> nl_kok c (EL i fs) (nl_nth rs (Cexp_num i))`,
  GEN_TAC THEN LIST_INDUCT_TAC THEN REWRITE_TAC[LENGTH; LT] THEN
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `rs:cval` THEN
  REWRITE_TAC[nl_nth; NL_KOK_GARBAGE; nl_regs3_ok; cexp_fst_def; cexp_snd_def;
              NL_IF_EQ_NUM; cexp_sub_def] THEN
  SPEC_TAC (`i:num`,`i:num`) THEN INDUCT_TAC THENL
   [REWRITE_TAC[EL; HD] THEN SIMP_TAC[];
    REWRITE_TAC[NOT_SUC; EL; TL; ARITH_RULE `SUC i - 1 = i`;
                ARITH_RULE `SUC i = SUC n \/ SUC i < SUC n <=> i < SUC n`] THEN
    REWRITE_TAC[LT_SUC; ARITH_RULE `SUC i = SUC n <=> i = n`] THEN
    STRIP_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[] THEN
    ASM_ARITH_TAC]);;

(* ---- one instruction --------------------------------------------------------- *)

let nl_step3 = new_definition
 `nl_step3 (c:cval) (ins:cval) (regs:cval) =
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
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 10))
      (nl_kmulv c (Cexp_fst (Cexp_snd ins))
                  (nl_nth regs (Cexp_snd (Cexp_snd ins))))
      (nl_kmat c (nl_nth regs (Cexp_snd ins)))))))))))))`;;

let NL_STEP_OK3 = prove
 (`!c ins fs rs. nl_wf3 ins (LENGTH fs) /\ nl_regs3_ok c fs rs
                 ==> nl_kok c (nl_fsem3 ins fs) (nl_step3 c (nl_enc3 ins) rs)`,
  GEN_TAC THEN MATCH_MP_TAC nlop3_INDUCT THEN REPEAT CONJ_TAC THEN
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_wf3; nl_fsem3; nl_step3; nl_enc3; cexp_fst_def; cexp_snd_def;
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
    MATCH_MP_TAC NL_KINV THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KSQRT THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK3 THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_KATN THEN REWRITE_TAC[ETA_AX] THEN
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

let nl_run3 = define
 `(nl_run3 (c:cval) (Cexp_num k) (regs:cval) = regs) /\
  (nl_run3 c (Cexp_pair ins rest) regs =
     nl_run3 c rest (Cexp_pair (nl_step3 c ins regs) regs))`;;

let NL_RUN_OK3 = prove
 (`!c prog fs rs.
     nl_wfprog3 prog (LENGTH fs) /\ nl_regs3_ok c fs rs
     ==> nl_regs3_ok c (nl_frun3 prog fs) (nl_run3 c (nl_encp3 prog) rs)`,
  GEN_TAC THEN LIST_INDUCT_TAC THENL
   [SIMP_TAC[nl_wfprog3; nl_frun3; nl_encp3; nl_run3]; ALL_TAC] THEN
  REWRITE_TAC[nl_wfprog3; nl_frun3; nl_encp3; nl_run3] THEN
  REPEAT STRIP_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN
  ASM_REWRITE_TAC[LENGTH; nl_regs3_ok; cexp_fst_def; cexp_snd_def] THEN
  MATCH_MP_TAC NL_STEP_OK3 THEN ASM_REWRITE_TAC[]);;

(* ---- the single-cell check ------------------------------------------------------ *)

let nl_ketok3 = new_definition
 `nl_ketok3 (c:cval) (j:cval) =
    nl_and (Cexp_fst j)
      (nl_bnegtest (Cexp_fst (Cexp_snd (nl_jcomplete c (Cexp_snd j)))))`;;

let nl_cellok3 = new_definition
 `nl_cellok3 (c:cval) (prog:cval) =
    nl_ketok3 c (Cexp_fst (nl_run3 c prog (Cexp_num 0)))`;;

let NL_CELLOK_V3 = prove
 (`!c prog f rest.
     nl_wfprog3 prog 0 /\ nl_frun3 prog [] = CONS f rest /\
     nl_true (nl_cellok3 c (nl_encp3 prog))
     ==> !x. x IN interval [nl_dom c] ==> f x < &0`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_cellok3; nl_ketok3; NL_TRUE_AND] THEN
  STRIP_TAC THEN
  MP_TAC (SPECL [`c:cval`; `prog:nlop3 list`; `[]:(real^6->real)list`;
                 `Cexp_num 0`] NL_RUN_OK3) THEN
  ASM_REWRITE_TAC[LENGTH; nl_regs3_ok; nl_kok] THEN
  DISCH_THEN (MP_TAC o MATCH_MP NL_JCOMPLETE o CONJUNCT1) THEN
  REWRITE_TAC[nl_binv; Multivariate_taylor.m_bounded_on_int; NL_IV] THEN
  STRIP_TAC THEN X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN
  MATCH_MP_TAC NL_BNEGTEST THEN
  EXISTS_TAC `Cexp_fst (Cexp_snd (nl_jcomplete c (Cexp_snd (Cexp_fst
                (nl_run3 c (nl_encp3 prog) (Cexp_num 0))))))` THEN
  ASM_SIMP_TAC[]);;

print_endline "V3C_LOADED";;
