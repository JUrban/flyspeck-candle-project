let rec nl_mklist n acc = if n = 0 then acc else nl_mklist (n-1) (n :: acc);;
let nl_keep = ref [];;
let nl_step i = nl_keep := (nl_mklist 10000000 []) :: !nl_keep; print_endline ("MEM step " ^ string_of_int i);;
let rec nl_steps i n = if i > n then () else (nl_step i; nl_steps (i+1) n);;
nl_steps 1 80;;
