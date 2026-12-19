(* rn7_driver.ml: rn_driver.ml (RUNS.md) for the machine c_run7 of SPEED.md: made from it by renaming (rn_ -> rn7_,
   cvall -> cvall7, graph entries -> entries (graph,(table,facesum)) of type xgt7), so it can be loaded beside it.
   Load after rn7_lemmas.ml.  E s = cvall7 (\e. covered (garch ARCH) p (FST e)) s here.
   ML side of the chunked runs (RUNS.md).
   State of a run (all in refs, so that a DMTCP checkpoint of the session keeps it):
     rn7_segs   the stack as a list of FRAMES, top segment first: (seg, wf, n, ups)
                 seg  a cval list term (a segment of the stack), n its number of entries
                 wf   |- cvall (\g. T) seg
                 ups  [up]            up : |- E seg ==> G          (the top frame always has this form)
                      [eq; up_old]    eq : |- E parent <=> E top /\ E seg,  up_old : |- E parent ==> G
                                      (a segment below a cut; its up is built when the part above it is finished)
               where E s = cvall (covered (garch ARCH) p) s and G is E of the start stack or of a cut-off top part.
               Every kernel inference of a chunk involves only the top segment (no hypotheses, no whole-stack terms).
     rn7_done   |- E s0 once the last frame is finished
     rn7_cnt    the pop counter (numeral term), rn7_k the number of chunks done
   The run function is a parameter: rn7_runfn := (c-level constant, x-level constant, refinement theorem of the shape
   of r_run7, invariant theorem of the shape of RUN7_INV); the code equations are taken from !tg_eqs at every call. *)

let rn7_runfn = ref (`c_run7`, `x_run7`, r_run7, RUN7_INV);;

let rn7_mk_nlist l = mk_list (map mk_small_numeral l, `:num`);;
let rn7_enc_conv = PURE_REWRITE_CONV [rn_eng7; P_LIST; P_PAIR; P_BOOL; P_OPT];;
let rn7_suc_thm n = ARITH_RULE (mk_eq (mk_small_numeral n, funpow n (fun t -> mk_comb (`SUC`,t)) `0`));;
(* |- Seed p = <tuple>   (as tg_seed_thm of final2.ml) *)
let rn7_seed_thm p =
  let n = p + 3 in
  let vs = rn7_mk_nlist (0 -- (n - 1)) and rv = rn7_mk_nlist (rev (0 -- (n - 1))) in
  let fs = mk_list ([mk_pair (vs,`T`); mk_pair (rv,`F`)], `:num list#bool`) in
  let tm = mk_pair (fs, mk_pair (mk_small_numeral n,
             mk_pair (mk_list (map (fun _ -> fs) (1 -- n), `:(num list#bool)list`), rn7_mk_nlist (map (fun _ -> 0) (1 -- n))))) in
  prove
   (mk_eq (mk_comb (`Seed`,mk_small_numeral p), tm),
    REWRITE_TAC[seed_def; graphl; maxGon; GRAPH; upt] THEN CONV_TAC NUM_REDUCE_CONV THEN
    CONV_TAC(DEPTH_CONV let_CONV) THEN
    REWRITE_TAC[rn7_suc_thm n; iota; REPLICATE; REVERSE; APPEND] THEN
    CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[]);;
let rn7_sizes_thm p =
  prove
   (mk_eq (mk_comb (mk_comb (`upt`,`3`), mk_comb (`SUC`, mk_comb (`maxGon`,mk_small_numeral p))), rn7_mk_nlist (3 -- (p + 3))),
    REWRITE_TAC[upt; maxGon] THEN CONV_TAC NUM_REDUCE_CONV THEN
    REWRITE_TAC[rn7_suc_thm (p + 1); iota] THEN CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[]);;
let rn7_le3 p = EQT_ELIM (NUM_REDUCE_CONV (mk_binop `(<=):num->num->bool` (mk_small_numeral p) `3`));;

