(* ========================================================================== *)
(* nl2: intervals of balls, six-dimensional cells and their real domains.     *)
(* ========================================================================== *)

let NL_DIM6 = M_taylor.dimindex_array.(6);;

(* Candle parser note: `a ^ b, c` parses as `a ^ (b, c)`; parenthesize.      *)
let NL_VEC6 =
  map (fun k -> Array.get (Array.get M_taylor.comp_thms_array 6) k)
    [1;2;3;4;5;6];;

let NL_FORALL_6 = prove
 (`!P. (!i. i IN 1..6 ==> P i) <=> P 1 /\ P 2 /\ P 3 /\ P 4 /\ P 5 /\ P 6`,
  GEN_TAC THEN REWRITE_TAC[IN_NUMSEG] THEN EQ_TAC THENL
   [DISCH_TAC THEN REPEAT CONJ_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN
    ARITH_TAC;
    STRIP_TAC THEN GEN_TAC THEN
    REWRITE_TAC[ARITH_RULE
     `1 <= i /\ i <= 6 <=>
      i = 1 \/ i = 2 \/ i = 3 \/ i = 4 \/ i = 5 \/ i = 6`] THEN
    STRIP_TAC THEN ASM_REWRITE_TAC[]]);;

let NL_FORALL_6' = prove
 (`!P. (!i. 1 <= i /\ i <= 6 ==> P i) <=>
       P 1 /\ P 2 /\ P 3 /\ P 4 /\ P 5 /\ P 6`,
  REWRITE_TAC[GSYM IN_NUMSEG; NL_FORALL_6]);;

let NL_SUM_6 = prove
 (`!f. sum (1..6) f = f 1 + f 2 + f 3 + f 4 + f 5 + f 6`,
  GEN_TAC THEN CONV_TAC (LAND_CONV EXPAND_SUM_CONV) THEN REAL_ARITH_TAC);;

(* ---- interval of a ball -------------------------------------------------- *)

let nl_iv = new_definition
 `nl_iv (b:cval) =
    ((nl_bm b - &(nl_br b)) / &nl_sc, (nl_bm b + &(nl_br b)) / &nl_sc)`;;

let NL_IV = prove
 (`!x b. interval_arith x (nl_iv b) <=> nl_in (&nl_sc) x b`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_iv; Interval_arith.interval_arith; nl_in] THEN
  SIMP_TAC[REAL_LE_LDIV_EQ; REAL_LE_RDIV_EQ; NL_SC_RPOS] THEN
  REAL_ARITH_TAC);;

(* ---- cells: six balls (center, radius) ----------------------------------- *)

let nl_cell_path k c =
  let rec snds n t = if n = 0 then t else snds (n - 1) (mk_comb (`Cexp_snd`,t)) in
  if k = 6 then snds 5 c else mk_comb (`Cexp_fst`,snds (k - 1) c);;

let nl_cdefs =
  map
    (fun k ->
      let name = "nl_c" ^ string_of_int k in
      new_definition
        (mk_eq (mk_comb (mk_var (name,`:cval->cval`),`c:cval`),
                nl_cell_path k `c:cval`)))
    [1;2;3;4;5;6];;

let nl_ctr = new_definition
 `nl_ctr (c:cval) =
    (vector [nl_bm (nl_c1 c) / &nl_sc; nl_bm (nl_c2 c) / &nl_sc;
             nl_bm (nl_c3 c) / &nl_sc; nl_bm (nl_c4 c) / &nl_sc;
             nl_bm (nl_c5 c) / &nl_sc; nl_bm (nl_c6 c) / &nl_sc]):real^6`;;

let nl_wid = new_definition
 `nl_wid (c:cval) =
    (vector [&(nl_br (nl_c1 c)) / &nl_sc; &(nl_br (nl_c2 c)) / &nl_sc;
             &(nl_br (nl_c3 c)) / &nl_sc; &(nl_br (nl_c4 c)) / &nl_sc;
             &(nl_br (nl_c5 c)) / &nl_sc; &(nl_br (nl_c6 c)) / &nl_sc]):real^6`;;

let nl_dom = new_definition
 `nl_dom (c:cval) =
    ((vector [FST (nl_iv (nl_c1 c)); FST (nl_iv (nl_c2 c));
              FST (nl_iv (nl_c3 c)); FST (nl_iv (nl_c4 c));
              FST (nl_iv (nl_c5 c)); FST (nl_iv (nl_c6 c))]):real^6,
     (vector [SND (nl_iv (nl_c1 c)); SND (nl_iv (nl_c2 c));
              SND (nl_iv (nl_c3 c)); SND (nl_iv (nl_c4 c));
              SND (nl_iv (nl_c5 c)); SND (nl_iv (nl_c6 c))]):real^6)`;;

let NL_CELL_SCALAR = prove
 (`!m r s. &0 <= r /\ &0 < s
           ==> (m - r) / s <= m / s /\ m / s <= (m + r) / s /\
               max (m / s - (m - r) / s) ((m + r) / s - m / s) <= r / s`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN
  REWRITE_TAC[real_div; REAL_SUB_RDISTRIB; REAL_ADD_RDISTRIB] THEN
  SUBGOAL_THEN `&0 <= r * inv s` MP_TAC THENL
   [MATCH_MP_TAC REAL_LE_MUL THEN ASM_SIMP_TAC[REAL_LE_INV_EQ; REAL_LT_IMP_LE];
    REAL_ARITH_TAC]);;

let NL_CELL_DOMAIN = prove
 (`!c. m_cell_domain (nl_dom c) (nl_ctr c) (nl_wid c)`,
  GEN_TAC THEN
  REWRITE_TAC[nl_dom; nl_ctr; nl_wid; Multivariate_taylor.m_cell_domain;
              NL_DIM6; NL_FORALL_6] THEN
  REWRITE_TAC NL_VEC6 THEN REWRITE_TAC[nl_iv; FST; SND] THEN
  SIMP_TAC[NL_CELL_SCALAR; REAL_POS; NL_SC_RPOS]);;

let NL_IN_DOM = prove
 (`!c x. x IN interval [nl_dom c] <=>
         nl_in (&nl_sc) (x$1) (nl_c1 c) /\ nl_in (&nl_sc) (x$2) (nl_c2 c) /\
         nl_in (&nl_sc) (x$3) (nl_c3 c) /\ nl_in (&nl_sc) (x$4) (nl_c4 c) /\
         nl_in (&nl_sc) (x$5) (nl_c5 c) /\ nl_in (&nl_sc) (x$6) (nl_c6 c)`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_dom; IN_INTERVAL; NL_DIM6; NL_FORALL_6'] THEN
  REWRITE_TAC NL_VEC6 THEN
  REWRITE_TAC[GSYM NL_IV; nl_iv; Interval_arith.interval_arith; FST; SND]);;

print_endline "NL2_LOADED";;
