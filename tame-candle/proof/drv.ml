(* Driver for the typed program: cval input terms and the decoded final state. *)
let tg_num k = mk_comb (`Cexp_num`,mk_small_numeral k);;
let tg_pair a b = mk_comb (mk_comb (`Cexp_pair`,a),b);;
let rec tg_list f l =
  match l with
  | [] -> `Cexp_num 0`
  | h :: t -> tg_pair (f h) (tg_list f t);;
let tg_id (x:term) = x;;
let tg_nlist = tg_list tg_num;;
let tg_fgr = tg_list tg_nlist;;
let tg_hint (k,ph) = tg_pair (tg_num k) (tg_nlist ph);;
let tg_seed p =
  let n = p + 3 in
  let vs = 0 -- (n - 1) in
  let fs = tg_list tg_id [tg_pair (tg_nlist vs) (tg_num 1); tg_pair (tg_nlist (rev vs)) (tg_num 0)] in
  tg_pair fs (tg_pair (tg_num n) (tg_pair (tg_list (fun _ -> fs) vs) (tg_nlist (map (fun _ -> 0) vs))));;
let tg_state p hints =
  tg_pair (tg_list tg_id [tg_seed p]) (tg_pair (tg_list tg_hint hints) (tg_pair (tg_num 1) (tg_num 0)));;
let rec tg_len tm = if is_comb tm && is_comb (rator tm) then 1 + tg_len (rand tm) else 0;;
let tg_numval tm = string_of_num (dest_numeral (rand tm));;
(* c_run fuel st szs arch with 2^d steps *)
let tg_run_tm p d hints arch =
  list_mk_comb (`c_run`,[tg_nlist (map (fun _ -> 0) (1 -- d)); tg_state p hints;
                         tg_nlist (3 -- (p + 3)); tg_list tg_fgr arch]);;
let tg_report tag th =
  let st = rand (concl th) in
  let stack = rand (rator st) and r1 = rand st in
  let hs = rand (rator r1) and r2 = rand r1 in
  let ok = rand (rator r2) and cnt = rand r2 in
  print_endline ("TGRUN " ^ tag ^ " stack=" ^ string_of_int (tg_len stack) ^ " hints_left=" ^ string_of_int (tg_len hs) ^
                 " ok=" ^ tg_numval ok ^ " visited=" ^ tg_numval cnt);;
let tg_go p d hints arch =
  let tm = tg_run_tm p d hints arch in
  let th = compute (!tg_eqs) tm in
  tg_report ("p=" ^ string_of_int p ^ " d=" ^ string_of_int d) th; th;;
print_endline "DRV_LOADED";;
