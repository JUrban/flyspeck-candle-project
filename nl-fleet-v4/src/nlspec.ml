(* ========================================================================== *)
(* nlspec: records without variables (all bounds degenerate, the functions    *)
(* are closed terms).  nl_record fails on them ("find": the dummy vector      *)
(* variable has no bounds); nl_record0 handles the case, the rest is the      *)
(* padded six-dimensional route.                                              *)
(* ========================================================================== *)

let nl_record0 source index =
  let target = List.nth source.nl_cases index in
  let reconstruction =
    Candle_cv_flyspeck_direct_source_compat.candle_direct_ineqm_conv target in
  let case_term = rand (concl reconstruction) in
  let base_expansion =
    (REWRITE_CONV
       [TAUT `(P ==> Q) <=> (~P \/ Q)`;
        REAL_ARITH `~(a > b:real) <=> a <= b`;
        REAL_ARITH `~(a < b:real) <=> b <= a`;
        REAL_ARITH `~(a >= b:real) <=> a < b`;
        REAL_ARITH `~(a <= b:real) <=> b < a`]
     THENC
     Candle_cv_flyspeck_direct_source_compat.candle_direct_expand_ineq_case)
      case_term in
  let saturated = nl_saturate 8 (rand (concl base_expansion)) in
  let expansion = TRANS base_expansion saturated in
  let converted = rand (concl expansion) in
  let ineq,variable_names,bounds = M_verifier_main.dest_ineq converted in
  let standard = M_verifier_main.mk_standard_ineq [REAL_POW_1;real_pow] ineq in
  let terms = striplist dest_disj ((lhand o concl) standard) in
  let exprs = map lhand terms in
  if not (forall (fun e -> frees e = []) exprs) then
    failwith "nl_record0: the record has variables" else
  let functions,variable_vector =
    Candle_cv_flyspeck_direct_source_compat.candle_direct_exprs_to_vector_fun
      exprs in
  {nl_rec_source = source.nl_source_id; nl_rec_index = index;
   nl_target = target; nl_reconstruction = reconstruction;
   nl_expansion = expansion; nl_converted = converted;
   nl_standard = standard; nl_functions = functions;
   nl_variable_vector = variable_vector;
   nl_xx = Misc_vars.mk_real_list []; nl_zz = Misc_vars.mk_real_list []};;

(* dump entry point for such a record (then the usual search and nl_job_prove) *)
let nl_job_dump0 label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record0 = nl_record0 src index in
    let record,pads = nl_pad_record record0 in
    let _ = nl_pads_tbl := (label,pads) :: !nl_pads_tbl in
    let fs = record.nl_functions in
    let pkgs,progs = nl_get_progs3 fs in
    let cell = nl_make_cell !nl_pp record in
    nl_prepared_tbl :=
      (label,{nl_prep_record = record; nl_prep_progs = progs;
              nl_prep_cell = cell}) :: !nl_prepared_tbl;
    nl_dump_cell label cell;
    (let rec each k = function
       | [] -> ()
       | pkg :: tail -> nl_dump_pkg3 label k pkg; each (k + 1) tail in
     each 0 pkgs);
    print_endline ("NLDUMP_OK " ^ label ^ " functions=" ^
                   string_of_int (length fs) ^
                   " pads=" ^ string_of_int (length pads))
  with Failure msg -> print_endline ("NLDUMP_FAIL " ^ label ^ " :: " ^ msg);;

print_endline "NLSPEC_LOADED";;
