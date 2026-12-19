(* rn_mono1.ml: reproduction of the first p = 1 attempt (all 29,318 hints and the 1,253 archive graphs in ONE input
   term, as run2b.ml did), with a time breakdown.  Needs rn_driver.ml and rn_arch1.ml (tg_arch_p1).  The hint list
   has the real first 40 hints followed by 29,278 copies of a dummy hint of the usual size (the first 2^16 pops
   consume 5 hints), so the term has the size of the real one without the 5-minute load of hints1.ml.
   Read the timestamps of the RNMONO lines.  The second call (d = 16) is the one that killed the session. *)
let rn_size tm = let rec sz t = if is_comb t then 1 + sz (rator t) + sz (rand t) else 0 in sz tm;;
let rn_mono_hints = ref ([] : (int * int list) list);;
rn_mono_hints := [(844,[2;3;0;1;6;7;8;9;10;11;4;5;12;13]);(1054,[2;3;0;1;6;7;8;9;10;11;4;5;12;13]);(62,[2;3;0;1;6;7;8;9;10;11;4;5;12]);(998,[2;3;0;1;6;7;8;9;10;11;4;5;12;13]);(1054,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(672,[2;3;0;1;6;7;8;9;10;11;4;5;12;13]);(844,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(165,[3;2;1;0;4;11;10;9;8;7;6;5;12]);(856,[3;2;1;0;4;11;10;9;8;7;6;5;12]);(856,[2;3;0;1;6;7;8;9;10;11;4;5;12]);(165,[2;3;0;1;6;7;8;9;10;11;4;5;12]);(148,[0;3;2;1;10;9;8;7;6;5;4;11;12]);(477,[0;3;4;5;1;8;9;10;11;6;2;7;12]);(148,[3;0;1;2;4;5;6;7;8;9;10;11;12]);(174,[1;2;3;0;10;11;12;4;5;6;7;8;9;14;13]);(15,[3;2;1;0;4;11;10;9;8;7;6;5;12;13;14]);(180,[3;2;1;0;4;11;10;9;8;7;6;5;12;13;14]);(1005,[3;2;1;0;4;11;10;9;8;7;6;5;12;13;14]);(1106,[3;2;1;0;4;11;10;9;8;7;6;5;12;14;13]);(1219,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(279,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(863,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(478,[10;11;5;4;9;0;3;2;1;6;12;13;8;7]);(80,[12;13;6;11;10;0;4;5;2;7;8;14;9;1;3]);(1025,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(617,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(876,[11;6;5;10;12;9;0;4;3;2;1;7;8]);(579,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(1105,[12;6;13;11;4;0;10;14;8;7;2;5;3;1;9]);(1191,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(50,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(948,[3;2;1;0;4;11;10;9;8;7;6;5;12;13]);(548,[3;2;1;0;4;11;10;9;8;7;6;5;12]);(717,[3;2;1;0;4;11;10;9;8;7;6;5;12]);(956,[3;2;1;0;4;11;10;9;8;7;6;5;12]);(446,[11;13;12;4;10;0;3;5;6;7;8;9;1;2]);(80,[3;2;1;0;4;11;10;9;8;7;6;5;12;13;14]);(421,[3;2;1;0;4;11;10;9;8;7;6;5;12]);(1205,[3;2;1;0;4;11;10;9;8;7;6;5;12]);(734,[3;2;1;0;4;11;10;9;8;7;6;5;12;13])];;
let rn_dummy = (0, [3;2;1;0;4;11;10;9;8;7;6;5;12;13]);;
rn_mono_hints := !rn_mono_hints @ map (fun _ -> rn_dummy) (1 -- 29278);;
let rn_mono_th = ref TRUTH;;
(* tg_run2_tm of proof/run2a.ml (not in checkpoint tproof6) *)
let rn_mono_tm p d hints arch =
  list_mk_comb (`c_run2`,[tg_nlist (map (fun _ -> 0) (1 -- d)); tg_state p hints;
                          tg_nlist (3 -- (p + 3)); tg_list tg_fgr arch]);;
let rn_mono d =
  print_endline ("RNMONO d=" ^ string_of_int d ^ " build start");
  let tm = rn_mono_tm 1 d (!rn_mono_hints) tg_arch_p1 in
  print_endline ("RNMONO term built, comb nodes " ^ string_of_int (rn_size tm));
  let th = compute (!tg_eqs) tm in
  print_endline "RNMONO computed";
  rn_mono_th := th;
  tg_report ("mono p=1 d=" ^ string_of_int d) th;
  print_endline ("RNMONO result comb nodes " ^ string_of_int (rn_size (rand (concl th))));;
