(* ========================================================================== *)
(* v5a: asn and acs of a jet whose cell range lies inside (-1, 1).            *)
(*   asn x = atn (x / sqrt (1 - x^2)),   acs x = pi/2 - asn x                 *)
(*   asn' = 1 / sqrt (1 - x^2),          asn'' = x / sqrt ((1 - x^2)^3)       *)
(* (templates NL_MK_ASN / NL_MK_ACS of nl4t).                                 *)
(* ========================================================================== *)

let NL_MK_ASN = NL_UNCURRY (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_ASN);;
let NL_MK_ACS = NL_UNCURRY
  (ONCE_REWRITE_RULE[REAL_ARITH `a * b - inv c * d:real = a * b + --inv c * d`]
    (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_ACS));;

(* ---- real facts ------------------------------------------------------------- *)

let NL_LT1_SQ = prove
 (`!x. &0 < &1 - x * x ==> -- &1 < x /\ x < &1`,
  GEN_TAC THEN DISCH_TAC THEN
  SUBGOAL_THEN `abs x < abs (&1)` MP_TAC THENL
   [REWRITE_TAC[REAL_LT_SQUARE_ABS; REAL_POW_2] THEN ASM_REAL_ARITH_TAC;
    REAL_ARITH_TAC]);;

let NL_ASN_ATN = prove
 (`!x. &0 < &1 - x * x ==> asn x = atn (x * inv (sqrt (&1 - x * x)))`,
  GEN_TAC THEN DISCH_THEN (STRIP_ASSUME_TAC o MATCH_MP NL_LT1_SQ) THEN
  ASM_SIMP_TAC[ASN_ATN; real_div; REAL_POW_2]);;

let NL_ACS_ATN = prove
 (`!x. &0 < &1 - x * x
       ==> acs x = pi / &2 - atn (x * inv (sqrt (&1 - x * x)))`,
  GEN_TAC THEN DISCH_TAC THEN
  FIRST_ASSUM (STRIP_ASSUME_TAC o MATCH_MP NL_LT1_SQ) THEN
  ASM_SIMP_TAC[ACS_ASN; REAL_LT_IMP_LE; NL_ASN_ATN]);;

let NL_SQRT_CUBE = prove
 (`!w. &0 < w
       ==> inv (sqrt (w pow 3)) = inv (sqrt w) * (inv (sqrt w) * inv (sqrt w))`,
  GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[GSYM REAL_INV_MUL] THEN
  AP_TERM_TAC THEN MATCH_MP_TAC SQRT_UNIQUE THEN
  SUBGOAL_THEN `&0 <= sqrt w /\ sqrt w pow 2 = w` STRIP_ASSUME_TAC THENL
   [ASM_SIMP_TAC[SQRT_POS_LE; SQRT_POW_2; REAL_LT_IMP_LE]; ALL_TAC] THEN
  CONJ_TAC THENL
   [MATCH_MP_TAC REAL_LE_MUL THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC REAL_LE_MUL THEN ASM_REWRITE_TAC[];
    SUBGOAL_THEN `(sqrt w * (sqrt w * sqrt w)) pow 2 = (sqrt w pow 2) pow 3`
      SUBST1_TAC THENL [REAL_ARITH_TAC; ASM_REWRITE_TAC[]]]);;

(* ---- inv (sqrt (1 - x^2)) on a ball --------------------------------------------- *)

let nl_bq = new_definition
 (subst [nl_one_ball,`onb:cval`]
 `nl_bq (b:cval) =
    let w = nl_bsubn onb (nl_bsq b) in
    let s = nl_bsqrt w in
    let q = nl_brecip (Cexp_snd s) in
    Cexp_pair (nl_and (nl_bpos w) (nl_and (Cexp_fst s) (Cexp_fst q)))
              (Cexp_snd q)`);;

let NL_BQ = prove
 (`!x b. nl_true (Cexp_fst (nl_bq b)) /\ nl_in (&nl_sc) x b
         ==> &0 < &1 - x * x /\
             nl_in (&nl_sc) (inv (sqrt (&1 - x * x))) (Cexp_snd (nl_bq b))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bq] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  SUBGOAL_THEN
    (subst [nl_one_ball,`onb:cval`]
      `nl_in (&nl_sc) (&1 - x * x) (nl_bsubn onb (nl_bsq b))`)
    ASSUME_TAC THENL [NL_IN6_TAC; ALL_TAC] THEN
  CONJ_TAC THENL
   [MATCH_MP_TAC NL_IN_POS THEN
    EXISTS_TAC (subst [nl_one_ball,`onb:cval`] `nl_bsubn onb (nl_bsq b)`) THEN
    ASM_REWRITE_TAC[];
    NL_IN6_TAC]);;

let nl_basn = new_definition
 `nl_basn (b:cval) =
    let q = nl_bq b in
    let a = nl_batn (nl_bmul b (Cexp_snd q)) in
    Cexp_pair (nl_and (Cexp_fst q) (Cexp_fst a)) (Cexp_snd a)`;;

let NL_BASN = prove
 (`!x b. nl_true (Cexp_fst (nl_basn b)) /\ nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc) (asn x) (Cexp_snd (nl_basn b))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_basn] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  MP_TAC (SPECL [`x:real`;`b:cval`] NL_BQ) THEN ASM_REWRITE_TAC[] THEN
  STRIP_TAC THEN ASM_SIMP_TAC[NL_ASN_ATN] THEN NL_IN6_TAC);;

