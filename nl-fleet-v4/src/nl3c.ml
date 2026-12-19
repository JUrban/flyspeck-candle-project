(* ========================================================================== *)
(* nl3c: value bound over the cell from the center jet and the row errors.    *)
(* ========================================================================== *)

let NL_ERR_REAL = prove
 (`!s E1 E2 H e A:real.
     &0 < s /\ A <= (E1 / s) / s /\ E2 <= &2 * H /\ E1 + H <= e * s
     ==> A + (E2 / (s * s)) / &2 <= e / s`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN `&0 < s * s` ASSUME_TAC THENL
   [ASM_SIMP_TAC[REAL_LT_MUL]; ALL_TAC] THEN
  SUBGOAL_THEN `e / s = (e * s) / (s * s) /\ (E1 / s) / s = E1 / (s * s) /\
                (E2 / (s * s)) / &2 = (E2 / &2) / (s * s)`
   STRIP_ASSUME_TAC THENL
   [REPEAT CONJ_TAC THEN
    UNDISCH_TAC `&0 < s` THEN CONV_TAC REAL_FIELD; ALL_TAC] THEN
  MATCH_MP_TAC REAL_LE_TRANS THEN
  EXISTS_TAC `(E1 + E2 / &2) / (s * s)` THEN CONJ_TAC THENL
   [ASM_REWRITE_TAC[] THEN
    UNDISCH_TAC `A <= (E1 / s) / s` THEN ASM_REWRITE_TAC[] THEN
    REWRITE_TAC[real_div] THEN REAL_ARITH_TAC;
    ASM_REWRITE_TAC[] THEN ASM_SIMP_TAC[REAL_LE_DIV2_EQ] THEN
    ASM_REAL_ARITH_TAC]);;

let NL_TE = NL_UNCURRY Multivariate_taylor.taylor_error_eq_sum_partial_errors;;

