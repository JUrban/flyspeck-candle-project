let tg_last = ref TRUTH;;
let tg_go2 p d hints arch =
  let tm = tg_run_tm p d hints arch in
  let th = compute (!tg_eqs) tm in
  tg_last := th;
  tg_report ("p=" ^ string_of_int p ^ " d=" ^ string_of_int d) th;;
print_endline "TGMARK full p=0 start";;
tg_go2 0 20 (!tg_hints_p0) tg_arch_p0;;
print_endline "TGMARK full p=0 end";;
