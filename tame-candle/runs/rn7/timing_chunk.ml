let rn7_chunk_t d hints0 =
  print_endline "RNT s";
  let (rule_d, arch_eqs, hints) =
    if !rn7_submode then (let (r, e, h) = (!rn7_sub_prepare) d hints0 in (r, [e], h)) else (rn7_rule_for d, [], hints0) in
  let (w, wf, n, ups) = hd (!rn7_segs) in
  let nsegs = length (!rn7_segs) in
  let up = (if length ups = 1 then hd ups else failwith "rn7_chunk: the top frame is pending") in
  let hs_tm = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, rn7_mk_nlist ph)) hints, `:num#(num)list`) in
  let _ = print_endline "RNT h1" in
  let hs_enc = (!rn7_hints_enc_ref) hs_tm in
  let _ = print_endline "RNT h2" in
  let l = lhs (lhand (rand (concl rule_d))) in
  let archcv = rand l and szcv = rand (rator l) in
  let fuelcv = rand (rator (rator (rator l))) and crun_tm = rator (rator (rator (rator l))) in
  let tail = mk_comb (mk_comb (`Cexp_pair`, `Cexp_num 1`), mk_comb (`Cexp_num`, !rn7_cnt)) in
  let inner = AP_THM (AP_TERM `Cexp_pair` hs_enc) tail in
  let st_eq = AP_TERM (mk_comb (`Cexp_pair`, w)) inner in
  let arch_eq = if length arch_eqs = 0 then REFL archcv else hd arch_eqs in
  let l_eq = MK_COMB (AP_THM (AP_TERM (mk_comb (crun_tm, fuelcv)) st_eq) szcv, arch_eq) in
  print_endline ("RNT a k=" ^ string_of_int (!rn7_k + 1));
  let comp0 = compute (!tg_eqs) (rand (concl l_eq)) in
  print_endline "RNT b";
  let sh = rn7_shared (rand (concl comp0)) in
  let _ = print_endline "RNT b1" in
  let comp = TRANS comp0 (REFL sh) in
  let _ = print_endline "RNT b2" in
  let res = rand (concl comp) in
  let w' = rand (rator res) and r1 = rand res in
  let h' = rand (rator r1) and r2 = rand r1 in
  let ok = rand (rator r2) and c' = rand r2 in
  let n' = rn7_len w' in
  print_endline ("RNRES k=" ^ string_of_int (!rn7_k + 1) ^ " ok=" ^ rn7_numstr (rand ok) ^ " pops=" ^ rn7_numstr (rand c') ^
                 " hints_left=" ^ string_of_int (rn7_len h') ^ " top=" ^ string_of_int n');
  rn7_hleft := rn7_len h';
  if not (aconv ok `Cexp_num 1`) then failwith "rn7_chunk: the machine stopped with ok = 0" else
  let inst = INST [w, `W:cval`; hs_tm, `hs:(num#(num)list)list`; !rn7_cnt, `c:num`; w', `W':cval`; h', `h':cval`; c', `c':cval`] rule_d in
  let _ = print_endline "RNT m1" in
  let mp1 = MP inst wf in
  let _ = print_endline "RNT m2" in
  let tr = TRANS l_eq comp in
  let _ = print_endline "RNT m3" in
  let step2 = MP mp1 tr in
  let _ = print_endline "RNT m4" in
  let wf' = CONJUNCT1 step2 and imp = CONJUNCT2 step2 in
  (if n' = 0 then
     (let fin = MP up (MP imp (ISPEC (!rn7_covtm) CVALL7_NIL)) in
      match tl (!rn7_segs) with
      | [] -> (rn7_done := fin; rn7_segs := [])
      | (seg2, wf2, n2, ups2) :: more ->
          if length ups2 <> 2 then failwith "rn7_chunk: frame below the top is not pending" else
          let eq = hd ups2 and up_old = hd (tl ups2) in
          let ea = lhs (concl eq) and conj = rand (concl eq) in
          let t0 = INST [ea, `a:bool`; lhand conj, `b:bool`; rand conj, `c:bool`; rand (concl up_old), `q:bool`] RN7_TAUT_REST in
          rn7_segs := (seg2, wf2, n2, [MP (MP (MP t0 eq) up_old) fin]) :: more)
   else
     (let t0 = INST [lhand (concl imp), `a:bool`; lhand (concl up), `b:bool`; rand (concl up), `q:bool`] RN7_TAUT_TRANS in
      rn7_segs := (w', wf', n', [MP (MP t0 imp) up]) :: tl (!rn7_segs)));
  print_endline "RNT m5";
  rn7_cnt := rand c'; rn7_k := !rn7_k + 1;
  let total = itlist (fun (_,_,j,_) a -> j + a) (!rn7_segs) 0 in
  print_endline ("RNCHUNK k=" ^ string_of_int (!rn7_k) ^ " d=" ^ string_of_int d ^ " pops=" ^ rn7_numstr (!rn7_cnt) ^
                 " hints_given=" ^ string_of_int (length hints) ^ " hints_left=" ^ string_of_int (rn7_len h') ^
                 " ok=1 top=" ^ string_of_int n' ^ " stack=" ^ string_of_int total ^ " segs=" ^ string_of_int nsegs);
  (if !rn7_limit > 0 && length (!rn7_segs) > 0 then
     (let (_,_,j,_) = hd (!rn7_segs) in if j > !rn7_limit then rn7_split (!rn7_m) else ())
   else ());
  print_endline "RNT c";;
let rn7_step_t d s =
  let hints = rn7_parse_hints s in
  let given = length hints in
  rn7_chunk_t d hints;
  rn7_hpos := !rn7_hpos + (given - !rn7_hleft);
  rn7_state ();;
let rec rn7_nodes tm = if is_comb tm then 1 + rn7_nodes (rator tm) + rn7_nodes (rand tm) else 1;;
let rn7_sizes () = do_list (fun (s,_,n,_) -> print_endline ("RN7SEG entries " ^ string_of_int n ^ " nodes " ^ string_of_int (rn7_nodes s))) (!rn7_segs);;
print_endline "RN7_TIMING_LOADED";;
