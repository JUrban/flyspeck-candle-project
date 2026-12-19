(* ========================================================================== *)
(* nl5i: the arctangent series on [-1/8, 1/8] (real lemmas).                  *)
(* ========================================================================== *)

let nl_atn_horner = new_definition
 `nl_atn_horner (t:real) =
    t * (&1 - (t * t) * (inv (&3) - (t * t) * (inv (&5) - (t * t) *
        (inv (&7) - (t * t) * (inv (&9) - (t * t) *
        (inv (&11) - (t * t) * inv (&13)))))))`;;

let NL_ATN_HORNER = prove
 (`!t. sum (0..6) (\i. (-- &1 pow i / &(2 * i + 1)) * t pow (2 * i + 1)) =
       nl_atn_horner t`,
  GEN_TAC THEN REWRITE_TAC[nl_atn_horner] THEN
  CONV_TAC (LAND_CONV EXPAND_SUM_CONV) THEN
  CONV_TAC NUM_REDUCE_CONV THEN CONV_TAC REAL_RAT_REDUCE_CONV THEN
  REWRITE_TAC[real_div] THEN CONV_TAC REAL_RAT_REDUCE_CONV THEN
  REAL_ARITH_TAC);;

let NL_ATN_REM = prove
 (`!t. abs t < inv (&8) ==> abs t pow 15 / &15 * &nl_sc <= &1`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC REAL_LE_TRANS THEN
  EXISTS_TAC `inv (&8) pow 15 / &15 * &nl_sc` THEN CONJ_TAC THENL
   [MATCH_MP_TAC REAL_LE_RMUL THEN REWRITE_TAC[REAL_POS] THEN
    REWRITE_TAC[real_div] THEN MATCH_MP_TAC REAL_LE_RMUL THEN
    CONJ_TAC THENL [ALL_TAC; CONV_TAC REAL_RAT_REDUCE_CONV] THEN
    MATCH_MP_TAC REAL_POW_LE2 THEN ASM_REAL_ARITH_TAC;
    REWRITE_TAC[nl_sc] THEN CONV_TAC REAL_RAT_REDUCE_CONV]);;

let NL_ATN_SERIES = prove
 (`!t. abs t < inv (&8)
       ==> abs ((atn t - nl_atn_horner t) * &nl_sc) <= &1`,
  REPEAT STRIP_TAC THEN
  REWRITE_TAC[REAL_ABS_MUL; REAL_ABS_NUM] THEN
  MATCH_MP_TAC REAL_LE_TRANS THEN
  EXISTS_TAC `abs t pow 15 / &15 * &nl_sc` THEN
  ASM_SIMP_TAC[NL_ATN_REM] THEN
  MATCH_MP_TAC REAL_LE_RMUL THEN REWRITE_TAC[REAL_POS] THEN
  MP_TAC (SPECL [`6`;`t:real`] Atn.atn_poly_bound) THEN
  REWRITE_TAC[NL_ATN_HORNER] THEN CONV_TAC NUM_REDUCE_CONV THEN
  DISCH_THEN MATCH_MP_TAC THEN ASM_REAL_ARITH_TAC);;

print_endline "NL5I_LOADED";;
