let rn7_archf_p3 = ref TRUTH;;
rn7_archf_p3 := rn7_arch_fun "c_hex_arch" (!rn_arch_enc_p3);;
print_endline ("OPTT archf p3 hyps=" ^ string_of_int (length (hyp (!rn7_archf_p3))) ^ " rhs=" ^ string_of_term (rand (concl (!rn7_archf_p3))));;
