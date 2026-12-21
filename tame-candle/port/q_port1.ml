(* q_port1.ml: first questions to a full-build session before the tame port (send after kssig.ml) *)
print_endline ("KSQ default type of x + 1: " ^ string_of_type (type_of `x + 1`));;
print_endline ("KSQ type of [1;2]: " ^ string_of_type (type_of `[1;2]`));;
let ksq_def = Good_list_archive.archive_const_def;;
let ksq_list = dest_list (rand (concl ksq_def));;
print_endline ("KSQ tame_archive_lists graphs=" ^ string_of_int (length ksq_list));;
let ksq_g0 = hd ksq_list;;
let ksq_f0 = hd (dest_list ksq_g0);;
print_endline ("KSQ first face printed: " ^ string_of_term ksq_f0);;
print_endline ("KSQ first face encoded: " ^ String.concat " " (ks_tm_enc ksq_f0 []));;
print_endline ("KSQ archive def: " ^ string_of_term (concl The_kepler_conjecture.archive));;
print_endline ("KSQ import def: " ^ string_of_term (concl The_kepler_conjecture.import_tame_classification));;
print_endline ("KSQ main: " ^ string_of_term (concl The_kepler_conjecture.tame_nonlinear_imp_kepler_conjecture));;
print_endline "KSQ end";;
