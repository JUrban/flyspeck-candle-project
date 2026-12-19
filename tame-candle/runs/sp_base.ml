(* same-session baselines for SPEED.md: complete p = 0 runs of the old machines and of c_run7 again *)
print_endline "SPMARK base run7 start";;
sp_go7 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK base run7 end";;
sp_go "run3" `c_run3` 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK base run3 end";;
sp_go "run2" `c_run2` 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK base run2 end";;
sp_go7 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK base run7 end";;
sp_last := TRUTH;;
