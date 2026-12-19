let nl_p3 name th = print_endline ("PROBE " ^ name ^ ": " ^ string_of_thm th);;
let c1 = `(&3 * acs (&1 / &3) - pi) / pi`;;
let c1_f = Eval_interval.build_interval_fun c1;;
let c1_th = Eval_interval.eval_interval_fun 12 c1_f [] [];;
nl_p3 "c1" c1_th;;
nl_p3 "float_num" Float_theory.float;;
print_endline ("PROBE base " ^ string_of_int Arith_num.arith_base);;
print_endline ("PROBE f139 " ^ string_of_term (hd r139.nl_functions));;
