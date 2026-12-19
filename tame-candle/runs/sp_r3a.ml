print_endline "SPMARK run3 2^12 start";;
sp_go "run3" `c_run3` 0 12 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run3 2^12 end";;
sp_go "run2" `c_run2` 0 12 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run2 2^12 end";;
sp_go "run" `c_run` 0 12 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run 2^12 end";;
