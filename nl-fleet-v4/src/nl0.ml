(* ========================================================================== *)
(* nl0: basic facts about cval arithmetic for the lean NL checker.            *)
(* Every lemma is universally valid over all cvals (no well-formedness).      *)
(* ========================================================================== *)

let nl_cvn = define
 `(nl_cvn (Cexp_num n) = n) /\ (nl_cvn (Cexp_pair p q) = 0)`;;

let NL_CVAL_CASES_TAC tm =
  STRUCT_CASES_TAC (SPEC tm (cases "cval"));;

let NL_CVN_ADD = prove
 (`!a b. nl_cvn (Cexp_add a b) = nl_cvn a + nl_cvn b`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `a:cval` THEN
  NL_CVAL_CASES_TAC `b:cval` THEN
  REWRITE_TAC[cexp_add_def; nl_cvn; ADD_CLAUSES]);;

let NL_CVN_SUB = prove
 (`!a b. nl_cvn (Cexp_sub a b) = nl_cvn a - nl_cvn b`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `a:cval` THEN
  NL_CVAL_CASES_TAC `b:cval` THEN
  REWRITE_TAC[cexp_sub_def; nl_cvn; SUB_0]);;

let NL_CVN_MUL = prove
 (`!a b. nl_cvn (Cexp_mul a b) = nl_cvn a * nl_cvn b`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `a:cval` THEN
  NL_CVAL_CASES_TAC `b:cval` THEN
  REWRITE_TAC[cexp_mul_def; nl_cvn; MULT_CLAUSES]);;

let NL_DIV_ZERO = prove
 (`(!n. n DIV 0 = 0) /\ (!n. 0 DIV n = 0)`,
  REWRITE_TAC[DIV_ZERO] THEN GEN_TAC THEN
  ASM_CASES_TAC `n = 0` THEN ASM_SIMP_TAC[DIV_ZERO; DIV_0]);;

let NL_CVN_DIV = prove
 (`!a b. nl_cvn (Cexp_div a b) = nl_cvn a DIV nl_cvn b`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `a:cval` THEN
  NL_CVAL_CASES_TAC `b:cval` THEN
  REWRITE_TAC[cexp_div_def; nl_cvn; NL_DIV_ZERO]);;

let NL_CVN_NUM = prove
 (`!n. nl_cvn (Cexp_num n) = n`,
  REWRITE_TAC[nl_cvn]);;

let NL_CVN = [NL_CVN_ADD; NL_CVN_SUB; NL_CVN_MUL; NL_CVN_DIV; NL_CVN_NUM];;

(* Truth of a cval used as a condition: exactly the Cexp_if semantics.       *)
let nl_true = new_definition
 `nl_true (a:cval) <=> ?m. a = Cexp_num (SUC m)`;;

let NL_IF = prove
 (`!a x y:cval. Cexp_if a x y = if nl_true a then x else y`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `a:cval` THEN
  REWRITE_TAC[nl_true; distinctness "cval"; cexp_if_def] THEN
  SPEC_TAC (`a':num`,`k:num`) THEN INDUCT_TAC THEN
  REWRITE_TAC[cexp_if_def; injectivity "cval"; NOT_SUC; SUC_INJ] THEN
  MESON_TAC[]);;

let NL_TRUE_NUM = prove
 (`!n. nl_true (Cexp_num n) <=> ~(n = 0)`,
  GEN_TAC THEN REWRITE_TAC[nl_true; injectivity "cval"] THEN
  MESON_TAC[num_CASES; NOT_SUC]);;

let NL_TRUE_PAIR = prove
 (`!p q. ~nl_true (Cexp_pair p q)`,
  REWRITE_TAC[nl_true; distinctness "cval"]);;

let NL_TRUE_LESS = prove
 (`!a b. nl_true (Cexp_less a b) ==> nl_cvn a < nl_cvn b`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `a:cval` THEN
  NL_CVAL_CASES_TAC `b:cval` THEN
  REWRITE_TAC[cexp_less_def; nl_cvn; NL_TRUE_NUM] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[NOT_SUC]);;

(* Conjunction of flags.                                                     *)
let nl_and = new_definition
 `nl_and (a:cval) (b:cval) = Cexp_if a (Cexp_if b (Cexp_num 1) (Cexp_num 0)) (Cexp_num 0)`;;

let NL_TRUE_AND = prove
 (`!a b. nl_true (nl_and a b) <=> nl_true a /\ nl_true b`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_and; NL_IF] THEN
  REPEAT COND_CASES_TAC THEN ASM_REWRITE_TAC[NL_TRUE_NUM] THEN ARITH_TAC);;

print_endline "NL0_LOADED";;
