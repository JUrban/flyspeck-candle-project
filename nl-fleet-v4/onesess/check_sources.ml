(* check_sources.ml (side session with the NL sources and ks_keep.ml loaded): for EVERY source of
   Break_case_exec.all_parameters, the case list of nl_prepare_source (what the replay proves) against the case list
   made as Break_case_exec.prove_serialized_idv makes it (what the last build action asks for). *)
let ks_all_sources =
  let rec uniq acc = function
    | [] -> rev acc
    | (s,_) :: rest -> if acc <> [] && hd acc = s then uniq acc rest else uniq (s :: acc) rest in
  uniq [] Break_case_exec.all_parameters;;
print_endline ("KSCHECK begin sources=" ^ string_of_int (length ks_all_sources));;
let ks_check_bad = ref 0;;
let ks_check_n = ref 0;;
do_list (fun sid ->
  (try
     let src = nl_prepare_source sid in
     let cases = ks_mkall_cases sid in
     let same = length cases = length src.nl_cases && forall2 aconv cases src.nl_cases in
     ks_check_n := !ks_check_n + length cases;
     if not same then ks_check_bad := !ks_check_bad + 1 else ();
     print_endline ("KSCHECK " ^ (if same then "same" else "DIFFERENT") ^ " cases=" ^ string_of_int (length cases) ^ " " ^ sid)
   with Failure msg -> (ks_check_bad := !ks_check_bad + 1; print_endline ("KSCHECK FAIL " ^ sid ^ " :: " ^ msg))))
  ks_all_sources;;
print_endline ("KSCHECK end sources=" ^ string_of_int (length ks_all_sources) ^ " cases=" ^ string_of_int (!ks_check_n) ^ " not_same=" ^ string_of_int (!ks_check_bad));;
