(* one-session Kepler, step A: the prepared inequalities and the case-splitting files, loaded as in the previous
   worker's v407 step and as action 296 loads them; no import, no mk_all_ineq.hl yet *)
print_endline ("KS_A_BEGIN axioms=" ^ string_of_int (length (axioms())) ^ " actions=" ^ string_of_int (List.length !candle_flyspeck_stratum_action_events) ^ " files=" ^ string_of_int (List.length !loaded_files));;
#flyspeck_needs "nonlinear/prep.hl";;
#flyspeck_needs "nonlinear/break_case_type.hl";;
#flyspeck_needs "nonlinear/break_case_log.hl";;
#flyspeck_needs "nonlinear/break_case_exec.hl";;
let ks_yes b = if b then "yes" else "NO";;
print_endline ("KS_A_FILES prep=" ^ ks_yes (List.mem ("prep.hl","7c74de0c117038b8a55c78192e70cd2b") !loaded_files) ^
  " type=" ^ ks_yes (List.mem ("break_case_type.hl","acace349428e6960b9b0c05e6b4d79c1") !loaded_files) ^
  " log=" ^ ks_yes (List.mem ("break_case_log.hl","0d51ddd36c8501cdf881eef684752195") !loaded_files) ^
  " exec=" ^ ks_yes (List.mem ("break_case_exec.hl","736fb16a1dab5f13102fdb185a0a1c08") !loaded_files));;
print_endline ("KS_A_COUNTS prep_ineqs=" ^ string_of_int (List.length !Prep.prep_ineqs) ^
  " break_data=" ^ string_of_int (List.length !Break_case_log.break_data) ^
  " all_parameters=" ^ string_of_int (List.length Break_case_exec.all_parameters) ^
  " import_attempts=" ^ string_of_int (!Serialization.nonlinear_legacy_import_attempts) ^
  " deserialization_axiom=" ^ (if Serialization.has_deserialization_axiom () then "YES" else "no") ^
  " pending=" ^ string_of_int (List.length !Cakeml.pendingLoadedSourceIds));;
print_endline ("KS_A_END axioms=" ^ string_of_int (length (axioms())) ^ " files=" ^ string_of_int (List.length !loaded_files));;
