(* provider_test2.ml: ks_prove_serialized_idv (ks_step3.ml) on the sources all of whose cases the session keeps,
   and on one source that is not complete, which must FAIL.  Proves the prepared inequalities of these sources and
   drops them; no definition.  The counters of ks_step3.ml are put back to their values before the test. *)
let ks_ptest sid =
  let a0 = length (axioms ()) in
  let k0 = !ks_leaves_kept in
  let i0 = !Serialization.nonlinear_legacy_import_attempts in
  (try
     let th = ks_prove_serialized_idv sid in
     print_endline
       ("KSPTEST ok hyps=" ^ string_of_int (length (hyp th)) ^
        " leaves_kept=" ^ string_of_int (!ks_leaves_kept - k0) ^
        " imports=" ^ string_of_int (!Serialization.nonlinear_legacy_import_attempts - i0) ^
        " axioms=" ^ string_of_int (length (axioms ())) ^ " axioms_before=" ^ string_of_int a0 ^
        " digest=" ^ Digest.to_hex (Digest.string (string_of_thm th)) ^ " " ^ sid)
   with Failure m ->
     print_endline ("KSPTEST FAIL axioms=" ^ string_of_int (length (axioms ())) ^ " " ^ sid ^ " :: " ^ m));;
let ks_ptest_kept0 = !ks_leaves_kept;;
let ks_ptest_visits0 = !Break_case_exec.candle_nonlinear_iarg_leaf_visits;;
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
  " deserialization_axiom=" ^ (if Serialization.has_deserialization_axiom () then "YES" else "no") ^
  " leaves_kept_in_test=" ^ string_of_int (!ks_leaves_kept - ks_ptest_kept0) ^
  " leaf_visits_in_test=" ^ string_of_int (!Break_case_exec.candle_nonlinear_iarg_leaf_visits - ks_ptest_visits0));;
ks_leaves_kept := ks_ptest_kept0;;
