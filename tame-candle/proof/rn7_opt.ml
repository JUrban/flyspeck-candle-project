(* rn7_opt.ml: the per-chunk overheads of the chunked driver, measured 20 Dec on p = 3 (runs/rn7/timing_chunk.ml):
   every kernel step of a chunk costs time proportional to the terms it compares, about 1 ms per stack entry and
   pass, and the hint list was encoded with a TRANS per element whose middle term holds the rest of the list
   (quadratic: 5 ms per given hint).  Load after rn7_bounded.ml and rn7_hstr.ml.  Safe for a session that holds a
   run: new functions, new versions of rn7_chunk / rn7_step / rn7_step_s, no state of the driver is touched.

   (a) rn7_list_enc: |- en_list F [e1;..;en] = <cval> from |- F ei = Ei by halving (n log n; no TRANS over a rest).
       Used for the hints of a chunk and for the archives (rn7_def_arch: the Pent archive in minutes, not hours).
   (b) rn7_eqs (): only the code equations that the run function can reach.
   (c) rn7_cut (): with rn7_halving the top segment is cut down to at most rn7_limit entries by repeated halving
       (top part = the largest power of two <= half), so a chunk converts few untouched entries in and out.
   (d) rn7_arch_fun: the archive as a cval FUNCTION CONSTANT (c_arch x = <literal>, a code equation), so the terms of
       a chunk do not contain the archive literal. *)

(* ---- (a) lists ---- *)
let rn7_cpair_tm = `Cexp_pair`;;
(* cons : |- en_list F (CONS h t) = Cexp_pair (F h) (en_list F t) with free h, t;  nil : |- en_list F [] = Cexp_num 0;
   items : [(e_i, |- F e_i = E_i)] *)
let rn7_list_enc cons nil items =
  let consapp = rand (lhs (concl cons)) in
  let tvar = rand consapp and hvar = rand (rator consapp) in
  let tail_tm = rand (rhs (concl cons)) in
  let leaf (e, th) =
    (TRANS (INST [e, hvar] cons) (AP_THM (AP_TERM rn7_cpair_tm th) tail_tm), [rand (concl th)]) in
  let merge (thA, esA) (thB, esB) =
    let lB = rand (lhs (concl thB)) in
    let thA' = INST [lB, tvar] thA in
    let wrap = itlist (fun en th -> AP_TERM (mk_comb (rn7_cpair_tm, en)) th) esA thB in
    (TRANS thA' wrap, esA @ esB) in
  let rec go its n =
    if n = 1 then leaf (hd its) else
    let k = n / 2 in
    let (a, b) = chop_list k its in
    merge (go a k) (go b (n - k)) in
  if length items = 0 then nil else
  let (th, es) = go items (length items) in
  let nil_tm = rand (lhs (concl nil)) in
  let th0 = INST [nil_tm, tvar] th in
  TRANS th0 (itlist (fun en th -> AP_TERM (mk_comb (rn7_cpair_tm, en)) th) es nil);;

(* rn7_nl_enc / rn7_hint_enc of rn7_fast.ml again with their quotations outside the function bodies: a quotation is
   PARSED every time its expression is evaluated (measured: 34 parses, 5 ms, per hint) *)
let rn7_v_h = `h:num` and rn7_v_t = `t:num list` and rn7_v_k = `k:num` and rn7_v_l = `l:num list`;;
let rec rn7_nl_enc l =
  if is_cons l then
    (let h = rand (rator l) and t = rand l in
     TRANS (INST [h, rn7_v_h; t, rn7_v_t] rn7_nl_cons)
           (AP_TERM (mk_comb (rn7_cpair, mk_comb (rn7_cnum, h))) (rn7_nl_enc t)))
  else rn7_nl_nil;;
let rn7_hint_enc tm =
  let k = rand (rator tm) and l = rand tm in
  TRANS (INST [k, rn7_v_k; l, rn7_v_l] rn7_hint_rule)
        (AP_TERM (mk_comb (rn7_cpair, mk_comb (rn7_cnum, k))) (rn7_nl_enc l));;
let rn7_hints_enc2 hs_tm =
  rn7_list_enc rn7_hl_cons rn7_hl_nil (map (fun e -> (e, rn7_hint_enc e)) (dest_list hs_tm));;
let rn7_opt_test () =
  let mk hints = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, rn7_mk_nlist ph)) hints, `:num#(num)list`) in
  let h1 = (844,[2;3;0;1;6;7;8;9;10;11;4;5;12;13]) and h2 = (0,[]) and h3 = (7,[0]) and h4 = (1252,[13;12;11;10;9;8;7;6;5;4;3;2;1;0;14]) in
  let same t = (let a = rn7_hints_enc2 t and b = rn7_hints_enc_old t in length (hyp a) = 0 && aconv (concl a) (concl b)) in
  forall same (map mk [[]; [h1]; [h1;h2]; [h1;h2;h3]; [h4;h3;h2;h1;h1]; [h1;h2;h3;h4;h1;h2;h3;h4;h4;h3;h2]]);;
