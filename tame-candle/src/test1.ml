let tg_num k = mk_comb (`Cexp_num`,mk_small_numeral k);;
let rec tg_list l =
  match l with
  | [] -> `Cexp_num 0`
  | h :: t -> mk_comb (mk_comb (`Cexp_pair`,tg_num h),tg_list t);;
let tg_master = tg_list (0 -- 20);;
let tg_outs = tg_list (0 -- 17);;
let tg_run p d =
  let tm = list_mk_comb (`tg_main`,[tg_num p; tg_list (map (fun _ -> 0) (1 -- d)); tg_master; tg_outs]) in
  let th = compute tg_eqs tm in
  let st = rand (concl th) in
  (* state = (stack visited finals c0 . c1): print the counters and whether the stack is empty *)
  let stack,rest = dest_comb (rator st),rand st in
  print_endline ("TGRUN p=" ^ string_of_int p ^ " d=" ^ string_of_int d ^ " counters " ^ string_of_term rest ^
                 " stack_empty=" ^ (if is_comb (rand (rator st)) && is_comb (rator (rand (rator st))) then "no" else "yes"));
  th;;
let t4 = tg_run 0 4;;
let t8 = tg_run 0 8;;
