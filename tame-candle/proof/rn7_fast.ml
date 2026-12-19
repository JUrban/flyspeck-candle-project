(* rn7_fast.ml: fast encoding theorem for the hint list of a chunk (measured before: 20 ms per GIVEN hint with
   PURE_REWRITE_CONV, a fifth of the run time in the hint-rich part of p = 1).  The encoder builds
   |- en_list (en_prod Cexp_num (en_list Cexp_num)) HS = <cval> by instantiating three proved equations, a few
   inferences per number.  Can be sent to a session that HOLDS A RUN: it defines no ref of the driver again, only
   new functions and new versions of rn7_chunk and rn7_step (same text, other encoder).  The fast encoder is switched
   on only if it gives the same theorem as the old conversion on a test list. *)
let rn7_nl_nil = prove(`en_list Cexp_num ([]:num list) = Cexp_num 0`, REWRITE_TAC[en_list]);;
let rn7_nl_cons = prove
 (`en_list Cexp_num (CONS (h:num) t) = Cexp_pair (Cexp_num h) (en_list Cexp_num t)`, REWRITE_TAC[en_list]);;
let rn7_hint_rule = prove
 (`en_prod Cexp_num (en_list Cexp_num) ((k:num),(l:num list)) = Cexp_pair (Cexp_num k) (en_list Cexp_num l)`,
  REWRITE_TAC[P_PAIR]);;
let rn7_hl_nil = prove
 (`en_list (en_prod Cexp_num (en_list Cexp_num)) ([]:(num#(num)list)list) = Cexp_num 0`, REWRITE_TAC[en_list]);;
let rn7_hl_cons = prove
 (`en_list (en_prod Cexp_num (en_list Cexp_num)) (CONS (h:num#(num)list) t) =
   Cexp_pair (en_prod Cexp_num (en_list Cexp_num) h) (en_list (en_prod Cexp_num (en_list Cexp_num)) t)`,
  REWRITE_TAC[en_list]);;
let rn7_cpair = `Cexp_pair` and rn7_cnum = `Cexp_num`;;
let rec rn7_nl_enc l =
  if is_cons l then
    (let h = rand (rator l) and t = rand l in
     TRANS (INST [h,`h:num`; t,`t:num list`] rn7_nl_cons)
           (AP_TERM (mk_comb (rn7_cpair, mk_comb (rn7_cnum, h))) (rn7_nl_enc t)))
  else rn7_nl_nil;;
let rn7_hint_enc tm =
  let k = rand (rator tm) and l = rand tm in
  TRANS (INST [k,`k:num`; l,`l:num list`] rn7_hint_rule)
        (AP_TERM (mk_comb (rn7_cpair, mk_comb (rn7_cnum, k))) (rn7_nl_enc l));;
let rn7_hints_enc hs_tm =
  let rec go els =
    match els with
    | [] -> rn7_hl_nil
    | e :: rest ->
        let rest_th = go rest in
        let rest_tm = rand (lhs (concl rest_th)) in
        TRANS (INST [e,`h:num#(num)list`; rest_tm,`t:(num#(num)list)list`] rn7_hl_cons)
              (MK_COMB (AP_TERM rn7_cpair (rn7_hint_enc e), rest_th)) in
  go (dest_list hs_tm);;
let rn7_hints_enc_old hs_tm = rn7_enc_conv (mk_comb (`en_list (en_prod Cexp_num (en_list Cexp_num))`, hs_tm));;
let rn7_hints_enc_ref = ref rn7_hints_enc_old;;
let rn7_fast_test () =
  let mk hints = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, rn7_mk_nlist ph)) hints, `:num#(num)list`) in
  let t1 = mk [(844,[2;3;0;1;6;7;8;9;10;11;4;5;12;13]); (0,[]); (7,[0]); (1252,[13;12;11;10;9;8;7;6;5;4;3;2;1;0;14])]
  and t2 = mk [] in
  let same t = (let a = rn7_hints_enc t and b = rn7_hints_enc_old t in
                length (hyp a) = 0 && aconv (concl a) (concl b)) in
  same t1 && same t2;;
(if rn7_fast_test () then (rn7_hints_enc_ref := rn7_hints_enc; print_endline "RN7FAST on")
 else print_endline "RN7FAST TEST FAILED: old encoder kept");;
let rn7_chunk d hints0 =
  print_endline "RNT s";
  let (rule_d, arch_eqs, hints) =
    if !rn7_submode then (let (r, e, h) = (!rn7_sub_prepare) d hints0 in (r, [e], h)) else (rn7_rule_for d, [], hints0) in
  let (w, wf, n, ups) = hd (!rn7_segs) in
  let nsegs = length (!rn7_segs) in
  let up = (if length ups = 1 then hd ups else failwith "rn7_chunk: the top frame is pending") in
  let hs_tm = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, rn7_mk_nlist ph)) hints, `:num#(num)list`) in
  let hs_enc = (!rn7_hints_enc_ref) hs_tm in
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
  let comp = if !rn7_share then TRANS comp0 (REFL (rn7_shared (rand (concl comp0)))) else comp0 in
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
  let step2 = MP (MP inst wf) (TRANS l_eq comp) in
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
  rn7_cnt := rand c'; rn7_k := !rn7_k + 1;
  let total = itlist (fun (_,_,j,_) a -> j + a) (!rn7_segs) 0 in
  print_endline ("RNCHUNK k=" ^ string_of_int (!rn7_k) ^ " d=" ^ string_of_int d ^ " pops=" ^ rn7_numstr (!rn7_cnt) ^
                 " hints_given=" ^ string_of_int (length hints) ^ " hints_left=" ^ string_of_int (rn7_len h') ^
                 " ok=1 top=" ^ string_of_int n' ^ " stack=" ^ string_of_int total ^ " segs=" ^ string_of_int nsegs);
  (if !rn7_limit > 0 && length (!rn7_segs) > 0 then
     (let (_,_,j,_) = hd (!rn7_segs) in if j > !rn7_limit then rn7_split (!rn7_m) else ())
   else ());
  print_endline "RNT c";;
let rn7_step d hints =
  let given = length hints in
  rn7_chunk d hints;
  rn7_hpos := !rn7_hpos + (given - !rn7_hleft);
  rn7_state ();;

print_endline ("RN7_FAST_LOADED axioms=" ^ string_of_int (length (axioms())));;
