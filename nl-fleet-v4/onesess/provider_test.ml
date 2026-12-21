(* provider_test.ml: the last build action's own function for one prepared inequality
   (Break_case_exec.prove_serialized_idv, called by prove_prep in nonlinear/mk_all_ineq.hl) with ks_provider as
   the leaf provider, for sources all of whose cases the session keeps; and for one source that is not complete,
   which must FAIL (no fallback to the legacy import).  The provider is put back afterwards.  Proves the prepared
   inequalities of these sources and drops them; no definition. *)
let ks_ptest sid =
  let a0 = length (axioms ()) in
  let c0 = !ks_provider_calls in
  let at0 = !Break_case_exec.candle_nonlinear_reflected_leaf_attempts in
  let saved = !Break_case_exec.candle_nonlinear_reflected_leaf_provider in
  Break_case_exec.candle_nonlinear_reflected_leaf_provider := ks_provider;
  (try
     let th = Break_case_exec.prove_serialized_idv sid in
     print_endline
       ("KSPTEST ok hyps=" ^ string_of_int (length (hyp th)) ^
        " leaves_from_provider=" ^ string_of_int (!ks_provider_calls - c0) ^
        " leaf_requests=" ^
        string_of_int (!Break_case_exec.candle_nonlinear_reflected_leaf_attempts - at0) ^
        " axioms=" ^ string_of_int (length (axioms ())) ^ " axioms_before=" ^ string_of_int a0 ^
        " digest=" ^ Digest.to_hex (Digest.string (string_of_thm th)) ^ " " ^ sid)
   with Failure m ->
     print_endline ("KSPTEST FAIL axioms=" ^ string_of_int (length (axioms ())) ^ " " ^ sid ^ " :: " ^ m));
  Break_case_exec.candle_nonlinear_reflected_leaf_provider := saved;;
print_endline "KSPTEST begin";;
ks_ptest "prep-8384511215";;
ks_ptest "prep-2563100177";;
ks_ptest "prep-1965189142 34";;
ks_ptest "prep-6096597438 a";;
ks_ptest "prep-6096597438 b";;
ks_ptest "prep-GRKIBMP A V2 split(0/2)";;
ks_ptest "prep-GRKIBMP B V2";;
ks_ptest "prep-TSKAJXY-IYOUOBF sharp v2";;
ks_ptest "prep-ZTGIJCF0";;
ks_ptest "prep-QZECFIC wt0 sqrt8";;
ks_ptest "prep-8055810915";;
print_endline "KSPTEST the next one must fail (not all cases kept)";;
ks_ptest "prep-7550003505 0 0 2";;
print_endline ("KSPTEST end axioms=" ^ string_of_int (length (axioms ())) ^
  " deserialization=" ^ (if exists (fun th -> can (find_term (fun t -> is_const t && fst (dest_const t) = "deserialization")) (concl th)) (axioms ()) then "yes" else "no"));;
