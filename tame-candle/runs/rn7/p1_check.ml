let p1_th = !rn7_result;;
print_endline ("P1CHECK hyps=" ^ string_of_int (length (hyp p1_th)) ^ " axioms=" ^ string_of_int (length (axioms())) ^ " |- " ^ string_of_term (concl p1_th));;
print_endline ("P1CHECK quad_archive: " ^ string_of_int (length (dest_list (rand (concl (!rn_quad_def))))) ^ " graphs, defined constant " ^ string_of_term (lhs (concl (!rn_quad_def))));;
do_list (fun th -> print_endline ("P1AXIOM " ^ string_of_term (concl th))) (axioms());;
rn7_state ();;
