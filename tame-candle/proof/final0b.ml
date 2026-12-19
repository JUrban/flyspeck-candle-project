(* final assembly for p = 0 (after final0.ml): no large value is bound at top level (the REPL would print it) *)
let tg_final () =
  let same = aconv (lhs (concl tg_th2)) (lhs (concl (!tg_last))) in
  print_endline ("FINAL0 same computed term: " ^ (if same then "yes" else "no"));
  let th3 = if same then !tg_last else compute (!tg_eqs) (lhs (concl tg_th2)) in
  let th4 = TRANS (SYM tg_th2) th3 in
  let enc_st = rator (lhs (concl th4)) in
  let res = rand (concl th3) in
  let n = rand (rand (rand (rand res))) in
  let res_tm = mk_pair (mk_list ([], `:graph`), mk_pair (mk_list ([], `:num#(num)list`), mk_pair (`T`, n))) in
  let th_res = tg_enc_conv (mk_comb (enc_st, res_tm)) in
  print_endline ("FINAL0 result decodes: " ^ (if aconv (rand (concl th_res)) res then "yes" else "no") ^
                 "  graphs popped " ^ string_of_term n);
  let th6 = TRANS th4 (SYM th_res) in
  let inj_nlist = MATCH_MP EN_LIST_INJ EN_NUM_INJ in
  let inj_face = MATCH_MP EN_PROD_INJ (CONJ inj_nlist EN_BOOL_INJ) in
  let inj_faces = MATCH_MP EN_LIST_INJ inj_face in
  let inj_graph = MATCH_MP EN_PROD_INJ (CONJ inj_faces (MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ
                    (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_faces) inj_nlist))))) in
  let inj_hint = MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ inj_nlist) in
  let inj_state = CONV_RULE (DEPTH_CONV ETA_CONV)
    (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_graph)
       (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_hint) (MATCH_MP EN_PROD_INJ (CONJ EN_BOOL_INJ EN_NUM_INJ)))))) in
  let th7 = EQ_MP (ISPECL [rand (lhs (concl th6)); res_tm] inj_state) th6 in
  print_endline "FINAL0 x_run equation obtained";
  let th8 = PURE_ONCE_REWRITE_RULE [GSYM seed0] th7 in
  let th9 = MATCH_MP COVER_FROM_RUN th8 in
  let th10 = MATCH_MP CLASSIFY0 th9 in
  PURE_REWRITE_RULE [GSYM tri_archive] th10;;
let tame_p0 = tg_final ();;
print_endline ("FINAL0 hyps=" ^ string_of_int (length (hyp tame_p0)) ^ " axioms=" ^ string_of_int (length (axioms())));;
print_endline ("FINAL0 THEOREM " ^ string_of_thm tame_p0);;
