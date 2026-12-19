let sp_names5 = ["base";"cheapbad";"extab4";"choose4";"certlb4+choose4";"choose(old)";"children4";"children(old)";"step4";"step3";"shapeok4";"kept4"];;
let sp_bw5 reps w =
  let name = el w sp_names5 in
  let tm = list_mk_comb (`c_b5rep`, [tg_nlist (map (fun _ -> 0) (1 -- reps)); tg_num w; !sp_glist; tg_nlist [3]]) in
  print_endline ("SPB start " ^ name);
  let th = compute (!tg_eqs) tm in
  print_endline ("SPB end " ^ name ^ " reps " ^ string_of_int reps ^ " = " ^ string_of_term (rand (concl th)));;
map (sp_bw5 128) (0 -- 11);;
print_endline "SPB done";;
