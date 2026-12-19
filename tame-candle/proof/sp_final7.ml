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
let sp_state7_inj =
  let inj_nlist = MATCH_MP EN_LIST_INJ EN_NUM_INJ in
  let inj_face = MATCH_MP EN_PROD_INJ (CONJ inj_nlist EN_BOOL_INJ) in
  let inj_faces = MATCH_MP EN_LIST_INJ inj_face in
  let inj_graph = MATCH_MP EN_PROD_INJ (CONJ inj_faces (MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ
                    (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_faces) inj_nlist))))) in
  let inj_tab = MATCH_MP EN_LIST_INJ (MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ (MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ inj_nlist)))) in
  let inj_gt = MATCH_MP EN_PROD_INJ (CONJ inj_graph (MATCH_MP EN_PROD_INJ (CONJ inj_tab EN_NUM_INJ))) in
  let inj_hint = MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ inj_nlist) in
  CONV_RULE (DEPTH_CONV ETA_CONV)
    (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_gt)
       (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_hint) (MATCH_MP EN_PROD_INJ (CONJ EN_BOOL_INJ EN_NUM_INJ))))));;
let sp_cover_thm7 p d hints arch known =
  let seed_th = sp_seed_thm p and sizes_th = sp_sizes_thm p in
  let arch_tm = mk_list (map tg_mk_fgr arch, `:(num list)list`) in
  let hints_tm = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, tg_mk_nlist ph)) hints, `:num#(num)list`) in
  let st_tm = mk_pair (mk_list ([mk_pair (rand (concl seed_th), mk_pair (`[]:(num#num#(num)list)list`, mk_small_numeral (sp_fsum0 p)))], `:graph#((num#num#(num)list)list#num)`),
                       mk_pair (hints_tm, mk_pair (`T`, `0`))) in
  let th1 = SPECL [tg_mk_nlist (map (fun _ -> 0) (1 -- d)); st_tm; rand (concl sizes_th); arch_tm] r_run7 in
  let th2 = CONV_RULE (LAND_CONV sp_enc_conv) th1 in
  let th3 = if is_eq (concl known) && aconv (lhs (concl th2)) (lhs (concl known)) then known
            else (print_endline "SPCOVER7 computing"; compute (!tg_eqs) (lhs (concl th2))) in
  let th4 = TRANS (SYM th2) th3 in
  let res = rand (concl th3) in
  let stack = rand (rator res) and r1 = rand res in
  let hs = rand (rator r1) and n = rand (rand (rand r1)) in
  if tg_len stack <> 0 || tg_len hs <> 0 then failwith "sp_cover_thm7: the run did not finish" else
  let res_tm = mk_pair (mk_list ([], `:graph#((num#num#(num)list)list#num)`), mk_pair (mk_list ([], `:num#(num)list`), mk_pair (`T`, n))) in
  let th_res = sp_enc_conv (mk_comb (rator (lhs (concl th4)), res_tm)) in
  let th6 = TRANS th4 (SYM th_res) in
  let th7 = EQ_MP (ISPECL [rand (lhs (concl th6)); res_tm] sp_state7_inj) th6 in
  let th8 = CONV_RULE (LAND_CONV (RATOR_CONV (RAND_CONV (REWR_CONV (GSYM sizes_th))) THENC
              RATOR_CONV (RATOR_CONV (RAND_CONV (LAND_CONV (LAND_CONV (LAND_CONV (REWR_CONV (GSYM seed_th))))))))) th7 in
  let ple = EQT_ELIM (NUM_REDUCE_CONV (mk_binop `(<=):num->num->bool` (mk_small_numeral p) `3`)) in
  print_endline ("SPCOVER7 p=" ^ string_of_int p ^ " graphs popped " ^ string_of_term n);
  MATCH_MP COVER_FROM_RUN7 (CONJ ple th8);;
print_endline "SP_FINAL7_LOADED";;
