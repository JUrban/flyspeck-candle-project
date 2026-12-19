print_endline "SPMARK start";;
sp_go "run5" `c_run5` 0 16 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run5 2^16 end";;
sp_go "run4" `c_run4` 0 16 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run4 2^16 end";;
sp_go "run5" `c_run5` 0 16 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run5 2^16 end";;
