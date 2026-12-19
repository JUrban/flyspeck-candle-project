(* sample of graphs: the stacks after 2^12 and 2^16 pops of the p = 0 run, repeated *)
let rec sp_dest_list tm = if is_comb tm && is_comb (rator tm) then rand (rator tm) :: sp_dest_list (rand tm) else [];;
let sp_stack_of th = sp_dest_list (rand (rator (rand (concl th))));;
let sp_sample = ref ([]:term list);;
let sp_take d = sp_sample := sp_stack_of (compute (!tg_eqs) (sp_run_tm `c_run3` 0 d (!tg_hints_p0) tg_arch_p0)) @ !sp_sample;;
sp_take 12;; sp_take 16;; sp_take 17;;
print_endline ("SPSAMPLE " ^ string_of_int (length (!sp_sample)));;
let sp_rep k l = let rec go k = if k = 0 then [] else l @ go (k - 1) in go k;;
let sp_glist = ref `Cexp_num 0`;;
sp_glist := tg_list tg_id (sp_rep 4 (!sp_sample));;
let sp_b1 name (c:term) =
  print_endline ("SPB start " ^ name);
  let th = compute (!tg_eqs) (mk_comb (c, !sp_glist)) in
  print_endline ("SPB end " ^ name ^ " = " ^ string_of_term (rand (concl th)));;
let sp_b2 name (c:term) =
  print_endline ("SPB start " ^ name);
  let th = compute (!tg_eqs) (mk_comb (mk_comb (c, !sp_glist), tg_nlist [3])) in
  print_endline ("SPB end " ^ name ^ " = " ^ string_of_term (rand (concl th)));;
sp_b1 "big" `c_b_big`;;
sp_b1 "baddeg" `c_b_baddeg`;;
sp_b1 "bad12" `c_b_bad12`;;
sp_b1 "extab" `c_b_extab`;;
sp_b1 "choose" `c_b_choose`;;
sp_b1 "certb" `c_b_certb`;;
sp_b1 "lbvx" `c_b_lbvx`;;
sp_b1 "nonf" `c_b_nonf`;;
sp_b1 "minf" `c_b_minf`;;
sp_b1 "minv" `c_b_minv`;;
sp_b1 "mkfin" `c_b_mkfin`;;
sp_b2 "shape" `c_b_shape`;;
sp_b2 "kept3" `c_b_kept3`;;
sp_b2 "cue" `c_b_cue`;;
sp_b2 "child" `c_b_child`;;
sp_b2 "step3" `c_b_step3`;;
print_endline "SPB done";;
