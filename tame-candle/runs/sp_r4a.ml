print_endline "SPMARK run4 2^12 start";;
sp_go "run4" `c_run4` 0 12 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run4 2^12 end";;
sp_go "run4" `c_run4` 0 16 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run4 2^16 end";;
sp_go "run3" `c_run3` 0 16 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run3 2^16 end";;
