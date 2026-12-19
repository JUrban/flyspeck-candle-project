(* benchmark: 2.25M ball products through Kernel.compute; compare sessions *)
let nl_bench1 = define
 `(nl_bench1 (Cexp_num k) (a:cval) (b:cval) = a) /\
  (nl_bench1 (Cexp_pair h t) a b = nl_bench1 t (nl_bmul a b) b)`;;
let nl_bench2 = define
 `(nl_bench2 (Cexp_num k) (f:cval) (a:cval) (b:cval) = a) /\
  (nl_bench2 (Cexp_pair h t) f a b = nl_bench2 t f (nl_bench1 f a b) b)`;;
let NL_BENCH1_COMPUTE = prove
 (`!fuel a b. nl_bench1 fuel a b =
     Cexp_if (Cexp_ispair fuel) (nl_bench1 (Cexp_snd fuel) (nl_bmul a b) b) a`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `fuel:cval` THEN
  REWRITE_TAC[nl_bench1; cexp_if_def; cexp_ispair_def; cexp_snd_def]);;
let NL_BENCH2_COMPUTE = prove
 (`!fuel f a b. nl_bench2 fuel f a b =
     Cexp_if (Cexp_ispair fuel)
       (nl_bench2 (Cexp_snd fuel) f (nl_bench1 f a b) b) a`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `fuel:cval` THEN
  REWRITE_TAC[nl_bench2; cexp_if_def; cexp_ispair_def; cexp_snd_def]);;
let bench_fuel n =
  let rec go k acc =
    if k = 0 then acc
    else go (k - 1) (mk_comb (mk_comb (`Cexp_pair`,`Cexp_num 0`),acc)) in
  go n `Cexp_num 0`;;
let bench_eqs =
  map (fun th -> REWRITE_RULE[nl_sc] (SPEC_ALL th))
    [nl_bmulraw; nl_bround; nl_bmul; NL_BENCH1_COMPUTE; NL_BENCH2_COMPUTE];;
let bench_f = bench_fuel 1500;;
let bench_call k =
  list_mk_comb (`nl_bench2`,
    [bench_fuel k; bench_f;
     `Cexp_pair (Cexp_pair (Cexp_num 3298534883328) (Cexp_num 0)) (Cexp_num 7)`;
     `Cexp_pair (Cexp_pair (Cexp_num 1099511639999) (Cexp_num 0)) (Cexp_num 3)`]);;
print_endline "BENCH warm-begin";;
let bench_w = compute bench_eqs (bench_call 10);;
print_endline "BENCH warm-end";;
let bench_c1 = bench_call 1500;;
print_endline "BENCH run-begin";;
let bench_r = compute bench_eqs bench_c1;;
print_endline "BENCH run-end";;
print_endline ("BENCH result " ^ string_of_term (rand (concl bench_r)));;
