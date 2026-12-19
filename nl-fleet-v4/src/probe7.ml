let nl_p3 name th = print_endline ("PROBE " ^ name ^ ": " ^ string_of_thm th);;
nl_p3 "dim6" (DIMINDEX_CONV `dimindex(:6)`);;
nl_p3 "vec6" (prove(`(vector [a1;a2;a3;a4;a5;a6:real]:real^6)$3 = a3`, SIMP_TAC[vector; LAMBDA_BETA; DIMINDEX_CONV `dimindex(:6)`; ARITH; LENGTH; EL; HD; TL; ARITH_RULE `3 - 1 = SUC(SUC 0)`]));;
nl_p3 "dimindex_array6" M_taylor.dimindex_array.(6);;
nl_p3 "comp6" (M_taylor.comp_thms_array.(6).(3));;
