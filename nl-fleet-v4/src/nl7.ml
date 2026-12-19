(* ========================================================================== *)
(* nl7: straight-line programs, their real semantics, the cval interpreter    *)
(* and its soundness; the single-cell check.                                  *)
(* ========================================================================== *)

let nlins_INDUCT,nlins_RECURSION = define_type
 "nlins = NConst real num num num | NVar num | NAdd num num | NSub num num |
          NMul num num | NNeg num | NInv num | NSqrt num | NAtn num";;

let nl_fsem = define
 `(nl_fsem (NConst k p n r) (fs:(real^6->real)list) = (\x:real^6. k)) /\
  (nl_fsem (NVar j) fs = (\x. x$j)) /\
  (nl_fsem (NAdd i j) fs = (\x. EL i fs x + EL j fs x)) /\
  (nl_fsem (NSub i j) fs = (\x. EL i fs x - EL j fs x)) /\
  (nl_fsem (NMul i j) fs = (\x. EL i fs x * EL j fs x)) /\
  (nl_fsem (NNeg i) fs = (\x. --(EL i fs x))) /\
  (nl_fsem (NInv i) fs = (\x. inv (EL i fs x))) /\
  (nl_fsem (NSqrt i) fs = (\x. sqrt (EL i fs x))) /\
  (nl_fsem (NAtn i) fs = (\x. atn (EL i fs x)))`;;

let nl_frun = define
 `(nl_frun [] (fs:(real^6->real)list) = fs) /\
  (nl_frun (CONS ins rest) fs = nl_frun rest (CONS (nl_fsem ins fs) fs))`;;

let nl_wf = define
 `(nl_wf (NConst k p n r) (m:num) <=>
     abs (k * &nl_sc - (&p - &n)) <= &r) /\
  (nl_wf (NVar j) m <=> 1 <= j /\ j <= 6) /\
  (nl_wf (NAdd i j) m <=> i < m /\ j < m) /\
  (nl_wf (NSub i j) m <=> i < m /\ j < m) /\
  (nl_wf (NMul i j) m <=> i < m /\ j < m) /\
  (nl_wf (NNeg i) m <=> i < m) /\
  (nl_wf (NInv i) m <=> i < m) /\
  (nl_wf (NSqrt i) m <=> i < m) /\
  (nl_wf (NAtn i) m <=> i < m)`;;

let nl_wfprog = define
 `(nl_wfprog [] (m:num) <=> T) /\
  (nl_wfprog (CONS ins rest) m <=> nl_wf ins m /\ nl_wfprog rest (SUC m))`;;

let nl_enc = define
 `(nl_enc (NConst k p n r) =
     Cexp_pair (Cexp_num 0)
       (Cexp_pair (Cexp_pair (Cexp_num p) (Cexp_num n)) (Cexp_num r))) /\
  (nl_enc (NVar j) = Cexp_pair (Cexp_num 1) (Cexp_num j)) /\
  (nl_enc (NAdd i j) =
     Cexp_pair (Cexp_num 2) (Cexp_pair (Cexp_num i) (Cexp_num j))) /\
  (nl_enc (NSub i j) =
     Cexp_pair (Cexp_num 3) (Cexp_pair (Cexp_num i) (Cexp_num j))) /\
  (nl_enc (NMul i j) =
     Cexp_pair (Cexp_num 4) (Cexp_pair (Cexp_num i) (Cexp_num j))) /\
  (nl_enc (NNeg i) = Cexp_pair (Cexp_num 5) (Cexp_num i)) /\
  (nl_enc (NInv i) = Cexp_pair (Cexp_num 6) (Cexp_num i)) /\
  (nl_enc (NSqrt i) = Cexp_pair (Cexp_num 7) (Cexp_num i)) /\
  (nl_enc (NAtn i) = Cexp_pair (Cexp_num 8) (Cexp_num i))`;;

let nl_encp = define
 `(nl_encp [] = Cexp_num 0) /\
  (nl_encp (CONS ins rest) = Cexp_pair (nl_enc ins) (nl_encp rest))`;;

(* ---- registers -------------------------------------------------------------- *)

let nl_nth = define
 `(nl_nth (Cexp_num k) (i:cval) = Cexp_num 0) /\
  (nl_nth (Cexp_pair h t) i =
     Cexp_if (Cexp_eq i (Cexp_num 0)) h (nl_nth t (Cexp_sub i (Cexp_num 1))))`;;

