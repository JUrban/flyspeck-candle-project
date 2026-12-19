(* ========================================================================== *)
(* nl5k: arctangent of a jet (Taylor part, flagged).                          *)
(* ========================================================================== *)

let NL_MK_ATN = NL_UNCURRY
  (REWRITE_RULE[REAL_ARITH `-- &2 * t = --(&2 * t)`; REAL_POW_2]
    (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_ATN));;

let rec NL_IN4_TAC gl =
  (FIRST_ASSUM ACCEPT_TAC ORELSE
   (MATCH_MP_TAC NL_BROUND THEN NL_IN4_TAC) ORELSE
   (MATCH_MP_TAC NL_BMUL THEN CONJ_TAC THEN NL_IN4_TAC) ORELSE
   (MATCH_MP_TAC NL_BADDN THEN CONJ_TAC THEN NL_IN4_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUBN THEN CONJ_TAC THEN NL_IN4_TAC) ORELSE
   (MATCH_MP_TAC NL_BADD THEN CONJ_TAC THEN NL_IN4_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUB THEN CONJ_TAC THEN NL_IN4_TAC) ORELSE
   (MATCH_MP_TAC NL_BNEG THEN NL_IN4_TAC) ORELSE
   (MATCH_MP_TAC NL_BDOUBLE THEN NL_IN4_TAC) ORELSE
   (MATCH_MP_TAC NL_BRECIP_IN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN4_TAC]) ORELSE
   (MATCH_MP_TAC NL_BSQRT_IN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN4_TAC]) ORELSE
   (MATCH_MP_TAC NL_BATN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN4_TAC]) ORELSE
   (MATCH_MP_TAC NL_BMULRAW THEN CONJ_TAC THEN NL_IN4_TAC) ORELSE
   (MATCH_ACCEPT_TAC NL_IN_ONE) ORELSE
   (MATCH_MP_TAC NL_IN_INVK THEN CONV_TAC NUM_REDUCE_CONV)) gl;;

let NL_UNARY4_TAC comp_inst template bounds_tac =
  FIRST_ASSUM (fun th ->
    if nl_is_binv th then STRIP_ASSUME_TAC (NL_NORM_RULE th) else NO_TAC) THEN
  MP_TAC comp_inst THEN
  ANTS_TAC THENL
   [ASM_REWRITE_TAC[] THEN REPEAT CONJ_TAC THENL
     [NL_IN4_TAC; NL_IN4_TAC;
      X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN NL_SPEC_X_TAC THEN
      CONJ_TAC THEN NL_IN4_TAC];
    ALL_TAC] THEN
  STRIP_TAC THEN REWRITE_TAC[nl_tinv] THEN MATCH_MP_TAC template THEN
  bounds_tac;;

let nl_tatnop = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`; nl_one_ball,`onb:cval`]
 `nl_tatnop (a:cval) =
    let a1 = nl_batn va in
    let r1 = nl_brecip (nl_badd onb (nl_bmul va va)) in
    let r2 = nl_brecip (nl_badd onb (nl_bmul dv dv)) in
    Cexp_pair
      (nl_and (Cexp_fst a1) (nl_and (Cexp_fst r1) (Cexp_fst r2)))
      (nl_tcomp (Cexp_snd a1) (Cexp_snd r1) (Cexp_snd r2)
         (nl_bmul (nl_bneg (nl_bdouble dv))
                  (nl_bmul (Cexp_snd r2) (Cexp_snd r2))) a)`);;

let NL_TATNOP = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tatnop a))
           ==> nl_tinv c (\x. atn (f x)) (Cexp_snd (nl_tatnop a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tatnop] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  NL_UNARY4_TAC
    (BETA_RULE (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`] `Cexp_snd (nl_batn va)`;
       subst [nl_va,`va:cval`; nl_one_ball,`onb:cval`]
         `Cexp_snd (nl_brecip (nl_badd onb (nl_bmul va va)))`;
       subst [nl_dv,`dv:cval`; nl_one_ball,`onb:cval`]
         `Cexp_snd (nl_brecip (nl_badd onb (nl_bmul dv dv)))`;
       subst [nl_dv,`dv:cval`; nl_one_ball,`onb:cval`]
         `nl_bmul (nl_bneg (nl_bdouble dv))
            (nl_bmul (Cexp_snd (nl_brecip (nl_badd onb (nl_bmul dv dv))))
                     (Cexp_snd (nl_brecip (nl_badd onb (nl_bmul dv dv)))))`;
       `atn ((f:real^6->real) (nl_ctr c))`;
       `inv (&1 + (f:real^6->real) (nl_ctr c) * f (nl_ctr c))`;
       `\t:real. inv (&1 + t * t)`;
       `\t:real. --(&2 * t) * inv (&1 + t * t) * inv (&1 + t * t)`] NL_TCOMP))
    NL_MK_ATN
    (ASM_REWRITE_TAC[NL_CELL_DOMAIN; NL_IV]));;

print_endline "NL5K_LOADED";;
