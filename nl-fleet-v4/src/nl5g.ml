(* ========================================================================== *)
(* nl5g: reciprocal and square root of a jet (Taylor part, flagged).          *)
(* ========================================================================== *)

let NL_MK_INV = NL_UNCURRY
  (ONCE_REWRITE_RULE[REAL_ARITH `a - b * c:real = a + --b * c`]
    (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_INV));;
let NL_MK_SQRT = NL_UNCURRY (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_SQRT);;

let nl_bpos = new_definition
 `nl_bpos (b:cval) =
    Cexp_less (Cexp_add (Cexp_snd (Cexp_fst b)) (Cexp_snd b))
              (Cexp_fst (Cexp_fst b))`;;

let NL_BPOS = prove
 (`!b. nl_true (nl_bpos b) ==> interval_pos (nl_iv b)`,
  GEN_TAC THEN REWRITE_TAC[nl_bpos] THEN
  DISCH_THEN (MP_TAC o MATCH_MP NL_TRUE_LESS) THEN
  REWRITE_TAC NL_CVN THEN REWRITE_TAC[GSYM nl_bp; GSYM nl_bn; GSYM nl_br] THEN
  REWRITE_TAC[nl_iv; nl_bm; Interval_arith.interval_pos;
              GSYM REAL_OF_NUM_LT; GSYM REAL_OF_NUM_ADD] THEN
  SIMP_TAC[REAL_LT_RDIV_EQ; NL_SC_RPOS; REAL_MUL_LZERO] THEN
  REAL_ARITH_TAC);;

let nl_is_binv th =
  let head = fst (strip_comb (concl th)) in
  is_const head && fst (dest_const head) = "nl_binv";;

(* common skeleton: after the definition is unfolded and the flags stripped *)
let NL_UNARY_TAC comp_inst template bounds_tac =
  FIRST_ASSUM (fun th ->
    if nl_is_binv th then STRIP_ASSUME_TAC (NL_NORM_RULE th) else NO_TAC) THEN
  MP_TAC comp_inst THEN
  ANTS_TAC THENL
   [ASM_REWRITE_TAC[] THEN REPEAT CONJ_TAC THENL
     [NL_IN2_TAC; NL_IN2_TAC;
      X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN NL_SPEC_X_TAC THEN
      CONJ_TAC THEN NL_IN2_TAC];
    ALL_TAC] THEN
  STRIP_TAC THEN REWRITE_TAC[nl_tinv] THEN MATCH_MP_TAC template THEN
  bounds_tac;;

(* ---- reciprocal ------------------------------------------------------------ *)

let nl_va = nl_tv (nl_bT `a:cval`);;
let nl_dv = nl_bV `a:cval`;;

let nl_tinvop = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`]
 `nl_tinvop (a:cval) =
    let r1 = nl_brecip va in
    let r2 = nl_brecip (nl_bmul va va) in
    let d2 = nl_bmul dv dv in
    let r3 = nl_brecip d2 in
    let r4 = nl_brecip (nl_bmul dv d2) in
    let r5 = nl_brecip dv in
    Cexp_pair
      (nl_and (Cexp_fst r1) (nl_and (Cexp_fst r2) (nl_and (Cexp_fst r3)
        (nl_and (Cexp_fst r4) (Cexp_fst r5)))))
      (nl_tcomp (Cexp_snd r1) (nl_bneg (Cexp_snd r2)) (nl_bneg (Cexp_snd r3))
                (nl_bdouble (Cexp_snd r4)) a)`);;

let NL_TINVOP = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tinvop a))
           ==> nl_tinv c (\x. inv (f x)) (Cexp_snd (nl_tinvop a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tinvop] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  NL_UNARY_TAC
    (BETA_RULE (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`] `Cexp_snd (nl_brecip va)`;
       subst [nl_va,`va:cval`] `nl_bneg (Cexp_snd (nl_brecip (nl_bmul va va)))`;
       subst [nl_dv,`dv:cval`] `nl_bneg (Cexp_snd (nl_brecip (nl_bmul dv dv)))`;
       subst [nl_dv,`dv:cval`]
         `nl_bdouble (Cexp_snd (nl_brecip (nl_bmul dv (nl_bmul dv dv))))`;
       `inv ((f:real^6->real) (nl_ctr c))`;
       `--inv ((f:real^6->real) (nl_ctr c) * f (nl_ctr c))`;
       `\t:real. --inv (t * t)`; `\t:real. &2 * inv (t * t * t)`] NL_TCOMP))
    NL_MK_INV
    (EXISTS_TAC (mk_comb (`nl_iv`,nl_dv)) THEN
     ASM_REWRITE_TAC[NL_CELL_DOMAIN; NL_IV] THEN
     MATCH_MP_TAC NL_BRECIP_NZ THEN ASM_REWRITE_TAC[]));;

(* ---- square root ----------------------------------------------------------- *)

let nl_tsqrtop = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`]
 `nl_tsqrtop (a:cval) =
    let s1 = nl_bsqrt va in
    let r1 = nl_brecip (nl_bdouble (Cexp_snd s1)) in
    let s2 = nl_bsqrt dv in
    let ds = nl_bdouble (Cexp_snd s2) in
    let r2 = nl_brecip ds in
    let r3 = nl_brecip (nl_bmul ds (nl_bdouble dv)) in
    Cexp_pair
      (nl_and (Cexp_fst s1) (nl_and (Cexp_fst r1) (nl_and (Cexp_fst s2)
        (nl_and (Cexp_fst r2) (nl_and (Cexp_fst r3) (nl_bpos dv))))))
      (nl_tcomp (Cexp_snd s1) (Cexp_snd r1) (Cexp_snd r2)
                (nl_bneg (Cexp_snd r3)) a)`);;

let NL_TSQRTOP = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tsqrtop a))
           ==> nl_tinv c (\x. sqrt (f x)) (Cexp_snd (nl_tsqrtop a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tsqrtop] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  NL_UNARY_TAC
    (BETA_RULE (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`] `Cexp_snd (nl_bsqrt va)`;
       subst [nl_va,`va:cval`]
         `Cexp_snd (nl_brecip (nl_bdouble (Cexp_snd (nl_bsqrt va))))`;
       subst [nl_dv,`dv:cval`]
         `Cexp_snd (nl_brecip (nl_bdouble (Cexp_snd (nl_bsqrt dv))))`;
       subst [nl_dv,`dv:cval`]
         `nl_bneg (Cexp_snd (nl_brecip
            (nl_bmul (nl_bdouble (Cexp_snd (nl_bsqrt dv))) (nl_bdouble dv))))`;
       `sqrt ((f:real^6->real) (nl_ctr c))`;
       `inv (&2 * sqrt ((f:real^6->real) (nl_ctr c)))`;
       `\t:real. inv (&2 * sqrt t)`;
       `\t:real. --inv ((&2 * sqrt t) * &2 * t)`] NL_TCOMP))
    NL_MK_SQRT
    (EXISTS_TAC (mk_comb (`nl_iv`,nl_dv)) THEN
     ASM_REWRITE_TAC[NL_CELL_DOMAIN; NL_IV] THEN
     MATCH_MP_TAC NL_BPOS THEN ASM_REWRITE_TAC[]));;

print_endline "NL5G_LOADED";;
