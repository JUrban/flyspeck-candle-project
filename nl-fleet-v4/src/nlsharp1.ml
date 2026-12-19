(* ========================================================================== *)
(* nlsharp1: the monotonicity argument for the sharp records (inequalities    *)
(* f <= 0 with equality at a corner of the box), with the checker's jets.     *)
(*                                                                            *)
(* On one cell the completed jet of the function gives cell-wide balls for    *)
(* the six partial derivatives.  A reflected test checks their signs; then    *)
(* f is monotone in every non-degenerate coordinate and its maximum over the  *)
(* box is the value at one corner (native: azure/flyspeck-nat/sharp_ineqs.hl, *)
(* prove_mono_case; the two pass lemmas are those of that file).              *)
(* ========================================================================== *)

(* ---- the reflected sign test ------------------------------------------------ *)

(* sign code 0: the partial derivative is negative on the cell,
             1: positive, anything else: no claim *)
let nl_sgn = new_definition
 `nl_sgn (s:cval) (g:cval) =
    Cexp_if (Cexp_eq s (Cexp_num 0)) (nl_bnegtest g)
      (Cexp_if (Cexp_eq s (Cexp_num 1)) (nl_bnegtest (nl_bneg g))
               (Cexp_num 1))`;;

let nl_sprop = new_definition
 `nl_sprop (s:cval) (d:real^6#real^6) (h:real^6->real) <=>
    (s = Cexp_num 0 ==> !y. y IN interval [d] ==> h y < &0) /\
    (s = Cexp_num 1 ==> !y. y IN interval [d] ==> &0 < h y)`;;

let NL_SGN = prove
 (`!s g (d:real^6#real^6) h.
     nl_true (nl_sgn s g) /\
     (!y. y IN interval [d] ==> nl_in (&nl_sc) (h y) g)
     ==> nl_sprop s d h`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_sgn; nl_sprop] THEN STRIP_TAC THEN
  CONJ_TAC THEN DISCH_THEN SUBST_ALL_TAC THEN
  RULE_ASSUM_TAC (REWRITE_RULE[NL_IF_EQ_NUM; ARITH_EQ]) THEN
  X_GEN_TAC `y:real^6` THEN DISCH_TAC THENL
   [MATCH_MP_TAC NL_BNEGTEST THEN EXISTS_TAC `g:cval` THEN ASM_SIMP_TAC[];
    ONCE_REWRITE_TAC[REAL_ARITH `&0 < a <=> --a < &0`] THEN
    MATCH_MP_TAC NL_BNEGTEST THEN EXISTS_TAC `nl_bneg g` THEN
    ASM_REWRITE_TAC[] THEN MATCH_MP_TAC NL_BNEG THEN
    FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]);;

let nl_gsgn = new_definition
  (mk_eq
    (`(nl_gsgn:cval->cval->cval->cval->cval->cval->cval->cval)
        s1 s2 s3 s4 s5 s6 b`,
     end_itlist (fun a b -> nl_app2 `nl_and` a b)
       (map (fun k ->
              nl_app2 `nl_sgn`
                (mk_var (("s" ^ string_of_int k),`:cval`))
                (nl_bGk k `b:cval`)) nl_six)));;

let nl_gtest4b = new_definition
 `nl_gtest4b (c:cval) (s1:cval) (s2:cval) (s3:cval) (s4:cval) (s5:cval)
             (s6:cval) (j:cval) =
    nl_and (Cexp_fst j)
           (nl_gsgn s1 s2 s3 s4 s5 s6 (nl_jcomplete c (Cexp_snd j)))`;;

let nl_gtest4 = new_definition
 `nl_gtest4 (c:cval) (s1:cval) (s2:cval) (s3:cval) (s4:cval) (s5:cval)
            (s6:cval) (prog:cval) =
    nl_gtest4b c s1 s2 s3 s4 s5 s6
      (Cexp_fst (nl_run4 c prog (Cexp_num 0)))`;;

let nl_gtest_body =
  `nl_jcomplete c (Cexp_snd (Cexp_fst (nl_run4 c (nl_encp3 p) (Cexp_num 0))))`;;

