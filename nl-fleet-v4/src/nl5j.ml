(* ========================================================================== *)
(* nl5j: arctangent of a ball and of a jet.                                   *)
(* ========================================================================== *)

let nl_invk_ball k =
  subst [mk_small_numeral k,`k:num`]
   `Cexp_pair (Cexp_pair (Cexp_div (Cexp_num nl_sc) (Cexp_num k))
                         (Cexp_num 0)) (Cexp_num 1)`;;

(* 1 - q*(1/3 - q*(1/5 - ... - q*(1/11 - q*(1/13)))) as a ball term *)
let nl_atn_poly_ball =
  let q = `q:cval` in
  let step k inner =
    nl_app2 `nl_bsubn` (if k = 1 then nl_one_ball else nl_invk_ball k)
      (nl_app2 `nl_bmul` q inner) in
  itlist step [1;3;5;7;9;11] (nl_invk_ball 13);;

let nl_atn_poly = new_definition
  (mk_eq (`(nl_atn_poly:cval->cval) q`,nl_atn_poly_ball));;

let nl_batn = new_definition
 `nl_batn (b:cval) =
    let h1 = nl_bhalf b in
    let h2 = nl_bhalf (Cexp_snd h1) in
    let h3 = nl_bhalf (Cexp_snd h2) in
    let h4 = nl_bhalf (Cexp_snd h3) in
    let u = Cexp_snd h4 in
    let s = nl_bmul u (nl_atn_poly (nl_bmul u u)) in
    Cexp_pair
      (nl_and (Cexp_fst h1) (nl_and (Cexp_fst h2)
        (nl_and (Cexp_fst h3) (Cexp_fst h4))))
      (nl_bdouble (nl_bdouble (nl_bdouble (nl_bdouble
        (Cexp_pair (Cexp_fst s) (Cexp_add (Cexp_snd s) (Cexp_num 1)))))))`;;

let rec NL_IN3_TAC gl =
  (FIRST_ASSUM ACCEPT_TAC ORELSE
   (MATCH_MP_TAC NL_BROUND THEN NL_IN3_TAC) ORELSE
   (MATCH_MP_TAC NL_BMUL THEN CONJ_TAC THEN NL_IN3_TAC) ORELSE
   (MATCH_MP_TAC NL_BADDN THEN CONJ_TAC THEN NL_IN3_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUBN THEN CONJ_TAC THEN NL_IN3_TAC) ORELSE
   (MATCH_MP_TAC NL_BADD THEN CONJ_TAC THEN NL_IN3_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUB THEN CONJ_TAC THEN NL_IN3_TAC) ORELSE
   (MATCH_MP_TAC NL_BNEG THEN NL_IN3_TAC) ORELSE
   (MATCH_MP_TAC NL_BDOUBLE THEN NL_IN3_TAC) ORELSE
   (MATCH_MP_TAC NL_BRECIP_IN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN3_TAC]) ORELSE
   (MATCH_MP_TAC NL_BSQRT_IN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN3_TAC]) ORELSE
   (MATCH_MP_TAC NL_BMULRAW THEN CONJ_TAC THEN NL_IN3_TAC) ORELSE
   (MATCH_ACCEPT_TAC NL_IN_ONE) ORELSE
   (MATCH_MP_TAC NL_IN_INVK THEN CONV_TAC NUM_REDUCE_CONV)) gl;;

let NL_BATN = prove
 (`!x b. nl_true (Cexp_fst (nl_batn b)) /\ nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc) (atn x) (Cexp_snd (nl_batn b))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_batn] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN REWRITE_TAC[nl_atn_poly] THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  SUBGOAL_THEN `nl_in (&nl_sc) (halfatn x) (Cexp_snd (nl_bhalf b))`
   ASSUME_TAC THENL
   [MATCH_MP_TAC NL_BHALF THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  SUBGOAL_THEN `nl_in (&nl_sc) (halfatn (halfatn x))
                  (Cexp_snd (nl_bhalf (Cexp_snd (nl_bhalf b))))`
   ASSUME_TAC THENL
   [MATCH_MP_TAC NL_BHALF THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  SUBGOAL_THEN `nl_in (&nl_sc) (halfatn (halfatn (halfatn x)))
                  (Cexp_snd (nl_bhalf (Cexp_snd (nl_bhalf
                     (Cexp_snd (nl_bhalf b))))))`
   ASSUME_TAC THENL
   [MATCH_MP_TAC NL_BHALF THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  SUBGOAL_THEN `nl_in (&nl_sc) (halfatn4 x)
                  (Cexp_snd (nl_bhalf (Cexp_snd (nl_bhalf (Cexp_snd (nl_bhalf
                     (Cexp_snd (nl_bhalf b))))))))`
   ASSUME_TAC THENL
   [REWRITE_TAC[Atn.halfatn4; o_THM] THEN
    MATCH_MP_TAC NL_BHALF THEN ASM_REWRITE_TAC[]; ALL_TAC] THEN
  ONCE_REWRITE_TAC[Atn.atn_halfatn4] THEN
  REWRITE_TAC[REAL_ARITH `&16 * y = &2 * (&2 * (&2 * (&2 * y)))`] THEN
  REPEAT (MATCH_MP_TAC NL_BDOUBLE) THEN
  MATCH_MP_TAC NL_IN_WIDEN THEN
  EXISTS_TAC `nl_atn_horner (halfatn4 x)` THEN CONJ_TAC THENL
   [REWRITE_TAC[nl_atn_horner] THEN NL_IN3_TAC;
    REWRITE_TAC[NL_CVN_NUM] THEN MATCH_MP_TAC NL_ATN_SERIES THEN
    REWRITE_TAC[Atn.halfatn4_bound]]);;

print_endline "NL5J_LOADED";;
