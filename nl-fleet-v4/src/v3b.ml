(* ========================================================================== *)
(* v3b: matan for arguments near zero (|x| < 1/8) by its power series, and    *)
(* the combined operation: series when the whole ball is inside (-1/8, 1/8),  *)
(* the positive-argument formulas of v3a otherwise.                           *)
(*   matan x  = sum_k (-1)^k x^k / (2k+1)                                     *)
(*   dmatan x = sum_i (-1)^(i+1) (i+1)/(2i+3) x^i                             *)
(* with the library remainders (matan_abs1_bound,                             *)
(* matan_real_derivative_abs1_bound).                                         *)
(* ========================================================================== *)

let nl_rmul = `( * ):real->real->real`;;
let nl_rsub = `(-):real->real->real`;;
let nl_rnum k = mk_comb (`real_of_num`,mk_small_numeral k);;
let nl_rinv k = mk_comb (`inv:real->real`,nl_rnum k);;
let nl_rrat a k = mk_binop `(/):real->real->real` (nl_rnum a) (nl_rnum k);;

(* ---- real Horner forms ----------------------------------------------------- *)

(* 1 - x*(1/3 - x*(1/5 - ... - x*(1/25))) : 13 terms *)
let nl_mat_horner_tm =
  let x = `x:real` in
  let rec h k =
    if k = 25 then nl_rinv 25
    else mk_binop nl_rsub (nl_rinv k) (mk_binop nl_rmul x (h (k + 2))) in
  mk_binop nl_rsub `&1` (mk_binop nl_rmul x (h 3));;

let nl_mat_horner = new_definition
  (mk_eq (`(nl_mat_horner:real->real) x`,nl_mat_horner_tm));;

(* --(1/3 - x*(2/5 - x*(3/7 - ... - x*(14/29)))) : 14 terms *)
let nl_dmat_horner_tm =
  let x = `x:real` in
  let rec h i =
    if i = 13 then nl_rrat 14 29
    else mk_binop nl_rsub (nl_rrat (i + 1) (2 * i + 3))
           (mk_binop nl_rmul x (h (i + 1))) in
  mk_comb (`(--):real->real`,h 0);;

let nl_dmat_horner = new_definition
  (mk_eq (`(nl_dmat_horner:real->real) x`,nl_dmat_horner_tm));;

let NL_MAT_HORNER = prove
 (`!x. sum (0..12) (\k. (-- &1 pow k / &(2 * k + 1)) * x pow k) =
       nl_mat_horner x`,
  GEN_TAC THEN REWRITE_TAC[nl_mat_horner] THEN
  CONV_TAC (LAND_CONV EXPAND_SUM_CONV) THEN
  CONV_TAC NUM_REDUCE_CONV THEN CONV_TAC REAL_RAT_REDUCE_CONV THEN
  REWRITE_TAC[real_div] THEN CONV_TAC REAL_RAT_REDUCE_CONV THEN
  REAL_ARITH_TAC);;

let NL_DMAT_HORNER = prove
 (`!x. sum (0..13)
         (\i. (-- &1 pow (SUC i) * &(SUC i) / &(2 * i + 3)) * x pow i) =
       nl_dmat_horner x`,
  GEN_TAC THEN REWRITE_TAC[nl_dmat_horner] THEN
  CONV_TAC (LAND_CONV EXPAND_SUM_CONV) THEN
  CONV_TAC NUM_REDUCE_CONV THEN CONV_TAC REAL_RAT_REDUCE_CONV THEN
  REWRITE_TAC[real_div] THEN CONV_TAC REAL_RAT_REDUCE_CONV THEN
  REAL_ARITH_TAC);;

(* ---- remainders ---------------------------------------------------------------- *)

