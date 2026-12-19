let sp_cal w =
  let tm = list_mk_comb (`c_cal`, [tg_nlist (map (fun _ -> 0) (1 -- 1000)); tg_num w; tg_nlist (map (fun i -> i + 10) (1 -- 1000))]) in
  print_endline ("SPC start " ^ string_of_int w);
  let th = compute (!tg_eqs) tm in
  print_endline ("SPC end " ^ string_of_int w ^ " = " ^ string_of_term (rand (concl th)));;
map sp_cal (0 -- 6);;
print_endline "SPC done";;
