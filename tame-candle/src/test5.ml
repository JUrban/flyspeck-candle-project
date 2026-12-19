(* sample graph: top of the stack after 2^15 steps of p = 0; env = (p . tables) *)
let tb_state =
  let tm = list_mk_comb (`tg_main`,[tg_num 0; tg_list (map (fun _ -> 0) (1 -- 15)); tg_master; tg_outs]) in
  rand (concl (compute tg_eqs tm));;
let tb_g = rand (rator (rand (rator tb_state)));;
let tb_env =
  let tm = mk_comb (mk_comb (`Cexp_pair`,tg_num 0),list_mk_comb (`tg_mktab`,[tg_outs; tg_master])) in
  rand (concl (compute tg_eqs tm));;
let tb_fuel = tg_list (map (fun _ -> 0) (1 -- 12));;   (* 4096 repetitions *)
let tb_all = tg_eqs @ tgb_eqs;;
let tb_run name args =
  let fuel = rand (concl (compute tg_eqs (mk_comb (`tg_mkfuel`,tb_fuel)))) in
  print_endline ("TBMARK begin " ^ name);
  let th = compute tb_all (list_mk_comb (mk_const (name,[]),fuel :: args)) in
  print_endline ("TBMARK end " ^ name ^ " = " ^ string_of_term (rand (concl th)));;
print_endline ("TB vertices " ^ string_of_term (rand (rator (rand tb_g))));;
tb_run "tg_bnoop" [tb_g];;
tb_run "tg_bsqlb" [tb_g];;
tb_run "tg_bnotame" [tb_g];;
tb_run "tg_bmkfinal" [tb_g];;
tb_run "tg_bistame" [tb_g];;
tb_run "tg_bcand" [tb_g; tb_env];;
tb_run "tg_bsuccs" [tb_g; tb_env];;
tb_run "tg_bkeep" [tb_g; tb_env];;
