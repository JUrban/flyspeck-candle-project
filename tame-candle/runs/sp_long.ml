(* long prefixes (2^20 pops) for p = 1, 3, 2: c_run7 against c_run3 *)
print_endline "SPMARK long start";;
sp_go7 1 20 (!sp_hints_ref_p1) (!sp_arch_ref_p1);;
print_endline "SPMARK long p1 run7 2^20 end";;
sp_go "run3" `c_run3` 1 20 (!sp_hints_ref_p1) (!sp_arch_ref_p1);;
print_endline "SPMARK long p1 run3 2^20 end";;
sp_go7 3 20 (!sp_hints_ref_p3) (!sp_arch_ref_p3);;
print_endline "SPMARK long p3 run7 2^20 end";;
sp_go "run3" `c_run3` 3 20 (!sp_hints_ref_p3) (!sp_arch_ref_p3);;
print_endline "SPMARK long p3 run3 2^20 end";;
sp_go7 2 20 (!sp_hints_ref_p2) (!sp_arch_ref_p2);;
print_endline "SPMARK long p2 run7 2^20 end";;
sp_go "run3" `c_run3` 2 20 (!sp_hints_ref_p2) (!sp_arch_ref_p2);;
print_endline "SPMARK long p2 run3 2^20 end";;
sp_last := TRUTH;;
print_endline "SPMARK long done";;
