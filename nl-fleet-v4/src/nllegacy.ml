(* ========================================================================== *)
(* nllegacy: fallback for records the lean checker does not cover             *)
(* (dimension other than 6, acs/asn/matan, ...): Solovyev's formal verifier,  *)
(* the disjunctive route of M_verifier_main.verify_disj_ineq0 with the        *)
(* production precision (pp = 6), driven from the record pieces of nlsrc      *)
(* (the stock exprs_to_vector_fun needs polymorphic compare, absent here).    *)
(* ========================================================================== *)

module Nl_legacy_params = struct
  open M_verifier_main;;
  let params =
    ref {allow_derivatives = false; convex_flag = false;
         mono_pass_flag = false; raw_intervals0 = true;
         raw_intervals1 = true; adaptive_precision = true;
         eps = 1e-10; eps_width = 1e-12; test_certificate = false};;
end;;

module Nl_legacy_search = struct
  open Informal_search;;
  let options pp =
    {raw_intervals0 = true; max_width = 1e-10; max_depth = 200;
     mono_depth = 0; pp = pp};;
end;;

module Nl_legacy_inf = struct
  open Informal_verifier;;
  let f value = value.f;;
  let taylor value = value.taylor;;
end;;

let nl_legacy_thm record =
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
  let expanded_general =
    M_verifier_main.normalize_disj_result true
      functions record.nl_variable_vector record.nl_standard
      domain_subset pass in
  let theorem = SPEC_ALL expanded_general in
  let expanded = MP (TAUT (mk_imp (concl theorem,record.nl_converted))) theorem in
  let case_theorem = REWRITE_RULE [GSYM record.nl_expansion] expanded in
  let final =
    (SPEC_ALL o REWRITE_RULE [GSYM record.nl_reconstruction]) case_theorem in
  if hyp final <> [] || not (aconv (concl final) record.nl_target) then
    failwith "nl_legacy_thm: final theorem does not match the target"
  else final;;

let nl_job_legacy label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record = nl_record src index in
    let axioms_before = length (axioms ()) in
    let final = nl_legacy_thm record in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes route=legacy" ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)))
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg);;

print_endline "NLLEGACY_LOADED";;
