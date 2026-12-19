(* ========================================================================== *)
(* nl5c: flagged reciprocal of a ball.                                        *)
(* ========================================================================== *)

let nl_brecip = new_definition
 `nl_brecip (b:cval) =
    let p = Cexp_fst (Cexp_fst b) in
    let n = Cexp_snd (Cexp_fst b) in
    let r = Cexp_snd b in
    Cexp_if (Cexp_less (Cexp_add n r) p)
      (let q = nl_binvpos (Cexp_sub p (Cexp_add n r))
                          (Cexp_sub (Cexp_add p r) n) in
       Cexp_pair (Cexp_num 1)
         (Cexp_pair (Cexp_pair (Cexp_fst q) (Cexp_num 0)) (Cexp_snd q)))
      (Cexp_if (Cexp_less (Cexp_add p r) n)
        (let q = nl_binvpos (Cexp_sub n (Cexp_add p r))
                            (Cexp_sub (Cexp_add n r) p) in
         Cexp_pair (Cexp_num 1)
           (Cexp_pair (Cexp_pair (Cexp_num 0) (Cexp_fst q)) (Cexp_snd q)))
        (Cexp_pair (Cexp_num 0) (Cexp_num 0)))`;;

let NL_INV_SCALE = prove
 (`!x s. &0 < s ==> inv ((x * s) / s) = inv x /\
                    inv (--(x * s) / s) = --inv x`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN
  SUBGOAL_THEN `(x * s) / s = x /\ --(x * s) / s = --x` STRIP_ASSUME_TAC THENL
   [UNDISCH_TAC `&0 < s` THEN CONV_TAC REAL_FIELD; ALL_TAC] THEN
  ASM_REWRITE_TAC[REAL_INV_NEG]);;

let NL_BRECIP_FINISH_TAC =
  REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[GSYM nl_bp; GSYM nl_bn; GSYM nl_br] THEN
  SIMP_TAC[NL_INV_SCALE; NL_SC_RPOS] THEN
  REPEAT (FIRST_X_ASSUM (fun th ->
    REWRITE_TAC[GSYM (MATCH_MP REAL_OF_NUM_SUB th)])) THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN
  RULE_ASSUM_TAC (REWRITE_RULE[GSYM REAL_OF_NUM_LT; GSYM REAL_OF_NUM_ADD]) THEN
  ANTS_TAC THENL [ASM_REAL_ARITH_TAC; ALL_TAC] THEN DISCH_TAC THEN
  SIMP_TAC[REAL_LT_LDIV_EQ; REAL_LT_RDIV_EQ; NL_SC_RPOS; REAL_MUL_LZERO] THEN
  ASM_REAL_ARITH_TAC;;

let NL_BRECIP = prove
 (`!x b. nl_true (Cexp_fst (nl_brecip b)) /\ nl_in (&nl_sc) x b
         ==> nl_in (&nl_sc) (inv x) (Cexp_snd (nl_brecip b)) /\
             interval_not_zero (nl_iv b)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_brecip] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN REWRITE_TAC[NL_IF] THEN
  REPEAT COND_CASES_TAC THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_NUM] THEN
  CONV_TAC NUM_REDUCE_CONV THEN
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM; nl_iv; nl_bm;
              Interval_arith.interval_not_zero] THEN
  RULE_ASSUM_TAC (fun th -> try MATCH_MP NL_TRUE_LESS th with Failure _ -> th) THEN
  RULE_ASSUM_TAC (REWRITE_RULE (NL_CVN @ [GSYM nl_bp; GSYM nl_bn; GSYM nl_br])) THEN
  DISCH_TAC THENL
   [SUBGOAL_THEN `nl_bn b + nl_br b <= nl_bp b /\
                  nl_bn b <= nl_bp b + nl_br b` STRIP_ASSUME_TAC THENL
     [ASM_ARITH_TAC; ALL_TAC] THEN
    MP_TAC (SPECL [`Cexp_sub (Cexp_fst (Cexp_fst b))
                      (Cexp_add (Cexp_snd (Cexp_fst b)) (Cexp_snd b))`;
                   `Cexp_sub (Cexp_add (Cexp_fst (Cexp_fst b)) (Cexp_snd b))
                      (Cexp_snd (Cexp_fst b))`;
                   `x * &nl_sc`] NL_BINVPOS) THEN
    NL_BRECIP_FINISH_TAC;
    SUBGOAL_THEN `nl_bp b + nl_br b <= nl_bn b /\
                  nl_bp b <= nl_bn b + nl_br b` STRIP_ASSUME_TAC THENL
     [ASM_ARITH_TAC; ALL_TAC] THEN
    MP_TAC (SPECL [`Cexp_sub (Cexp_snd (Cexp_fst b))
                      (Cexp_add (Cexp_fst (Cexp_fst b)) (Cexp_snd b))`;
                   `Cexp_sub (Cexp_add (Cexp_snd (Cexp_fst b)) (Cexp_snd b))
                      (Cexp_fst (Cexp_fst b))`;
                   `--(x * &nl_sc)`] NL_BINVPOS) THEN
    NL_BRECIP_FINISH_TAC]);;

print_endline "NL5C_LOADED";;
