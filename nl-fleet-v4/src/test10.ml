let rec t12_show tm = if is_comb tm then "(" ^ t12_show (rator tm) ^ " " ^ t12_show (rand tm) ^ ")" else if is_const tm then "C:" ^ fst (dest_const tm) else if is_var tm then "V:" ^ fst (dest_var tm) else "ABS";;
print_endline ("T12 lo " ^ t12_show t10_lo);;
print_endline ("T12 a " ^ t12_show (rand (concl t10_a)));;
print_endline ("T12 marker " ^ nl_num_marker);;