let NL_GTEST_V4 = prove
 (`!p f c s1 s2 s3 s4 s5 s6.
     nl_wfs3 [p] /\ nl_funs3 [p] = [f] /\
     nl_true (nl_gtest4 c s1 s2 s3 s4 s5 s6 (Cexp_fst (nl_encps3 [p])))
     ==> diff2c_domain (nl_dom c) f /\
         nl_sprop s1 (nl_dom c) (partial 1 f) /\
         nl_sprop s2 (nl_dom c) (partial 2 f) /\
         nl_sprop s3 (nl_dom c) (partial 3 f) /\
         nl_sprop s4 (nl_dom c) (partial 4 f) /\
         nl_sprop s5 (nl_dom c) (partial 5 f) /\
         nl_sprop s6 (nl_dom c) (partial 6 f)`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_wfs3; ALL; nl_funs3; MAP; nl_encps3; cexp_fst_def; CONS_11;
              nl_gtest4; nl_gtest4b; nl_gsgn; NL_TRUE_AND] THEN
  STRIP_TAC THEN
  SUBGOAL_THEN `?rest. nl_frun3 p [] = CONS (f:real^6->real) rest`
    STRIP_ASSUME_TAC THENL
   [MP_TAC (ISPEC `nl_frun3 p []` list_CASES) THEN ASM_REWRITE_TAC[] THEN
    DISCH_THEN (X_CHOOSE_THEN `hh:real^6->real`
      (X_CHOOSE_THEN `tt:(real^6->real)list` ASSUME_TAC)) THEN
    EXISTS_TAC `tt:(real^6->real)list` THEN
    FIRST_X_ASSUM (fun th ->
      if can (find_term (fun t -> is_const t && fst (dest_const t) = "HD"))
           (concl th)
      then MP_TAC th else NO_TAC) THEN
    ASM_REWRITE_TAC[HD] THEN DISCH_THEN SUBST1_TAC THEN REFL_TAC;
    ALL_TAC] THEN
  MP_TAC (SPECL [`c:cval`; `p:(nlop3)list`; `[]:(real^6->real)list`;
                 `Cexp_num 0`] NL_RUN_OK4) THEN
  ASM_REWRITE_TAC[LENGTH; nl_regs3_ok; nl_kok] THEN
  DISCH_THEN (MP_TAC o MATCH_MP NL_JCOMPLETE o CONJUNCT1) THEN
  REWRITE_TAC[nl_binv; Multivariate_taylor.m_bounded_on_int; NL_IV; nl_bG;
              MAP; Multivariate_taylor.all_n] THEN
  CONV_TAC NUM_REDUCE_CONV THEN
  REWRITE_TAC[nl_tinv; Multivariate_taylor.m_taylor_interval] THEN
  STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
  REPEAT CONJ_TAC THENL
    (map (fun k ->
       MATCH_MP_TAC NL_SGN THEN EXISTS_TAC (nl_bGk k nl_gtest_body) THEN
       ASM_REWRITE_TAC[]) nl_six));;

(* ---- the two pass lemmas (any dimension) -------------------------------------- *)

let NL_DIFF_TAC =
  GEN_TAC THEN DISCH_TAC THEN
  MATCH_MP_TAC Multivariate_taylor.diff2_imp_diff THEN
  FIRST_X_ASSUM (fun th ->
    if can (find_term (fun t -> is_const t &&
                                fst (dest_const t) = "diff2c_domain"))
         (concl th)
    then MP_TAC (REWRITE_RULE[Multivariate_taylor.diff2c_domain;
                              Multivariate_taylor.diff2c] th)
    else NO_TAC) THEN
  DISCH_THEN (MP_TAC o SPEC `y:real^N`) THEN ASM_SIMP_TAC[];;

let NL_DEC_PASS = prove
 (`!j (x:real^N) z u domain f hi.
     interval [x,z] SUBSET interval [domain] /\
     (!i. i IN 1..dimindex (:N) ==> ~(i = j) ==> u$i = z$i) /\
     u$j = x$j /\
     diff2c_domain domain f /\
     (!y. y IN interval [domain] ==> partial j f y <= &0) /\
     (!y. y IN interval [x,u] ==> f y <= hi)
     ==> (!y. y IN interval [x,z] ==> f y <= hi)`,
  REWRITE_TAC[SUBSET] THEN REPEAT GEN_TAC THEN STRIP_TAC THEN
  MP_TAC (ISPECL [`f:real^N->real`; `j:num`; `u:real^N`; `x:real^N`;
                  `z:real^N`; `hi:real`]
            Multivariate_taylor.partial_decreasing_left) THEN
  ASM_REWRITE_TAC[] THEN
  ANTS_TAC THENL [NL_DIFF_TAC; ALL_TAC] THEN
  ANTS_TAC THENL
   [GEN_TAC THEN DISCH_TAC THEN
    FIRST_X_ASSUM MATCH_MP_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN
    ASM_REWRITE_TAC[];
    REWRITE_TAC[]]);;

let NL_INC_PASS = prove
 (`!j (x:real^N) z u domain f hi.
     interval [x,z] SUBSET interval [domain] /\
     (!i. i IN 1..dimindex (:N) ==> ~(i = j) ==> u$i = x$i) /\
     u$j = z$j /\
     diff2c_domain domain f /\
     (!y. y IN interval [domain] ==> &0 <= partial j f y) /\
     (!y. y IN interval [u,z] ==> f y <= hi)
     ==> (!y. y IN interval [x,z] ==> f y <= hi)`,
  REWRITE_TAC[SUBSET] THEN REPEAT GEN_TAC THEN STRIP_TAC THEN
  MP_TAC (ISPECL [`f:real^N->real`; `j:num`; `u:real^N`; `x:real^N`;
                  `z:real^N`; `hi:real`]
            Multivariate_taylor.partial_increasing_right) THEN
  ASM_REWRITE_TAC[] THEN
  ANTS_TAC THENL [NL_DIFF_TAC; ALL_TAC] THEN
  ANTS_TAC THENL
   [GEN_TAC THEN DISCH_TAC THEN
    FIRST_X_ASSUM MATCH_MP_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN
    ASM_REWRITE_TAC[];
    REWRITE_TAC[]]);;