(* pi / 2 as a ball, from the legacy interval of pi *)
let nl_halfpi_pnr,NL_HALFPI_BALL = nl_const_ball 10 `pi / &2`;;
let nl_halfpi_ball = nl_cv_ball nl_halfpi_pnr;;

let NL_IN_HALFPI = prove
 (list_mk_comb (`nl_in`,[`&nl_sc`;`pi / &2`;nl_halfpi_ball]),
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM; NL_HALFPI_BALL]);;

let (_ : unit) =
  let p,n,r = nl_halfpi_pnr in
  print_endline ("NLHALFPI " ^ string_of_num p ^ " " ^ string_of_num n ^ " " ^
                 string_of_num r);;

(* ---- the cell range inside (-1, 1) -------------------------------------------------- *)

let nl_blt1 = new_definition
 `nl_blt1 (b:cval) = Cexp_less (nl_up b) (Cexp_num nl_sc)`;;

let NL_BLT1 = prove
 (`!b. nl_true (nl_blt1 b) ==> iabs (nl_iv b) < &1`,
  GEN_TAC THEN REWRITE_TAC[nl_blt1] THEN
  DISCH_THEN (MP_TAC o MATCH_MP NL_TRUE_LESS) THEN
  REWRITE_TAC[NL_CVN_UP; nl_bup; NL_CVN_NUM] THEN
  REWRITE_TAC[nl_iv; nl_bm; Interval_arith.iabs;
              GSYM REAL_OF_NUM_LT; GSYM REAL_OF_NUM_ADD] THEN
  MP_TAC (SPEC `nl_bp b` REAL_POS) THEN MP_TAC (SPEC `nl_bn b` REAL_POS) THEN
  MP_TAC (SPEC `nl_br b` REAL_POS) THEN
  REWRITE_TAC[real_max; REAL_ARITH `--(a / b) = --a / b`] THEN
  SIMP_TAC[REAL_LT_LDIV_EQ; REAL_LE_DIV2_EQ; NL_SC_RPOS] THEN
  REPEAT DISCH_TAC THEN COND_CASES_TAC THEN ASM_REAL_ARITH_TAC);;

(* ---- the Taylor operations ---------------------------------------------------------------- *)

let nl_q3 q = nl_app2 `nl_bmul` q (nl_app2 `nl_bmul` q q);;

let nl_tasnop = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`]
 `nl_tasnop (a:cval) =
    let a1 = nl_basn va in
    let q1 = nl_bq va in
    let q2 = nl_bq dv in
    Cexp_pair
      (nl_and (nl_blt1 dv) (nl_and (Cexp_fst a1) (nl_and (Cexp_fst q1)
                                                         (Cexp_fst q2))))
      (nl_tcomp (Cexp_snd a1) (Cexp_snd q1) (Cexp_snd q2)
         (nl_bmul dv (nl_bmul (Cexp_snd q2)
                              (nl_bmul (Cexp_snd q2) (Cexp_snd q2)))) a)`);;

let nl_tacsop = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`; nl_halfpi_ball,`hpi:cval`]
 `nl_tacsop (a:cval) =
    let a1 = nl_basn va in
    let q1 = nl_bq va in
    let q2 = nl_bq dv in
    Cexp_pair
      (nl_and (nl_blt1 dv) (nl_and (Cexp_fst a1) (nl_and (Cexp_fst q1)
                                                         (Cexp_fst q2))))
      (nl_tcomp (nl_bsubn hpi (Cexp_snd a1)) (nl_bneg (Cexp_snd q1))
         (nl_bneg (Cexp_snd q2))
         (nl_bneg (nl_bmul dv (nl_bmul (Cexp_snd q2)
                                       (nl_bmul (Cexp_snd q2) (Cexp_snd q2)))))
         a)`);;

