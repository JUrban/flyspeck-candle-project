print_endline "SPMARK run7 2^20 start";;
sp_go7 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run7 2^20 end";;
let sp_cover7_p0 = PURE_REWRITE_RULE [GSYM tri_archive] (sp_cover_thm7 0 20 (!tg_hints_p0) tg_arch_p0 (!sp_last));;
print_endline ("SPCOVER7 THEOREM " ^ string_of_thm sp_cover7_p0 ^ "  hyps=" ^ string_of_int (length (hyp sp_cover7_p0)) ^ " axioms=" ^ string_of_int (length (axioms())));;
print_endline "SPMARK cover7 end";;
print_endline "SPMARK p1 run3 2^17 start";;
sp_go "run3" `c_run3` 1 17 (!sp_hints_ref_p1) (!sp_arch_ref_p1);;
print_endline "SPMARK p1 run3 2^17 end";;
