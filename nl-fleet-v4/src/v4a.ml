(* ========================================================================== *)
(* v4a: tighter second-derivative bounds for inv, sqrt and atn of a jet.      *)
(* The version-1 operations bound 1/V^2, 1/V^3, 1/((2 sqrt V)(2V)) and        *)
(* 1/(1+V^2) over the cell by the reciprocal of a ball product; a ball        *)
(* product of a wide ball with itself is much wider than the true range       *)
(* (V = m(1 +- 0.2): the ball of V^3 reaches down to 0.27 m^3, the true       *)
(* minimum is 0.51 m^3), so the bounds were 1.5-2 times too large and the     *)
(* cells had to be much smaller.  Here: products of the reciprocal ball       *)
(* (exact upper end) and an exact square for atn.  Measured with the exact    *)
(* C mirror (csearch/nlsearch4): 9-46% fewer leaves, same cost per leaf.      *)
(* ========================================================================== *)

(* ---- exact square of a ball ------------------------------------------------- *)

let nl_bsqraw = new_definition
 `nl_bsqraw (b:cval) =
    let p = Cexp_fst (Cexp_fst b) in
    let n = Cexp_snd (Cexp_fst b) in
    let r = Cexp_snd b in
    let hi = Cexp_add (Cexp_add p n) r in
    let lo = Cexp_add (Cexp_sub p (Cexp_add n r)) (Cexp_sub n (Cexp_add p r)) in
    let h2 = Cexp_mul hi hi in
    let l2 = Cexp_mul lo lo in
    Cexp_pair
      (Cexp_pair (Cexp_div (Cexp_add l2 h2) (Cexp_num 2)) (Cexp_num 0))
      (Cexp_add (Cexp_div (Cexp_sub h2 l2) (Cexp_num 2)) (Cexp_num 2))`;;

let nl_bsq = new_definition
 `nl_bsq (b:cval) = nl_bround (nl_bsqraw b)`;;

let NL_SQ_ABS = prove
 (`!x:real. x * x = abs x * abs x`,
  GEN_TAC THEN REWRITE_TAC[GSYM REAL_ABS_MUL] THEN
  CONV_TAC SYM_CONV THEN REWRITE_TAC[REAL_ABS_REFL; REAL_LE_SQUARE]);;

