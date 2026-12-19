let rn_thm_p0d17 = rn_seed_form (rn_final ());;
print_endline ("RNFINAL " ^ string_of_thm rn_thm_p0d17 ^ "  hyps=" ^ string_of_int (length (hyp rn_thm_p0d17)) ^ " axioms=" ^ string_of_int (length (axioms())));;
