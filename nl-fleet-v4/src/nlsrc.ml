(* ========================================================================== *)
(* nlsrc: production source of one NL record -> vector functions and domain.  *)
(* Adapted from the previous worker's plan probe (tools/nl_stock_projection_  *)
(* plan_probe.ml), as functions instead of a per-record module.               *)
(* ========================================================================== *)

type nl_source = {
  nl_source_id : string;
  nl_cases : term list;
};;

type nl_record = {
  nl_rec_source : string;
  nl_rec_index : int;
  nl_target : term;
  nl_reconstruction : thm;
  nl_expansion : thm;
  nl_converted : term;
  nl_standard : thm;
  nl_functions : term list;
  nl_variable_vector : term;
  nl_xx : term;
  nl_zz : term;
};;

let nl_hminus_registered = ref false;;

let nl_prepare_source source_id =
  let _ =
    if not !nl_hminus_registered then
      (M_verifier_main.add_constant_interval
         Candle_nl_stock_projection_hminus_setup.hminus_interval;
       nl_hminus_registered := true) in
  let _,preparation,needs_delta = Break_case_exec.get_case source_id in
  let prepared_source =
    Break_case_exec.run_generic
      (fun selected ->
        preparation selected THEN Break_case_exec.check_tac selected)
      needs_delta source_id in
  let production_cases =
    Break_case_exec.mk_case_list prepared_source
      (Break_case_exec.get_iarg source_id) in
  {nl_source_id = source_id; nl_cases = production_cases};;

let nl_expanded_defs =
  Candle_cv_flyspeck_direct_source_compat.candle_direct_flyspeck_defs @
  Break_case_exec.nonlin_rewrites @
  map snd Break_case_exec.trig_expansions1 @
  [Sphere.sqrt8; Sphere.sqrt2; Sphere.sqrt3; Sphere.tau0; Sphere.mm1;
   Sphere.mm2; Sphere.h0; Sphere.hplus; Sphere.rh0; Sphere.rotate4;
   Sphere.rotate5; Sphere.rotate6];;

let rec nl_saturate remaining tm =
  let step = REWRITE_CONV nl_expanded_defs tm in
  let next = rand (concl step) in
  if aconv tm next then step
  else if remaining = 0 then failwith "nl_saturate: expansion did not stabilize"
  else TRANS step (nl_saturate (remaining - 1) next);;

let nl_record source index =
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
  let functions,variable_vector =
    Candle_cv_flyspeck_direct_source_compat.candle_direct_exprs_to_vector_fun
      (map lhand terms) in
  let sorted_variable_names =
    map (fst o dest_var) (M_taylor.dest_vector variable_vector) in
  let lo,hi = bounds in
  let named_bounds = zip variable_names (zip (dest_list lo) (dest_list hi)) in
  let ordered_bounds =
    itlist (fun name result -> assoc name named_bounds :: result)
      sorted_variable_names [] in
  let xx0,zz0 = unzip ordered_bounds in
  {nl_rec_source = source.nl_source_id; nl_rec_index = index;
   nl_target = target; nl_reconstruction = reconstruction;
   nl_expansion = expansion; nl_converted = converted;
   nl_standard = standard; nl_functions = functions;
   nl_variable_vector = variable_vector;
   nl_xx = Misc_vars.mk_real_list xx0; nl_zz = Misc_vars.mk_real_list zz0};;

print_endline "NLSRC_LOADED";;
