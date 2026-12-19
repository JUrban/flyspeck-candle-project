(* ========================================================================== *)
(* nl5a: scalar helpers: doubling and reciprocal of balls.                    *)
(* ========================================================================== *)

let nl_bdouble = new_definition
 `nl_bdouble (a:cval) =
    Cexp_pair
      (Cexp_pair (Cexp_mul (Cexp_num 2) (Cexp_fst (Cexp_fst a)))
                 (Cexp_mul (Cexp_num 2) (Cexp_snd (Cexp_fst a))))
      (Cexp_mul (Cexp_num 2) (Cexp_snd a))`;;

let NL_BDOUBLE = prove
 (`!s x a. nl_in s x a ==> nl_in s (&2 * x) (nl_bdouble a)`,
  REPEAT GEN_TAC THEN NL_UNFOLD_TAC [nl_bdouble] THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_MUL] THEN REAL_ARITH_TAC);;

(* Reciprocal of a positive scaled range [l,h]:  a <= sc^2/X <= b.          *)
let NL_INV_RANGE = prove
 (`!l h a b k X:real.
     &0 < l /\ l <= X /\ X <= h /\ &0 < k /\ &0 <= a /\ &0 <= b /\
     a * h <= k * k /\ k * k <= b * l
     ==> a <= inv (X / k) * k /\ inv (X / k) * k <= b`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN
  SUBGOAL_THEN `&0 < X` ASSUME_TAC THENL [ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  SUBGOAL_THEN `inv (X / k) * k = (k * k) / X` SUBST1_TAC THENL
   [UNDISCH_TAC `&0 < X` THEN UNDISCH_TAC `&0 < k` THEN
    CONV_TAC REAL_FIELD; ALL_TAC] THEN
  ASM_SIMP_TAC[REAL_LE_RDIV_EQ; REAL_LE_LDIV_EQ] THEN CONJ_TAC THENL
   [MATCH_MP_TAC REAL_LE_TRANS THEN EXISTS_TAC `a * h:real` THEN
    ASM_REWRITE_TAC[] THEN MATCH_MP_TAC REAL_LE_LMUL THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC REAL_LE_TRANS THEN EXISTS_TAC `b * l:real` THEN
    ASM_REWRITE_TAC[] THEN MATCH_MP_TAC REAL_LE_LMUL THEN ASM_REWRITE_TAC[]]);;

print_endline "NL5A_LOADED";;
