print_endline ("TGMARK p=1 data " ^ string_of_int (length (!tg_hints_p1)) ^ " hints, " ^ string_of_int (length tg_arch_p1) ^ " archive graphs");;
tg_go3 1 12 (!tg_hints_p1) tg_arch_p1;;
print_endline "TGMARK p=1 2^12 done";;
tg_go3 1 16 (!tg_hints_p1) tg_arch_p1;;
print_endline "TGMARK p=1 2^16 done";;
