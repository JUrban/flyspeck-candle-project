(* ========================================================================== *)
(* ks_keep.ml: ONE SESSION FOR ALL OF FLYSPECK, the nonlinear part.           *)
(* Loaded after the NL sources (src/LOAD_ORDER and src/nlsharp1..4.ml).       *)
(*                                                                            *)
(* The job functions below are those of v4f.ml, nllegacy.ml, nllegacy2.ml,    *)
(* nlarc.ml and nlsharp4.ml with ONE change: the final theorem of a record is *)
(* KEPT in the session (ks_thms), after a check against the term that the     *)
(* last build action (nonlinear/mk_all_ineq.hl, through                       *)
(* Break_case_exec.candle_nonlinear_import_leaf) will ask for:                *)
(*   no hypotheses, and aconv to case INDEX of                                *)
(*   Break_case_exec.mk_case_list (goal after the preparation tactic of the   *)
(*   SOURCE) (Break_case_exec.get_iarg SOURCE).                               *)
(* ks_provider is the function to put into                                    *)
(* Break_case_exec.candle_nonlinear_reflected_leaf_provider: it never returns *)
(* None, so the legacy import (axiom `deserialization`) cannot happen.        *)
(* No axiom, no definition, no new constant.                                  *)
(* ========================================================================== *)

let ks_thms = ref ([] : ((string * int) * thm) list);;
let ks_cur_sid = ref "";;
let ks_cur_cases = ref ([] : term list);;

(* the case terms of a source as Break_case_exec.prove_serialized_idv makes them *)
let ks_mkall_cases sid =
  let _,preparation,needs_delta = Break_case_exec.get_case sid in
  let prepared = Break_case_exec.run_generic preparation needs_delta sid in
  Break_case_exec.mk_case_list prepared (Break_case_exec.get_iarg sid);;

(* ks_check_sources = true: the preparation tactic is run a second time, exactly as prove_serialized_idv runs it
   (without Break_case_exec.check_tac, which is ALL_TAC after a test of the constant names), and the two case
   lists are compared.  false: the case list of nl_prepare_source is taken (the same computation, run once).
   The comparison is made for every source in a side session (onesess/check_sources.ml), not in the main one. *)
let ks_check_sources = ref false;;

let ks_job_source sid =
  nl_job_source sid;
  (try
     let src = snd (hd !nl_cur_source) in
     if src.nl_source_id <> sid then failwith "the source is not prepared" else
     let cases = if !ks_check_sources then ks_mkall_cases sid else src.nl_cases in
     let same =
       length cases = length src.nl_cases && forall2 aconv cases src.nl_cases in
     ks_cur_sid := sid;
     ks_cur_cases := cases;
     print_endline
       ("KSSOURCE " ^ (if same then "same" else "DIFFERENT") ^
        " checked=" ^ (if !ks_check_sources then "yes" else "no") ^
        " cases=" ^ string_of_int (length cases) ^ " " ^ sid)
   with Failure msg ->
     (ks_cur_sid := ""; ks_cur_cases := [];
      print_endline ("KSSOURCE FAIL " ^ sid ^ " :: " ^ msg)));;

let ks_keep source index final =
  if hyp final <> [] then failwith "ks_keep: the theorem has hypotheses" else
  if source <> !ks_cur_sid then failwith "ks_keep: not the current source" else
  if index < 0 || index >= length !ks_cur_cases then
    failwith "ks_keep: no such case" else
  if not (aconv (concl final) (List.nth !ks_cur_cases index)) then
    failwith "ks_keep: not the term of the last build action" else
  if exists (fun (key,_) -> key = (source,index)) !ks_thms then ()
  else ks_thms := ((source,index),final) :: !ks_thms;;

let ks_kept () = string_of_int (length !ks_thms);;

let ks_find_index target =
  let rec go k = function
    | [] -> failwith "ks_find_index: the target is not a case of the current source"
    | tm :: rest -> if aconv tm target then k else go (k + 1) rest in
  go 0 !ks_cur_cases;;

(* ---- v4f.ml ----------------------------------------------------------------- *)

