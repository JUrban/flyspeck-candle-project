(* Encoders HOL type -> cval and the rules that push an encoder towards the leaves of a term.
   Used by the refinement theorems that src/gen2.py generates:  c_f (enc x) = enc (x_f x). *)

let en_bool = new_definition `en_bool b = Cexp_num (if b then 1 else 0)`;;

let en_list = new_recursive_definition list_RECURSION
 `en_list (e:A->cval) [] = Cexp_num 0 /\
  en_list e (CONS x xs) = Cexp_pair (e x) (en_list e xs)`;;

let en_prod = new_definition
 `en_prod (e1:A->cval) (e2:B->cval) p = Cexp_pair (e1 (FST p)) (e2 (SND p))`;;

let en_opt = new_recursive_definition option_RECURSION
 `en_opt (e:A->cval) NONE = Cexp_num 0 /\
  en_opt e (SOME x) = Cexp_pair (e x) (Cexp_num 0)`;;

let CV_INJ = injectivity "cval";;
let CV_DIST = distinctness "cval";;

(* ---- injectivity, composable ---- *)
let EN_NUM_INJ = prove
 (`!m n. Cexp_num m = Cexp_num n <=> m = n`,
  REWRITE_TAC[CV_INJ]);;

let EN_BOOL_INJ = prove
 (`!a b. en_bool a = en_bool b <=> (a <=> b)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[en_bool; CV_INJ] THEN
  BOOL_CASES_TAC `a:bool` THEN BOOL_CASES_TAC `b:bool` THEN REWRITE_TAC[ARITH]);;

let EN_LIST_INJ = prove
 (`!e:A->cval. (!x y. e x = e y <=> x = y) ==> (!l m. en_list e l = en_list e m <=> l = m)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN LIST_INDUCT_TAC THEN
  ASM_REWRITE_TAC[en_list; CV_INJ; CV_DIST; GSYM CV_DIST; NOT_CONS_NIL; GSYM NOT_CONS_NIL; CONS_11]);;

let EN_PROD_INJ = prove
 (`!(e1:A->cval) (e2:B->cval).
      (!x y. e1 x = e1 y <=> x = y) /\ (!x y. e2 x = e2 y <=> x = y)
      ==> (!p q. en_prod e1 e2 p = en_prod e1 e2 q <=> p = q)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN ASM_REWRITE_TAC[FORALL_PAIR_THM; en_prod; CV_INJ; PAIR_EQ]);;

let EN_OPT_INJ = prove
 (`!e:A->cval. (!x y. e x = e y <=> x = y) ==> (!a b. en_opt e a = en_opt e b <=> a = b)`,
  GEN_TAC THEN DISCH_TAC THEN
  MATCH_MP_TAC option_INDUCT THEN CONJ_TAC THENL [ALL_TAC; GEN_TAC] THEN
  MATCH_MP_TAC option_INDUCT THEN CONJ_TAC THENL [ALL_TAC; GEN_TAC; ALL_TAC; GEN_TAC] THEN
  ASM_REWRITE_TAC[en_opt; CV_INJ; CV_DIST; GSYM CV_DIST; option_DISTINCT; GSYM option_DISTINCT; option_INJ]);;

(* ---- push rules ---- *)
let P_BOOL = prove
 (`en_bool T = Cexp_num 1 /\ en_bool F = Cexp_num 0`,
  REWRITE_TAC[en_bool]);;

let P_IF = prove
 (`!c (x:cval) y. (if c then x else y) = Cexp_if (en_bool c) x y`,
  GEN_TAC THEN BOOL_CASES_TAC `c:bool` THEN REWRITE_TAC[en_bool; cexp_if_def; ONE]);;

let P_COND = prove
 (`!(e:A->cval) c a b. e (if c then a else b) = Cexp_if (en_bool c) (e a) (e b)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[GSYM P_IF] THEN COND_CASES_TAC THEN REWRITE_TAC[]);;

let P_LT = prove
 (`!m n. en_bool (m < n) = Cexp_less (Cexp_num m) (Cexp_num n)`,
  REWRITE_TAC[en_bool; cexp_less_def; ONE]);;

let P_LE = prove
 (`!m n. en_bool (m <= n) = Cexp_if (Cexp_less (Cexp_num n) (Cexp_num m)) (Cexp_num 0) (Cexp_num 1)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[GSYM P_LT; GSYM P_IF; GSYM NOT_LE] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[en_bool]);;

let P_AND = prove
 (`!a b. en_bool (a /\ b) = Cexp_if (en_bool a) (en_bool b) (Cexp_num 0)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[GSYM P_IF] THEN BOOL_CASES_TAC `a:bool` THEN REWRITE_TAC[en_bool]);;

