let s139 = nl_prepare_source "prep-1395142356";;
let r139 = nl_record s139 3;;
print_endline ("PROBE dim-vector " ^ string_of_term r139.nl_variable_vector);;
print_endline ("PROBE xx " ^ string_of_term r139.nl_xx);;
print_endline ("PROBE zz " ^ string_of_term r139.nl_zz);;
print_endline ("PROBE nfun " ^ string_of_int (length r139.nl_functions));;
print_endline ("PROBE standard " ^ string_of_term (concl r139.nl_standard));;
