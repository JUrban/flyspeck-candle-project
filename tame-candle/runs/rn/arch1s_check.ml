print_endline ("RNARCHCHECK string archive = list archive: defs " ^
  (if aconv (rand (concl (!rn_quad_def_s))) (rand (concl (!rn_quad_def))) then "EQUAL" else "DIFFERENT") ^ ", encodings " ^
  (if aconv (rand (concl (!rn_arch_enc_p1_s))) (rand (concl (!rn_arch_enc_p1))) then "EQUAL" else "DIFFERENT"));;