let nl_job_prove label tokens =
  try
    let p = List.assoc label !nl_prepared_tbl in
    let record = p.nl_prep_record in
    let axioms_before = length (axioms ()) in
    let calls_before = !nl_compute_calls in
    let pass = nl_pass_thm5 p.nl_prep_progs p.nl_prep_cell tokens in
    let pads = try List.assoc label !nl_pads_tbl with Not_found -> [] in
    let final = nl_final_thm_pad record p.nl_prep_cell pass pads in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    let _ = ks_keep record.nl_rec_source record.nl_rec_index final in
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes route=v4" ^
       " tokens=" ^ string_of_int (length tokens) ^
       " calls=" ^ string_of_int (!nl_compute_calls - calls_before) ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)) ^
       " kept=" ^ ks_kept ())
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: not prepared");;

let nl_job_prove_buf label =
  let tokens = itlist (fun piece acc -> piece @ acc) (rev !nl_tok_buf) [] in
  nl_tok_buf := [];
  nl_job_prove label tokens;;

(* ---- nllegacy.ml, nllegacy2.ml ------------------------------------------------ *)

let nl_job_legacy label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record = nl_record src index in
    let axioms_before = length (axioms ()) in
    let final = nl_legacy_thm record in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    let _ = ks_keep record.nl_rec_source index final in
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes route=legacy" ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)) ^
       " kept=" ^ ks_kept ())
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: Not_found");;

let nl_job_legacy2 label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record = nl_record src index in
    let axioms_before = length (axioms ()) in
    let final = nl_legacy_thm2 record in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    let _ = ks_keep record.nl_rec_source index final in
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes route=legacy" ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)) ^
       " kept=" ^ ks_kept ())
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: Not_found");;

(* ---- nlarc.ml ------------------------------------------------------------------ *)

let nl_arc_prove label main_tokens side_tokens =
  try
    let prep = List.assoc label !nl_arc_tbl in
    let record = prep.nl_arc_record in
    let axioms_before = length (axioms ()) in
    let pass = nl_arc_pass prep main_tokens side_tokens in
    let final =
      nl_final_thm_pad record prep.nl_arc_cell pass prep.nl_arc_pads in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    let _ = ks_keep record.nl_rec_source record.nl_rec_index final in
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes route=v4arc" ^
       " tokens=" ^ string_of_int (length main_tokens) ^
       " sides=" ^ string_of_int (length side_tokens) ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)) ^
       " kept=" ^ ks_kept ())
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: not prepared");;

(* ---- nlsharp4.ml ---------------------------------------------------------------- *)

let nl_sharp_finish g =
  try
    let target = List.assoc g !nl_sharp_targets in
    let plan = List.assoc g nl_sharp_plans in
    let axioms_before = length (axioms ()) in
    let labels = map (nl_sharp_label g) (0 -- length plan.nl_sp_others) in
    let ths = map (fun l -> List.assoc l !nl_thm_tbl) labels in
    let final =
      if plan.nl_sp_others = [] then hd ths
      else nl_sharp_combine target ths plan.nl_sp_splits in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    if hyp final <> [] || not (aconv (concl final) target) then
      failwith "the final theorem does not match the target" else
    let _ = ks_keep !ks_cur_sid (ks_find_index target) final in
    print_endline
      ("NLPROVED g" ^ g ^ " hyps=0 target=yes route=v4sharp pieces=" ^
       string_of_int (length ths) ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)) ^
       " kept=" ^ ks_kept ())
  with Failure msg -> print_endline ("NLPROVE_FAIL g" ^ g ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL g" ^ g ^ " :: a piece is missing");;

(* ---- what the session holds ------------------------------------------------------ *)

(* one line per kept theorem: KSKEPT <index> <source> ; then KSLIST_END <count> axioms=<n> *)
let ks_list () =
  do_list (fun ((source,index),_) ->
             print_endline ("KSKEPT " ^ string_of_int index ^ " " ^ source))
          (rev !ks_thms);
  print_endline ("KSLIST_END " ^ ks_kept () ^ " axioms=" ^
                 string_of_int (length (axioms ())));;

(* the provider for the last build action: a kept theorem or a failure, never None *)
let ks_provider_calls = ref 0;;
let ks_provider (source:string) (index:int) (tm:term) =
  let th =
    try List.assoc (source,index) !ks_thms
    with Not_found ->
      failwith ("ks_provider: no theorem for " ^ source ^ " " ^ string_of_int index) in
  if hyp th <> [] || not (aconv (concl th) tm) then
    failwith ("ks_provider: wrong theorem for " ^ source ^ " " ^ string_of_int index)
  else (ks_provider_calls := !ks_provider_calls + 1; Some th);;

print_endline ("KS_KEEP_LOADED axioms=" ^ string_of_int (length (axioms ())));;
