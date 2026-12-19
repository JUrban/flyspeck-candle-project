let tg_numval tm = string_of_num (dest_numeral (rand tm));;
let tg_go2 p d =
  let tm = list_mk_comb (`tg_main`,[tg_num p; tg_list (map (fun _ -> 0) (1 -- d)); tg_master; tg_outs]) in
  let th = compute tg_eqs tm in
  let st = rand (concl th) in
  let stack = rand (rator st) and rest = rand st in
  let v = rand (rator rest) and r1 = rand rest in
  let f = rand (rator r1) and r2 = rand r1 in
  let c0 = rand (rator r2) and c1 = rand r2 in
  print_endline ("TGRUN2 p=" ^ string_of_int p ^ " d=" ^ string_of_int d ^
                 " stack_empty=" ^ (if is_comb stack && is_comb (rator stack) then "no" else "yes") ^
                 " visited=" ^ tg_numval v ^ " finals=" ^ tg_numval f ^
                 " tame0=" ^ tg_numval c0 ^ " retained=" ^ tg_numval c1);;
print_endline "TGMARK start full";;
tg_go2 0 19;;
print_endline "TGMARK end full";;
