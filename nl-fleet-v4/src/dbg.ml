let d_b,d_bth = nl_const_ball 10 `(&3 * acs (&1 / &3) - pi) / pi`;;
print_endline ("DBG ball thm " ^ string_of_thm d_bth);;
let d_b2,d_bth2 = nl_const_ball 10 `-- #6.0`;;
print_endline ("DBG ball thm2 " ^ string_of_thm d_bth2);;
