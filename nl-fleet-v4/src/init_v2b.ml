(* ========================================================================== *)
(* nlnorm: M_verifier_main.normalize_disj_result without its REAL_ARITH call. *)
(* The stock function proves  (f1 v < 0 \/ ...) ==> (e1 < 0 \/ ...)  with     *)
(* REAL_ARITH, which normalizes the full polynomial bodies (100-200 s per     *)
(* record on three-function sources); the two sides are alpha-equal in the    *)
(* production flow, so the implication is  p ==> p.  Falls back to TAUT and   *)
(* then to REAL_ARITH when they differ.                                       *)
(* ========================================================================== *)

let nl_norm_fallbacks = ref 0;;

let nl_normalize_disj_result norm_flag fun_tms v1 imp_th1 domain_sub_th pass_thm =
  let fs,dom = M_verifier.dest_m_cell_pass (concl pass_thm) in
  let fs2 = mk_list (fun_tms,type_of (hd fun_tms)) in
  let append_th0 =
    MATCH_MP (ISPECL [fs;fs2;dom] M_verifier.M_CELL_LIST_PASS_APPEND) pass_thm in
  let append_th1 = REWRITE_RULE[APPEND] append_th0 in
  let th0 = REWRITE_RULE[M_verifier.m_cell_list_pass; ITLIST] append_th1 in
  let n = (M_taylor.get_dim o fst o dest_forall o concl) th0 in
  let th1 = SPEC v1 th0 in
  let comp_thms =
    (let arr = Array.get M_taylor.comp_thms_array n in
     end_itlist CONJ (map (Array.get arr) (0 -- (Array.length arr - 1)))) in
  let th2 = REWRITE_RULE[comp_thms] th1 in
  let r_tm0 = (rand o concl) th2 in
  let r_tm1 = (lhand o concl) imp_th1 in
  let imp_th =
    if aconv r_tm0 r_tm1 then DISCH r_tm0 (ASSUME r_tm0)
    else
      (nl_norm_fallbacks := !nl_norm_fallbacks + 1;
       try TAUT (mk_imp (r_tm0,r_tm1))
       with Failure _ -> REAL_ARITH (mk_imp (r_tm0,r_tm1))) in
  let th3 = MP imp_th (UNDISCH_ALL th2) in
  let th4 = MP imp_th1 th3 in
  let dom_th =
    (UNDISCH_ALL o SPEC v1 o REWRITE_RULE[SUBSET]) domain_sub_th in
  let th5 = (DISCH_ALL o Misc_functions.MY_PROVE_HYP dom_th) th4 in
  let th6 =
    REWRITE_RULE[IN_INTERVAL; Array.get M_taylor.dimindex_array n;
                 M_taylor.gen_in_interval n; comp_thms] th5 in
  if norm_flag then GEN_ALL th6 else th5;;

(* nl_final_thm with the fast normalization (rebinds the name) *)
let nl_final_thm record cell pass =
  let expanded_general =
    nl_normalize_disj_result true
      record.nl_functions record.nl_variable_vector record.nl_standard
      cell.nl_cell_subset pass in
  let theorem = SPEC_ALL expanded_general in
  let bridge = TAUT (mk_imp (concl theorem,record.nl_converted)) in
  let expanded = MP bridge theorem in
  let case_theorem = REWRITE_RULE [GSYM record.nl_expansion] expanded in
  let final =
    (SPEC_ALL o REWRITE_RULE [GSYM record.nl_reconstruction]) case_theorem in
  if hyp final <> [] || not (aconv (concl final) record.nl_target) then
    failwith "nl_final_thm: final theorem does not match the target"
  else final;;

print_endline "NLNORM_LOADED";;

(* nl_job_prove again, so that it uses the nl_final_thm above *)
let nl_job_prove label tokens =
  try
    let p = List.assoc label !nl_prepared_tbl in
    let axioms_before = length (axioms ()) in
    let calls_before = !nl_compute_calls in
    let pass = nl_pass_thm3 p.nl_prep_progs p.nl_prep_cell tokens in
    let final = nl_final_thm p.nl_prep_record p.nl_prep_cell pass in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes route=v2" ^
       " tokens=" ^ string_of_int (length tokens) ^
       " calls=" ^ string_of_int (!nl_compute_calls - calls_before) ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)))
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: not prepared");;



print_endline "INIT_V2B_LOADED";;
