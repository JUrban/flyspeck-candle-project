let sp_names4 = ["base(minface)";"between x2";"mapat 2 vertices";"splitface no new vertex";"splitface 1 new vertex";"subdivface [a;c;z]";"subdivface [a;NONE;z]";"replace in faces";"append to faces";"orbit";"enum 3"];;
let sp_bw4 reps w =
  let name = el w sp_names4 in
  let tm = list_mk_comb (`c_b4rep`, [tg_nlist (map (fun _ -> 0) (1 -- reps)); tg_num w; !sp_glist]) in
  print_endline ("SPB start " ^ name);
  let th = compute (!tg_eqs) tm in
  print_endline ("SPB end " ^ name ^ " reps " ^ string_of_int reps ^ " = " ^ string_of_term (rand (concl th)));;
map (sp_bw4 128) (0 -- 10);;
print_endline "SPB done";;
