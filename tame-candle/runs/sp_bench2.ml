sp_glist := tg_list tg_id (!sp_sample);;
let sp_names = ["big";"baddeg";"bad12";"extab";"choose";"certb+choose";"lbvx+choose";"nonfinals";"minface";"minvert";"mkfinal";"shapeok";"kept3";"cue(all patterns)";"children";"step3"];;
let sp_bw reps w =
  let name = el w sp_names in
  let tm = list_mk_comb (`c_b_rep`, [tg_nlist (map (fun _ -> 0) (1 -- reps)); tg_num w; !sp_glist; tg_nlist [3]]) in
  print_endline ("SPB start " ^ name);
  let th = compute (!tg_eqs) tm in
  print_endline ("SPB end " ^ name ^ " reps " ^ string_of_int reps ^ " = " ^ string_of_term (rand (concl th)));;
sp_bw 1 0;;
sp_bw 32 0;; sp_bw 32 1;; sp_bw 32 2;; sp_bw 32 3;; sp_bw 32 4;; sp_bw 32 5;; sp_bw 32 6;; sp_bw 32 7;; sp_bw 32 8;;
sp_bw 32 9;; sp_bw 32 10;; sp_bw 32 11;; sp_bw 32 12;; sp_bw 32 13;; sp_bw 32 14;; sp_bw 32 15;;
print_endline "SPB done";;
