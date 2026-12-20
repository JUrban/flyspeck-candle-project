print_endline ("BASE8 pent enc hyps=" ^ string_of_int (length (hyp (!rn_arch_enc_p2))) ^ " lhs=" ^ string_of_term (lhs (concl (!rn_arch_enc_p2))) ^
               " def=" ^ string_of_term (lhs (concl (!rn_pent_def))) ^ " graphs=" ^ string_of_int (length (dest_list (rand (concl (!rn_pent_def))))));;
print_endline ("BASE8 hex enc hyps=" ^ string_of_int (length (hyp (!rn_arch_enc_p3))) ^ " lhs=" ^ string_of_term (lhs (concl (!rn_arch_enc_p3))) ^
               " graphs=" ^ string_of_int (length (dest_list (rand (concl (!rn_hex_def))))));;
print_endline ("BASE8 axioms=" ^ string_of_int (length (axioms())) ^ " eqs=" ^ string_of_int (length (!tg_eqs)));;
