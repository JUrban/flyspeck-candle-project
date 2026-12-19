(* ========================================================================== *)
(* v2h: register lookup four steps at a time (a proved equation for nl_nth).  *)
(* ========================================================================== *)

let NL_NTH_SUC = prove
 (`!rs m. nl_nth rs (Cexp_num (SUC m)) = nl_nth (Cexp_snd rs) (Cexp_num m)`,
  REPEAT GEN_TAC THEN GEN_REWRITE_TAC LAND_CONV [NL_NTH_FAST] THEN
  REWRITE_TAC[NL_IF_EQ_NUM; NOT_SUC; cexp_sub_def; SUC_SUB1]);;

let NL_NTH_ZERO = prove
 (`!rs. nl_nth rs (Cexp_num 0) = Cexp_fst rs`,
  GEN_TAC THEN GEN_REWRITE_TAC LAND_CONV [NL_NTH_FAST] THEN
  REWRITE_TAC[NL_IF_EQ_NUM]);;

let NL_NTH_PAIR = prove
 (`!rs p q. nl_nth rs (Cexp_pair p q) = Cexp_fst (Cexp_snd rs)`,
  REPEAT GEN_TAC THEN GEN_REWRITE_TAC LAND_CONV [NL_NTH_FAST] THEN
  REWRITE_TAC[NL_IF; cexp_eq_def; distinctness "cval"; NL_TRUE_NUM;
              cexp_sub_def; NL_NTH_ZERO]);;

let NL_NTH_ADD4 = prove
 (`!rs n. nl_nth rs (Cexp_num (n + 4)) =
          nl_nth (Cexp_snd (Cexp_snd (Cexp_snd (Cexp_snd rs)))) (Cexp_num n)`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[ARITH_RULE `n + 4 = SUC (SUC (SUC (SUC n)))`; NL_NTH_SUC]);;

let nl_nth4_rhs =
 `Cexp_if (Cexp_ispair i) (Cexp_fst (Cexp_snd rs))
    (Cexp_if (Cexp_less i (Cexp_num 4))
       (Cexp_if (Cexp_eq i (Cexp_num 0)) (Cexp_fst rs)
       (Cexp_if (Cexp_eq i (Cexp_num 1)) (Cexp_fst (Cexp_snd rs))
       (Cexp_if (Cexp_eq i (Cexp_num 2)) (Cexp_fst (Cexp_snd (Cexp_snd rs)))
          (Cexp_fst (Cexp_snd (Cexp_snd (Cexp_snd rs)))))))
       (nl_nth (Cexp_snd (Cexp_snd (Cexp_snd (Cexp_snd rs))))
               (Cexp_sub i (Cexp_num 4))))`;;

let NL_NTH4_NUM = prove
 (mk_forall (`rs:cval`,mk_forall (`n:num`,
    mk_eq (`nl_nth rs (Cexp_num n)`,
           subst [`Cexp_num n`,`i:cval`] nl_nth4_rhs))),
  REPEAT GEN_TAC THEN
  REWRITE_TAC[cexp_ispair_def; cexp_less_def; cexp_sub_def; NL_IF;
              NL_TRUE_NUM; NL_IF_EQ_NUM] THEN
  DISJ_CASES_TAC (ARITH_RULE
    `n = 0 \/ n = SUC 0 \/ n = SUC (SUC 0) \/ n = SUC (SUC (SUC 0)) \/
     4 <= n`) THENL
   [ASM_REWRITE_TAC[NL_NTH_ZERO] THEN CONV_TAC NUM_REDUCE_CONV THEN
    REWRITE_TAC[NL_IF; NL_TRUE_NUM] THEN CONV_TAC NUM_REDUCE_CONV;
    ALL_TAC] THEN
  POP_ASSUM DISJ_CASES_TAC THENL
   [ASM_REWRITE_TAC[NL_NTH_SUC; NL_NTH_ZERO] THEN
    CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[NL_IF; NL_TRUE_NUM] THEN
    CONV_TAC NUM_REDUCE_CONV;
    ALL_TAC] THEN
  POP_ASSUM DISJ_CASES_TAC THENL
   [ASM_REWRITE_TAC[NL_NTH_SUC; NL_NTH_ZERO] THEN
    CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[NL_IF; NL_TRUE_NUM] THEN
    CONV_TAC NUM_REDUCE_CONV;
    ALL_TAC] THEN
  POP_ASSUM DISJ_CASES_TAC THENL
   [ASM_REWRITE_TAC[NL_NTH_SUC; NL_NTH_ZERO] THEN
    CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[NL_IF; NL_TRUE_NUM] THEN
    CONV_TAC NUM_REDUCE_CONV;
    ALL_TAC] THEN
  SUBGOAL_THEN `?m. n = m + 4` (CHOOSE_THEN SUBST1_TAC) THENL
   [EXISTS_TAC `n - 4` THEN ASM_ARITH_TAC; ALL_TAC] THEN
  REWRITE_TAC[NL_NTH_ADD4; ADD_SUB;
              ARITH_RULE `~(m + 4 < 4)`; ARITH_RULE `~(SUC 0 = 0)`]);;

let NL_NTH4 = prove
 (mk_forall (`rs:cval`,mk_forall (`i:cval`,
    mk_eq (`nl_nth rs i`,nl_nth4_rhs))),
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `i:cval` THENL
   [MATCH_ACCEPT_TAC NL_NTH4_NUM;
    REWRITE_TAC[NL_NTH_PAIR; cexp_ispair_def; NL_IF; NL_TRUE_NUM;
                ARITH_RULE `~(SUC 0 = 0)`]]);;

(* the equation list with the four-step lookup *)
let nl_swap_eq old_lhs_head new_th eqs =
  map (fun th ->
        let head = fst (strip_comb (lhand (snd (strip_forall (concl th))))) in
        if is_const head && fst (dest_const head) = old_lhs_head
        then REWRITE_RULE[nl_sc] (SPEC_ALL new_th) else th)
      eqs;;

let nl_use_nth4 () =
  nl_cert_eqs2_cache := nl_swap_eq "nl_nth" NL_NTH4 (nl_cert_eqs2 ());;

print_endline "V2H_LOADED";;
