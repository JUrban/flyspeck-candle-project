(* profile of x_step7: 12 topmost stack entries at 24 moments of the p = 0 run of c_run7 (after 2^16 pops, then every 2^11) *)
let rec sp_dest_list tm = if is_comb tm && is_comb (rator tm) then rand (rator tm) :: sp_dest_list (rand tm) else [];;
let rec sp_firstn n l = if n = 0 then [] else match l with [] -> [] | h :: t -> h :: sp_firstn (n - 1) t;;
let sp_state7r = ref `Cexp_num 0`;;
sp_state7r := rand (concl (compute (!tg_eqs) (sp_run7_tm 0 16 (!tg_hints_p0) tg_arch_p0)));;
let sp_deep7 = ref ([]:term list);;
let sp_more7 d =
  let tm = list_mk_comb (`c_run7`,[tg_nlist (map (fun _ -> 0) (1 -- d)); !sp_state7r; tg_nlist [3]; tg_list tg_fgr tg_arch_p0]) in
  let st = rand (concl (compute (!tg_eqs) tm)) in
  sp_state7r := st;
  sp_deep7 := sp_firstn 12 (sp_dest_list (rand (rator st))) @ !sp_deep7;;
let sp_times n f = let rec go k = if k = 0 then () else (f (); go (k - 1)) in go n;;
sp_times 24 (fun () -> sp_more7 11);;
print_endline ("SPSAMPLE7 " ^ string_of_int (length (!sp_deep7)));;
let sp_glist7 = ref `Cexp_num 0`;;
sp_glist7 := tg_list tg_id (!sp_deep7);;
let sp_names7 = ["base (nonfinals, minface)";"exr";"children7";"patterns: count + duplicate-edge test";"patterns + subdivface4";"step7";"shapeok4";"certlb5 + exr"];;
let sp_bw7 reps w =
  let tm = list_mk_comb (`c_b7rep`, [tg_nlist (map (fun _ -> 0) (1 -- reps)); tg_num w; !sp_glist7; tg_nlist [3]]) in
  print_endline ("SPB7 start " ^ el w sp_names7);
  let th = compute (!tg_eqs) tm in
  print_endline ("SPB7 end " ^ el w sp_names7 ^ " reps " ^ string_of_int reps ^ " = " ^ string_of_term (rand (concl th)));;
sp_bw7 600 0;; sp_bw7 600 1;; sp_bw7 300 2;; sp_bw7 600 3;; sp_bw7 300 4;; sp_bw7 300 5;; sp_bw7 600 6;; sp_bw7 300 7;; sp_bw7 600 0;;
sp_state7r := `Cexp_num 0`;; sp_glist7 := `Cexp_num 0`;; sp_deep7 := [];;
print_endline "SPB7 done";;
