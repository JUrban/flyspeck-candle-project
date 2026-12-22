(* leaf_test.ml: SPARE SESSION ONLY (a copy of a replay checkpoint ksnl_N).  For every source of
   Break_case_exec.all_idv: ks_prove_serialized_idv (onesess/ks_step3.ml, ks_rehearsal false), i.e. the second part of
   the last NL action with the theorems the session keeps so far.  A source not yet complete fails with
   "ks_leaf: no theorem for ..." (expected); every other failure is a real problem of step 3.
   Send onesess/ks_step3.ml first.  No definition, no axiom. *)
let ks_lt_ok = ref 0;;
let ks_lt_fail = ref 0;;
let ks_lt s =
  let k0 = !ks_leaves_kept in
  try
    let th = ks_prove_serialized_idv s in
    (ks_lt_ok := !ks_lt_ok + 1;
     print_endline ("KSLT ok hyps=" ^ string_of_int (length (hyp th)) ^
                    " leaves=" ^ string_of_int (!ks_leaves_kept - k0) ^ " " ^ s))
  with Failure m ->
    (ks_lt_fail := !ks_lt_fail + 1; print_endline ("KSLT fail " ^ s ^ " :: " ^ m));;
print_endline ("KSLT begin sources=" ^ string_of_int (length Break_case_exec.all_idv) ^
               " kept=" ^ string_of_int (length !ks_thms) ^ " axioms=" ^ string_of_int (length (axioms ())));;
do_list ks_lt Break_case_exec.all_idv;;
print_endline ("KSLT end ok=" ^ string_of_int !ks_lt_ok ^ " fail=" ^ string_of_int !ks_lt_fail ^
               " leaves_kept=" ^ string_of_int !ks_leaves_kept ^
               " imports=" ^ string_of_int !Serialization.nonlinear_legacy_import_attempts ^
               " axioms=" ^ string_of_int (length (axioms ())) ^
               " deserialization_axiom=" ^ (if Serialization.has_deserialization_axiom () then "YES" else "no"));;
