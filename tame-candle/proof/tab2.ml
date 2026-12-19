(* the table by Kernel.compute, as a theorem tabprop 18 *)
let tabprop18 =
  let l = tg_mk_nlist (map (fun _ -> 0) (1 -- 16)) and cnt = tg_mk_nlist [0;0;0] in
  let th1 = CONV_RULE (LAND_CONV tg_enc_conv) (SPECL [l; cnt] r_tabms) in
  let th2 = compute (!tg_eqs) (lhs (concl th1)) in
  let th3 = TRANS (SYM th1) th2 in
  let th4 = REWRITE_RULE [EN_BOOL_TRUE] th3 in
  CONV_RULE (RAND_CONV (LAND_CONV (REWRITE_CONV [LENGTH]) THENC NUM_REDUCE_CONV)) (MATCH_MP TABPROP_FROM_RUN th4);;
print_endline ("TABPROP " ^ string_of_thm tabprop18);;
