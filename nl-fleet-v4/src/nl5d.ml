(* ========================================================================== *)
(* nl5d: flagged square root of a ball.  The integer square root is an        *)
(* untrusted helper: its results are checked by squaring.                     *)
(* ========================================================================== *)

let nl_isqrt_step = new_definition
 `nl_isqrt_step (n:cval) (x:cval) =
    Cexp_div (Cexp_add x (Cexp_div n x)) (Cexp_num 2)`;;

let nl_isqrt_loop = define
 `(nl_isqrt_loop (Cexp_num k) (n:cval) (x:cval) (y:cval) = x) /\
  (nl_isqrt_loop (Cexp_pair h t) n x y =
     Cexp_if (Cexp_less y x)
       (nl_isqrt_loop t n y (nl_isqrt_step n y)) x)`;;

let NL_ISQRT_LOOP_COMPUTE = prove
 (`!fuel n x y.
     nl_isqrt_loop fuel n x y =
     Cexp_if (Cexp_ispair fuel)
       (Cexp_if (Cexp_less y x)
         (nl_isqrt_loop (Cexp_snd fuel) n y (nl_isqrt_step n y)) x)
       x`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `fuel:cval` THEN
  REWRITE_TAC[nl_isqrt_loop; cexp_if_def; cexp_ispair_def; cexp_snd_def]);;

let nl_fuel_term n =
  let rec go k acc =
    if k = 0 then acc
    else go (k - 1) (list_mk_comb (`Cexp_pair`,[`Cexp_num 0`;acc])) in
  go n `Cexp_num 0`;;

let nl_isqrt =
  new_definition
    (mk_eq (`(nl_isqrt:cval->cval) n`,
       subst [nl_fuel_term 80,`fuel:cval`]
        `nl_isqrt_loop fuel n
           (nl_isqrt_step n (Cexp_mul (Cexp_num nl_sc) (Cexp_num 1024)))
           (nl_isqrt_step n
             (nl_isqrt_step n (Cexp_mul (Cexp_num nl_sc) (Cexp_num 1024))))`));;

let nl_bsqrt = new_definition
 `nl_bsqrt (b:cval) =
    let p = Cexp_fst (Cexp_fst b) in
    let n = Cexp_snd (Cexp_fst b) in
    let r = Cexp_snd b in
    let l = Cexp_mul (Cexp_sub p (Cexp_add n r)) (Cexp_num nl_sc) in
    let h = Cexp_mul (Cexp_sub (Cexp_add p r) n) (Cexp_num nl_sc) in
    let s = nl_isqrt l in
    let t = Cexp_add (nl_isqrt h) (Cexp_num 1) in
    let m = Cexp_div (Cexp_add s t) (Cexp_num 2) in
    Cexp_pair
      (nl_and (Cexp_less (Cexp_add n r) (Cexp_add p (Cexp_num 1)))
        (nl_and (Cexp_less (Cexp_mul s s) (Cexp_add l (Cexp_num 1)))
                (Cexp_less h (Cexp_add (Cexp_mul t t) (Cexp_num 1)))))
      (Cexp_pair (Cexp_pair m (Cexp_num 0)) (Cexp_sub t m))`;;

let NL_SQRT_RANGE = prove
 (`!x k s t l h:real.
     &0 < k /\ &0 <= s /\ &0 <= t /\ &0 <= l /\
     l <= (x * k) * k /\ (x * k) * k <= h /\ s * s <= l /\ h <= t * t
     ==> &0 <= x /\ s <= sqrt x * k /\ sqrt x * k <= t`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN
  SUBGOAL_THEN `&0 <= x` ASSUME_TAC THENL
   [SUBGOAL_THEN `&0 <= x * (k * k)` MP_TAC THENL
     [ASM_REAL_ARITH_TAC; ALL_TAC] THEN
    SUBGOAL_THEN `&0 < k * k` MP_TAC THENL
     [ASM_SIMP_TAC[REAL_LT_MUL]; ALL_TAC] THEN
    SIMP_TAC[REAL_LE_MUL_EQ; REAL_MUL_SYM] THEN
    MESON_TAC[REAL_LE_MUL_EQ; REAL_MUL_SYM]; ALL_TAC] THEN
  ASM_REWRITE_TAC[] THEN
  SUBGOAL_THEN `&0 <= sqrt x * k /\ (sqrt x * k) * (sqrt x * k) = (x * k) * k`
   STRIP_ASSUME_TAC THENL
   [CONJ_TAC THENL
     [MATCH_MP_TAC REAL_LE_MUL THEN
      ASM_SIMP_TAC[SQRT_POS_LE; REAL_LT_IMP_LE];
      MP_TAC (SPEC `x:real` SQRT_POW_2) THEN ASM_REWRITE_TAC[] THEN
      REWRITE_TAC[REAL_POW_2] THEN CONV_TAC REAL_RING]; ALL_TAC] THEN
  CONJ_TAC THEN
  MATCH_MP_TAC (REAL_ARITH `abs a <= abs b /\ &0 <= a /\ &0 <= b ==> a <= b`) THEN
  ASM_REWRITE_TAC[REAL_LE_SQUARE_ABS; REAL_POW_2] THEN ASM_REAL_ARITH_TAC);;

print_endline "NL5D_LOADED";;
