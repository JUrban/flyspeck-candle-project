let rn_thm_p0sl1 = ref TRUTH;;
print_endline "RNT p0";;
rn_thm_p0sl1 := rn_partial_whole (rn_partial ());;
print_endline "RNT p1";;
print_endline ("RNPARTIAL antecedents=" ^ string_of_int (length (fst (splitlist dest_imp (concl (!rn_thm_p0sl1))))) ^ " frontier_graphs=" ^ string_of_int (length (dest_list (rand (hd (fst (splitlist dest_imp (concl (!rn_thm_p0sl1)))))))) ^ " hyps=" ^ string_of_int (length (hyp (!rn_thm_p0sl1))) ^ " axioms=" ^ string_of_int (length (axioms())) ^ " start_graphs=" ^ string_of_int (length (dest_list (rand (snd (splitlist dest_imp (concl (!rn_thm_p0sl1))))))));;
