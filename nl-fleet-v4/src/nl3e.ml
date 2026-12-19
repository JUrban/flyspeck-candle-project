(* ========================================================================== *)
(* nl3e: soundness of the completion step.                                    *)
(* ========================================================================== *)

let NL_HESS_SYM = prove
 (`!d (f:real^6->real) x i j.
     diff2c_domain d f /\ x IN interval [d]
     ==> partial2 i j f x = partial2 j i f x`,
  REWRITE_TAC[Multivariate_taylor.diff2c_domain] THEN REPEAT STRIP_TAC THEN
  MATCH_MP_TAC Multivariate_taylor.mixed_second_partials THEN
  ASM_SIMP_TAC[]);;

let nl_num k = mk_small_numeral k;;
let nl_p2 j i = list_mk_comb (`partial2:num->num->(real^6->real)->real^6->real`,
                  [nl_num j;nl_num i;`f:real^6->real`;`x:real^6`]);;

(* the natural-number value of p_i in nl_jcomplete *)
let nl_row_bups i =
  map (fun j -> mk_comb (`nl_bup`,nl_thsym i j `t:cval`)) nl_six;;
let nl_wsum_num tms =
  let cell k = mk_comb (`nl_br`,
                 mk_comb (mk_const (("nl_c" ^ string_of_int k),[]),`c:cval`)) in
  end_itlist (fun a b -> mk_binop `(+):num->num->num` a b)
    (map2 (fun k tm -> mk_binop `( * ):num->num->num` (cell k) tm) nl_six tms);;
let nl_p_num i =
  mk_binop `(+):num->num->num`
    (mk_binop `(DIV):num->num->num` (nl_wsum_num (nl_row_bups i)) `nl_sc`)
    `1`;;

(* Tactic proving, for row i, the instance of NL_PARTIAL_BOUND.              *)
let NL_ROW_TAC i =
  let concl_tm =
    subst [nl_num i,`i:num`; nl_tgk i `t:cval`,`gi:cval`; nl_p_num i,`p:num`]
     `m_taylor_partial_error (f:real^6->real) i (nl_dom c) (nl_wid c)
        (&p / &nl_sc) /\
      m_bounded_on_int (partial i f) (nl_dom c)
        (FST (nl_iv gi) - &p / &nl_sc, SND (nl_iv gi) + &p / &nl_sc)` in
  let sym_tac j =
    if j <= i then ASM_REWRITE_TAC[]
    else
      SUBGOAL_THEN (mk_eq (nl_p2 j i,nl_p2 i j)) SUBST1_TAC THENL
       [MATCH_MP_TAC NL_HESS_SYM THEN EXISTS_TAC `nl_dom c` THEN
        ASM_REWRITE_TAC[];
        ASM_REWRITE_TAC[]] in
  SUBGOAL_THEN concl_tm STRIP_ASSUME_TAC THENL
   [MATCH_MP_TAC NL_PARTIAL_BOUND THEN
    MAP_EVERY EXISTS_TAC (nl_row_bups i) THEN
    ASM_REWRITE_TAC[LE_REFL] THEN
    X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN
    FIRST_ASSUM (fun th ->
      if is_forall (concl th) then MP_TAC (SPEC `x:real^6` th) else NO_TAC) THEN
    ANTS_TAC THENL [FIRST_ASSUM ACCEPT_TAC; STRIP_TAC] THEN
    REPEAT CONJ_TAC THEN MATCH_MP_TAC NL_BUP THENL
      (map sym_tac nl_six);
    ALL_TAC];;

let NL_JCOMPLETE = prove
 (`!c f t. nl_tinv c f t ==> nl_binv c f (nl_jcomplete c t)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN
  FIRST_ASSUM (MP_TAC o REWRITE_RULE
    [nl_tinv; Multivariate_taylor.m_taylor_interval;
     Multivariate_taylor.m_lin_approx; Multivariate_taylor.second_bounded]) THEN
  REWRITE_TAC[nl_tg; nl_th; MAP; Multivariate_taylor.all_n] THEN
  CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[NL_IV] THEN STRIP_TAC THEN
  EVERY (map NL_ROW_TAC nl_six) THEN
  REWRITE_TAC[nl_binv; nl_jcomplete] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; nl_bG; MAP;
              Multivariate_taylor.all_n] THEN
  CONV_TAC NUM_REDUCE_CONV THEN
  REWRITE_TAC[NL_WIDEN_IV] THEN REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[NL_CVN_WDOT; NL_CVN_WDOTN] THEN REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[NL_CVN_WDOT] THEN
  ASM_REWRITE_TAC[] THEN
  MATCH_MP_TAC NL_VALUE_BOUND THEN
  MAP_EVERY EXISTS_TAC
    (map (fun k -> mk_comb (`nl_bup`,nl_tgk k `t:cval`)) nl_six @
     map nl_p_num nl_six) THEN
  ASM_REWRITE_TAC[LE_REFL] THEN
  REPEAT CONJ_TAC THEN MATCH_MP_TAC NL_BUP THEN ASM_REWRITE_TAC[]);;

print_endline "NL3E_LOADED";;