(if rn7_opt_test () then (rn7_hints_enc_ref := rn7_hints_enc2; print_endline "RN7OPT hint encoder on")
 else print_endline "RN7OPT HINT ENCODER TEST FAILED: old encoder kept");;

(* archives: ((num list) list) list *)
let rn7_fl_cons = prove
 (`en_list (en_list Cexp_num) (CONS (h:num list) t) = Cexp_pair (en_list Cexp_num h) (en_list (en_list Cexp_num) t)`,
  REWRITE_TAC[en_list]);;
let rn7_fl_nil = prove(`en_list (en_list Cexp_num) ([]:(num list)list) = Cexp_num 0`, REWRITE_TAC[en_list]);;
let rn7_gl_cons = prove
 (`en_list (en_list (en_list Cexp_num)) (CONS (h:(num list)list) t) =
   Cexp_pair (en_list (en_list Cexp_num) h) (en_list (en_list (en_list Cexp_num)) t)`,
  REWRITE_TAC[en_list]);;
let rn7_gl_nil = prove(`en_list (en_list (en_list Cexp_num)) ([]:((num list)list)list) = Cexp_num 0`, REWRITE_TAC[en_list]);;
let rn7_graph_enc g_tm = rn7_list_enc rn7_fl_cons rn7_fl_nil (map (fun f -> (f, rn7_nl_enc f)) (dest_list g_tm));;
let rn7_archlit_enc a_tm = rn7_list_enc rn7_gl_cons rn7_gl_nil (map (fun g -> (g, rn7_graph_enc g)) (dest_list a_tm));;
let rn7_cons_n = `CONS:num->(num)list->(num)list` and rn7_nil_n = `[]:num list`;;
let rn7_cons_f = `CONS:(num)list->((num)list)list->((num)list)list` and rn7_nil_f = `[]:(num list)list`;;
let rn7_cons_g = `CONS:((num)list)list->(((num)list)list)list->(((num)list)list)list` and rn7_nil_g = `[]:((num list)list)list`;;
let rn7_mk_list_fast cons_c nil_c tms = itlist (fun h t -> mk_comb (mk_comb (cons_c, h), t)) tms nil_c;;
let rn7_num_tms = map mk_small_numeral (0 -- 63);;
let rn7_numt k = if k < 64 then el k rn7_num_tms else mk_small_numeral k;;
let rn7_mk_arch data =
  rn7_mk_list_fast rn7_cons_g rn7_nil_g
    (map (fun g -> rn7_mk_list_fast rn7_cons_f rn7_nil_f
                     (map (fun f -> rn7_mk_list_fast rn7_cons_n rn7_nil_n (map rn7_numt f)) g)) data);;
(* as rn_def_arch (rn_frontier.ml): the constant NAME = the archive; (|- NAME = [..], |- en_list .. NAME = <cval>) *)
let rn7_def_arch name data =
  let lit = rn7_mk_arch data in
  let def = new_definition (mk_eq (mk_var (name, `:((num list)list)list`), lit)) in
  (def, TRANS (AP_TERM `en_list (en_list (en_list Cexp_num))` def) (rn7_archlit_enc lit));;

(* ---- (b) the code equations of the run function ---- *)
let rn7_extra_roots = ref ([] : string list);;
let rn7_eqs_cache = ref (0, "", ([] : thm list));;
let rn7_eqs () =
  let all = !tg_eqs in
  let (crun, _, _, _) = !rn7_runfn in
  let root = fst (dest_const (fst (strip_comb crun))) in
  let (n0, r0, e0) = !rn7_eqs_cache in
  if n0 = length all && r0 = root then e0 else
  let head th = fst (dest_const (fst (strip_comb (lhs (concl th))))) in
  let tab = map (fun th -> (head th, th)) all in
  let consts th = map (fun c -> fst (dest_const c)) (find_terms is_const (rhs (concl th))) in
  let rec close seen todo =
    match todo with
    | [] -> seen
    | c :: rest ->
        if mem c seen then close seen rest
        else if can (assoc c) tab then close (c :: seen) (consts (assoc c tab) @ rest)
        else close (c :: seen) rest in
  let names = close [] (root :: !rn7_extra_roots) in
  let eqs = filter (fun th -> mem (head th) names) all in
  rn7_eqs_cache := (length all, root, eqs);
  print_endline ("RN7OPT equations " ^ string_of_int (length eqs) ^ " of " ^ string_of_int (length all));
  eqs;;

