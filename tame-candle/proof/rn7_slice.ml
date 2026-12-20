(* rn7_slice.ml: PARALLEL PARTS of a chunked run (rn7_driver.ml), made from ONE checkpoint of the run.
   Load after rn7_driver.ml (and rn7_opt.ml if the run uses it).  Safe for a session that holds a run: only new
   functions and refs.  No axioms, no definitions.

   The session of a run holds its stack as frames (rn7_segs).  The machine works the stack top-down and never looks
   below the entry it works on, so consecutive entries can be run on their own:

     rn7_make_link [[n11; n12; ..]; [n21; ..]; ..]
        cuts frame i (top first) into consecutive parts of n_i1, n_i2, .. entries (their sum must be the frame's
        size) and proves THE LINK, kept in rn7_link:
            |- E part_1 ==> E part_2 ==> ... ==> E part_K ==> GOAL
        E s = cvall7 (\e. covered (garch ARCH) p (FST e)) s for the cval list literal s of the part;
        GOAL = covered (garch ARCH) p (Seed p) in the session of a seed run, E <its own part> in a part session
        (a part can be cut again from one of its own checkpoints).  The parts (literal, wf theorem, size) are kept in
        rn7_parts.  A checkpoint taken now is the LINK CHECKPOINT: every part session is a clone of it.
     rn7_part_start NAME j pops hpos
        (in a clone of the link checkpoint) makes part j (1 = top) the stack of this session: one frame with the
        identity as its up theorem, so that the finished run leaves |- E part_j in rn7_done.  pops and hpos are the
        pop counter and the hint position that the whole run has when it reaches the part (from the C reference,
        ref/sp_front7): the part session then counts in the whole run's numbers, and its end can be compared with
        the reference.  The hints are DATA: a wrong position makes a chunk fail, never a wrong theorem.
     rn7_part_finish ()
        the result of a finished part, kept in rn7_part_result:  |- E part_j  (no hypotheses), and the check that
        its statement is antecedent j of the link that this session holds.
   The parts' theorems live in K sessions and the link in all of them: the statement of the whole run follows from
   them by modus ponens (K steps), across sessions - as for the sequential run cut into time slices (RUNS.md 7). *)

let rn7_parts = ref ([] : (term * thm * int) list);;
let rn7_link = ref TRUTH;;
let rn7_part_name = ref "";;          (* "" : the session holds a seed run *)
let rn7_part_j = ref 0;;
let rn7_part_goal = ref `T`;;
let rn7_part_result = ref TRUTH;;

let rn7_E seg = mk_comb (mk_comb (`cvall7`, !rn7_covtm), seg);;

(* a number that depends on every leaf and on the shape of a cval literal (to compare literals across sessions) *)
let rec rn7_hash_go tm acc =
  if is_comb tm && is_comb (rator tm)
  then rn7_hash_go (rand tm) (rn7_hash_go (rand (rator tm)) ((acc * 31 + 7) mod 1000000007))
  else (let n = rand tm in
        let v = if is_comb n then rn7_bits (rand n) else 0 in
        (acc * 131 + 1 + v) mod 1000000007);;
let rn7_hash tm = rn7_hash_go tm 17;;

(* seg (with wf : |- cvall7 (\e. T) seg) cut into consecutive pieces of the given sizes:
   ([(piece, wf, n)], |- E seg <=> E piece_1 /\ (E piece_2 /\ ..)) ; the last piece is the rest of seg itself *)
let rec rn7_cut_pieces seg wf sizes =
  match sizes with
  | [] -> failwith "rn7_cut_pieces: no sizes"
  | [n1] -> if rn7_len seg <> n1 then failwith "rn7_cut_pieces: the sizes do not add up" else
            ([(seg, wf, n1)], REFL (rn7_E seg))
  | n1 :: rest ->
      if n1 < 1 then failwith "rn7_cut_pieces: empty piece" else
      let (gvars, gen) = rn7_split_thm n1 in
      let rec take k t acc = if k = 0 then (t, rev acc) else take (k - 1) (rand t) (rand (rator t) :: acc) in
      let (restcv, gts) = take n1 seg [] in
      let ins = (restcv, `R:cval`) :: zip gts gvars in
      let eq_t = INST ((rn7_tt, `P:xgt7->bool`) :: ins) gen and eq_c = INST ((!rn7_covtm, `P:xgt7->bool`) :: ins) gen in
      let cj = EQ_MP eq_t wf in
      let top = rand (lhand (rand (concl eq_c))) in
      let (ps, eq_rest) = rn7_cut_pieces restcv (CONJUNCT2 cj) rest in
      ((top, CONJUNCT1 cj, n1) :: ps, TRANS eq_c (AP_TERM (mk_comb (`(/\)`, rn7_E top)) eq_rest));;

