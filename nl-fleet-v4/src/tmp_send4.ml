(* ========================================================================== *)
(* nllegacy2: the legacy route with the fast normalization (nlnorm.ml).       *)
(* Used for the two records with sin / cos (8832, 7534), which the reflected  *)
(* checker has no instructions for.                                           *)
(* ========================================================================== *)

let nl_legacy_finish record domain_subset pass =
  let expanded_general =
    nl_normalize_disj_result true
      record.nl_functions record.nl_variable_vector record.nl_standard
      domain_subset pass in
  let theorem = SPEC_ALL expanded_general in
  let expanded = MP (TAUT (mk_imp (concl theorem,record.nl_converted))) theorem in
  let case_theorem = REWRITE_RULE [GSYM record.nl_expansion] expanded in
  let final =
    (SPEC_ALL o REWRITE_RULE [GSYM record.nl_reconstruction]) case_theorem in
  if hyp final <> [] || not (aconv (concl final) record.nl_target) then
    failwith "nl_legacy_finish: final theorem does not match the target"
  else final;;

let nl_legacy_thm2 record =
  let pp = 6 in
  let functions = record.nl_functions in
  let xx = record.nl_xx and zz = record.nl_zz in
  let domain_subset,(xx1,zz1) = M_verifier_main.mk_float_domain pp (xx,zz) in
  let n = length (dest_list xx) in
  let xx2 = Informal_taylor.convert_to_float_list pp true xx
  and zz2 = Informal_taylor.convert_to_float_list pp false zz in
  let eval_fs,tis =
    unzip (map (M_verifier_main.mk_verification_functions
                  Nl_legacy_params.params pp) functions) in
  let fs_inf = map (fun f -> Nl_legacy_inf.f f,Nl_legacy_inf.taylor f) tis in
  let dom_inf = Informal_taylor.mk_m_center_domain pp xx2 zz2 in
  let certificate =
    Informal_search.construct_certificate (Nl_legacy_search.options pp)
      dom_inf fs_inf in
  let c1p,_ = Informal_verifier.m_verify_raw0 pp 1 pp tis certificate xx2 zz2 in
  let pass = M_verifier.m_p_verify_disj_raw0 n pp eval_fs c1p xx1 zz1 in
  nl_legacy_finish record domain_subset pass;;

let nl_legacy_report label final axioms_before =
  if length (axioms ()) <> axioms_before then failwith "axiom growth" else
  print_endline
    ("NLPROVED " ^ label ^
     " hyps=" ^ string_of_int (length (hyp final)) ^
     " target=yes route=legacy" ^
     " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)));;

let nl_job_legacy2 label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record = nl_record src index in
    let axioms_before = length (axioms ()) in
    let final = nl_legacy_thm2 record in
    nl_legacy_report label final axioms_before
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: Not_found");;

print_endline "NLLEGACY2_LOADED";;
let t25_axioms = length (axioms ());;
let t25_final = nl_legacy_finish t24_record t24_domain_subset t24_pass;;
nl_legacy_report "g8832" t25_final t25_axioms;;