(* ---- (c) the cut ---- *)
let rn7_halving = ref false;;
let rec rn7_pow2_le n = if n < 2 then 1 else 2 * rn7_pow2_le (n / 2);;
let rec rn7_cut () =
  if !rn7_limit > 0 && length (!rn7_segs) > 0 then
    (let (_,_,j,_) = hd (!rn7_segs) in
     if j > !rn7_limit then
       (if !rn7_halving then (rn7_split (rn7_pow2_le (j / 2)); rn7_cut ()) else rn7_split (!rn7_m))
     else ())
  else ();;
rn7_init_cut := rn7_cut;;

(* ---- (d) the archive as a function constant ---- *)
let rn7_arch_fun name arch_enc =
  let lit = rand (concl arch_enc) in
  let def = new_definition (mk_eq (mk_comb (mk_var (name, `:cval->cval`), `x:cval`), lit)) in
  tg_eqs := SPEC_ALL def :: !tg_eqs;
  rn7_extra_roots := name :: !rn7_extra_roots;
  TRANS arch_enc (SYM (SPEC `Cexp_num 0` def));;

(* ---- (e) the block-wise run function with the invariant inv7s (sp_layb23.ml, rn7_lemmas_s.ml) ----
   rn7_bounded_s b lim arch_enc: as rn7_bounded (rn7_bounded.ml), but the rule of the run comes from RN7_CHUNK_GEN_S:
   the ok flag of a chunk's result is arbitrary, so a chunk that stopped with NO HINT LEFT is taken (the next chunk
   starts from its stack with more hints).  Call it AFTER rn7_start (rn7_init builds the plain rule). *)
let rn7_okany = ref false;;
let rn7_q_okc = `okc:cval`;;
let rn7_nlist_enc l = rn7_list_enc rn7_nl_cons rn7_nl_nil (map (fun e -> (e, REFL (mk_comb (rn7_cnum, e)))) (dest_list l));;
let rn7_bounded_s b lim arch_enc =
  let zeros n = rn7_mk_nlist (map (fun _ -> 0) (1 -- n)) in
  let blk = zeros b and limt = zeros lim in
  let blk_enc = rn7_nlist_enc blk and lim_enc = rn7_nlist_enc limt in
  let r1 = SUBS [blk_enc; lim_enc] (SPECL [blk; limt] r_run7w) in
  let crun = list_mk_comb (`c_run7w`, [rand (concl blk_enc); rand (concl lim_enc)])
  and xrun = list_mk_comb (`x_run7w`, [blk; limt]) in
  rn7_runfn := (crun, xrun, r1, SPECL [blk; limt] RUN7W_INV);
  rn7_arch_enc_ref := arch_enc; rn7_bparams := (b, lim);
  let p = !rn7_p in
  let g0 = SPEC_ALL (MP (ISPECL [crun; xrun] RN7_CHUNK_GEN_S)
                        (CONJ (PURE_REWRITE_RULE [GSYM rn_eng7] r1) (SPECL [blk; limt] RUN7W_INVS))) in
  let arch_tm = rand (lhs (concl arch_enc)) in
  let g1 = INST [mk_small_numeral p, `p:num`; arch_tm, `arch:((num list)list)list`] g0 in
  let sizes_th = rn7_sizes_thm p in
  let sizes_enc = TRANS (AP_TERM `en_list Cexp_num` sizes_th) (rn7_enc_conv (mk_comb (`en_list Cexp_num`, rand (concl sizes_th)))) in
  let g2 = MP g1 (rn7_le3 p) in
  let g3 = PURE_REWRITE_RULE [sizes_enc; arch_enc] g2 in
  rn7_rule := g3; rn7_rules_d := []; rn7_okany := true;
  print_endline ("RN7BOUNDED b=" ^ string_of_int b ^ " lim=" ^ string_of_int lim ^ " p=" ^ string_of_int p ^
                 " hyps=" ^ string_of_int (length (hyp g3)) ^ " okany=1");;

