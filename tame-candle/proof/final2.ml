(* From a finished run of c_run2 to the coverage theorem of the seed, for any p <= 3 (general form of final0b.ml). *)
let tg_suc_thm n = ARITH_RULE (mk_eq (mk_small_numeral n, funpow n (fun t -> mk_comb (`SUC`,t)) `0`));;
let tg_seed_thm p =
  let n = p + 3 in
  let vs = tg_mk_nlist (0 -- (n - 1)) and rv = tg_mk_nlist (rev (0 -- (n - 1))) in
  let fs = mk_list ([mk_pair (vs,`T`); mk_pair (rv,`F`)], `:num list#bool`) in
  let tm = mk_pair (fs, mk_pair (mk_small_numeral n,
             mk_pair (mk_list (map (fun _ -> fs) (1 -- n), `:(num list#bool)list`), tg_mk_nlist (map (fun _ -> 0) (1 -- n))))) in
  prove
   (mk_eq (mk_comb (`Seed`,mk_small_numeral p), tm),
    REWRITE_TAC[seed_def; graphl; maxGon; GRAPH; upt] THEN CONV_TAC NUM_REDUCE_CONV THEN
    CONV_TAC(DEPTH_CONV let_CONV) THEN
    REWRITE_TAC[tg_suc_thm n; iota; REPLICATE; REVERSE; APPEND] THEN
    CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[]);;
let tg_sizes_thm p =
  prove
   (mk_eq (mk_comb (mk_comb (`upt`,`3`), mk_comb (`SUC`, mk_comb (`maxGon`,mk_small_numeral p))), tg_mk_nlist (3 -- (p + 3))),
    REWRITE_TAC[upt; maxGon] THEN CONV_TAC NUM_REDUCE_CONV THEN
    REWRITE_TAC[tg_suc_thm (p + 1); iota] THEN CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[]);;
let tg_state_inj =
  let inj_nlist = MATCH_MP EN_LIST_INJ EN_NUM_INJ in
  let inj_face = MATCH_MP EN_PROD_INJ (CONJ inj_nlist EN_BOOL_INJ) in
  let inj_faces = MATCH_MP EN_LIST_INJ inj_face in
  let inj_graph = MATCH_MP EN_PROD_INJ (CONJ inj_faces (MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ
                    (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_faces) inj_nlist))))) in
  let inj_hint = MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ inj_nlist) in
  CONV_RULE (DEPTH_CONV ETA_CONV)
    (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_graph)
       (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_hint) (MATCH_MP EN_PROD_INJ (CONJ EN_BOOL_INJ EN_NUM_INJ))))));;
(* p, fuel depth d, hints and archive as ML data, a theorem c_run2 .. = result if it is already computed *)
let tg_cover_thm p d hints arch known =
  let seed_th = tg_seed_thm p and sizes_th = tg_sizes_thm p in
  let arch_tm = mk_list (map tg_mk_fgr arch, `:(num list)list`) in
  let hints_tm = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, tg_mk_nlist ph)) hints, `:num#(num)list`) in
  let st_tm = mk_pair (mk_list ([rand (concl seed_th)], `:graph`), mk_pair (hints_tm, mk_pair (`T`, `0`))) in
  let th1 = SPECL [tg_mk_nlist (map (fun _ -> 0) (1 -- d)); st_tm; rand (concl sizes_th); arch_tm] r_run2 in
  let th2 = CONV_RULE (LAND_CONV tg_enc_conv) th1 in
  let th3 = if aconv (lhs (concl th2)) (lhs (concl known)) then known else compute (!tg_eqs) (lhs (concl th2)) in
  let th4 = TRANS (SYM th2) th3 in
  let res = rand (concl th3) in
  let stack = rand (rator res) and r1 = rand res in
  let hs = rand (rator r1) and n = rand (rand (rand r1)) in
  if tg_len stack <> 0 || tg_len hs <> 0 then failwith "tg_cover_thm: the run did not finish" else
  let res_tm = mk_pair (mk_list ([], `:graph`), mk_pair (mk_list ([], `:num#(num)list`), mk_pair (`T`, n))) in
  let th_res = tg_enc_conv (mk_comb (rator (lhs (concl th4)), res_tm)) in
  let th6 = TRANS th4 (SYM th_res) in
  let th7 = EQ_MP (ISPECL [rand (lhs (concl th6)); res_tm] tg_state_inj) th6 in
  let th8 = PURE_ONCE_REWRITE_RULE [GSYM seed_th; GSYM sizes_th] th7 in
  let ple = EQT_ELIM (NUM_REDUCE_CONV (mk_binop `(<=):num->num->bool` (mk_small_numeral p) `3`)) in
  print_endline ("TGCOVER p=" ^ string_of_int p ^ " graphs popped " ^ string_of_term n);
  MATCH_MP COVER_FROM_RUN2 (CONJ ple th8);;
let cover_p0 = PURE_REWRITE_RULE [GSYM tri_archive] (tg_cover_thm 0 20 (!tg_hints_p0) tg_arch_p0 (!tg_last2));;
print_endline ("TGCOVER THEOREM " ^ string_of_thm cover_p0 ^ "  hyps=" ^ string_of_int (length (hyp cover_p0)));;
