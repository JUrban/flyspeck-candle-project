let tg_tab_go k cnt =
  let tm = list_mk_comb (`c_tabms`,[tg_nlist (map (fun _ -> 0) (1 -- k)); tg_nlist (map (fun _ -> 0) (1 -- cnt))]) in
  let th = compute (!tg_eqs) tm in
  print_endline ("TGTAB faces " ^ string_of_int cnt ^ ".." ^ string_of_int (cnt + k - 1) ^ " result " ^ string_of_term (rand (concl th)));
  th;;
print_endline "TGMARK tab start";;
let tg_tab_small = tg_tab_go 6 3;;
print_endline "TGMARK tab mid";;
let tg_tab_th = tg_tab_go 16 3;;
print_endline "TGMARK tab end";;
