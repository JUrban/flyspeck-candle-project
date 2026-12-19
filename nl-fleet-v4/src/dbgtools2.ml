let dbg_step name tac = (try ignore (e tac); print_endline ("DBG " ^ name ^ " ok") with Failure s -> print_endline ("DBG " ^ name ^ " FAILED " ^ s));;
