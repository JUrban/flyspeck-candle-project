let t3_prog = nlp_program t1_eqs;;
print_endline "T3 prof-begin";;
let t3_res = nlp_run t3_prog t1_call;;
print_endline "T3 prof-end";;
nlp_report "new1" 45 t3_res;;