let NL_MAT_REM = prove
 (`!x. abs x < &1 / &8
       ==> abs x pow 13 / (&27 * (&1 - abs x)) * &nl_sc <= &1`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN `abs x pow 13 <= (&1 / &8) pow 13` ASSUME_TAC THENL
   [MATCH_MP_TAC REAL_POW_LE2 THEN ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  SUBGOAL_THEN `&0 < &27 * (&1 - abs x)` ASSUME_TAC THENL
   [ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  REWRITE_TAC[REAL_ARITH `x / y * z = (x * z) / y`] THEN
  ASM_SIMP_TAC[REAL_LE_LDIV_EQ] THEN
  MATCH_MP_TAC REAL_LE_TRANS THEN
  EXISTS_TAC `(&1 / &8) pow 13 * &nl_sc` THEN CONJ_TAC THENL
   [MATCH_MP_TAC REAL_LE_RMUL THEN ASM_REWRITE_TAC[REAL_POS];
    REWRITE_TAC[nl_sc] THEN CONV_TAC REAL_RAT_REDUCE_CONV THEN
    ASM_REAL_ARITH_TAC]);;

let NL_DMAT_REM = prove
 (`!x. abs x < &1 / &8
       ==> abs x pow 14 / (&2 * (&1 - abs x)) * &nl_sc <= &1`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN `abs x pow 14 <= (&1 / &8) pow 14` ASSUME_TAC THENL
   [MATCH_MP_TAC REAL_POW_LE2 THEN ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  SUBGOAL_THEN `&0 < &2 * (&1 - abs x)` ASSUME_TAC THENL
   [ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  REWRITE_TAC[REAL_ARITH `x / y * z = (x * z) / y`] THEN
  ASM_SIMP_TAC[REAL_LE_LDIV_EQ] THEN
  MATCH_MP_TAC REAL_LE_TRANS THEN
  EXISTS_TAC `(&1 / &8) pow 14 * &nl_sc` THEN CONJ_TAC THENL
   [MATCH_MP_TAC REAL_LE_RMUL THEN ASM_REWRITE_TAC[REAL_POS];
    REWRITE_TAC[nl_sc] THEN CONV_TAC REAL_RAT_REDUCE_CONV THEN
    ASM_REAL_ARITH_TAC]);;

let NL_MAT_SERIES = prove
 (`!x. abs x < &1 / &8
       ==> abs ((matan x - nl_mat_horner x) * &nl_sc) <= &1`,
  REPEAT STRIP_TAC THEN
  REWRITE_TAC[REAL_ABS_MUL; REAL_ABS_NUM] THEN
  MATCH_MP_TAC REAL_LE_TRANS THEN
  EXISTS_TAC `abs x pow 13 / (&27 * (&1 - abs x)) * &nl_sc` THEN
  ASM_SIMP_TAC[NL_MAT_REM] THEN
  MATCH_MP_TAC REAL_LE_RMUL THEN REWRITE_TAC[REAL_POS] THEN
  MP_TAC (SPECL [`12`;`x:real`] Matan.matan_abs1_bound) THEN
  REWRITE_TAC[NL_MAT_HORNER] THEN CONV_TAC NUM_REDUCE_CONV THEN
  DISCH_THEN MATCH_MP_TAC THEN ASM_REAL_ARITH_TAC);;

let NL_DMAT_SERIES = prove
 (`!x. abs x < &1 / &8
       ==> abs ((dmatan x - nl_dmat_horner x) * &nl_sc) <= &1`,
  REPEAT STRIP_TAC THEN
  REWRITE_TAC[REAL_ABS_MUL; REAL_ABS_NUM; Matan.dmatan] THEN
  MATCH_MP_TAC REAL_LE_TRANS THEN
  EXISTS_TAC `abs x pow 14 / (&2 * (&1 - abs x)) * &nl_sc` THEN
  ASM_SIMP_TAC[NL_DMAT_REM] THEN
  MATCH_MP_TAC REAL_LE_RMUL THEN REWRITE_TAC[REAL_POS] THEN
  MP_TAC (SPECL [`x:real`;`13`] Matan.matan_real_derivative_abs1_bound) THEN
  REWRITE_TAC[NL_DMAT_HORNER] THEN CONV_TAC NUM_REDUCE_CONV THEN
  DISCH_THEN MATCH_MP_TAC THEN ASM_REAL_ARITH_TAC);;

(* ---- rational constants as balls -------------------------------------------------- *)

let NL_IN_RATK = prove
 (`!a k. ~(k = 0)
         ==> nl_in (&nl_sc) (&a / &k)
               (Cexp_pair
                 (Cexp_pair (Cexp_div (Cexp_mul (Cexp_num nl_sc) (Cexp_num a))
                                      (Cexp_num k))
                            (Cexp_num 0)) (Cexp_num 1))`,
  REPEAT STRIP_TAC THEN
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ] THEN REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[REAL_SUB_RZERO] THEN
  SUBGOAL_THEN `&0 < &k` ASSUME_TAC THENL
   [REWRITE_TAC[REAL_OF_NUM_LT] THEN ASM_ARITH_TAC; ALL_TAC] THEN
  MATCH_MP_TAC NL_ABS_SCALE THEN EXISTS_TAC `&k` THEN ASM_REWRITE_TAC[] THEN
  SUBGOAL_THEN `(&a / &k * &nl_sc - &((nl_sc * a) DIV k)) * &k =
                &(nl_sc * a) - &((nl_sc * a) DIV k) * &k` SUBST1_TAC THENL
   [REWRITE_TAC[GSYM REAL_OF_NUM_MUL] THEN UNDISCH_TAC `&0 < &k` THEN
    CONV_TAC REAL_FIELD; ALL_TAC] THEN
  MP_TAC (SPECL [`nl_sc * a`;`k:num`] NL_DIV_BOUNDS) THEN ASM_REWRITE_TAC[] THEN
  REAL_ARITH_TAC);;

let nl_ratk_ball a k =
  subst [mk_small_numeral a,`a:num`; mk_small_numeral k,`k:num`]
   `Cexp_pair
      (Cexp_pair (Cexp_div (Cexp_mul (Cexp_num nl_sc) (Cexp_num a))
                           (Cexp_num k))
                 (Cexp_num 0)) (Cexp_num 1)`;;

(* ---- ball Horner forms ------------------------------------------------------------- *)

let nl_mat_poly_ball =
  let b = `b:cval` in
  let rec h k =
    if k = 25 then nl_invk_ball 25
    else nl_app2 `nl_bsubn` (nl_invk_ball k) (nl_app2 `nl_bmul` b (h (k + 2))) in
  nl_app2 `nl_bsubn` nl_one_ball (nl_app2 `nl_bmul` b (h 3));;

let nl_dmat_poly_ball =
  let b = `b:cval` in
  let rec h i =
    if i = 13 then nl_ratk_ball 14 29
    else nl_app2 `nl_bsubn` (nl_ratk_ball (i + 1) (2 * i + 3))
           (nl_app2 `nl_bmul` b (h (i + 1))) in
  mk_comb (`nl_bneg`,h 0);;

let nl_mat_poly = new_definition
  (mk_eq (`(nl_mat_poly:cval->cval) b`,nl_mat_poly_ball));;
let nl_dmat_poly = new_definition
  (mk_eq (`(nl_dmat_poly:cval->cval) b`,nl_dmat_poly_ball));;

let rec NL_IN5_TAC gl =
  (FIRST_ASSUM ACCEPT_TAC ORELSE
   (MATCH_MP_TAC NL_BMUL THEN CONJ_TAC THEN NL_IN5_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUBN THEN CONJ_TAC THEN NL_IN5_TAC) ORELSE
   (MATCH_MP_TAC NL_BNEG THEN NL_IN5_TAC) ORELSE
   (MATCH_ACCEPT_TAC NL_IN_ONE) ORELSE
   (MATCH_MP_TAC NL_IN_INVK THEN CONV_TAC NUM_REDUCE_CONV) ORELSE
   (MATCH_MP_TAC NL_IN_RATK THEN CONV_TAC NUM_REDUCE_CONV)) gl;;

let NL_MAT_POLY = prove
 (`!x b. nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc) (nl_mat_horner x) (nl_mat_poly b)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[nl_mat_horner; nl_mat_poly] THEN
  NL_IN5_TAC);;

let NL_DMAT_POLY = prove
 (`!x b. nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc) (nl_dmat_horner x) (nl_dmat_poly b)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[nl_dmat_horner; nl_dmat_poly] THEN
  NL_IN5_TAC);;

(* ---- the small-argument evaluation ---------------------------------------------------- *)

let nl_bsmall = new_definition
 `nl_bsmall (b:cval) =
    Cexp_less (nl_up b) (Cexp_div (Cexp_num nl_sc) (Cexp_num 8))`;;

let NL_BSMALL = prove
 (`!x b. nl_true (nl_bsmall b) /\ nl_in (&nl_sc) x b ==> abs x < &1 / &8`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bsmall] THEN
  DISCH_THEN (CONJUNCTS_THEN2 (MP_TAC o MATCH_MP NL_TRUE_LESS) MP_TAC) THEN
  REWRITE_TAC[NL_CVN_UP; nl_bup] THEN REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[NL_IN_EXPAND; nl_sc] THEN CONV_TAC NUM_REDUCE_CONV THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_LT; GSYM REAL_OF_NUM_ADD] THEN
  MP_TAC (SPEC `nl_bp b` REAL_POS) THEN MP_TAC (SPEC `nl_bn b` REAL_POS) THEN
  MP_TAC (SPEC `nl_br b` REAL_POS) THEN REAL_ARITH_TAC);;

