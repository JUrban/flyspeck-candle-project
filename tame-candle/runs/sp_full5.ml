print_endline "SPMARK run5 2^20 start";;
sp_go "run5" `c_run5` 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK run5 2^20 end";;
let sp_cover5_p0 = PURE_REWRITE_RULE [GSYM tri_archive] (sp_cover_thm r_run5 COVER_FROM_RUN5 0 20 (!tg_hints_p0) tg_arch_p0 (!sp_last));;
print_endline ("SPCOVER5 THEOREM " ^ string_of_thm sp_cover5_p0 ^ "  hyps=" ^ string_of_int (length (hyp sp_cover5_p0)) ^ " axioms=" ^ string_of_int (length (axioms())));;
print_endline "SPMARK cover5 end";;
