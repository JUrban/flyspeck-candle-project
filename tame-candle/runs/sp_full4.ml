print_endline "SPMARK run4 2^20 start";;
sp_go "run4" `c_run4` 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run4 2^20 end";;
let sp_cover4_p0 = PURE_REWRITE_RULE [GSYM tri_archive] (sp_cover_thm r_run4 COVER_FROM_RUN4 0 20 (!tg_hints_p0) tg_arch_p0 (!sp_last));;
print_endline ("SPCOVER4 THEOREM " ^ string_of_thm sp_cover4_p0 ^ "  hyps=" ^ string_of_int (length (hyp sp_cover4_p0)) ^ " axioms=" ^ string_of_int (length (axioms())));;
print_endline "SPMARK cover4 end";;