(* ---- six dimensions, explicit vectors: one coordinate at a time ---------------- *)

let nl_dim6 = Array.get M_taylor.dimindex_array 6;;
let nl_comp6 =
  let arr = Array.get M_taylor.comp_thms_array 6 in
  map (Array.get arr) (1 -- 6);;
let nl_all6 = M_taylor.gen_in_interval 6;;

let nl_avar k = mk_var (("a" ^ string_of_int k),`:real`);;
let nl_bvar k = mk_var (("b" ^ string_of_int k),`:real`);;
let nl_vec6 l = M_taylor.mk_vector_list l;;
let nl_repl j t l = map2 (fun k v -> if k = j then t else v) nl_six l;;

(* the condition "u agrees with z outside coordinate j" for explicit vectors *)
let NL_OTHERS_TAC =
  REWRITE_TAC[nl_dim6; IN_NUMSEG] THEN REWRITE_TAC[nl_all6] THEN
  REWRITE_TAC (ARITH_EQ :: nl_comp6);;

let nl_peel_lemma j =
  let avs = map nl_avar nl_six and bvs = map nl_bvar nl_six in
  let t = `t:real` in
  let aj = nl_avar j and bj = nl_bvar j in
  let a = nl_vec6 avs and b = nl_vec6 bvs in
  let a' = nl_vec6 (nl_repl j t avs) and b' = nl_vec6 (nl_repl j t bvs) in
  let stm =
    vsubst [a,`a:real^6`; b,`b:real^6`; a',`a':real^6`; b',`b':real^6`;
            aj,`aj:real`; bj,`bj:real`; mk_small_numeral j,`j:num`]
     `interval [a:real^6,b] SUBSET interval [domain] /\
      diff2c_domain domain (f:real^6->real) /\
      ((t:real) = aj /\ (!y. y IN interval [domain] ==> partial j f y <= &0) \/
       (t:real) = bj /\ (!y. y IN interval [domain] ==> &0 <= partial j f y) \/
       (aj:real) = bj /\ (t:real) = aj) /\
      (!y. y IN interval [a':real^6,b'] ==> f y <= hi)
      ==> (!y. y IN interval [a,b] ==> f y <= hi)` in
  let subst_eqs =
    REPEAT (FIRST_X_ASSUM (fun th ->
      if is_eq (concl th) then SUBST_ALL_TAC th else NO_TAC)) in
  let jt = mk_small_numeral j in
  prove (stm,
    STRIP_TAC THEN subst_eqs THENL
     [MATCH_MP_TAC NL_DEC_PASS THEN
      MAP_EVERY EXISTS_TAC
        [jt; nl_vec6 (nl_repl j aj bvs); `domain:real^6#real^6`] THEN
      ASM_REWRITE_TAC nl_comp6 THEN NL_OTHERS_TAC;
      MATCH_MP_TAC NL_INC_PASS THEN
      MAP_EVERY EXISTS_TAC
        [jt; nl_vec6 (nl_repl j bj avs); `domain:real^6#real^6`] THEN
      ASM_REWRITE_TAC nl_comp6 THEN NL_OTHERS_TAC;
      FIRST_ASSUM ACCEPT_TAC]);;

let nl_subpeel_lemma j =
  let avs = map nl_avar nl_six and bvs = map nl_bvar nl_six in
  let t = `t:real` in
  let aj = nl_avar j and bj = nl_bvar j in
  let a = nl_vec6 avs and b = nl_vec6 bvs in
  let a' = nl_vec6 (nl_repl j t avs) and b' = nl_vec6 (nl_repl j t bvs) in
  let stm =
    vsubst [a,`a:real^6`; b,`b:real^6`; a',`a':real^6`; b',`b':real^6`;
            aj,`aj:real`; bj,`bj:real`]
     `interval [a:real^6,b] SUBSET interval [domain] /\ aj <= t /\ t <= bj
      ==> interval [a':real^6,b'] SUBSET interval [domain]` in
  prove (stm,
    STRIP_TAC THEN MATCH_MP_TAC SUBSET_TRANS THEN
    EXISTS_TAC (mk_comb (`interval:(real^6#real^6)list->real^6->bool`,
                         mk_list ([mk_pair (a,b)],`:real^6#real^6`))) THEN
    ASM_REWRITE_TAC[] THEN
    REWRITE_TAC[SUBSET; IN_INTERVAL; nl_dim6] THEN REWRITE_TAC[nl_all6] THEN
    REWRITE_TAC nl_comp6 THEN GEN_TAC THEN ASM_REAL_ARITH_TAC);;

let nl_peel_lemmas = map nl_peel_lemma nl_six;;
let nl_subpeel_lemmas = map nl_subpeel_lemma nl_six;;

print_endline "NLSHARP1_LOADED";;
