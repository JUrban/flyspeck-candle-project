(* sp_final10.ml -- driver and final theorem for the machine c_run10 / x_run10 (same state as c_run7).
   Load after sp_final7.ml and sp_layb21.ml. *)
let sp_run10_tm p d hints arch =
  list_mk_comb (`c_run10`,[tg_nlist (map (fun _ -> 0) (1 -- d)); sp_state7 p hints;
                          tg_nlist (3 -- (p + 3)); tg_list tg_fgr arch]);;
let sp_go10 p d hints arch =
  let th = compute (!tg_eqs) (sp_run10_tm p d hints arch) in
  sp_last := th;
  tg_report ("run10 p=" ^ string_of_int p ^ " d=" ^ string_of_int d) th;;
let sp_cover_thm10 p d hints arch known =
  let seed_th = sp_seed_thm p and sizes_th = sp_sizes_thm p in
  let arch_tm = mk_list (map tg_mk_fgr arch, `:(num list)list`) in
  let hints_tm = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, tg_mk_nlist ph)) hints, `:num#(num)list`) in
  let st_tm = mk_pair (mk_list ([mk_pair (rand (concl seed_th), mk_pair (`[]:(num#num#(num)list)list`, mk_small_numeral (sp_fsum0 p)))], `:graph#((num#num#(num)list)list#num)`),
                       mk_pair (hints_tm, mk_pair (`T`, `0`))) in
  let th1 = SPECL [tg_mk_nlist (map (fun _ -> 0) (1 -- d)); st_tm; rand (concl sizes_th); arch_tm] r_run10 in
  let th2 = CONV_RULE (LAND_CONV sp_enc_conv) th1 in
  let th3 = if is_eq (concl known) && aconv (lhs (concl th2)) (lhs (concl known)) then known
            else (print_endline "SPCOVER10 computing"; compute (!tg_eqs) (lhs (concl th2))) in
  let th4 = TRANS (SYM th2) th3 in
  let res = rand (concl th3) in
  let stack = rand (rator res) and r1 = rand res in
  let hs = rand (rator r1) and n = rand (rand (rand r1)) in
  if tg_len stack <> 0 || tg_len hs <> 0 then failwith "sp_cover_thm10: the run did not finish" else
  let res_tm = mk_pair (mk_list ([], `:graph#((num#num#(num)list)list#num)`), mk_pair (mk_list ([], `:num#(num)list`), mk_pair (`T`, n))) in
  let th_res = sp_enc_conv (mk_comb (rator (lhs (concl th4)), res_tm)) in
  let th6 = TRANS th4 (SYM th_res) in
  let th7 = EQ_MP (ISPECL [rand (lhs (concl th6)); res_tm] sp_state7_inj) th6 in
  let th8 = CONV_RULE (LAND_CONV (RATOR_CONV (RAND_CONV (REWR_CONV (GSYM sizes_th))) THENC
              RATOR_CONV (RATOR_CONV (RAND_CONV (LAND_CONV (LAND_CONV (LAND_CONV (REWR_CONV (GSYM seed_th))))))))) th7 in
  let ple = EQT_ELIM (NUM_REDUCE_CONV (mk_binop `(<=):num->num->bool` (mk_small_numeral p) `3`)) in
  print_endline ("SPCOVER10 p=" ^ string_of_int p ^ " graphs popped " ^ string_of_term n);
  MATCH_MP COVER_FROM_RUN10 (CONJ ple th8);;
print_endline "SP_FINAL10_LOADED";;