let nl_bmat0 = new_definition
 `nl_bmat0 (b:cval) =
    let m = nl_mat_poly b in
    let d = nl_dmat_poly b in
    Cexp_pair (nl_bsmall b)
      (Cexp_pair
        (Cexp_pair (Cexp_fst m) (Cexp_add (Cexp_snd m) (Cexp_num 1)))
        (Cexp_pair (Cexp_fst d) (Cexp_add (Cexp_snd d) (Cexp_num 1))))`;;

let NL_BMAT0 = prove
 (`!x b. nl_true (Cexp_fst (nl_bmat0 b)) /\ nl_in (&nl_sc) x b
         ==> abs x < &1 / &8 /\
             nl_in (&nl_sc) (matan x) (Cexp_fst (Cexp_snd (nl_bmat0 b))) /\
             nl_in (&nl_sc) (dmatan x) (Cexp_snd (Cexp_snd (nl_bmat0 b)))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bmat0] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def] THEN STRIP_TAC THEN
  SUBGOAL_THEN `abs x < &1 / &8` ASSUME_TAC THENL
   [MATCH_MP_TAC NL_BSMALL THEN EXISTS_TAC `b:cval` THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  ASM_REWRITE_TAC[] THEN CONJ_TAC THEN MATCH_MP_TAC NL_IN_WIDEN THENL
   [EXISTS_TAC `nl_mat_horner x` THEN
    ASM_SIMP_TAC[NL_MAT_POLY; NL_CVN_NUM; NL_MAT_SERIES];
    EXISTS_TAC `nl_dmat_horner x` THEN
    ASM_SIMP_TAC[NL_DMAT_POLY; NL_CVN_NUM; NL_DMAT_SERIES]]);;

(* ---- series near zero, positive formulas otherwise ------------------------------------- *)

let nl_bmatx = new_definition
 `nl_bmatx (b:cval) = Cexp_if (nl_bsmall b) (nl_bmat0 b) (nl_bmat b)`;;

let NL_BMATX = prove
 (`!x b. nl_true (Cexp_fst (nl_bmatx b)) /\ nl_in (&nl_sc) x b
         ==> -- &1 / &5 <= x /\
             nl_in (&nl_sc) (matan x) (Cexp_fst (Cexp_snd (nl_bmatx b))) /\
             nl_in (&nl_sc) (dmatan x) (Cexp_snd (Cexp_snd (nl_bmatx b)))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bmatx; NL_IF] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN (fun th ->
    MP_TAC (try MATCH_MP NL_BMAT0 th with Failure _ -> MATCH_MP NL_BMAT th)) THEN
  STRIP_TAC THEN ASM_REWRITE_TAC[] THEN ASM_REAL_ARITH_TAC);;