(* the common part of the two proofs: facts at the centre and at a point x *)
let NL_ARC_TAC comp_inst template =
  FIRST_ASSUM (fun th ->
    if nl_is_binv th then STRIP_ASSUME_TAC (NL_NORM_RULE th) else NO_TAC) THEN
  MP_TAC (ISPECL [`(f:real^6->real) (nl_ctr c)`; nl_va] NL_BQ) THEN
  MP_TAC (ISPECL [`(f:real^6->real) (nl_ctr c)`; nl_va] NL_BASN) THEN
  ASM_REWRITE_TAC[] THEN DISCH_TAC THEN STRIP_TAC THEN
  MP_TAC comp_inst THEN
  ANTS_TAC THENL
   [ASM_REWRITE_TAC[] THEN
    ASM_SIMP_TAC[NL_ACS_ATN] THEN
    REPEAT CONJ_TAC THENL
     [NL_IN6_TAC ORELSE
      (MATCH_MP_TAC NL_BSUBN THEN REWRITE_TAC[NL_IN_HALFPI] THEN
       ASM_SIMP_TAC[GSYM NL_ASN_ATN]);
      NL_IN6_TAC;
      X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN NL_SPEC_X_TAC THEN
      MP_TAC (ISPECL [`(f:real^6->real) x`; nl_dv] NL_BQ) THEN
      ASM_REWRITE_TAC[] THEN STRIP_TAC THEN
      ASM_SIMP_TAC[real_div; NL_SQRT_CUBE] THEN
      CONJ_TAC THEN NL_IN6_TAC];
    ALL_TAC] THEN
  STRIP_TAC THEN REWRITE_TAC[nl_tinv] THEN MATCH_MP_TAC template THEN
  EXISTS_TAC (mk_comb (`nl_iv`,nl_dv)) THEN
  ASM_REWRITE_TAC[NL_CELL_DOMAIN; NL_IV] THEN
  MATCH_MP_TAC NL_BLT1 THEN ASM_REWRITE_TAC[];;

let nl_q3dv =
  subst [nl_dv,`dv:cval`]
   `nl_bmul dv (nl_bmul (Cexp_snd (nl_bq dv))
                        (nl_bmul (Cexp_snd (nl_bq dv)) (Cexp_snd (nl_bq dv))))`;;

let NL_TASNOP = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tasnop a))
           ==> nl_tinv c (\x. asn (f x)) (Cexp_snd (nl_tasnop a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tasnop] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  NL_ARC_TAC
    (BETA_RULE (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`] `Cexp_snd (nl_basn va)`;
       subst [nl_va,`va:cval`] `Cexp_snd (nl_bq va)`;
       subst [nl_dv,`dv:cval`] `Cexp_snd (nl_bq dv)`;
       nl_q3dv;
       `asn ((f:real^6->real) (nl_ctr c))`;
       `inv (sqrt (&1 - (f:real^6->real) (nl_ctr c) * f (nl_ctr c)))`;
       `\t:real. inv (sqrt (&1 - t * t))`;
       `\t:real. t / sqrt ((&1 - t * t) pow 3)`] NL_TCOMP))
    NL_MK_ASN);;

let NL_TACSOP = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tacsop a))
           ==> nl_tinv c (\x. acs (f x)) (Cexp_snd (nl_tacsop a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tacsop] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  NL_ARC_TAC
    (BETA_RULE (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`; nl_halfpi_ball,`hpi:cval`]
         `nl_bsubn hpi (Cexp_snd (nl_basn va))`;
       subst [nl_va,`va:cval`] `nl_bneg (Cexp_snd (nl_bq va))`;
       subst [nl_dv,`dv:cval`] `nl_bneg (Cexp_snd (nl_bq dv))`;
       mk_comb (`nl_bneg`,nl_q3dv);
       `acs ((f:real^6->real) (nl_ctr c))`;
       `--inv (sqrt (&1 - (f:real^6->real) (nl_ctr c) * f (nl_ctr c)))`;
       `\t:real. --inv (sqrt (&1 - t * t))`;
       `\t:real. --(t / sqrt ((&1 - t * t) pow 3))`] NL_TCOMP))
    NL_MK_ACS);;

(* ---- the jet operations -------------------------------------------------------------------- *)

let nl_kasn = nl_kunary "nl_kasn" `nl_tasnop`;;
let nl_kacs = nl_kunary "nl_kacs" `nl_tacsop`;;

let NL_KASN = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. asn (f x)) (nl_kasn c a)`,
  NL_KUN_TAC nl_kasn NL_TASNOP);;

let NL_KACS = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. acs (f x)) (nl_kacs c a)`,
  NL_KUN_TAC nl_kacs NL_TACSOP);;

print_endline "V5A_LOADED";;
