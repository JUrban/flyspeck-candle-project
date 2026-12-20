let t_lit = rand (concl (!rn_hex_def));;
print_endline "OPTT start";;
let t_enc = rn7_archlit_enc t_lit;;
print_endline ("OPTT hex archive: same as the old encoding " ^ (if aconv (rand (concl t_enc)) (rand (concl (!rn_arch_enc_p3))) && length (hyp t_enc) = 0 then "yes" else "NO"));;
let t_arch2 = rn7_mk_arch [[[0;1;2];[2;1;3]];[[5;4;3;2;1;0]]];;
print_endline ("OPTT mk_arch " ^ (if aconv t_arch2 `[[[0;1;2];[2;1;3]];[[5;4;3;2;1;0]]]` then "ok" else "NO"));;