let nl_regs_ok = define
 `(nl_regs_ok (c:cval) ([]:(real^6->real)list) (rs:cval) <=> T) /\
  (nl_regs_ok c (CONS f fs) rs <=>
     nl_jok c f (Cexp_fst rs) /\ nl_regs_ok c fs (Cexp_snd rs))`;;

let NL_JOK_GARBAGE = prove
 (`!c f k. nl_jok c f (Cexp_num k)`,
  REWRITE_TAC[nl_jok; cexp_fst_def; NL_TRUE_NUM]);;

let NL_NTH_OK = prove
 (`!c fs rs i. nl_regs_ok c fs rs /\ i < LENGTH fs
               ==> nl_jok c (EL i fs) (nl_nth rs (Cexp_num i))`,
  GEN_TAC THEN LIST_INDUCT_TAC THEN REWRITE_TAC[LENGTH; LT] THEN
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `rs:cval` THEN
  REWRITE_TAC[nl_nth; NL_JOK_GARBAGE; nl_regs_ok; cexp_fst_def; cexp_snd_def;
              NL_IF_EQ_NUM; cexp_sub_def] THEN
  SPEC_TAC (`i:num`,`i:num`) THEN INDUCT_TAC THENL
   [REWRITE_TAC[EL; HD] THEN SIMP_TAC[];
    REWRITE_TAC[NOT_SUC; EL; TL; ARITH_RULE `SUC i - 1 = i`;
                ARITH_RULE `SUC i = SUC n \/ SUC i < SUC n <=> i < SUC n`] THEN
    REWRITE_TAC[LT_SUC; ARITH_RULE `SUC i = SUC n <=> i = n`] THEN
    STRIP_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[] THEN
    ASM_ARITH_TAC]);;

(* ---- one instruction --------------------------------------------------------- *)

let nl_step = new_definition
 `nl_step (c:cval) (ins:cval) (regs:cval) =
    Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 0))
      (nl_jconst c (Cexp_snd ins))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 1))
      (nl_jvar c (Cexp_snd ins))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 2))
      (nl_jadd c (nl_nth regs (Cexp_fst (Cexp_snd ins)))
                 (nl_nth regs (Cexp_snd (Cexp_snd ins))))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 3))
      (nl_jsub c (nl_nth regs (Cexp_fst (Cexp_snd ins)))
                 (nl_nth regs (Cexp_snd (Cexp_snd ins))))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 4))
      (nl_jmul c (nl_nth regs (Cexp_fst (Cexp_snd ins)))
                 (nl_nth regs (Cexp_snd (Cexp_snd ins))))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 5))
      (nl_jneg c (nl_nth regs (Cexp_snd ins)))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 6))
      (nl_jinv c (nl_nth regs (Cexp_snd ins)))
   (Cexp_if (Cexp_eq (Cexp_fst ins) (Cexp_num 7))
      (nl_jsqrt c (nl_nth regs (Cexp_snd ins)))
      (nl_jatn c (nl_nth regs (Cexp_snd ins))))))))))`;;

let NL_STEP_OK = prove
 (`!c ins fs rs. nl_wf ins (LENGTH fs) /\ nl_regs_ok c fs rs
                 ==> nl_jok c (nl_fsem ins fs) (nl_step c (nl_enc ins) rs)`,
  GEN_TAC THEN MATCH_MP_TAC nlins_INDUCT THEN REPEAT CONJ_TAC THEN
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_wf; nl_fsem; nl_step; nl_enc; cexp_fst_def; cexp_snd_def;
              NL_IF_EQ_NUM] THEN
  CONV_TAC NUM_REDUCE_CONV THEN STRIP_TAC THENL
   [MATCH_MP_TAC NL_JCONST THEN
    ASM_REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM];
    MATCH_MP_TAC NL_JVAR THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_JADD THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THEN
    MATCH_MP_TAC NL_NTH_OK THEN
    ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_JSUB THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THEN
    MATCH_MP_TAC NL_NTH_OK THEN
    ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_JMUL THEN REWRITE_TAC[ETA_AX] THEN CONJ_TAC THEN
    MATCH_MP_TAC NL_NTH_OK THEN
    ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_JNEG THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_JINV THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_JSQRT THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC NL_JATN THEN REWRITE_TAC[ETA_AX] THEN
    MATCH_MP_TAC NL_NTH_OK THEN ASM_REWRITE_TAC[]]);;

