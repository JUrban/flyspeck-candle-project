(* final validation in a fresh session: the complete p = 0 runs of c_run10 and c_run7 and their coverage theorems *)
print_endline "SPMARK final run10 2^20 start";;
sp_go10 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK final run10 2^20 end";;
let sp_cover10_p0 = PURE_REWRITE_RULE [GSYM tri_archive] (sp_cover_thm10 0 20 (!tg_hints_p0) tg_arch_p0 (!sp_last));;
print_endline ("SPCOVER10 THEOREM " ^ string_of_thm sp_cover10_p0 ^ "  hyps=" ^ string_of_int (length (hyp sp_cover10_p0)) ^ " axioms=" ^ string_of_int (length (axioms())));;
print_endline "SPMARK final run7 2^20 start";;
sp_go7 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "SPMARK final run7 2^20 end";;
let sp_cover7_p0 = PURE_REWRITE_RULE [GSYM tri_archive] (sp_cover_thm7 0 20 (!tg_hints_p0) tg_arch_p0 (!sp_last));;
print_endline ("SPCOVER7 THEOREM " ^ string_of_thm sp_cover7_p0 ^ "  hyps=" ^ string_of_int (length (hyp sp_cover7_p0)) ^ " axioms=" ^ string_of_int (length (axioms())));;
sp_last := TRUTH;;
print_endline "SPMARK final covers end";;
