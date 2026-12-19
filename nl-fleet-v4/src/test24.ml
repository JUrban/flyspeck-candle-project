nl_job_source "prep-6096597438 b";;
let t24_t0 = ref (Unix.gettimeofday ());;
let t24_mark s =
  let t = Unix.gettimeofday () in
  print_endline ("T24 " ^ s ^ " " ^ string_of_float (t -. !t24_t0)); t24_t0 := t;;
let t24_record = nl_record (snd (hd !nl_cur_source)) 0;;
t24_mark "record";;
let t24_pp = 6;;
let t24_functions = t24_record.nl_functions;;
let t24_xx = t24_record.nl_xx and t24_zz = t24_record.nl_zz;;
let t24_domain_subset,(t24_xx1,t24_zz1) = M_verifier_main.mk_float_domain t24_pp (t24_xx,t24_zz);;
t24_mark "float_domain";;
let t24_xx2 = Informal_taylor.convert_to_float_list t24_pp true t24_xx
and t24_zz2 = Informal_taylor.convert_to_float_list t24_pp false t24_zz;;
t24_mark "convert";;
let t24_eval_fs,t24_tis =
  unzip (map (M_verifier_main.mk_verification_functions
                Nl_legacy_params.params t24_pp) t24_functions);;
t24_mark "verification_functions";;
let t24_fs_inf = map (fun f -> Nl_legacy_inf.f f,Nl_legacy_inf.taylor f) t24_tis;;
let t24_dom_inf = Informal_taylor.mk_m_center_domain t24_pp t24_xx2 t24_zz2;;
t24_mark "dom_inf";;
let t24_certificate =
  Informal_search.construct_certificate (Nl_legacy_search.options t24_pp)
    t24_dom_inf t24_fs_inf;;
t24_mark "certificate";;
let t24_c1p,_ = Informal_verifier.m_verify_raw0 t24_pp 1 t24_pp t24_tis t24_certificate t24_xx2 t24_zz2;;
t24_mark "informal_verify";;
let t24_pass = M_verifier.m_p_verify_disj_raw0 (length (dest_list t24_xx)) t24_pp t24_eval_fs t24_c1p t24_xx1 t24_zz1;;
t24_mark "formal_verify";;
let t24_general =
  nl_normalize_disj_result true
    t24_functions t24_record.nl_variable_vector t24_record.nl_standard
    t24_domain_subset t24_pass;;
t24_mark "normalize";;
print_endline ("T24 hyps " ^ string_of_int (length (hyp t24_general)));;