(* ---- the chunk (rn7_fast.ml's text with (b) and (c)) ---- *)
let rn7_q_hty = `:num#(num)list` and rn7_q_one = `Cexp_num 1` and rn7_q_W = `W:cval` and rn7_q_hs = `hs:(num#(num)list)list`
and rn7_q_c = `c:num` and rn7_q_W' = `W':cval` and rn7_q_h' = `h':cval` and rn7_q_c' = `c':cval`
and rn7_q_a = `a:bool` and rn7_q_b = `b:bool` and rn7_q_cb = `c:bool` and rn7_q_q = `q:bool`;;
let rn7_chunk d hints0 =
  print_endline "RNT s";
  let (rule_d, arch_eqs, hints) =
    if !rn7_submode then (let (r, e, h) = (!rn7_sub_prepare) d hints0 in (r, [e], h)) else (rn7_rule_for d, [], hints0) in
  let (w, wf, n, ups) = hd (!rn7_segs) in
  let nsegs = length (!rn7_segs) in
  let up = (if length ups = 1 then hd ups else failwith "rn7_chunk: the top frame is pending") in
  let hs_tm = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, rn7_mk_nlist ph)) hints, rn7_q_hty) in
  let hs_enc = (!rn7_hints_enc_ref) hs_tm in
  let l = lhs (lhand (rand (concl rule_d))) in
  let archcv = rand l and szcv = rand (rator l) in
  let fuelcv = rand (rator (rator (rator l))) and crun_tm = rator (rator (rator (rator l))) in
  let tail = mk_comb (mk_comb (rn7_cpair, rn7_q_one), mk_comb (rn7_cnum, !rn7_cnt)) in
  let inner = AP_THM (AP_TERM rn7_cpair hs_enc) tail in
  let st_eq = AP_TERM (mk_comb (rn7_cpair, w)) inner in
  let arch_eq = if length arch_eqs = 0 then REFL archcv else hd arch_eqs in
  let l_eq = MK_COMB (AP_THM (AP_TERM (mk_comb (crun_tm, fuelcv)) st_eq) szcv, arch_eq) in
  let eqs = rn7_eqs () in
  print_endline ("RNT a k=" ^ string_of_int (!rn7_k + 1));
  let comp0 = compute eqs (rand (concl l_eq)) in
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
  if not (aconv ok rn7_q_one) && not (!rn7_okany && rn7_len h' = 0)
  then failwith "rn7_chunk: the machine stopped with ok = 0 (with hints left, or under the plain rule)" else
  let inst = INST [w, rn7_q_W; hs_tm, rn7_q_hs; !rn7_cnt, rn7_q_c; w', rn7_q_W'; h', rn7_q_h'; c', rn7_q_c'; ok, rn7_q_okc] rule_d in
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
          let t0 = INST [ea, rn7_q_a; lhand conj, rn7_q_b; rand conj, rn7_q_cb; rand (concl up_old), rn7_q_q] RN7_TAUT_REST in
          rn7_segs := (seg2, wf2, n2, [MP (MP (MP t0 eq) up_old) fin]) :: more)
   else
     (let t0 = INST [lhand (concl imp), rn7_q_a; lhand (concl up), rn7_q_b; rand (concl up), rn7_q_q] RN7_TAUT_TRANS in
      rn7_segs := (w', wf', n', [MP (MP t0 imp) up]) :: tl (!rn7_segs)));
  rn7_cnt := rand c'; rn7_k := !rn7_k + 1;
  let total = itlist (fun (_,_,j,_) a -> j + a) (!rn7_segs) 0 in
  print_endline ("RNCHUNK k=" ^ string_of_int (!rn7_k) ^ " d=" ^ string_of_int d ^ " pops=" ^ rn7_numstr (!rn7_cnt) ^
                 " hints_given=" ^ string_of_int (length hints) ^ " hints_left=" ^ string_of_int (rn7_len h') ^
                 " ok=" ^ rn7_numstr (rand ok) ^ " top=" ^ string_of_int n' ^ " stack=" ^ string_of_int total ^ " segs=" ^ string_of_int nsegs);
  rn7_cut ();
  print_endline "RNT c";;
let rn7_step d hints =
  let given = length hints in
  rn7_chunk d hints;
  rn7_hpos := !rn7_hpos + (given - !rn7_hleft);
  rn7_state ();;
let rn7_step_s d s = rn7_step d (rn7_parse_hints s);;
(* the cut parameters of the run that the session holds (the driver sends this at every start) *)
let rn7_tune limit m halving =
  rn7_limit := limit; rn7_m := m; rn7_halving := halving;
  print_endline ("RN7TUNE limit=" ^ string_of_int limit ^ " m=" ^ string_of_int m ^ " halving=" ^ (if halving then "1" else "0"));;

print_endline ("RN7_OPT_LOADED axioms=" ^ string_of_int (length (axioms())));;
