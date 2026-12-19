(* ========================================================================== *)
(* nl5h: arctangent of a ball: four half-angle reductions and a 7-term        *)
(* alternating series (Solovyev's atn_halfatn4 and atn_poly_bound).           *)
(* ========================================================================== *)

let NL_IN_INVK = prove
 (`!k. ~(k = 0)
       ==> nl_in (&nl_sc) (inv (&k))
             (Cexp_pair (Cexp_pair (Cexp_div (Cexp_num nl_sc) (Cexp_num k))
                                   (Cexp_num 0)) (Cexp_num 1))`,
  REPEAT STRIP_TAC THEN
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ] THEN REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[REAL_SUB_RZERO] THEN
  SUBGOAL_THEN `&0 < &k` ASSUME_TAC THENL
   [REWRITE_TAC[REAL_OF_NUM_LT] THEN ASM_ARITH_TAC; ALL_TAC] THEN
  MATCH_MP_TAC NL_ABS_SCALE THEN EXISTS_TAC `&k` THEN ASM_REWRITE_TAC[] THEN
  SUBGOAL_THEN `(inv (&k) * &nl_sc - &(nl_sc DIV k)) * &k =
                &nl_sc - &(nl_sc DIV k) * &k` SUBST1_TAC THENL
   [UNDISCH_TAC `&0 < &k` THEN CONV_TAC REAL_FIELD; ALL_TAC] THEN
  MP_TAC (SPECL [`nl_sc`;`k:num`] NL_DIV_BOUNDS) THEN ASM_REWRITE_TAC[] THEN
  REAL_ARITH_TAC);;

let NL_IN_WIDEN = prove
 (`!s x y a e. nl_in s y a /\ abs ((x - y) * s) <= &(nl_cvn e)
     ==> nl_in s x (Cexp_pair (Cexp_fst a) (Cexp_add (Cexp_snd a) e))`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_in; NL_BM_MID] THEN REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[GSYM nl_br; GSYM REAL_OF_NUM_ADD] THEN REAL_ARITH_TAC);;

let nl_bhalf = new_definition
 (subst [nl_one_ball,`onb:cval`]
 `nl_bhalf (b:cval) =
    let s = nl_bsqrt (nl_badd onb (nl_bmul b b)) in
    let r = nl_brecip (nl_badd (Cexp_snd s) onb) in
    Cexp_pair (nl_and (Cexp_fst s) (Cexp_fst r)) (nl_bmul b (Cexp_snd r))`);;

let NL_HALFATN = prove
 (`!x. halfatn x = x * inv (sqrt (&1 + x * x) + &1)`,
  REWRITE_TAC[Atn.halfatn; real_div; REAL_POW_2]);;

let NL_BHALF = prove
 (`!x b. nl_true (Cexp_fst (nl_bhalf b)) /\ nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc) (halfatn x) (Cexp_snd (nl_bhalf b))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bhalf; NL_HALFATN] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  NL_IN2_TAC);;

print_endline "NL5H_LOADED";;
