(* the size-test machine c_run2 *)
let tg_run2_tm p d hints arch =
  list_mk_comb (`c_run2`,[tg_nlist (map (fun _ -> 0) (1 -- d)); tg_state p hints;
                          tg_nlist (3 -- (p + 3)); tg_list tg_fgr arch]);;
let tg_last2 = ref TRUTH;;
let tg_go3 p d hints arch =
  let tm = tg_run2_tm p d hints arch in
  let th = compute (!tg_eqs) tm in
  tg_last2 := th;
  tg_report ("run2 p=" ^ string_of_int p ^ " d=" ^ string_of_int d) th;;
print_endline "TGMARK run2 p=0 start";;
tg_go3 0 12 (!tg_hints_p0) tg_arch_p0;;
print_endline "TGMARK run2 p=0 2^12 done";;
tg_go3 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "TGMARK run2 p=0 end";;
