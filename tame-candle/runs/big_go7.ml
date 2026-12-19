(* sp_final7.ml -- driver and final theorem for the machine c_run7 / x_run7 (stack entries = (graph, (table, facesum))).
   The start advice is the empty table and the weight of the final face of the seed.  Load after sp_final.ml and sp_layb18.ml. *)
let sp_fsum0 p = el p [0; 2058; 4819; 7120];;
let sp_state7 p hints =
  tg_pair (tg_list tg_id [tg_pair (tg_seed p) (tg_pair (tg_num 0) (tg_num (sp_fsum0 p)))]) (tg_pair (tg_list tg_hint hints) (tg_pair (tg_num 1) (tg_num 0)));;
let sp_run7_tm p d hints arch =
  list_mk_comb (`c_run7`,[tg_nlist (map (fun _ -> 0) (1 -- d)); sp_state7 p hints;
                          tg_nlist (3 -- (p + 3)); tg_list tg_fgr arch]);;
let sp_go7 p d hints arch =
  let th = compute (!tg_eqs) (sp_run7_tm p d hints arch) in
  sp_last := th;
  tg_report ("run7 p=" ^ string_of_int p ^ " d=" ^ string_of_int d) th;;
print_endline "BIG_GO7_DEFINED";;
