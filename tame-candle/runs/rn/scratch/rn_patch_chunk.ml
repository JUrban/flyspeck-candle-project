(* rn_patch_chunk.ml: the sub-archive-aware rn_chunk of rn_driver.ml alone, for a session whose run started
   with the older driver (reloading rn_driver.ml would reset the run's refs). *)
(* ---- one chunk: 2^d steps of the machine on the top segment with the given hints ---- *)
(* sub-archive mode (proof/rn_sub.ml): rn_sub_prepare d hints = (rule with the chunk's sub-archive, |- en_arch SUB =
   <cval>, the hints with indices into SUB); off by default *)
let rn_submode = ref false;;
let rn_sub_prepare = ref (fun (d:int) (hints:(int * int list) list) -> (TRUTH, TRUTH, hints));;
let rn_chunk d hints0 =
  print_endline "RNT s";
  let (rule_d, arch_eqs, hints) =
    if !rn_submode then (let (r, e, h) = (!rn_sub_prepare) d hints0 in (r, [e], h)) else (rn_rule_for d, [], hints0) in
  let (w, wf, n, ups) = hd (!rn_segs) in
  let nsegs = length (!rn_segs) in
  let up = (if length ups = 1 then hd ups else failwith "rn_chunk: the top frame is pending") in
  let hs_tm = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, rn_mk_nlist ph)) hints, `:num#(num)list`) in
  let hs_enc = rn_enc_conv (mk_comb (`en_list (en_prod Cexp_num (en_list Cexp_num))`, hs_tm)) in
  let l = lhs (lhand (rand (concl rule_d))) in
  let archcv = rand l and szcv = rand (rator l) in
  let fuelcv = rand (rator (rator (rator l))) and crun_tm = rator (rator (rator (rator l))) in
  let tail = mk_comb (mk_comb (`Cexp_pair`, `Cexp_num 1`), mk_comb (`Cexp_num`, !rn_cnt)) in
  let inner = AP_THM (AP_TERM `Cexp_pair` hs_enc) tail in
  let st_eq = AP_TERM (mk_comb (`Cexp_pair`, w)) inner in
  let arch_eq = if length arch_eqs = 0 then REFL archcv else hd arch_eqs in
  let l_eq = MK_COMB (AP_THM (AP_TERM (mk_comb (crun_tm, fuelcv)) st_eq) szcv, arch_eq) in
  print_endline ("RNT a k=" ^ string_of_int (!rn_k + 1));
  let comp0 = compute (!tg_eqs) (rand (concl l_eq)) in
  print_endline "RNT b";
  let comp = if !rn_share then TRANS comp0 (REFL (rn_shared (rand (concl comp0)))) else comp0 in
  let res = rand (concl comp) in
  let w' = rand (rator res) and r1 = rand res in
  let h' = rand (rator r1) and r2 = rand r1 in
  let ok = rand (rator r2) and c' = rand r2 in
  let n' = rn_len w' in
  print_endline ("RNRES k=" ^ string_of_int (!rn_k + 1) ^ " ok=" ^ rn_numstr (rand ok) ^ " pops=" ^ rn_numstr (rand c') ^
                 " hints_left=" ^ string_of_int (rn_len h') ^ " top=" ^ string_of_int n');
  if not (aconv ok `Cexp_num 1`) then failwith "rn_chunk: the machine stopped with ok = 0" else
  let inst = INST [w, `W:cval`; hs_tm, `hs:(num#(num)list)list`; !rn_cnt, `c:num`; w', `W':cval`; h', `h':cval`; c', `c':cval`] rule_d in
  let step2 = MP (MP inst wf) (TRANS l_eq comp) in
  let wf' = CONJUNCT1 step2 and imp = CONJUNCT2 step2 in
  (if n' = 0 then
     (let fin = MP up (MP imp (ISPEC (!rn_covtm) CVALL_NIL)) in
      match tl (!rn_segs) with
      | [] -> (rn_done := fin; rn_segs := [])
      | (seg2, wf2, n2, ups2) :: more ->
          if length ups2 <> 2 then failwith "rn_chunk: frame below the top is not pending" else
          let eq = hd ups2 and up_old = hd (tl ups2) in
          let ea = lhs (concl eq) and conj = rand (concl eq) in
          let t0 = INST [ea, `a:bool`; lhand conj, `b:bool`; rand conj, `c:bool`; rand (concl up_old), `q:bool`] RN_TAUT_REST in
          rn_segs := (seg2, wf2, n2, [MP (MP (MP t0 eq) up_old) fin]) :: more)
   else
     (let t0 = INST [lhand (concl imp), `a:bool`; lhand (concl up), `b:bool`; rand (concl up), `q:bool`] RN_TAUT_TRANS in
      rn_segs := (w', wf', n', [MP (MP t0 imp) up]) :: tl (!rn_segs)));
  rn_cnt := rand c'; rn_k := !rn_k + 1;
  let total = itlist (fun (_,_,j,_) a -> j + a) (!rn_segs) 0 in
  print_endline ("RNCHUNK k=" ^ string_of_int (!rn_k) ^ " d=" ^ string_of_int d ^ " pops=" ^ rn_numstr (!rn_cnt) ^
                 " hints_given=" ^ string_of_int (length hints) ^ " hints_left=" ^ string_of_int (rn_len h') ^
                 " ok=1 top=" ^ string_of_int n' ^ " stack=" ^ string_of_int total ^ " segs=" ^ string_of_int nsegs);
  (if !rn_limit > 0 && length (!rn_segs) > 0 then
     (let (_,_,j,_) = hd (!rn_segs) in if j > !rn_limit then rn_split (!rn_m) else ())
   else ());
  print_endline "RNT c";;

print_endline "RN_PATCH_CHUNK_LOADED";;
