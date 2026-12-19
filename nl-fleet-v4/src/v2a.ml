(* ========================================================================== *)
(* v2a: two cheap forms of multiplication at the Taylor level.                *)
(*   scale:  \x. k * g x      (k a constant with a ball)                       *)
(*   mulv :  \x. x$k * g x    (k-th coordinate)                                *)
(* Both come from the general product template with the first factor fixed;  *)
(* they need 28 ball products instead of 97 and no cell bounds of a constant. *)
(* ========================================================================== *)

(* ---- product template with a constant first factor ------------------------- *)

let NL_MK_SCALE =
  let th0 = SPEC_ALL NL_MK_MUL in
  let th1 = INST [`\x:real^6. (k:real)`,`f:real^6->real`] th0 in
  let th2 =
    REWRITE_RULE[Multivariate_taylor.diff2c_domain_const;
                 Multivariate_taylor.partial_const;
                 Multivariate_taylor.partial2_const] (BETA_RULE th1) in
  GEN_ALL (REWRITE_RULE[REAL_MUL_LZERO; REAL_ADD_LID; REAL_ADD_RID]
             (BETA_RULE th2));;

let nl_tscale =
  let kb = `kb:cval` and t = `t:cval` in
  new_definition
    (mk_eq (`(nl_tscale:cval->cval->cval) kb t`,
       nl_mk_t (nl_app2 `nl_bmul` kb (nl_tv t))
         (fun k -> nl_app2 `nl_bmul` kb (nl_tgk k t))
         (fun i j -> nl_app2 `nl_bmul` kb (nl_thij i j t))));;

let NL_TSCALE = prove
 (`!c k kb g t. nl_in (&nl_sc) k kb /\ nl_tinv c g t
                ==> nl_tinv c (\x. k * g x) (nl_tscale kb t)`,
  REPEAT STRIP_TAC THEN NL_OPEN_TAC THEN REWRITE_TAC[nl_tinv] THEN
  MATCH_MP_TAC NL_MK_SCALE THEN ASM_REWRITE_TAC[NL_CELL_DOMAIN] THEN
  NL_GOAL_NORM_TAC [nl_tscale] THEN NL_FINISH_TAC);;

(* ---- product with a coordinate ------------------------------------------------ *)

(* centre value of x_k (exact) and x_k over the cell *)
let nl_xc k c = nl_app2 nl_pairs (nl_fst (nl_cell_path k c)) `Cexp_num 0`;;
let nl_xk k c = nl_cell_path k c;;

let nl_tmulv_defs =
  map
    (fun k ->
      let c = `c:cval` and a = `a:cval` in
      let ta = nl_bT a in
      let bmul p q = nl_app2 `nl_bmul` p q
      and baddn p q = nl_app2 `nl_baddn` p q in
      let xc = nl_xc k c and xk = nl_xk k c in
      new_definition
        (mk_eq
          (list_mk_comb
             (mk_var (("nl_tmulv" ^ string_of_int k),`:cval->cval->cval`),
              [c;a]),
           nl_mk_t (bmul xc (nl_tv ta))
             (fun i ->
               if i = k then baddn (nl_tv ta) (bmul xc (nl_tgk i ta))
               else bmul xc (nl_tgk i ta))
             (fun i j ->
               let base = bmul xk (nl_thij i j ta) in
               if i = k && j = k then
                 baddn (nl_bGk k a) (baddn (nl_bGk k a) base)
               else if i = k then baddn (nl_bGk j a) base
               else if j = k then baddn (nl_bGk i a) base
               else base))))
    nl_six;;

let NL_CTR_IN =
  map
    (fun k ->
      let ktm = mk_small_numeral k in
      prove
       (mk_forall (`c:cval`,
          list_mk_comb (`nl_in`,
            [`&nl_sc`;
             mk_comb (mk_comb (`($):real^6->num->real`,`nl_ctr c`),ktm);
             nl_xc k `c:cval`])),
        GEN_TAC THEN REWRITE_TAC[nl_ctr] THEN REWRITE_TAC NL_VEC6 THEN
        REWRITE_TAC ([nl_in; NL_BM_MID; NL_CVN_NUM] @ nl_cdefs) THEN
        SIMP_TAC[REAL_DIV_RMUL; REAL_LT_IMP_NZ; NL_SC_RPOS] THEN
        REAL_ARITH_TAC))
    nl_six;;

let NL_X_IN =
  map
    (fun k ->
      let ktm = mk_small_numeral k in
      prove
       (mk_forall (`c:cval`,
          mk_forall (`x:real^6`,
            mk_imp (`(x:real^6) IN interval [nl_dom c]`,
              list_mk_comb (`nl_in`,
                [`&nl_sc`;
                 mk_comb (mk_comb (`($):real^6->num->real`,`x:real^6`),ktm);
                 nl_xk k `c:cval`])))),
        REPEAT GEN_TAC THEN REWRITE_TAC[NL_IN_DOM] THEN
        REWRITE_TAC nl_cdefs THEN SIMP_TAC[]))
    nl_six;;

let NL_TMULV =
  map
    (fun k ->
      let def = List.nth nl_tmulv_defs (k - 1) in
      let ctr_in = List.nth NL_CTR_IN (k - 1)
      and x_in = List.nth NL_X_IN (k - 1) in
      let ktm = mk_small_numeral k in
      let k_in = prove
        (mk_comb (mk_comb (`(IN):num->(num->bool)->bool`,ktm),
                  `1..dimindex(:6)`),
         REWRITE_TAC[NL_DIM6; IN_NUMSEG] THEN ARITH_TAC) in
      let d2 = MATCH_MP (INST_TYPE [`:6`,`:N`]
                 Multivariate_taylor.diff2c_domain_x) k_in in
      let px = MATCH_MP (INST_TYPE [`:6`,`:N`]
                 Multivariate_taylor.partial_x) k_in in
      let fk = mk_abs (`x:real^6`,
                 mk_comb (mk_comb (`($):real^6->num->real`,`x:real^6`),ktm)) in
      let template =
        let th1 = INST [fk,`f:real^6->real`] (SPEC_ALL NL_MK_MUL) in
        let th2 =
          REWRITE_RULE[d2; px; Multivariate_taylor.partial2_x]
            (BETA_RULE th1) in
        GEN_ALL (BETA_RULE th2) in
      let lam =
        mk_abs (`x:real^6`,
          mk_binop `( * ):real->real->real`
            (mk_comb (mk_comb (`($):real^6->num->real`,`x:real^6`),ktm))
            `(g:real^6->real) x`) in
      let tm = lhand (snd (strip_forall (concl def))) in
      prove
       (list_mk_forall ([`c:cval`;`g:real^6->real`;`a:cval`],
          mk_imp (`nl_binv c g a`,
                  list_mk_comb (`nl_tinv`,[`c:cval`;lam;tm]))),
        REPEAT STRIP_TAC THEN
        ASSUME_TAC (SPEC `c:cval` ctr_in) THEN
        ASSUME_TAC (SPEC `c:cval` x_in) THEN
        NL_OPEN_TAC THEN REWRITE_TAC[nl_tinv] THEN
        MATCH_MP_TAC template THEN ASM_REWRITE_TAC[NL_CELL_DOMAIN] THEN
        NL_GOAL_NORM_TAC [def] THEN CONV_TAC NUM_REDUCE_CONV THEN
        REWRITE_TAC[REAL_MUL_LZERO; REAL_MUL_LID; REAL_ADD_LID;
                    REAL_ADD_RID] THEN
        NL_FINISH_TAC))
    nl_six;;

print_endline "V2A_LOADED";;