(* |X - (p - n)| <= r  gives  lo <= |X| <= hi  for the two natural numbers *)
let NL_ABS_RANGE = prove
 (`!X p n r.
     abs (X - (&p - &n)) <= &r
     ==> &((p - (n + r)) + (n - (p + r))) <= abs X /\
         abs X <= &((p + n) + r)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN
  ASSUME_TAC (SPEC `p:num` REAL_POS) THEN
  ASSUME_TAC (SPEC `n:num` REAL_POS) THEN
  ASSUME_TAC (SPEC `r:num` REAL_POS) THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN
  DISJ_CASES_TAC (ARITH_RULE
    `(n:num) + r <= p \/ p + r <= n \/ (p < n + r /\ n < p + r)`) THENL
   [SUBGOAL_THEN `(n:num) - (p + r) = 0` SUBST1_TAC THENL
     [UNDISCH_TAC `(n:num) + r <= p` THEN ARITH_TAC; ALL_TAC] THEN
    ASM_SIMP_TAC[GSYM REAL_OF_NUM_SUB] THEN
    REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN ASM_REAL_ARITH_TAC;
    ALL_TAC] THEN
  POP_ASSUM DISJ_CASES_TAC THENL
   [SUBGOAL_THEN `(p:num) - (n + r) = 0` SUBST1_TAC THENL
     [UNDISCH_TAC `(p:num) + r <= n` THEN ARITH_TAC; ALL_TAC] THEN
    ASM_SIMP_TAC[GSYM REAL_OF_NUM_SUB] THEN
    REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN ASM_REAL_ARITH_TAC;
    SUBGOAL_THEN `(p:num) - (n + r) = 0 /\ n - (p + r) = 0`
      (CONJUNCTS_THEN SUBST1_TAC) THENL
     [UNDISCH_TAC `(p:num) < n + r /\ n < p + r` THEN ARITH_TAC; ALL_TAC] THEN
    ASM_REAL_ARITH_TAC]);;

(* a square between two squares, as a ball with halved natural numbers *)
let NL_SQ_BALL = prove
 (`!z l h. &l * &l <= z /\ z <= &h * &h
           ==> abs (z - (&((l * l + h * h) DIV 2) - &0))
               <= &((h * h - l * l) DIV 2 + 2)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[REAL_OF_NUM_MUL] THEN STRIP_TAC THEN
  SUBGOAL_THEN `(l:num) * l <= h * h` ASSUME_TAC THENL
   [REWRITE_TAC[GSYM REAL_OF_NUM_LE] THEN ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  MP_TAC (SPECL [`(l:num) * l + h * h`;`2`] NL_DIV_BOUNDS) THEN
  MP_TAC (SPECL [`(h:num) * h - l * l`;`2`] NL_DIV_BOUNDS) THEN
  REWRITE_TAC[ARITH_EQ] THEN
  ASM_SIMP_TAC[GSYM REAL_OF_NUM_SUB] THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN ASM_REAL_ARITH_TAC);;

let NL_BSQRAW = prove
 (`!x b. nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc * &nl_sc) (x * x) (nl_bsqraw b)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bsqraw] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ] THEN REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[GSYM nl_bp; GSYM nl_bn; GSYM nl_br] THEN
  DISCH_THEN (STRIP_ASSUME_TAC o MATCH_MP NL_ABS_RANGE) THEN
  SUBGOAL_THEN `(x * x) * &nl_sc * &nl_sc = (x * &nl_sc) * (x * &nl_sc)`
    SUBST1_TAC THENL [REAL_ARITH_TAC; ALL_TAC] THEN
  MATCH_MP_TAC NL_SQ_BALL THEN
  ONCE_REWRITE_TAC[NL_SQ_ABS] THEN
  REWRITE_TAC[REAL_ABS_NUM] THEN CONJ_TAC THEN
  MATCH_MP_TAC REAL_LE_MUL2 THEN
  ASM_REWRITE_TAC[REAL_POS; REAL_ABS_POS]);;

let NL_BSQ = prove
 (`!x b. nl_in (&nl_sc) x b ==> nl_in (&nl_sc) (x * x) (nl_bsq b)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[nl_bsq] THEN
  MATCH_MP_TAC NL_BROUND THEN MATCH_MP_TAC NL_BSQRAW THEN
  ASM_REWRITE_TAC[]);;

(* ---- structural tactic with the square ------------------------------------------ *)

let rec NL_IN6_TAC gl =
  (FIRST_ASSUM ACCEPT_TAC ORELSE
   (MATCH_MP_TAC NL_BROUND THEN NL_IN6_TAC) ORELSE
   (MATCH_MP_TAC NL_BSQ THEN NL_IN6_TAC) ORELSE
   (MATCH_MP_TAC NL_BMUL THEN CONJ_TAC THEN NL_IN6_TAC) ORELSE
   (MATCH_MP_TAC NL_BADDN THEN CONJ_TAC THEN NL_IN6_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUBN THEN CONJ_TAC THEN NL_IN6_TAC) ORELSE
   (MATCH_MP_TAC NL_BADD THEN CONJ_TAC THEN NL_IN6_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUB THEN CONJ_TAC THEN NL_IN6_TAC) ORELSE
   (MATCH_MP_TAC NL_BNEG THEN NL_IN6_TAC) ORELSE
   (MATCH_MP_TAC NL_BDOUBLE THEN NL_IN6_TAC) ORELSE
   (MATCH_MP_TAC NL_BRECIP_IN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN6_TAC]) ORELSE
   (MATCH_MP_TAC NL_BSQRT_IN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN6_TAC]) ORELSE
   (MATCH_MP_TAC NL_BATN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN6_TAC]) ORELSE
   (MATCH_MP_TAC NL_BMULRAW THEN CONJ_TAC THEN NL_IN6_TAC) ORELSE
   (MATCH_ACCEPT_TAC NL_IN_ONE) ORELSE
   (MATCH_MP_TAC NL_IN_INVK THEN CONV_TAC NUM_REDUCE_CONV)) gl;;

