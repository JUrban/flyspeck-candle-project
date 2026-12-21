let qb_cases tm = STRUCT_CASES_TAC (SPEC tm (cases "cval"));;
let qb1 = define
 `(qb1 (Cexp_num k) (a:cval) (b:cval) = a) /\
  (qb1 (Cexp_pair h t) a b = qb1 t (Cexp_div (Cexp_mul a b) (Cexp_num 1099511627776)) b)`;;
let qb2 = define
 `(qb2 (Cexp_num k) (f:cval) (a:cval) (b:cval) = a) /\
  (qb2 (Cexp_pair h t) f a b = qb2 t f (qb1 f a b) b)`;;
let qb1_eq = prove
 (`!fuel a b. qb1 fuel a b =
     Cexp_if (Cexp_ispair fuel) (qb1 (Cexp_snd fuel) (Cexp_div (Cexp_mul a b) (Cexp_num 1099511627776)) b) a`,
  REPEAT GEN_TAC THEN qb_cases `fuel:cval` THEN
  REWRITE_TAC[qb1; cexp_if_def; cexp_ispair_def; cexp_snd_def]);;
let qb2_eq = prove
 (`!fuel f a b. qb2 fuel f a b =
     Cexp_if (Cexp_ispair fuel) (qb2 (Cexp_snd fuel) f (qb1 f a b) b) a`,
  REPEAT GEN_TAC THEN qb_cases `fuel:cval` THEN
  REWRITE_TAC[qb2; cexp_if_def; cexp_ispair_def; cexp_snd_def]);;
let qb_fuel n =
  let rec go k acc =
    if k = 0 then acc
    else go (k - 1) (mk_comb (mk_comb (`Cexp_pair`,`Cexp_num 0`),acc)) in
  go n `Cexp_num 0`;;
let qb_eqs = map SPEC_ALL [qb1_eq; qb2_eq];;
let qb_f = qb_fuel 1500;;
let qb_call k = list_mk_comb (`qb2`, [qb_fuel k; qb_f; `Cexp_num 3298534883328`; `Cexp_num 1099511639999`]);;
print_endline "QBENCH warm-begin";;
let qb_w = compute qb_eqs (qb_call 10);;
print_endline "QBENCH warm-end";;
let qb_c = qb_call 1500;;
print_endline "QBENCH run-begin";;
let qb_r = compute qb_eqs qb_c;;
print_endline "QBENCH run-end";;
print_endline ("QBENCH result " ^ string_of_term (rand (concl qb_r)));;