let rn7_make_link sizes =
  let frames = !rn7_segs in
  if length frames = 0 then failwith "rn7_make_link: the run is finished" else
  if length sizes <> length frames then failwith "rn7_make_link: one list of sizes per frame" else
  let cuts = map2 (fun (seg, wf, n, _) szs -> rn7_cut_pieces seg wf szs) frames sizes in
  let hyp_of (ps, eq) = EQ_MP (SYM eq) (end_itlist CONJ (map (fun (cv, _, _) -> ASSUME (rn7_E cv)) ps)) in
  let rec go frs cs cur =
    match (frs, cs) with
    | ([], []) -> cur
    | ((_, _, _, ups) :: more, c :: cs') ->
        if length ups <> 2 then failwith "rn7_make_link: a lower frame is not pending" else
        let eq = hd ups and up_old = hd (tl ups) in
        go more cs' (MP up_old (EQ_MP (SYM eq) (CONJ cur (hyp_of c))))
    | _ -> failwith "rn7_make_link" in
  let (_, _, _, ups1) = hd frames in
  if length ups1 <> 1 then failwith "rn7_make_link: the top frame is pending" else
  let th0 = go (tl frames) (tl cuts) (MP (hd ups1) (hyp_of (hd cuts))) in
  let th1 =
    if !rn7_part_name = "" then
      (* the seed run: E s0 ==> covered (garch ARCH) p (Seed p), proved without the big hypotheses *)
      (let e0 = lhs (concl (!rn7_goal_eq)) in
       MP (DISCH e0 (rn7_seed_form (EQ_MP (!rn7_goal_eq) (ASSUME e0)))) th0)
    else th0 in
  let parts = itlist (fun (ps, _) a -> ps @ a) cuts [] in
  let th2 = itlist (fun (cv, _, _) th -> DISCH (rn7_E cv) th) parts th1 in
  let (ants, goal) = splitlist dest_imp (concl th2) in
  if length (hyp th2) <> 0 || length ants <> length parts ||
     not (forall2 (fun a (cv, _, _) -> aconv a (rn7_E cv)) ants parts)
  then failwith "rn7_make_link: the link has not the expected form" else
  (rn7_parts := parts; rn7_link := th2;
   let total = itlist (fun (_, _, n) a -> n + a) parts 0 in
   print_endline ("RN7LINK parts=" ^ string_of_int (length parts) ^ " entries=" ^ string_of_int total ^
                  " hyps=0 axioms=" ^ string_of_int (length (axioms())) ^ " pops=" ^ rn7_numstr (!rn7_cnt) ^
                  " hpos=" ^ string_of_int (!rn7_hpos) ^ " from=" ^ (if !rn7_part_name = "" then "seed" else !rn7_part_name) ^
                  " goal=" ^ (if !rn7_part_name = "" then string_of_term goal else "E <part " ^ !rn7_part_name ^ ">"));
   let rec pr j ps =
     match ps with
     | [] -> ()
     | (cv, _, n) :: more ->
         print_endline ("RN7LINKPART j=" ^ string_of_int j ^ " entries=" ^ string_of_int n ^
                        " hash=" ^ string_of_int (rn7_hash cv));
         pr (j + 1) more in
   pr 1 parts);;

(* the sizes of the frames, top first (for the plan of the parts) *)
let rn7_frames () =
  print_endline ("RN7FRAMES pops=" ^ rn7_numstr (!rn7_cnt) ^ " hpos=" ^ string_of_int (!rn7_hpos) ^ " sizes=" ^
                 itlist (fun (_, _, n, _) a -> string_of_int n ^ (if a = "" then "" else "," ^ a)) (!rn7_segs) "");;

let rn7_part_state () =
  print_endline ("RN7PARTSTATE name=" ^ (if !rn7_part_name = "" then "-" else !rn7_part_name) ^
                 " j=" ^ string_of_int (!rn7_part_j) ^ " parts=" ^ string_of_int (length (!rn7_parts)));;

let rn7_part_start name j pops hpos =
  if j < 1 || j > length (!rn7_parts) then failwith "rn7_part_start: no such part" else
  let (cv, wf, n) = el (j - 1) (!rn7_parts) in
  let e = rn7_E cv in
  let ants = fst (splitlist dest_imp (concl (!rn7_link))) in
  if not (aconv (el (j - 1) ants) e) then failwith "rn7_part_start: the part is not antecedent j of the link" else
  (rn7_segs := [(cv, wf, n, [INST [e, `a:bool`] RN7_TAUT_ID])];
   rn7_done := TRUTH; rn7_part_name := name; rn7_part_j := j; rn7_part_goal := e;
   rn7_cnt := mk_small_numeral pops; rn7_hpos := hpos; rn7_hleft := 0; rn7_k := 0;
   (!rn7_init_cut) ();
   print_endline ("RN7PARTSTART name=" ^ name ^ " j=" ^ string_of_int j ^ " entries=" ^ string_of_int n ^
                  " hash=" ^ string_of_int (rn7_hash cv));
   rn7_part_state ();
   rn7_state ());;

let rn7_part_finish () =
  if length (!rn7_segs) > 0 then failwith "rn7_part_finish: the stack is not empty" else
  if !rn7_part_name = "" then failwith "rn7_part_finish: not a part session" else
  let th = !rn7_done in
  let j = !rn7_part_j in
  let ants = fst (splitlist dest_imp (concl (!rn7_link))) in
  let ok = length (hyp th) = 0 && aconv (concl th) (!rn7_part_goal) && aconv (concl th) (el (j - 1) ants) in
  (rn7_part_result := th;
   print_endline ("RN7PART name=" ^ !rn7_part_name ^ " j=" ^ string_of_int j ^ " of=" ^ string_of_int (length ants) ^
                  " proved=" ^ (if ok then "1" else "0") ^ " hyps=" ^ string_of_int (length (hyp th)) ^
                  " axioms=" ^ string_of_int (length (axioms())) ^ " hpos=" ^ string_of_int (!rn7_hpos) ^
                  " pops=" ^ rn7_numstr (!rn7_cnt) ^ " hash=" ^ string_of_int (rn7_hash (rand (concl th))) ^
                  " |- cvall7 (\\e. covered (garch ARCH) " ^ string_of_int (!rn7_p) ^ " (FST e)) <part " ^
                  string_of_int j ^ " of the link>"));;

print_endline ("RN7_SLICE_LOADED axioms=" ^ string_of_int (length (axioms())));;