let NL_VALUE_BOUND = prove
 (`!c f v u1 u2 u3 u4 u5 u6 p1 p2 p3 p4 p5 p6 e.
   diff2c_domain (nl_dom c) f /\
   nl_in (&nl_sc) (f (nl_ctr c)) v /\
   abs (partial 1 f (nl_ctr c) * &nl_sc) <= &u1 /\
   abs (partial 2 f (nl_ctr c) * &nl_sc) <= &u2 /\
   abs (partial 3 f (nl_ctr c) * &nl_sc) <= &u3 /\
   abs (partial 4 f (nl_ctr c) * &nl_sc) <= &u4 /\
   abs (partial 5 f (nl_ctr c) * &nl_sc) <= &u5 /\
   abs (partial 6 f (nl_ctr c) * &nl_sc) <= &u6 /\
   m_taylor_partial_error f 1 (nl_dom c) (nl_wid c) (&p1 / &nl_sc) /\
   m_taylor_partial_error f 2 (nl_dom c) (nl_wid c) (&p2 / &nl_sc) /\
   m_taylor_partial_error f 3 (nl_dom c) (nl_wid c) (&p3 / &nl_sc) /\
   m_taylor_partial_error f 4 (nl_dom c) (nl_wid c) (&p4 / &nl_sc) /\
   m_taylor_partial_error f 5 (nl_dom c) (nl_wid c) (&p5 / &nl_sc) /\
   m_taylor_partial_error f 6 (nl_dom c) (nl_wid c) (&p6 / &nl_sc) /\
   ((nl_br (nl_c1 c) * u1 + nl_br (nl_c2 c) * u2 + nl_br (nl_c3 c) * u3 +
     nl_br (nl_c4 c) * u4 + nl_br (nl_c5 c) * u5 + nl_br (nl_c6 c) * u6) +
    ((nl_br (nl_c1 c) * p1 + nl_br (nl_c2 c) * p2 + nl_br (nl_c3 c) * p3 +
      nl_br (nl_c4 c) * p4 + nl_br (nl_c5 c) * p5 + nl_br (nl_c6 c) * p6) + 1)
      DIV 2) DIV nl_sc + 1 <= e
   ==> m_bounded_on_int f (nl_dom c)
          (FST (nl_iv v) - &e / &nl_sc, SND (nl_iv v) + &e / &nl_sc)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN MATCH_MP_TAC NL_TB THEN
  MAP_EVERY EXISTS_TAC
   [`nl_wid c`; `nl_ctr c`;
    `(&(nl_br (nl_c1 c)) * &p1 + &(nl_br (nl_c2 c)) * &p2 +
      &(nl_br (nl_c3 c)) * &p3 + &(nl_br (nl_c4 c)) * &p4 +
      &(nl_br (nl_c5 c)) * &p5 + &(nl_br (nl_c6 c)) * &p6) /
     (&nl_sc * &nl_sc)`;
    `FST (nl_iv v)`; `SND (nl_iv v)`; `&e / &nl_sc`] THEN
  ASM_SIMP_TAC[NL_CELL_DOMAIN; PAIR; NL_IV; REAL_LE_REFL; NL_DIFF2] THEN
  CONJ_TAC THENL
   [MATCH_MP_TAC NL_TE THEN
    EXISTS_TAC
     `\i. if i = 1 then &p1 / &nl_sc else if i = 2 then &p2 / &nl_sc
          else if i = 3 then &p3 / &nl_sc else if i = 4 then &p4 / &nl_sc
          else if i = 5 then &p5 / &nl_sc else &p6 / &nl_sc` THEN
    REWRITE_TAC[NL_DIM6; NL_FORALL_6; NL_SUM_6] THEN
    CONV_TAC NUM_REDUCE_CONV THEN ASM_REWRITE_TAC[] THEN
    REWRITE_TAC[nl_wid] THEN REWRITE_TAC NL_VEC6 THEN
    SIMP_TAC[REAL_LE_DIV; REAL_POS] THEN
    REWRITE_TAC[real_div; REAL_INV_MUL] THEN REAL_ARITH_TAC;
    ALL_TAC] THEN
  REWRITE_TAC[NL_DIM6; NL_SUM_6; nl_wid] THEN REWRITE_TAC NL_VEC6 THEN
  MATCH_MP_TAC NL_ERR_REAL THEN
  MAP_EVERY EXISTS_TAC
   [`&(nl_br (nl_c1 c) * u1 + nl_br (nl_c2 c) * u2 + nl_br (nl_c3 c) * u3 +
       nl_br (nl_c4 c) * u4 + nl_br (nl_c5 c) * u5 + nl_br (nl_c6 c) * u6)`;
    `&(((nl_br (nl_c1 c) * p1 + nl_br (nl_c2 c) * p2 + nl_br (nl_c3 c) * p3 +
      nl_br (nl_c4 c) * p4 + nl_br (nl_c5 c) * p5 + nl_br (nl_c6 c) * p6) + 1)
      DIV 2)`] THEN
  REWRITE_TAC[NL_SC_RPOS] THEN REPEAT CONJ_TAC THENL
   [MATCH_MP_TAC NL_WSUM6_REAL THEN
    MAP_EVERY EXISTS_TAC [`&u1`;`&u2`;`&u3`;`&u4`;`&u5`;`&u6`] THEN
    REWRITE_TAC[REAL_POS; NL_SC_RPOS] THEN
    RULE_ASSUM_TAC (REWRITE_RULE[REAL_ABS_MUL; REAL_ABS_NUM]) THEN
    ASM_REWRITE_TAC[] THEN
    SIMP_TAC[REAL_DIV_RMUL; REAL_LT_IMP_NZ; NL_SC_RPOS] THEN
    REWRITE_TAC[GSYM REAL_OF_NUM_ADD; GSYM REAL_OF_NUM_MUL; REAL_LE_REFL];
    REWRITE_TAC[REAL_OF_NUM_MUL; REAL_OF_NUM_ADD; REAL_OF_NUM_LE] THEN
    ARITH_TAC;
    REWRITE_TAC[REAL_OF_NUM_MUL; REAL_OF_NUM_ADD; REAL_OF_NUM_LE] THEN
    MATCH_MP_TAC NL_DIV_LE THEN ASM_REWRITE_TAC[NL_SC_POS]]);;

print_endline "NL3C_LOADED";;