(* as NL_UNARY4_TAC, with a rewriting step for the two derivative goals *)
let NL_UNARY6_TAC comp_inst template pre1 pre2 bounds_tac =
  FIRST_ASSUM (fun th ->
    if nl_is_binv th then STRIP_ASSUME_TAC (NL_NORM_RULE th) else NO_TAC) THEN
  MP_TAC comp_inst THEN
  ANTS_TAC THENL
   [ASM_REWRITE_TAC[] THEN REPEAT CONJ_TAC THENL
     [NL_IN6_TAC; NL_IN6_TAC;
      X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN NL_SPEC_X_TAC THEN
      CONJ_TAC THENL [pre1 THEN NL_IN6_TAC; pre2 THEN NL_IN6_TAC]];
    ALL_TAC] THEN
  STRIP_TAC THEN REWRITE_TAC[nl_tinv] THEN MATCH_MP_TAC template THEN
  bounds_tac;;

(* ---- reciprocal ------------------------------------------------------------------- *)

let nl_tinvop2 = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`]
 `nl_tinvop2 (a:cval) =
    let r1 = nl_brecip va in
    let r2 = nl_brecip (nl_bmul va va) in
    let r5 = nl_brecip dv in
    let q2 = nl_bmul (Cexp_snd r5) (Cexp_snd r5) in
    Cexp_pair
      (nl_and (Cexp_fst r1) (nl_and (Cexp_fst r2) (Cexp_fst r5)))
      (nl_tcomp (Cexp_snd r1) (nl_bneg (Cexp_snd r2)) (nl_bneg q2)
                (nl_bdouble (nl_bmul (Cexp_snd r5) q2)) a)`);;

let NL_TINVOP2 = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tinvop2 a))
           ==> nl_tinv c (\x. inv (f x)) (Cexp_snd (nl_tinvop2 a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tinvop2] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  NL_UNARY6_TAC
    (BETA_RULE (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`] `Cexp_snd (nl_brecip va)`;
       subst [nl_va,`va:cval`] `nl_bneg (Cexp_snd (nl_brecip (nl_bmul va va)))`;
       subst [nl_dv,`dv:cval`]
         `nl_bneg (nl_bmul (Cexp_snd (nl_brecip dv)) (Cexp_snd (nl_brecip dv)))`;
       subst [nl_dv,`dv:cval`]
         `nl_bdouble (nl_bmul (Cexp_snd (nl_brecip dv))
            (nl_bmul (Cexp_snd (nl_brecip dv)) (Cexp_snd (nl_brecip dv))))`;
       `inv ((f:real^6->real) (nl_ctr c))`;
       `--inv ((f:real^6->real) (nl_ctr c) * f (nl_ctr c))`;
       `\t:real. --inv (t * t)`; `\t:real. &2 * inv (t * t * t)`] NL_TCOMP))
    NL_MK_INV
    (REWRITE_TAC[REAL_INV_MUL]) (REWRITE_TAC[REAL_INV_MUL])
    (EXISTS_TAC (mk_comb (`nl_iv`,nl_dv)) THEN
     ASM_REWRITE_TAC[NL_CELL_DOMAIN; NL_IV] THEN
     MATCH_MP_TAC NL_BRECIP_NZ THEN ASM_REWRITE_TAC[]));;

(* ---- square root ------------------------------------------------------------------- *)

let nl_tsqrtop2 = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`]
 `nl_tsqrtop2 (a:cval) =
    let s1 = nl_bsqrt va in
    let r1 = nl_brecip (nl_bdouble (Cexp_snd s1)) in
    let s2 = nl_bsqrt dv in
    let r2 = nl_brecip (nl_bdouble (Cexp_snd s2)) in
    let r6 = nl_brecip (nl_bdouble dv) in
    Cexp_pair
      (nl_and (Cexp_fst s1) (nl_and (Cexp_fst r1) (nl_and (Cexp_fst s2)
        (nl_and (Cexp_fst r2) (nl_and (Cexp_fst r6) (nl_bpos dv))))))
      (nl_tcomp (Cexp_snd s1) (Cexp_snd r1) (Cexp_snd r2)
                (nl_bneg (nl_bmul (Cexp_snd r2) (Cexp_snd r6))) a)`);;

let NL_TSQRTOP2 = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tsqrtop2 a))
           ==> nl_tinv c (\x. sqrt (f x)) (Cexp_snd (nl_tsqrtop2 a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tsqrtop2] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  NL_UNARY6_TAC
    (BETA_RULE (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`] `Cexp_snd (nl_bsqrt va)`;
       subst [nl_va,`va:cval`]
         `Cexp_snd (nl_brecip (nl_bdouble (Cexp_snd (nl_bsqrt va))))`;
       subst [nl_dv,`dv:cval`]
         `Cexp_snd (nl_brecip (nl_bdouble (Cexp_snd (nl_bsqrt dv))))`;
       subst [nl_dv,`dv:cval`]
         `nl_bneg (nl_bmul
            (Cexp_snd (nl_brecip (nl_bdouble (Cexp_snd (nl_bsqrt dv)))))
            (Cexp_snd (nl_brecip (nl_bdouble dv))))`;
       `sqrt ((f:real^6->real) (nl_ctr c))`;
       `inv (&2 * sqrt ((f:real^6->real) (nl_ctr c)))`;
       `\t:real. inv (&2 * sqrt t)`;
       `\t:real. --inv ((&2 * sqrt t) * &2 * t)`] NL_TCOMP))
    NL_MK_SQRT
    ALL_TAC (GEN_REWRITE_TAC (LAND_CONV o RAND_CONV) [REAL_INV_MUL])
    (EXISTS_TAC (mk_comb (`nl_iv`,nl_dv)) THEN
     ASM_REWRITE_TAC[NL_CELL_DOMAIN; NL_IV] THEN
     MATCH_MP_TAC NL_BPOS THEN ASM_REWRITE_TAC[]));;

