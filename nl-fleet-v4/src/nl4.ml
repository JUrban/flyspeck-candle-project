(* ========================================================================== *)
(* nl4: Taylor parts of the basic operations (const, var, add, sub, neg, mul) *)
(* and their soundness against Solovyev's general lemmas.                     *)
(* ========================================================================== *)

let NL_MK_ADD = NL_UNCURRY (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_ADD);;
let NL_MK_SUB = NL_UNCURRY (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_SUB);;
let NL_MK_MUL = NL_UNCURRY (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_MUL);;
let NL_MK_NEG = NL_UNCURRY (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_NEG);;

(* ---- term builders -------------------------------------------------------- *)

let nl_app2 f a b = list_mk_comb (f,[a;b]);;
let nl_pairs = `Cexp_pair`;;
let nl_zero_ball = `Cexp_pair (Cexp_pair (Cexp_num 0) (Cexp_num 0)) (Cexp_num 0)`;;
let nl_one_ball =
  `Cexp_pair (Cexp_pair (Cexp_num nl_sc) (Cexp_num 0)) (Cexp_num 0)`;;

(* Taylor part from a value, a gradient function and a Hessian function *)
let nl_mk_t v g h =
  nl_app2 nl_pairs v
    (nl_app2 nl_pairs
      (nl_mk_tup (map g nl_six))
      (nl_mk_tup
        (map (fun i -> nl_mk_tup (map (fun j -> h i j) (nl_range 1 i)))
             nl_six)));;

let nl_idx = List.concat (map (fun i -> map (fun j -> (i,j)) (nl_range 1 i)) nl_six);;

(* ---- unfolding an invariant in the assumptions --------------------------- *)

let NL_TINV_UNFOLD = prove
 (`!c f t. nl_tinv c f t <=>
     diff2c_domain (nl_dom c) f /\
     lift o f differentiable at (nl_ctr c) /\
     interval_arith (f (nl_ctr c)) (nl_iv (Cexp_fst t)) /\
     all_n 1 (MAP nl_iv (nl_tg t))
       (\i int. interval_arith (partial i f (nl_ctr c)) int) /\
     (!x. x IN interval [nl_dom c]
          ==> all_n 1 (MAP (MAP nl_iv) (nl_th t))
                (\i list_i. all_n 1 list_i
                   (\j int. interval_arith (partial2 j i f x) int)))`,
  REWRITE_TAC[nl_tinv; Multivariate_taylor.m_taylor_interval;
              Multivariate_taylor.m_lin_approx;
              Multivariate_taylor.second_bounded; NL_CELL_DOMAIN;
              GSYM CONJ_ASSOC]);;

let NL_EXPAND_LISTS =
  REWRITE_RULE[nl_tg; nl_th; nl_bG; MAP; Multivariate_taylor.all_n] o
  REWRITE_RULE[NL_TINV_UNFOLD; nl_binv; Multivariate_taylor.m_bounded_on_int];;

let NL_NORM_RULE th =
  REWRITE_RULE[NL_IV] (CONV_RULE NUM_REDUCE_CONV (NL_EXPAND_LISTS th));;

(* Replace an assumption  nl_tinv c f t  or  nl_binv c f b  by its facts.    *)
let NL_OPEN_TAC =
  REPEAT (FIRST_X_ASSUM (fun th ->
    let head = fst (strip_comb (concl th)) in
    if is_const head &&
       (fst (dest_const head) = "nl_tinv" || fst (dest_const head) = "nl_binv")
    then STRIP_ASSUME_TAC (NL_NORM_RULE th)
    else NO_TAC));;

let NL_GOAL_NORM_TAC defs =
  REWRITE_TAC (defs @ [nl_tg; nl_th; nl_bG; cexp_fst_def; cexp_snd_def; MAP;
                       Multivariate_taylor.all_n]) THEN
  CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[NL_IV];;

(* Specialize every  !x. x IN interval [..] ==> ..  assumption at x.        *)
let NL_SPEC_X_TAC =
  REPEAT (FIRST_X_ASSUM (fun th ->
    if is_forall (concl th) then MP_TAC (SPEC `x:real^6` th) else NO_TAC) THEN
    ANTS_TAC THENL [FIRST_ASSUM ACCEPT_TAC; STRIP_TAC]);;

(* Structural proof of  nl_in s E B  from assumptions.                       *)
let rec NL_IN_TAC gl =
  (FIRST_ASSUM ACCEPT_TAC ORELSE
   (MATCH_MP_TAC NL_BROUND THEN NL_IN_TAC) ORELSE
   (MATCH_MP_TAC NL_BMUL THEN CONJ_TAC THEN NL_IN_TAC) ORELSE
   (MATCH_MP_TAC NL_BADDN THEN CONJ_TAC THEN NL_IN_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUBN THEN CONJ_TAC THEN NL_IN_TAC) ORELSE
   (MATCH_MP_TAC NL_BADD THEN CONJ_TAC THEN NL_IN_TAC) ORELSE
   (MATCH_MP_TAC NL_BSUB THEN CONJ_TAC THEN NL_IN_TAC) ORELSE
   (MATCH_MP_TAC NL_BNEG THEN NL_IN_TAC) ORELSE
   (MATCH_MP_TAC NL_BMULRAW THEN CONJ_TAC THEN NL_IN_TAC)) gl;;

(* After the template is applied: center goals, then the per-point goals.    *)
let NL_FINISH_TAC =
  REPEAT CONJ_TAC THEN
  TRY (X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN NL_SPEC_X_TAC THEN
       REPEAT CONJ_TAC) THEN
  NL_IN_TAC;;

(* ---- addition, subtraction, negation -------------------------------------- *)

let nl_tbin name op =
  let a = `a:cval` and b = `b:cval` in
  new_definition
    (mk_eq (list_mk_comb (mk_var (name,`:cval->cval->cval`),[a;b]),
       nl_mk_t (nl_app2 op (nl_tv a) (nl_tv b))
         (fun k -> nl_app2 op (nl_tgk k a) (nl_tgk k b))
         (fun i j -> nl_app2 op (nl_thij i j a) (nl_thij i j b))));;

let nl_tadd = nl_tbin "nl_tadd" `nl_baddn`;;
let nl_tsub = nl_tbin "nl_tsub" `nl_bsubn`;;

let nl_tneg =
  let a = `a:cval` in
  new_definition
    (mk_eq (`(nl_tneg:cval->cval) a`,
       nl_mk_t (mk_comb (`nl_bneg`,nl_tv a))
         (fun k -> mk_comb (`nl_bneg`,nl_tgk k a))
         (fun i j -> mk_comb (`nl_bneg`,nl_thij i j a))));;

let NL_TADD = prove
 (`!c f g a b. nl_tinv c f a /\ nl_tinv c g b
               ==> nl_tinv c (\x. f x + g x) (nl_tadd a b)`,
  REPEAT STRIP_TAC THEN NL_OPEN_TAC THEN REWRITE_TAC[nl_tinv] THEN
  MATCH_MP_TAC NL_MK_ADD THEN ASM_REWRITE_TAC[NL_CELL_DOMAIN] THEN
  NL_GOAL_NORM_TAC [nl_tadd] THEN NL_FINISH_TAC);;

let NL_TSUB = prove
 (`!c f g a b. nl_tinv c f a /\ nl_tinv c g b
               ==> nl_tinv c (\x. f x - g x) (nl_tsub a b)`,
  REPEAT STRIP_TAC THEN NL_OPEN_TAC THEN REWRITE_TAC[nl_tinv] THEN
  MATCH_MP_TAC NL_MK_SUB THEN ASM_REWRITE_TAC[NL_CELL_DOMAIN] THEN
  NL_GOAL_NORM_TAC [nl_tsub] THEN NL_FINISH_TAC);;

let NL_TNEG = prove
 (`!c f a. nl_tinv c f a ==> nl_tinv c (\x. --(f x)) (nl_tneg a)`,
  REPEAT STRIP_TAC THEN NL_OPEN_TAC THEN REWRITE_TAC[nl_tinv] THEN
  MATCH_MP_TAC NL_MK_NEG THEN ASM_REWRITE_TAC[NL_CELL_DOMAIN] THEN
  NL_GOAL_NORM_TAC [nl_tneg] THEN NL_FINISH_TAC);;

(* ---- multiplication (operands are bodies: Taylor part and cell bounds) --- *)

let nl_gmul = new_definition
 `nl_gmul (ga:cval) (vb:cval) (va:cval) (gb:cval) =
    nl_bround (nl_badd (nl_bmulraw ga vb) (nl_bmulraw va gb))`;;

let nl_hmul = new_definition
 `nl_hmul (ha:cval) (vb:cval) (gai:cval) (gbj:cval)
          (gaj:cval) (gbi:cval) (va:cval) (hb:cval) =
    nl_bround
      (nl_badd (nl_badd (nl_bmulraw ha vb) (nl_bmulraw gai gbj))
               (nl_badd (nl_bmulraw gaj gbi) (nl_bmulraw va hb)))`;;

let nl_tmul =
  let a = `a:cval` and b = `b:cval` in
  let ta = nl_bT a and tb = nl_bT b in
  new_definition
    (mk_eq (`(nl_tmul:cval->cval->cval) a b`,
       nl_mk_t (nl_app2 `nl_bmul` (nl_tv ta) (nl_tv tb))
         (fun k ->
           list_mk_comb (`nl_gmul`,
             [nl_tgk k ta;nl_tv tb;nl_tv ta;nl_tgk k tb]))
         (fun i j ->
           list_mk_comb (`nl_hmul`,
             [nl_thij i j ta;nl_bV b;nl_bGk i a;nl_bGk j b;
              nl_bGk j a;nl_bGk i b;nl_bV a;nl_thij i j tb]))));;

let NL_TMUL = prove
 (`!c f g a b. nl_binv c f a /\ nl_binv c g b
               ==> nl_tinv c (\x. f x * g x) (nl_tmul a b)`,
  REPEAT STRIP_TAC THEN NL_OPEN_TAC THEN REWRITE_TAC[nl_tinv] THEN
  MATCH_MP_TAC NL_MK_MUL THEN ASM_REWRITE_TAC[NL_CELL_DOMAIN] THEN
  NL_GOAL_NORM_TAC [nl_tmul; nl_gmul; nl_hmul] THEN NL_FINISH_TAC);;

print_endline "NL4_LOADED";;
