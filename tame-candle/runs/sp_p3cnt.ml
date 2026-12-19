let sp_cnt7 p d hints arch =
  let tm = list_mk_comb (`c_runcnt7`,[tg_nlist (map (fun _ -> 0) (1 -- d)); sp_state7 p hints;
                                     tg_nlist (3 -- (p + 3)); tg_list tg_fgr arch]) in
  let th = compute (!tg_eqs) tm in
  print_endline ("SPCNT p=" ^ string_of_int p ^ " d=" ^ string_of_int d ^ " result (stack, ok, pops) = " ^ string_of_term (rand (concl th)));;
print_endline "SPMARK cnt start";;
sp_cnt7 3 17 (!sp_hints_ref_p3) (!sp_arch_ref_p3);;
print_endline "SPMARK cnt p3 2^17 end";;
sp_cnt7 3 18 (!sp_hints_ref_p3) (!sp_arch_ref_p3);;
print_endline "SPMARK cnt p3 2^18 end";;
sp_cnt7 3 19 (!sp_hints_ref_p3) (!sp_arch_ref_p3);;
print_endline "SPMARK cnt p3 2^19 end";;