let P_OR = prove
 (`!a b. en_bool (a \/ b) = Cexp_if (en_bool a) (Cexp_num 1) (en_bool b)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[GSYM P_IF] THEN BOOL_CASES_TAC `a:bool` THEN REWRITE_TAC[en_bool]);;

let P_NOT = prove
 (`!a. en_bool (~a) = Cexp_if (en_bool a) (Cexp_num 0) (Cexp_num 1)`,
  GEN_TAC THEN REWRITE_TAC[GSYM P_IF] THEN BOOL_CASES_TAC `a:bool` THEN REWRITE_TAC[en_bool]);;

let P_EQ_N = prove
 (`!m n:num. en_bool (m = n) = Cexp_eq (Cexp_num m) (Cexp_num n)`,
  REWRITE_TAC[en_bool; cexp_eq_def; CV_INJ; ONE]);;

(* equality at any type with an injective encoder *)
let P_EQ_GEN = prove
 (`!e:A->cval. (!x y. e x = e y <=> x = y) ==> !a b. en_bool (a = b) = Cexp_eq (e a) (e b)`,
  REPEAT STRIP_TAC THEN ASM_REWRITE_TAC[en_bool; cexp_eq_def; ONE]);;

let P_ARITH = prove
 (`(!m n. Cexp_num (m + n) = Cexp_add (Cexp_num m) (Cexp_num n)) /\
   (!m n. Cexp_num (m - n) = Cexp_sub (Cexp_num m) (Cexp_num n)) /\
   (!m n. Cexp_num (m * n) = Cexp_mul (Cexp_num m) (Cexp_num n)) /\
   (!m n. Cexp_num (m DIV n) = Cexp_div (Cexp_num m) (Cexp_num n)) /\
   (!m n. Cexp_num (m MOD n) = Cexp_mod (Cexp_num m) (Cexp_num n))`,
  REWRITE_TAC[cexp_add_def; cexp_sub_def; cexp_mul_def; cexp_div_def; cexp_mod_def]);;

let P_LIST = prove
 (`(!e:A->cval. en_list e [] = Cexp_num 0) /\
   (!(e:A->cval) x xs. en_list e (CONS x xs) = Cexp_pair (e x) (en_list e xs))`,
  REWRITE_TAC[en_list]);;

let P_PAIR = prove
 (`!(e1:A->cval) (e2:B->cval) a b. en_prod e1 e2 (a,b) = Cexp_pair (e1 a) (e2 b)`,
  REWRITE_TAC[en_prod]);;

let P_OPT = prove
 (`(!e:A->cval. en_opt e NONE = Cexp_num 0) /\
   (!(e:A->cval) x. en_opt e (SOME x) = Cexp_pair (e x) (Cexp_num 0))`,
  REWRITE_TAC[en_opt]);;

(* projections: instantiated by the generator for every product type in use *)
let P_FST_GEN = prove
 (`!(e1:A->cval) (e2:B->cval) p. e1 (FST p) = Cexp_fst (en_prod e1 e2 p)`,
  REWRITE_TAC[en_prod; cexp_fst_def]);;

let P_SND_GEN = prove
 (`!(e1:A->cval) (e2:B->cval) p. e2 (SND p) = Cexp_snd (en_prod e1 e2 p)`,
  REWRITE_TAC[en_prod; cexp_snd_def]);;

let TG_CASES_TAC tm =
  STRUCT_CASES_TAC (ISPEC tm (cases "cval"));;

(* the refinement tactics *)
let PUSH_RULES = [P_BOOL; P_COND; P_LT; P_LE; P_AND; P_OR; P_NOT; P_EQ_N; P_ARITH; P_LIST; P_PAIR; P_OPT];;

let REFINE_DEF_TAC defs rules =
  REPEAT GEN_TAC THEN PURE_REWRITE_TAC defs THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  PURE_REWRITE_TAC(PUSH_RULES @ rules) THEN REFL_TAC;;

let REFINE_REC_TAC defs rules =
  LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN PURE_ONCE_REWRITE_TAC[P_LIST] THEN PURE_REWRITE_TAC defs THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN
  POP_ASSUM_LIST(fun ths -> PURE_REWRITE_TAC(PUSH_RULES @ rules @ map GSYM ths)) THEN REFL_TAC;;

let REFINE_OPT_TAC defs rules =
  MATCH_MP_TAC option_INDUCT THEN CONJ_TAC THEN REPEAT GEN_TAC THEN PURE_ONCE_REWRITE_TAC[P_OPT] THEN
  PURE_REWRITE_TAC defs THEN CONV_TAC(DEPTH_CONV let_CONV) THEN
  PURE_REWRITE_TAC(PUSH_RULES @ rules) THEN REFL_TAC;;

print_endline "ENC_LOADED";;

let tg_rules = ref ([]:thm list);;
let tg_eqs = ref ([]:thm list);;
print_endline "ENC_REFS";;
