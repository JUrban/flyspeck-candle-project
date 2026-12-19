let nl_pg () =
  try
    let asl,w = top_goal () in
    do_list (fun a -> print_endline ("  HYP " ^ string_of_term a)) asl;
    print_endline ("  GOAL " ^ string_of_term w)
  with _ -> print_endline "  NO GOALS (proved)";;
let nl_e tac = (try ignore (e tac) with Failure s -> print_endline ("  E-FAILED: " ^ s)); nl_pg ();;
