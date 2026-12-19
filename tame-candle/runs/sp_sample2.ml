(* a sample weighted like the pops: the 12 topmost stack entries at 24 moments of the p = 0 run of c_run4 *)
let sp_state = ref (rand (concl (compute (!tg_eqs) (sp_run_tm `c_run4` 0 16 (!tg_hints_p0) tg_arch_p0))));;
let sp_deep = ref ([]:term list);;
let rec sp_firstn n l = if n = 0 then [] else match l with [] -> [] | h :: t -> h :: sp_firstn (n - 1) t;;
let sp_more d =
  let tm = list_mk_comb (`c_run4`,[tg_nlist (map (fun _ -> 0) (1 -- d)); !sp_state; tg_nlist [3]; tg_list tg_fgr tg_arch_p0]) in
  let st = rand (concl (compute (!tg_eqs) tm)) in
  sp_state := st;
  sp_deep := sp_firstn 12 (sp_dest_list (rand (rator st))) @ !sp_deep;;
map (fun _ -> sp_more 11) (1 -- 24);;
print_endline ("SPSAMPLE deep " ^ string_of_int (length (!sp_deep)));;
sp_glist := tg_list tg_id (!sp_deep);;
map (sp_bw5 96) (0 -- 11);;
print_endline "SPB done";;
