(* ========================================================================== *)
(* nl4b: leaves (constants and coordinate variables).                         *)
(* ========================================================================== *)

let NL_IN_ZERO = prove
 (`!s. nl_in s (&0)
        (Cexp_pair (Cexp_pair (Cexp_num 0) (Cexp_num 0)) (Cexp_num 0))`,
  GEN_TAC THEN REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM] THEN
  REAL_ARITH_TAC);;

let NL_IN_ONE = prove
 (`nl_in (&nl_sc) (&1)
        (Cexp_pair (Cexp_pair (Cexp_num nl_sc) (Cexp_num 0)) (Cexp_num 0))`,
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM] THEN REAL_ARITH_TAC);;

let NL_DIFF_AT = prove
 (`!c f:real^6->real.
     diff2c_domain (nl_dom c) f ==> lift o f differentiable at (nl_ctr c)`,
  REPEAT STRIP_TAC THEN
  MATCH_MP_TAC Multivariate_taylor.diff2_imp_diff THEN
  FIRST_X_ASSUM (MP_TAC o MATCH_MP NL_DIFF2) THEN
  REWRITE_TAC[Multivariate_taylor.diff2_domain] THEN
  DISCH_THEN MATCH_MP_TAC THEN
  MATCH_MP_TAC Multivariate_taylor.y_in_domain THEN
  EXISTS_TAC `nl_wid c` THEN REWRITE_TAC[NL_CELL_DOMAIN]);;

let nl_tconst =
  new_definition
    (mk_eq (`(nl_tconst:cval->cval) b`,
       nl_mk_t `b:cval` (fun _ -> nl_zero_ball) (fun _ _ -> nl_zero_ball)));;

let NL_TCONST = prove
 (`!c k b. nl_in (&nl_sc) k b ==> nl_tinv c (\x:real^6. k) (nl_tconst b)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[NL_TINV_UNFOLD] THEN
  REWRITE_TAC[Multivariate_taylor.diff2c_domain_const;
              Multivariate_taylor.partial_const;
              Multivariate_taylor.partial2_const] THEN
  CONJ_TAC THENL
   [MATCH_MP_TAC NL_DIFF_AT THEN
    REWRITE_TAC[Multivariate_taylor.diff2c_domain_const]; ALL_TAC] THEN
  NL_GOAL_NORM_TAC [nl_tconst] THEN ASM_REWRITE_TAC[NL_IN_ZERO]);;

let nl_tvar_defs =
  map
    (fun k ->
      let c = `c:cval` in
      new_definition
        (mk_eq
          (mk_comb (mk_var (("nl_tvar" ^ string_of_int k),`:cval->cval`),c),
           nl_mk_t
             (nl_app2 nl_pairs (nl_fst (nl_cell_path k c)) `Cexp_num 0`)
             (fun i -> if i = k then nl_one_ball else nl_zero_ball)
             (fun _ _ -> nl_zero_ball))))
    nl_six;;

let NL_BM_MID = prove
 (`!e r. nl_bm (Cexp_pair (Cexp_fst e) r) = nl_bm e /\
         nl_br (Cexp_pair (Cexp_fst e) r) = nl_cvn r`,
  REWRITE_TAC[nl_bm; nl_bp; nl_bn; nl_br; cexp_fst_def; cexp_snd_def]);;

let NL_TVAR =
  map2
    (fun k def ->
      let ktm = mk_small_numeral k in
      let k_in = prove
        (mk_comb (mk_comb (`(IN):num->(num->bool)->bool`,ktm),
                  `1..dimindex(:6)`),
         REWRITE_TAC[NL_DIM6; IN_NUMSEG] THEN ARITH_TAC) in
      let d2 = MATCH_MP (INST_TYPE [`:6`,`:N`]
                 Multivariate_taylor.diff2c_domain_x) k_in in
      let px = MATCH_MP (INST_TYPE [`:6`,`:N`]
                 Multivariate_taylor.partial_x) k_in in
      prove
       (mk_forall (`c:cval`,
          list_mk_comb (`nl_tinv`,
            [`c:cval`;
             mk_abs (`x:real^6`,
               mk_comb (mk_comb (`($):real^6->num->real`,`x:real^6`),ktm));
             lhand (snd (dest_forall (concl def)))])),
        GEN_TAC THEN REWRITE_TAC[NL_TINV_UNFOLD] THEN
        REWRITE_TAC[d2; px; Multivariate_taylor.partial2_x] THEN
        CONJ_TAC THENL
         [MATCH_MP_TAC NL_DIFF_AT THEN REWRITE_TAC[d2]; ALL_TAC] THEN
        NL_GOAL_NORM_TAC [def] THEN
        CONV_TAC NUM_REDUCE_CONV THEN
        REWRITE_TAC[NL_IN_ZERO; NL_IN_ONE] THEN
        REWRITE_TAC[nl_ctr] THEN REWRITE_TAC NL_VEC6 THEN
        REWRITE_TAC ([nl_in; NL_BM_MID; NL_CVN_NUM] @ nl_cdefs) THEN
        SIMP_TAC[REAL_DIV_RMUL; REAL_LT_IMP_NZ; NL_SC_RPOS] THEN
        REAL_ARITH_TAC))
    nl_six nl_tvar_defs;;

print_endline "NL4B_LOADED";;
