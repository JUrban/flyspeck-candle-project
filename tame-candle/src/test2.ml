let tg_go p d =
  let th = tg_run p d in
  ();;
print_endline "TGMARK start 12";;
tg_go 0 12;;
print_endline "TGMARK start 15";;
tg_go 0 15;;
print_endline "TGMARK end";;
