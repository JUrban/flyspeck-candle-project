let rn_thm_p0part1 =  (rn_final ());;
print_endline ("RNFINAL " ^ string_of_thm rn_thm_p0part1 ^ "  hyps=" ^ string_of_int (length (hyp rn_thm_p0part1)) ^ " axioms=" ^ string_of_int (length (axioms())));;
