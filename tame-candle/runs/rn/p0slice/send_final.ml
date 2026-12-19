let rn_thm_p0slice = ref TRUTH;;
print_endline "RNT p0";;
rn_thm_p0slice := rn_partial_whole (rn_partial ());;
print_endline "RNT p1";;
print_endline ("RNPARTIAL antecedents=" ^ string_of_int (length (fst (splitlist dest_imp (concl (!rn_thm_p0slice))))) ^ " hyps=" ^ string_of_int (length (hyp (!rn_thm_p0slice))) ^ " axioms=" ^ string_of_int (length (axioms())) ^ " conclusion: " ^ string_of_term (snd (splitlist dest_imp (concl (!rn_thm_p0slice)))));;
