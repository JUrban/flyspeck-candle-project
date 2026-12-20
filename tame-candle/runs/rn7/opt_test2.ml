let rn7_archf_p0 = ref TRUTH;;
rn7_archf_p0 := rn7_arch_fun "c_tri_arch" rn_arch_enc_p0;;
print_endline ("OPTT archf p0 hyps=" ^ string_of_int (length (hyp (!rn7_archf_p0))) ^ " rhs=" ^ string_of_term (rand (concl (!rn7_archf_p0))));;