(* ---- arctangent --------------------------------------------------------------------- *)

let nl_tatnop2 = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`; nl_one_ball,`onb:cval`]
 `nl_tatnop2 (a:cval) =
    let a1 = nl_batn va in
    let r1 = nl_brecip (nl_badd onb (nl_bmul va va)) in
    let r2 = nl_brecip (nl_badd onb (nl_bsq dv)) in
    Cexp_pair
      (nl_and (Cexp_fst a1) (nl_and (Cexp_fst r1) (Cexp_fst r2)))
      (nl_tcomp (Cexp_snd a1) (Cexp_snd r1) (Cexp_snd r2)
         (nl_bmul (nl_bneg (nl_bdouble dv))
                  (nl_bmul (Cexp_snd r2) (Cexp_snd r2))) a)`);;

let NL_TATNOP2 = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tatnop2 a))
           ==> nl_tinv c (\x. atn (f x)) (Cexp_snd (nl_tatnop2 a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tatnop2] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  NL_UNARY6_TAC
    (BETA_RULE (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`] `Cexp_snd (nl_batn va)`;
       subst [nl_va,`va:cval`; nl_one_ball,`onb:cval`]
         `Cexp_snd (nl_brecip (nl_badd onb (nl_bmul va va)))`;
       subst [nl_dv,`dv:cval`; nl_one_ball,`onb:cval`]
         `Cexp_snd (nl_brecip (nl_badd onb (nl_bsq dv)))`;
       subst [nl_dv,`dv:cval`; nl_one_ball,`onb:cval`]
         `nl_bmul (nl_bneg (nl_bdouble dv))
            (nl_bmul (Cexp_snd (nl_brecip (nl_badd onb (nl_bsq dv))))
                     (Cexp_snd (nl_brecip (nl_badd onb (nl_bsq dv)))))`;
       `atn ((f:real^6->real) (nl_ctr c))`;
       `inv (&1 + (f:real^6->real) (nl_ctr c) * f (nl_ctr c))`;
       `\t:real. inv (&1 + t * t)`;
       `\t:real. --(&2 * t) * inv (&1 + t * t) * inv (&1 + t * t)`] NL_TCOMP))
    NL_MK_ATN
    ALL_TAC ALL_TAC
    (ASM_REWRITE_TAC[NL_CELL_DOMAIN; NL_IV]));;

(* ---- the jet operations ---------------------------------------------------------------- *)

let nl_kinv2 = nl_kunary "nl_kinv2" `nl_tinvop2`;;
let nl_ksqrt2 = nl_kunary "nl_ksqrt2" `nl_tsqrtop2`;;
let nl_katn2 = nl_kunary "nl_katn2" `nl_tatnop2`;;

let NL_KINV2 = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. inv (f x)) (nl_kinv2 c a)`,
  NL_KUN_TAC nl_kinv2 NL_TINVOP2);;

let NL_KSQRT2 = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. sqrt (f x)) (nl_ksqrt2 c a)`,
  NL_KUN_TAC nl_ksqrt2 NL_TSQRTOP2);;

let NL_KATN2 = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. atn (f x)) (nl_katn2 c a)`,
  NL_KUN_TAC nl_katn2 NL_TATNOP2);;

print_endline "V4A_LOADED";;
