let pr s th = print_endline ("PROBE " ^ s ^ " : " ^ string_of_thm th);;
pr "cexp_if_def" cexp_if_def;;
pr "cexp_ispair_def" cexp_ispair_def;;
pr "cexp_fst_def" cexp_fst_def;;
let t0 = compute [] `Cexp_add (Cexp_num 2) (Cexp_num 3)`;;
pr "compute" t0;;
