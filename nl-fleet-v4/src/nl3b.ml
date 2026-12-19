(* ========================================================================== *)
(* nl3b: real lemmas for the Taylor completion.                               *)
(* ========================================================================== *)

let NL_WSUM6_REAL = prove
 (`!s q w1 w2 w3 w4 w5 w6 a1 a2 a3 a4 a5 a6 u1 u2 u3 u4 u5 u6:real.
     &0 < s /\
     &0 <= w1 /\ &0 <= w2 /\ &0 <= w3 /\ &0 <= w4 /\ &0 <= w5 /\ &0 <= w6 /\
     a1 * s <= u1 /\ a2 * s <= u2 /\ a3 * s <= u3 /\
     a4 * s <= u4 /\ a5 * s <= u5 /\ a6 * s <= u6 /\
     w1 * u1 + w2 * u2 + w3 * u3 + w4 * u4 + w5 * u5 + w6 * u6 <= q * s
     ==> w1 / s * a1 + w2 / s * a2 + w3 / s * a3 +
         w4 / s * a4 + w5 / s * a5 + w6 / s * a6 <= q / s`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN
   `w1 / s * a1 + w2 / s * a2 + w3 / s * a3 +
    w4 / s * a4 + w5 / s * a5 + w6 / s * a6 =
    (w1 * a1 + w2 * a2 + w3 * a3 + w4 * a4 + w5 * a5 + w6 * a6) / s`
   SUBST1_TAC THENL [REWRITE_TAC[real_div] THEN REAL_ARITH_TAC; ALL_TAC] THEN
  ASM_SIMP_TAC[REAL_LE_DIV2_EQ] THEN
  SUBGOAL_THEN
   `(w1 * a1 + w2 * a2 + w3 * a3 + w4 * a4 + w5 * a5 + w6 * a6) * s <= q * s`
   MP_TAC THENL [ALL_TAC; ASM_SIMP_TAC[REAL_LE_RMUL_EQ]] THEN
  MAP_EVERY (fun (w,a,u) ->
     MP_TAC (ISPECL [w;mk_binop `( * ):real->real->real` a `s:real`;u]
              REAL_LE_LMUL))
   [`w1:real`,`a1:real`,`u1:real`; `w2:real`,`a2:real`,`u2:real`;
    `w3:real`,`a3:real`,`u3:real`; `w4:real`,`a4:real`,`u4:real`;
    `w5:real`,`a5:real`,`u5:real`; `w6:real`,`a6:real`,`u6:real`] THEN
  ASM_REWRITE_TAC[] THEN
  UNDISCH_TAC
   `w1 * u1 + w2 * u2 + w3 * u3 + w4 * u4 + w5 * u5 + w6 * u6 <= q * s` THEN
  REAL_ARITH_TAC);;
print_endline "NL3B_LOADED";;

let NL_DIV_LE = prove
 (`!a k p:num. ~(k = 0) /\ a DIV k + 1 <= p ==> a <= p * k`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC LE_TRANS THEN
  EXISTS_TAC `(a DIV k + 1) * k` THEN CONJ_TAC THENL
   [MP_TAC (SPECL [`a:num`;`k:num`] DIVISION) THEN ASM_REWRITE_TAC[] THEN
    ABBREV_TAC `q = a DIV k` THEN ABBREV_TAC `m = a MOD k` THEN
    REWRITE_TAC[RIGHT_ADD_DISTRIB] THEN ARITH_TAC;
    ASM_REWRITE_TAC[LE_MULT_RCANCEL]]);;

let NL_UNCURRY th = GEN_ALL (REWRITE_RULE[IMP_IMP; GSYM CONJ_ASSOC] (SPEC_ALL th));;
let NL_TPB = NL_UNCURRY Multivariate_taylor.m_taylor_partial_bounds;;
let NL_TB = NL_UNCURRY Multivariate_taylor.m_taylor_bounds;;

let NL_DIFF2 = prove
 (`!d f:real^6->real. diff2c_domain d f ==> diff2_domain d f`,
  SIMP_TAC[Multivariate_taylor.diff2c_domain_alt]);;

(* Bounds of one gradient component over the cell from its Hessian row.      *)
let NL_PARTIAL_BOUND = prove
 (`!c f i gi u1 u2 u3 u4 u5 u6 p.
   diff2c_domain (nl_dom c) f /\
   nl_in (&nl_sc) (partial i f (nl_ctr c)) gi /\
   (!x. x IN interval [nl_dom c] ==>
        abs (partial2 1 i f x * &nl_sc) <= &u1 /\
        abs (partial2 2 i f x * &nl_sc) <= &u2 /\
        abs (partial2 3 i f x * &nl_sc) <= &u3 /\
        abs (partial2 4 i f x * &nl_sc) <= &u4 /\
        abs (partial2 5 i f x * &nl_sc) <= &u5 /\
        abs (partial2 6 i f x * &nl_sc) <= &u6) /\
   (nl_br (nl_c1 c) * u1 + nl_br (nl_c2 c) * u2 + nl_br (nl_c3 c) * u3 +
    nl_br (nl_c4 c) * u4 + nl_br (nl_c5 c) * u5 + nl_br (nl_c6 c) * u6)
      DIV nl_sc + 1 <= p
   ==> m_taylor_partial_error f i (nl_dom c) (nl_wid c) (&p / &nl_sc) /\
       m_bounded_on_int (partial i f) (nl_dom c)
          (FST (nl_iv gi) - &p / &nl_sc, SND (nl_iv gi) + &p / &nl_sc)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN
  SUBGOAL_THEN
   `m_taylor_partial_error f i (nl_dom c) (nl_wid c) (&p / &nl_sc)`
   ASSUME_TAC THENL
   [REWRITE_TAC[Multivariate_taylor.m_taylor_partial_error; NL_DIM6;
                NL_SUM_6] THEN
    REWRITE_TAC[nl_wid] THEN REWRITE_TAC NL_VEC6 THEN
    REWRITE_TAC[GSYM Multivariate_taylor.partial2] THEN
    X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN
    FIRST_X_ASSUM (MP_TAC o SPEC `x:real^6`) THEN ASM_REWRITE_TAC[] THEN
    STRIP_TAC THEN MATCH_MP_TAC NL_WSUM6_REAL THEN
    MAP_EVERY EXISTS_TAC [`&u1`;`&u2`;`&u3`;`&u4`;`&u5`;`&u6`] THEN
    REWRITE_TAC[REAL_POS; NL_SC_RPOS] THEN
    RULE_ASSUM_TAC (REWRITE_RULE[REAL_ABS_MUL; REAL_ABS_NUM]) THEN
    ASM_REWRITE_TAC[] THEN
    REWRITE_TAC[REAL_OF_NUM_MUL; REAL_OF_NUM_ADD; REAL_OF_NUM_LE] THEN
    MATCH_MP_TAC NL_DIV_LE THEN ASM_REWRITE_TAC[NL_SC_POS];
    ALL_TAC] THEN
  ASM_REWRITE_TAC[] THEN MATCH_MP_TAC NL_TPB THEN
  MAP_EVERY EXISTS_TAC
   [`nl_wid c`; `nl_ctr c`; `FST (nl_iv gi)`; `SND (nl_iv gi)`;
    `&p / &nl_sc`] THEN
  ASM_SIMP_TAC[NL_CELL_DOMAIN; PAIR; NL_IV; REAL_LE_REFL; NL_DIFF2]);;

print_endline "NL3B2_LOADED";;