let NL_DDMATAN_IN2 = prove
 (mk_forall (`x:real`,
    mk_imp (`-- &1 / &5 <= x`,
      list_mk_comb (`nl_in`,[`&nl_sc`;`ddmatan x`;nl_r65_ball]))),
  GEN_TAC THEN DISCH_TAC THEN
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM; nl_sc;
              Matan.ddmatan] THEN
  MP_TAC (SPEC `x:real` Matan.matan_d2_bound) THEN
  ANTS_TAC THENL
   [REWRITE_TAC[DECIMAL] THEN ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  REWRITE_TAC[DECIMAL] THEN REAL_ARITH_TAC);;

(* the cell range of the argument stays above -1 *)
let nl_bgtm1 = new_definition
 `nl_bgtm1 (b:cval) =
    Cexp_less (Cexp_add (Cexp_snd (Cexp_fst b)) (Cexp_snd b))
              (Cexp_add (Cexp_fst (Cexp_fst b)) (Cexp_num nl_sc))`;;

let NL_BGTM1 = prove
 (`!b. nl_true (nl_bgtm1 b) ==> interval_gt (-- &1) (nl_iv b)`,
  GEN_TAC THEN REWRITE_TAC[nl_bgtm1] THEN
  DISCH_THEN (MP_TAC o MATCH_MP NL_TRUE_LESS) THEN
  REWRITE_TAC NL_CVN THEN REWRITE_TAC[GSYM nl_bp; GSYM nl_bn; GSYM nl_br] THEN
  REWRITE_TAC[nl_iv; nl_bm; Interval_arith.interval_gt;
              GSYM REAL_OF_NUM_LT; GSYM REAL_OF_NUM_ADD] THEN
  SIMP_TAC[REAL_LT_RDIV_EQ; NL_SC_RPOS] THEN REAL_ARITH_TAC);;

