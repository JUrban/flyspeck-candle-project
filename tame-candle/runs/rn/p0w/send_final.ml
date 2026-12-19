let rn_thm_p0w = rn_seed_form (rn_final ());;
print_endline ("RNFINAL " ^ string_of_thm rn_thm_p0w ^ "  hyps=" ^ string_of_int (length (hyp rn_thm_p0w)) ^ " axioms=" ^ string_of_int (length (axioms())));;
