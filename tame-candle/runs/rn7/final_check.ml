print_endline ("FINALCHECK result hyps=" ^ string_of_int (length (hyp (!rn7_result))) ^ " |- " ^ string_of_term (concl (!rn7_result)));;
print_endline ("FINALCHECK tame hyps=" ^ string_of_int (length (hyp (!rn7_tame_thm))) ^ " axioms=" ^ string_of_int (length (axioms())));;
print_endline (string_of_thm (!rn7_tame_thm));;
rn7_state ();;
