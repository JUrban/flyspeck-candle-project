(* The complete p = 0 theorem: every tame plane graph generated from the triangle seed is isomorphic to one of the
   graphs of the triangle archive (formal_graph/archive/Tri.ML of Flyspeck; here the constant tri_archive). *)

let tg_mk_nlist l = mk_list (map mk_small_numeral l, `:num`);;
let tg_mk_fgr g = mk_list (map tg_mk_nlist g, `:num list`);;
let tg_arch_tm = mk_list (map tg_mk_fgr tg_arch_p0, `:(num list)list`);;
let tri_archive = new_definition (mk_eq (mk_var ("tri_archive",`:((num list)list)list`), tg_arch_tm));;
let tg_hints_tm =
  mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, tg_mk_nlist ph)) (!tg_hints_p0), `:num#(num)list`);;
let tg_fuel_tm = tg_mk_nlist (map (fun _ -> 0) (1 -- 20));;
let tg_seed_tm =
  let vs = tg_mk_nlist [0;1;2] and rv = tg_mk_nlist [2;1;0] in
  let fs = mk_list ([mk_pair (vs,`T`); mk_pair (rv,`F`)], `:num list#bool`) in
  mk_pair (fs, mk_pair (`3`, mk_pair (mk_list ([fs;fs;fs], `:(num list#bool)list`), tg_mk_nlist [0;0;0])));;
print_endline "FINAL0 terms";;

let seed0 = prove
 (mk_eq (`Seed 0`, tg_seed_tm),
  REWRITE_TAC[seed_def; graphl; maxGon; GRAPH; upt] THEN CONV_TAC NUM_REDUCE_CONV THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[ARITH_RULE `3 = SUC (SUC (SUC 0))`; iota; REPLICATE; REVERSE; APPEND] THEN
  CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[]);;
print_endline "FINAL0 seed";;

let tg_enc_conv = PURE_REWRITE_CONV [P_LIST; P_PAIR; P_BOOL; P_OPT];;
let tg_st_tm = mk_pair (mk_list ([tg_seed_tm], `:graph`), mk_pair (tg_hints_tm, mk_pair (`T`, `0`)));;
let tg_th1 = SPECL [tg_fuel_tm; tg_st_tm; `[3]`; tg_arch_tm] r_run;;
let tg_th2 = CONV_RULE (LAND_CONV tg_enc_conv) tg_th1;;
print_endline ("FINAL0 same computed term: " ^ string_of_bool (aconv (lhs (concl tg_th2)) (lhs (concl (!tg_last)))));;
