let rn_thm_p1run = ref TRUTH;;
print_endline "RNT p0";;
rn_thm_p1run := rn_partial_whole (rn_partial_seed ());;
print_endline "RNT p1";;
print_endline ("RNPARTIAL antecedents=" ^ string_of_int (length (fst (splitlist dest_imp (concl (!rn_thm_p1run))))) ^ " frontier_graphs=" ^ string_of_int (length (dest_list (rand (hd (fst (splitlist dest_imp (concl (!rn_thm_p1run)))))))) ^ " hyps=" ^ string_of_int (length (hyp (!rn_thm_p1run))) ^ " axioms=" ^ string_of_int (length (axioms())) ^ " conclusion: " ^ string_of_term (snd (splitlist dest_imp (concl (!rn_thm_p1run)))));;
