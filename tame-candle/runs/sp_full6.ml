print_endline "SPMARK run6 2^20 start";;
sp_go6 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run6 2^20 end";;
let sp_cover6_p0 = PURE_REWRITE_RULE [GSYM tri_archive] (sp_cover_thm6 0 20 (!tg_hints_p0) tg_arch_p0 (!sp_last));;
print_endline ("SPCOVER6 THEOREM " ^ string_of_thm sp_cover6_p0 ^ "  hyps=" ^ string_of_int (length (hyp sp_cover6_p0)) ^ " axioms=" ^ string_of_int (length (axioms())));;
print_endline "SPMARK cover6 end";;
