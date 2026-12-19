print_endline ("SPHINTS check p3 " ^ string_of_int (length (!sp_hints_ref_p3)) ^ " " ^ string_of_int (length (!sp_arch_ref_p3)));;
print_endline "SPMARK p3scale3 start";;
sp_go7 3 18 (!sp_hints_ref_p3) (!sp_arch_ref_p3);;
print_endline "SPMARK p3 run7 2^18 end";;
sp_last := TRUTH;;
