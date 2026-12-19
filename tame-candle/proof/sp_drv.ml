(* sp_drv.ml: generic driver for a worklist machine c_NAME fuel st szs arch (speed work). *)
let sp_run_tm (c:term) p d hints arch =
  list_mk_comb (c,[tg_nlist (map (fun _ -> 0) (1 -- d)); tg_state p hints;
                   tg_nlist (3 -- (p + 3)); tg_list tg_fgr arch]);;
let sp_last = ref TRUTH;;
let sp_go tag (c:term) p d hints arch =
  let tm = sp_run_tm c p d hints arch in
  let th = compute (!tg_eqs) tm in
  sp_last := th;
  tg_report (tag ^ " p=" ^ string_of_int p ^ " d=" ^ string_of_int d) th;;
print_endline "SP_DRV_LOADED";;
