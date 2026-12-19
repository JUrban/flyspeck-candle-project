print_endline "T19 a-begin";;
let t19_gen = nl_normalize_disj_result true t18_rec.nl_functions t18_rec.nl_variable_vector t18_rec.nl_standard t18_cell.nl_cell_subset t18_pass;;
print_endline ("T19 b-normalize fallbacks=" ^ string_of_int !nl_norm_fallbacks ^ " same=" ^ (if aconv (concl t19_gen) (concl t18_gen) then "yes" else "NO"));;
let t19_final = nl_final_thm t18_rec t18_cell t18_pass;;
print_endline ("T19 c-final same=" ^ (if aconv (concl t19_final) (concl t18_final) then "yes" else "NO"));;