(* ---- the Taylor operation ----------------------------------------------------------------- *)

let nl_tmatop = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`; nl_r65_ball,`r65:cval`]
 `nl_tmatop (a:cval) =
    let m1 = nl_bmatx va in
    let m2 = nl_bmatx dv in
    Cexp_pair
      (nl_and (nl_bgtm1 dv) (nl_and (Cexp_fst m1) (Cexp_fst m2)))
      (nl_tcomp (Cexp_fst (Cexp_snd m1)) (Cexp_snd (Cexp_snd m1))
                (Cexp_snd (Cexp_snd m2)) r65 a)`);;

let NL_TMATOP = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tmatop a))
           ==> nl_tinv c (\x. matan (f x)) (Cexp_snd (nl_tmatop a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tmatop] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  FIRST_ASSUM (fun th ->
    if nl_is_binv th then STRIP_ASSUME_TAC (NL_NORM_RULE th) else NO_TAC) THEN
  MP_TAC (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`] `Cexp_fst (Cexp_snd (nl_bmatx va))`;
       subst [nl_va,`va:cval`] `Cexp_snd (Cexp_snd (nl_bmatx va))`;
       subst [nl_dv,`dv:cval`] `Cexp_snd (Cexp_snd (nl_bmatx dv))`;
       nl_r65_ball;
       `matan ((f:real^6->real) (nl_ctr c))`;
       `dmatan ((f:real^6->real) (nl_ctr c))`;
       `dmatan`; `ddmatan`] NL_TCOMP) THEN
  ANTS_TAC THENL
   [ASM_REWRITE_TAC[] THEN
    MP_TAC (ISPECL [`(f:real^6->real) (nl_ctr c)`; nl_va] NL_BMATX) THEN
    ASM_REWRITE_TAC[] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN NL_SPEC_X_TAC THEN
    MP_TAC (ISPECL [`(f:real^6->real) x`; nl_dv] NL_BMATX) THEN
    ASM_REWRITE_TAC[] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC NL_DDMATAN_IN2 THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  STRIP_TAC THEN REWRITE_TAC[nl_tinv] THEN MATCH_MP_TAC NL_MK_MATAN THEN
  EXISTS_TAC (mk_comb (`nl_iv`,nl_dv)) THEN
  ASM_REWRITE_TAC[NL_CELL_DOMAIN; NL_IV] THEN
  MATCH_MP_TAC NL_BGTM1 THEN ASM_REWRITE_TAC[]);;

(* ---- the jet operation ------------------------------------------------------------------------ *)

let nl_kmat = nl_kunary "nl_kmat" `nl_tmatop`;;

let NL_KMAT = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. matan (f x)) (nl_kmat c a)`,
  NL_KUN_TAC nl_kmat NL_TMATOP);;

print_endline "V3B_LOADED";;
