(* ========================================================================== *)
(* nl5f: generic composition with a unary function (Taylor part).             *)
(* ========================================================================== *)

let NL_BRECIP_NZ = prove
 (`!b. nl_true (Cexp_fst (nl_brecip b)) ==> interval_not_zero (nl_iv b)`,
  GEN_TAC THEN REWRITE_TAC[nl_brecip] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN REWRITE_TAC[NL_IF] THEN
  REPEAT COND_CASES_TAC THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_NUM] THEN
  CONV_TAC NUM_REDUCE_CONV THEN
  REWRITE_TAC[nl_iv; nl_bm; Interval_arith.interval_not_zero] THEN
  RULE_ASSUM_TAC (fun th -> try MATCH_MP NL_TRUE_LESS th with Failure _ -> th) THEN
  RULE_ASSUM_TAC (REWRITE_RULE (NL_CVN @ [GSYM nl_bp; GSYM nl_bn; GSYM nl_br])) THEN
  RULE_ASSUM_TAC (REWRITE_RULE[GSYM REAL_OF_NUM_LT; GSYM REAL_OF_NUM_ADD]) THEN
  SIMP_TAC[REAL_LT_LDIV_EQ; REAL_LT_RDIV_EQ; NL_SC_RPOS; REAL_MUL_LZERO] THEN
  ASM_REAL_ARITH_TAC);;

let NL_BRECIP_IN = prove
 (`!x b. nl_true (Cexp_fst (nl_brecip b)) /\ nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc) (inv x) (Cexp_snd (nl_brecip b))`,
  MESON_TAC[NL_BRECIP]);;

let NL_BSQRT_IN = prove
 (`!x b. nl_true (Cexp_fst (nl_bsqrt b)) /\ nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc) (sqrt x) (Cexp_snd (nl_bsqrt b))`,
  MESON_TAC[NL_BSQRT]);;

(* extended structural tactic: also reciprocals, square roots, doubling     *)
let rec NL_IN2_TAC gl =
  (FIRST_ASSUM ACCEPT_TAC ORELSE
   (MATCH_MP_TAC NL_BROUND THEN NL_IN2_TAC) ORELSE
   (MATCH_MP_TAC NL_BMUL THEN CONJ_TAC THEN NL_IN2_TAC) ORELSE
   (MATCH_MP_TAC NL_BADDN THEN CONJ_TAC THEN NL_IN2_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUBN THEN CONJ_TAC THEN NL_IN2_TAC) ORELSE
   (MATCH_MP_TAC NL_BADD THEN CONJ_TAC THEN NL_IN2_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUB THEN CONJ_TAC THEN NL_IN2_TAC) ORELSE
   (MATCH_MP_TAC NL_BNEG THEN NL_IN2_TAC) ORELSE
   (MATCH_MP_TAC NL_BDOUBLE THEN NL_IN2_TAC) ORELSE
   (MATCH_MP_TAC NL_BRECIP_IN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN2_TAC]) ORELSE
   (MATCH_MP_TAC NL_BSQRT_IN THEN CONJ_TAC THENL
      [FIRST_ASSUM ACCEPT_TAC; NL_IN2_TAC]) ORELSE
   (MATCH_MP_TAC NL_BMULRAW THEN CONJ_TAC THEN NL_IN2_TAC) ORELSE
   (MATCH_ACCEPT_TAC NL_IN_ONE)) gl;;

let nl_hcomp = new_definition
 `nl_hcomp (dd2:cval) (gj:cval) (gi:cval) (dd1:cval) (h:cval) =
    nl_bround (nl_badd (nl_bmulraw (nl_bmul dd2 gj) gi) (nl_bmulraw dd1 h))`;;

let nl_tcomp =
  let a = `a:cval` in
  let ta = nl_bT a in
  new_definition
    (mk_eq (`(nl_tcomp:cval->cval->cval->cval->cval->cval) uc d1c dd1 dd2 a`,
       nl_mk_t `uc:cval`
         (fun k -> nl_app2 `nl_bmul` `d1c:cval` (nl_tgk k ta))
         (fun i j ->
           list_mk_comb (`nl_hcomp`,
             [`dd2:cval`;nl_bGk j a;nl_bGk i a;`dd1:cval`;nl_thij i j ta]))));;

let NL_TCOMP = prove
 (`!c f a uc d1c dd1 dd2 (U:real) (u1c:real) (u1:real->real) (u2:real->real).
     nl_binv c f a /\ nl_in (&nl_sc) U uc /\ nl_in (&nl_sc) u1c d1c /\
     (!x. x IN interval [nl_dom c]
          ==> nl_in (&nl_sc) (u1 (f x)) dd1 /\ nl_in (&nl_sc) (u2 (f x)) dd2)
     ==> interval_arith U (nl_iv (Cexp_fst (nl_tcomp uc d1c dd1 dd2 a))) /\
         all_n 1 (MAP nl_iv (nl_tg (nl_tcomp uc d1c dd1 dd2 a)))
           (\i int. interval_arith (u1c * partial i f (nl_ctr c)) int) /\
         (!x. x IN interval [nl_dom c]
              ==> all_n 1 (MAP (MAP nl_iv) (nl_th (nl_tcomp uc d1c dd1 dd2 a)))
                    (\i list_i. all_n 1 list_i
                       (\j int. interval_arith
                          ((u2 (f x) * partial j f x) * partial i f x +
                           u1 (f x) * partial2 j i f x) int)))`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN NL_OPEN_TAC THEN
  NL_GOAL_NORM_TAC [nl_tcomp; nl_hcomp] THEN NL_FINISH_TAC);;

print_endline "NL5F_LOADED";;