(* ---- state ---- *)
let rn7_segs = ref ([] : (term * thm * int * thm list) list);;
let rn7_done = ref TRUTH;;
let RN7_TAUT_TRANS = TAUT `(a ==> b) ==> (b ==> q) ==> (a ==> q)`;;
let RN7_TAUT_REST = TAUT `(a <=> b /\ c) ==> (a ==> q) ==> b ==> (c ==> q)`;;
let RN7_TAUT_ID = TAUT `a ==> a`;;
let rn7_goal_eq = ref TRUTH;;
let rn7_rule = ref TRUTH;;
let rn7_rules_d = ref ([] : (int * thm) list);;
let rn7_cnt = ref `0`;;
let rn7_k = ref 0;;
let rn7_p = ref 0;;
let rn7_covtm = ref `T`;;
let rn7_limit = ref 0;;     (* a top segment of more than rn7_limit entries is cut (0: never) *)
let rn7_m = ref 0;;         (* ... its top rn7_m entries become the new top segment *)
let rn7_share = ref true;;  (* rebuild every result stack with shared numeral leaves (memory) *)
let rn7_tt = `\e:xgt7. T`;;

let rec rn7_len tm = if is_comb tm && is_comb (rator tm) then 1 + rn7_len (rand tm) else 0;;
let rn7_numstr tm = string_of_num (dest_numeral tm);;

(* ---- shared numeral leaves ---- *)
let rn7_numcs = map (fun k -> mk_comb (`Cexp_num`, mk_small_numeral k)) (0 -- 63);;
let rec rn7_bits t = if is_comb t then (if fst (dest_const (rator t)) = "BIT1" then 1 else 0) + 2 * rn7_bits (rand t) else 0;;
let rn7_leaf tm =
  let n = rand tm in
  if is_comb n then (let k = rn7_bits (rand n) in if k < 64 then el k rn7_numcs else tm) else tm;;
(* Kernel.compute builds its result with a fresh constant (and type) at every node: measured about 190 bytes per
   Comb node against 24 (RUNS.md, memory).  The rebuilt copy shares the numerals and the one pair constant. *)
let rn7_pairc = `Cexp_pair`;;
let rec rn7_shared tm =
  if is_comb tm then
    (let f = rator tm in
     if is_comb f then mk_comb (mk_comb (rn7_pairc, rn7_shared (rand f)), rn7_shared (rand tm)) else rn7_leaf tm)
  else tm;;

(* ---- setup ---- *)
let rn7_gen_rule () =
  let (crun,xrun,r_thm,inv_thm) = !rn7_runfn in
  SPEC_ALL (MP (ISPECL [crun; xrun] RN7_CHUNK_GEN) (CONJ (PURE_REWRITE_RULE [GSYM rn_eng7] r_thm) inv_thm));;

let rn7_init_cut = ref (fun () -> ());;
(* p; arch_enc |- en_list (en_list (en_list Cexp_num)) ARCH = cval; start_enc |- en_list rn_eng7 STK = s0 *)
let rn7_init p arch_enc start_enc =
  let g0 = rn7_gen_rule () in
  let arch_tm = rand (lhs (concl arch_enc)) in
  let g1 = INST [mk_small_numeral p, `p:num`; arch_tm, `arch:((num list)list)list`] g0 in
  let sizes_th = rn7_sizes_thm p in
  let sizes_enc = TRANS (AP_TERM `en_list Cexp_num` sizes_th) (rn7_enc_conv (mk_comb (`en_list Cexp_num`, rand (concl sizes_th)))) in
  let g2 = MP g1 (rn7_le3 p) in
  let g3 = PURE_REWRITE_RULE [sizes_enc; arch_enc] g2 in
  let cov = mk_abs (`e:xgt7`, list_mk_comb (`covered`, [mk_comb (`garch`, arch_tm); mk_small_numeral p; `FST (e:xgt7)`])) in
  let stk = rand (lhs (concl start_enc)) and s0 = rand (concl start_enc) in
  let goal_eq = TRANS (SYM (AP_TERM (mk_comb (`cvall7`, cov)) start_enc)) (ISPECL [cov; stk] CVALL7_ENC) in
  let wf0 = EQ_MP (AP_TERM (mk_comb (`cvall7`, rn7_tt)) start_enc)
                  (EQ_MP (SYM (ISPECL [rn7_tt; stk] CVALL7_ENC)) (ISPEC stk RN7_ALL_T)) in
  rn7_p := p; rn7_covtm := cov; rn7_rule := g3; rn7_rules_d := []; rn7_cnt := `0`; rn7_k := 0;
  rn7_goal_eq := goal_eq;
  rn7_segs := [(s0, wf0, rn7_len s0, [INST [lhs (concl goal_eq), `a:bool`] RN7_TAUT_ID])];
  rn7_done := TRUTH;
  (!rn7_init_cut) ();
  print_endline ("RNINIT p=" ^ string_of_int p ^ " stack=" ^ string_of_int (rn7_len s0));;
