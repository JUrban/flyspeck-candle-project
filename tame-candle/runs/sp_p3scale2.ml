print_endline "SPMARK p3scale2 start";;
sp_go "run3" `c_run3` 3 18 (!sp_hints_ref_p3) (!sp_arch_ref_p3);;
print_endline "SPMARK p3 run3 2^18 end";;
sp_go "run3" `c_run3` 3 19 (!sp_hints_ref_p3) (!sp_arch_ref_p3);;
print_endline "SPMARK p3 run3 2^19 end";;
sp_last := TRUTH;;
