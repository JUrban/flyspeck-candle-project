print_endline "SPMARK p1 start";;
sp_go "run5" `c_run5` 1 15 (!sp_hints_ref_p1) (!sp_arch_ref_p1);;
print_endline "SPMARK p1 run5 2^15 end";;
sp_go "run3" `c_run3` 1 15 (!sp_hints_ref_p1) (!sp_arch_ref_p1);;
print_endline "SPMARK p1 run3 2^15 end";;
sp_go "run4" `c_run4` 1 15 (!sp_hints_ref_p1) (!sp_arch_ref_p1);;
print_endline "SPMARK p1 run4 2^15 end";;
