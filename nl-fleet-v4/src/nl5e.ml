(* ========================================================================== *)
(* nl5e: soundness of the flagged square root of a ball.                      *)
(* ========================================================================== *)

let NL_BSQRT = prove
 (`!x b. nl_true (Cexp_fst (nl_bsqrt b)) /\ nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc) (sqrt x) (Cexp_snd (nl_bsqrt b)) /\ &0 <= x`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bsqrt] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM; REAL_SUB_RZERO] THEN
  REWRITE_TAC[IMP_CONJ] THEN
  REPEAT (DISCH_THEN (fun th ->
    ASSUME_TAC (try REWRITE_RULE NL_CVN (MATCH_MP NL_TRUE_LESS th)
                with Failure _ -> th))) THEN
  REWRITE_TAC NL_CVN THEN
  REPEAT (POP_ASSUM MP_TAC) THEN
  SPEC_TAC
   (`nl_cvn (nl_isqrt (Cexp_mul
       (Cexp_sub (Cexp_fst (Cexp_fst b))
                 (Cexp_add (Cexp_snd (Cexp_fst b)) (Cexp_snd b)))
       (Cexp_num nl_sc)))`,`sq1:num`) THEN
  SPEC_TAC
   (`nl_cvn (nl_isqrt (Cexp_mul
       (Cexp_sub (Cexp_add (Cexp_fst (Cexp_fst b)) (Cexp_snd b))
                 (Cexp_snd (Cexp_fst b)))
       (Cexp_num nl_sc)))`,`sq2:num`) THEN
  REWRITE_TAC[GSYM nl_bp; GSYM nl_bn; GSYM nl_br] THEN
  REPEAT GEN_TAC THEN REPEAT DISCH_TAC THEN
  SUBGOAL_THEN `nl_bn b + nl_br b <= nl_bp b /\
                nl_bn b <= nl_bp b + nl_br b` STRIP_ASSUME_TAC THENL
   [ASM_ARITH_TAC; ALL_TAC] THEN
  MP_TAC (SPECL [`x:real`; `&nl_sc`; `&sq1`; `&(sq2 + 1)`;
                 `&((nl_bp b - (nl_bn b + nl_br b)) * nl_sc)`;
                 `&(((nl_bp b + nl_br b) - nl_bn b) * nl_sc)`]
            NL_SQRT_RANGE) THEN
  REWRITE_TAC[NL_SC_RPOS; REAL_POS] THEN ANTS_TAC THENL
   [REPEAT CONJ_TAC THENL
     [REPEAT (FIRST_X_ASSUM (fun th ->
        REWRITE_TAC[GSYM REAL_OF_NUM_MUL;
                    GSYM (MATCH_MP REAL_OF_NUM_SUB th)])) THEN
      REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN
      MATCH_MP_TAC REAL_LE_RMUL THEN REWRITE_TAC[REAL_POS] THEN
      ASM_REAL_ARITH_TAC;
      REPEAT (FIRST_X_ASSUM (fun th ->
        REWRITE_TAC[GSYM REAL_OF_NUM_MUL;
                    GSYM (MATCH_MP REAL_OF_NUM_SUB th)])) THEN
      REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN
      MATCH_MP_TAC REAL_LE_RMUL THEN REWRITE_TAC[REAL_POS] THEN
      ASM_REAL_ARITH_TAC;
      REWRITE_TAC[REAL_OF_NUM_MUL; REAL_OF_NUM_ADD; REAL_OF_NUM_LE] THEN
      ASM_ARITH_TAC;
      REWRITE_TAC[REAL_OF_NUM_MUL; REAL_OF_NUM_ADD; REAL_OF_NUM_LE] THEN
      ASM_ARITH_TAC];
    STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC NL_MIDRAD THEN EXISTS_TAC `sq1:num` THEN
    ASM_REWRITE_TAC[]]);;

print_endline "NL5E_LOADED";;