(* a start stack above the limit is cut at once, as ref/rn7_machine does (rn7_split is defined below) *)

(* start from the seed *)
let rn7_init_seed p arch_enc =
  let seed_th = rn7_seed_thm p in
  let fsum0 = el p [0; 2058; 4819; 7120] in   (* start advice as in sp_final7.ml: empty table, weight of the seed's final face *)
  let stk = mk_list ([mk_pair (rand (concl seed_th), mk_pair (`[]:(num#num#(num)list)list`, mk_small_numeral fsum0))], `:xgt7`) in
  rn7_init p arch_enc (rn7_enc_conv (mk_comb (`en_list rn_eng7`, stk)));;

let rn7_rule_for d =
  try assoc d (!rn7_rules_d) with Failure _ ->
    let fuel_tm = rn7_mk_nlist (map (fun _ -> 0) (1 -- d)) in
    let fuel_enc = rn7_enc_conv (mk_comb (`en_list Cexp_num`, fuel_tm)) in
    let th = PURE_REWRITE_RULE [fuel_enc] (INST [fuel_tm, `fuel:num list`] (!rn7_rule)) in
    rn7_rules_d := (d, th) :: !rn7_rules_d; th;;

(* ---- cutting the top segment: its top m entries become a segment of their own ---- *)
(* generic form for m entries, built once per m with variables g1 .. gm, R, P (so that a cut costs one INST):
   |- cvall P (pairc g1 (.. (pairc gm R))) <=> cvall P (pairc g1 (.. (pairc gm (numc 0)))) /\ cvall P R *)
let rn7_split_thms = ref ([] : (int * (term list * thm)) list);;
let rn7_split_thm m =
  try assoc m (!rn7_split_thms) with Failure _ ->
    let gs = map (fun i -> let nm = "g" ^ string_of_int i in mk_var (nm, `:cval`)) (1 -- m) in
    let base = SPEC_ALL RN7_SPLIT_BASE and stepP = SPEC_ALL RN7_SPLIT_STEP in
    let pc = `Cexp_pair` in
    let (_, _, th) =
      itlist (fun g (a, b, th) ->
                (mk_comb (mk_comb (pc, g), a), mk_comb (mk_comb (pc, g), b),
                 MP (INST [g, `g:cval`; a, `A:cval`; b, `B:cval`] stepP) th))
             gs (`Cexp_num 0`, `R:cval`, base) in
    rn7_split_thms := (m, (gs, th)) :: !rn7_split_thms; (gs, th);;
let rn7_split m =
  let (seg, wf, n, ups) = hd (!rn7_segs) in
  if length ups <> 1 then failwith "rn7_split: the top frame is pending" else
  let (gvars, gen) = rn7_split_thm m in
  let rec take k t acc = if k = 0 then (t, rev acc) else take (k - 1) (rand t) (rand (rator t) :: acc) in
  let (rest, gts) = take m seg [] in
  let ins = (rest, `R:cval`) :: zip gts gvars in
  let eq_t = INST ((rn7_tt, `P:xgt7->bool`) :: ins) gen and eq_c = INST ((!rn7_covtm, `P:xgt7->bool`) :: ins) gen in
  let cj = EQ_MP eq_t wf in
  let conj = rand (concl eq_c) in
  let top = rand (lhand conj) in
  rn7_segs := (top, CONJUNCT1 cj, m, [INST [lhand conj, `a:bool`] RN7_TAUT_ID]) ::
             (rest, CONJUNCT2 cj, n - m, [eq_c; hd ups]) :: tl (!rn7_segs);;

rn7_init_cut := (fun () ->
  if !rn7_limit > 0 && length (!rn7_segs) > 0 then
    (let (_,_,j,_) = hd (!rn7_segs) in if j > !rn7_limit then rn7_split (!rn7_m) else ())
  else ());;

(* ---- one chunk: 2^d steps of the machine on the top segment with the given hints ---- *)
(* sub-archive mode (proof/rn7_sub.ml): rn7_sub_prepare d hints = (rule with the chunk's sub-archive, |- en_arch SUB =
   <cval>, the hints with indices into SUB); off by default *)
let rn7_submode = ref false;;
let rn7_sub_prepare = ref (fun (d:int) (hints:(int * int list) list) -> (TRUTH, TRUTH, hints));;
let rn7_hleft = ref 0;;    (* hints that came back from the last call *)
let rn7_chunk d hints0 =
  print_endline "RNT s";
  let (rule_d, arch_eqs, hints) =
    if !rn7_submode then (let (r, e, h) = (!rn7_sub_prepare) d hints0 in (r, [e], h)) else (rn7_rule_for d, [], hints0) in
  let (w, wf, n, ups) = hd (!rn7_segs) in
  let nsegs = length (!rn7_segs) in
  let up = (if length ups = 1 then hd ups else failwith "rn7_chunk: the top frame is pending") in
  let hs_tm = mk_list (map (fun (k,ph) -> mk_pair (mk_small_numeral k, rn7_mk_nlist ph)) hints, `:num#(num)list`) in
  let hs_enc = rn7_enc_conv (mk_comb (`en_list (en_prod Cexp_num (en_list Cexp_num))`, hs_tm)) in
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

(* ---- decoding a cval stack into a typed term (only for statements; the chain never needs it) ---- *)
let rn7_is_pair tm = is_comb tm && is_comb (rator tm);;
let rn7_dec_list f ty tm =
  let rec els t = if rn7_is_pair t then f (rand (rator t)) :: els (rand t) else [] in
  mk_list (els tm, ty);;
let rn7_dec_num tm = rand tm;;
let rn7_dec_bool tm = if aconv tm `Cexp_num 1` then `T` else `F`;;
let rn7_dec_face tm = mk_pair (rn7_dec_list rn7_dec_num `:num` (rand (rator tm)), rn7_dec_bool (rand tm));;
let rn7_dec_faces = rn7_dec_list rn7_dec_face `:num list#bool`;;
let rn7_dec_graph tm =
  let fs = rand (rator tm) and r1 = rand tm in
  let n = rand (rator r1) and r2 = rand r1 in
  mk_pair (rn7_dec_faces fs, mk_pair (rn7_dec_num n,
    mk_pair (rn7_dec_list rn7_dec_faces `:(num list#bool)list` (rand (rator r2)), rn7_dec_list rn7_dec_num `:num` (rand r2))));;
let rn7_dec_tabent tm =
  let r = rand tm in
  mk_pair (rn7_dec_num (rand (rator tm)), mk_pair (rn7_dec_num (rand (rator r)), rn7_dec_list rn7_dec_num `:num` (rand r)));;
let rn7_dec_entry tm =
  let r = rand tm in
  mk_pair (rn7_dec_graph (rand (rator tm)),
           mk_pair (rn7_dec_list rn7_dec_tabent `:num#num#(num)list` (rand (rator r)), rn7_dec_num (rand r)));;
let rn7_dec_stack = rn7_dec_list rn7_dec_entry `:xgt7`;;

(* ---- results ---- *)
(* the run is finished (no segment left): |- ALL COV STK for the start stack STK *)
let rn7_final () =
  if length (!rn7_segs) > 0 then failwith "rn7_final: the stack is not empty" else
  let th = EQ_MP (!rn7_goal_eq) (!rn7_done) in
  if length (hyp th) > 0 then failwith "rn7_final: hypotheses left" else th;;
(* a run cut at a frontier: |- ALL COV seg_1 ==> ... ==> ALL COV seg_r ==> ALL COV STK  (segments decoded, top first) *)
let rn7_partial () =
  let cov = !rn7_covtm in
  let leaf seg =
    let stk = rn7_dec_stack seg in
    let enc = rn7_enc_conv (mk_comb (`en_list rn_eng7`, stk)) in
    let e2 = TRANS (SYM (AP_TERM (mk_comb (`cvall7`, cov)) enc)) (ISPECL [cov; stk] CVALL7_ENC) in
    EQ_MP (SYM e2) (ASSUME (rand (concl e2))) in
  let rec go frames cur =
    match frames with
    | [] -> cur
    | (seg, _, _, ups) :: more ->
        let eq = hd ups and up_old = hd (tl ups) in
        go more (MP up_old (EQ_MP (SYM eq) (CONJ cur (leaf seg)))) in
  match !rn7_segs with
  | [] -> failwith "rn7_partial: the run is finished, use rn7_final"
  | (seg, _, _, ups) :: more ->
      let a1 = leaf seg in
      let th = EQ_MP (!rn7_goal_eq) (go more (MP (hd ups) a1)) in
      itlist DISCH (hyp a1 @ filter (fun h -> not (aconv h (hd (hyp a1)))) (hyp th)) th;;
(* for the seed runs: |- covered (garch ARCH) p (Seed p) from |- ALL COV [tuple] *)
let rn7_seed_form th = PURE_ONCE_REWRITE_RULE [GSYM (rn7_seed_thm (!rn7_p))] (REWRITE_RULE [ALL; FST] th);;

(* the partial theorem of a seed run: ALL COV seg_1 ==> ... ==> ALL COV seg_r ==> covered (garch ARCH) p (Seed p) *)
let rn7_partial_seed () =
  let th = rn7_partial () in
  let ants = fst (splitlist dest_imp (concl th)) in
  itlist DISCH ants (rn7_seed_form (funpow (length ants) UNDISCH th));;

(* the antecedents ALL COV seg_1, ..., ALL COV seg_r of a partial theorem merged into ONE: ALL COV <whole stack>,
   the whole stack as one list literal (top first).  A session that runs a later slice of the run starts from this
   stack (dumped by ref/rn7_machine P stack N), so the slices' theorems chain by transitivity. *)
let rec rn7_append_conv tm =
  (GEN_REWRITE_CONV I [CONJUNCT1 APPEND] ORELSEC (GEN_REWRITE_CONV I [CONJUNCT2 APPEND] THENC RAND_CONV rn7_append_conv)) tm;;
let rn7_partial_whole th =
  let ants = fst (splitlist dest_imp (concl th)) in
  if length ants <= 1 then th else
  let cov = !rn7_covtm in
  let allc = mk_comb (`ALL:(xgt7->bool)->(xgt7)list->bool`, cov) in
  let rec build ls =
    match ls with
    | [] -> failwith "rn7_partial_whole"
    | [l] -> REFL (mk_comb (allc, l))
    | l :: more ->
        let rest_eq = build more in
        let lrest = rand (lhs (concl rest_eq)) in
        let app_eq = rn7_append_conv (mk_comb (mk_comb (`APPEND:(xgt7)list->(xgt7)list->(xgt7)list`, l), lrest)) in
        let e2 = TRANS (SYM (AP_TERM allc app_eq)) (ISPECL [cov; l; lrest] ALL_APPEND) in
        TRANS e2 (AP_TERM (mk_comb (`(/\)`, mk_comb (allc, l))) rest_eq) in
  let weq = build (map rand ants) in
  let a = EQ_MP weq (ASSUME (lhs (concl weq))) in
  DISCH (lhs (concl weq)) (rev_itlist (fun c t -> MP t c) (CONJUNCTS a) th);;

(* ---- protocol without a reference table (bin/rn7_run.py) ----
   The driver passes MORE hints than a chunk can use; the unused ones come back in h' (the chunk theorem holds for any
   hint list), so the number consumed is given - left.  rn7_hpos = hints consumed so far, kept in the session so that
   a restored checkpoint knows where it is.  A chunk that stops with ok = 0 changes nothing (rn7_chunk fails before it
   assigns): with no hint left the driver repeats it with more hints. *)
let rn7_hpos = ref 0;;
let rn7_state () =
  let total = itlist (fun (_,_,j,_) a -> j + a) (!rn7_segs) 0 in
  print_endline ("RN7STATE p=" ^ string_of_int (!rn7_p) ^ " k=" ^ string_of_int (!rn7_k) ^ " hpos=" ^ string_of_int (!rn7_hpos) ^
                 " pops=" ^ rn7_numstr (!rn7_cnt) ^ " stack=" ^ string_of_int total ^
                 " segs=" ^ string_of_int (length (!rn7_segs)));;
let rn7_step d hints =
  let given = length hints in
  rn7_chunk d hints;
  rn7_hpos := !rn7_hpos + (given - !rn7_hleft);
  rn7_state ();;
let rn7_start p arch_enc limit m =
  rn7_limit := limit; rn7_m := m; rn7_hpos := 0; rn7_hleft := 0;
  rn7_init_seed p arch_enc;
  rn7_state ();;
(* the finished seed run: |- covered (garch ARCH) p (Seed p), kept in rn7_result *)
let rn7_result = ref TRUTH;;
let rn7_finish () =
  let th = rn7_seed_form (rn7_final ()) in
  rn7_result := th;
  print_endline ("RN7RESULT hyps=" ^ string_of_int (length (hyp th)) ^ " axioms=" ^ string_of_int (length (axioms())) ^
                 " hpos=" ^ string_of_int (!rn7_hpos) ^ " pops=" ^ rn7_numstr (!rn7_cnt) ^ " |- " ^ string_of_term (concl th));;

print_endline "RN7_DRIVER_LOADED";;