(* ---- whole programs ----------------------------------------------------------- *)

let nl_run = define
 `(nl_run (c:cval) (Cexp_num k) (regs:cval) = regs) /\
  (nl_run c (Cexp_pair ins rest) regs =
     nl_run c rest (Cexp_pair (nl_step c ins regs) regs))`;;

let NL_RUN_OK = prove
 (`!c prog fs rs.
     nl_wfprog prog (LENGTH fs) /\ nl_regs_ok c fs rs
     ==> nl_regs_ok c (nl_frun prog fs) (nl_run c (nl_encp prog) rs)`,
  GEN_TAC THEN LIST_INDUCT_TAC THENL
   [SIMP_TAC[nl_wfprog; nl_frun; nl_encp; nl_run]; ALL_TAC] THEN
  REWRITE_TAC[nl_wfprog; nl_frun; nl_encp; nl_run] THEN
  REPEAT STRIP_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN
  ASM_REWRITE_TAC[LENGTH; nl_regs_ok; cexp_fst_def; cexp_snd_def] THEN
  MATCH_MP_TAC NL_STEP_OK THEN ASM_REWRITE_TAC[]);;

(* ---- the single-cell check ------------------------------------------------------ *)

let nl_bnegtest = new_definition
 `nl_bnegtest (v:cval) =
    Cexp_less (Cexp_add (Cexp_fst (Cexp_fst v)) (Cexp_snd v))
              (Cexp_snd (Cexp_fst v))`;;

let NL_BNEGTEST = prove
 (`!x v. nl_true (nl_bnegtest v) /\ nl_in (&nl_sc) x v ==> x < &0`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bnegtest] THEN
  DISCH_THEN (CONJUNCTS_THEN2 (MP_TAC o MATCH_MP NL_TRUE_LESS) MP_TAC) THEN
  REWRITE_TAC NL_CVN THEN REWRITE_TAC[GSYM nl_bp; GSYM nl_bn; GSYM nl_br] THEN
  REWRITE_TAC[NL_IN_EXPAND; GSYM REAL_OF_NUM_LT; GSYM REAL_OF_NUM_ADD] THEN
  REPEAT DISCH_TAC THEN
  SUBGOAL_THEN `x * &nl_sc < &0` MP_TAC THENL
   [ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  MP_TAC NL_SC_RPOS THEN
  MESON_TAC[REAL_ARITH `&0 <= x * s ==> ~(x * s < &0)`; REAL_LE_MUL;
            REAL_LT_IMP_LE; REAL_NOT_LT]);;

let nl_jetok = new_definition
 `nl_jetok (j:cval) =
    nl_and (Cexp_fst j) (nl_bnegtest (Cexp_fst (Cexp_snd (Cexp_snd j))))`;;

let nl_cellok = new_definition
 `nl_cellok (c:cval) (prog:cval) =
    nl_jetok (Cexp_fst (nl_run c prog (Cexp_num 0)))`;;

let NL_CELLOK = prove
 (`!c prog f rest.
     nl_wfprog prog 0 /\ nl_frun prog [] = CONS f rest /\
     nl_true (nl_cellok c (nl_encp prog))
     ==> !x. x IN interval [nl_dom c] ==> f x < &0`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_cellok; nl_jetok; NL_TRUE_AND] THEN
  STRIP_TAC THEN
  MP_TAC (SPECL [`c:cval`; `prog:nlins list`; `[]:(real^6->real)list`;
                 `Cexp_num 0`] NL_RUN_OK) THEN
  ASM_REWRITE_TAC[LENGTH; nl_regs_ok; nl_jok] THEN
  DISCH_THEN (MP_TAC o CONJUNCT1) THEN ASM_REWRITE_TAC[] THEN
  REWRITE_TAC[nl_binv; Multivariate_taylor.m_bounded_on_int; NL_IV] THEN
  STRIP_TAC THEN X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN
  MATCH_MP_TAC NL_BNEGTEST THEN
  EXISTS_TAC `Cexp_fst (Cexp_snd (Cexp_snd (Cexp_fst
                (nl_run c (nl_encp prog) (Cexp_num 0)))))` THEN
  ASM_SIMP_TAC[]);;

print_endline "NL7_LOADED";;
