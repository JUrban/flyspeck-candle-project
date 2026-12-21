print_endline ("QAX axioms=" ^ string_of_int (length (axioms())));;
let qc s = print_endline ("QCONST " ^ s ^ " " ^ (try (let _ = get_const_type s in "yes") with _ -> "no"));;
do_list qc ["the_kepler_conjecture"; "the_nonlinear_inequalities"; "import_tame_classification"; "tame"; "PlaneGraphs"; "iso_fgraph"; "tame_archive_lists"; "archive"; "deserialization"; "Cexp_mul"; "cval_sum"];;
print_endline ("QACTIONS events=" ^ string_of_int (List.length !candle_flyspeck_stratum_action_events));;
print_endline ("QLOADED files=" ^ string_of_int (List.length !loaded_files));;
print_endline ("QDESER " ^ (if Serialization.has_deserialization_axiom () then "has deserialization axiom" else "no deserialization axiom"));;
print_endline ("QMAIN hyps=" ^ string_of_int (length (hyp The_kepler_conjecture.tame_nonlinear_imp_kepler_conjecture)) ^ " |- " ^ string_of_term (concl The_kepler_conjecture.tame_nonlinear_imp_kepler_conjecture));;
print_endline ("QTAMEDEF " ^ string_of_thm Import_tame_classification.import_tame_classification);;
