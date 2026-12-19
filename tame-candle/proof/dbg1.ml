let tp_goal tm tac = let (_,gls,_) = tac ([],tm) in List.iter (fun (asl,w) -> print_endline ("GOAL " ^ string_of_term w)) gls;;
let dbg_tm = `!(v_l:(((num)list#bool))list) (v_x:((num)list#bool)) (v_ys:(((num)list#bool))list). c_replace ((en_list (en_prod (en_list Cexp_num) en_bool)) v_l) ((en_prod (en_list Cexp_num) en_bool) v_x) ((en_list (en_prod (en_list Cexp_num) en_bool)) v_ys) = (en_list (en_prod (en_list Cexp_num) en_bool)) (x_replace v_l v_x v_ys)`;;
tp_goal dbg_tm (LIST_INDUCT_TAC THEN REPEAT GEN_TAC THEN PURE_ONCE_REWRITE_TAC[P_LIST] THEN PURE_REWRITE_TAC [c_replace; x_replace] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN
  POP_ASSUM_LIST(fun ths -> PURE_REWRITE_TAC(PUSH_RULES @ (!tg_rules) @ map GSYM ths)));;
