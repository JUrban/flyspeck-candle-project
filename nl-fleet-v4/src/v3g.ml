(* ========================================================================== *)
(* v3g: records of dimension below 6 through the six-dimensional checker.     *)
(* The functions are rewritten over real^6 (x$k of the first n coordinates),  *)
(* the variable vector and the domain are padded with fresh real variables    *)
(* bounded by [0,0]; the result is instantiated at 0 and the trivial bounds   *)
(* are rewritten away, giving the same statement as the n-dimensional route.  *)
(* Rebinds nl_job_dump and nl_job_prove (version 3).                          *)
(* ========================================================================== *)

let nl_pads_tbl = ref ([] : (string * term list) list);;
let nl_pad_var k = mk_var (("nl_pad" ^ string_of_int k),`:real`);;

let nl_pad_record record =
  let terms = striplist dest_disj ((lhand o concl) record.nl_standard) in
  let exprs = map lhand terms in
  let vars =
    if forall (fun e -> frees e = []) exprs then []
    else M_taylor.dest_vector record.nl_variable_vector in
  let n = length vars in
  if n >= 6 then record,[] else
  let pads = map nl_pad_var ((n + 1) -- 6) in
  let y = mk_var ("x",`:real^6`) in
  let comp i =
    mk_comb (mk_comb (`($):real^6->num->real`,y),mk_small_numeral i) in
  let theta = map2 (fun v i -> comp i,v) vars (1 -- n) in
  let functions = map (fun e -> mk_abs (y,subst theta e)) exprs in
  let zeros = map (fun _ -> `&0`) pads in
  let keep l = if n = 0 then [] else dest_list l in
  {nl_rec_source = record.nl_rec_source; nl_rec_index = record.nl_rec_index;
   nl_target = record.nl_target; nl_reconstruction = record.nl_reconstruction;
   nl_expansion = record.nl_expansion; nl_converted = record.nl_converted;
   nl_standard = record.nl_standard; nl_functions = functions;
   nl_variable_vector = M_taylor.mk_vector_list (vars @ pads);
   nl_xx = Misc_vars.mk_real_list (keep record.nl_xx @ zeros);
   nl_zz = Misc_vars.mk_real_list (keep record.nl_zz @ zeros)},pads;;

let nl_final_thm_pad record cell pass pads =
  let expanded_general =
    nl_normalize_disj_result true
      record.nl_functions record.nl_variable_vector record.nl_standard
      cell.nl_cell_subset pass in
  let theorem0 = SPEC_ALL expanded_general in
  let theorem =
    if pads = [] then theorem0
    else REWRITE_RULE[REAL_LE_REFL] (INST (map (fun d -> `&0`,d) pads) theorem0) in
  let bridge = TAUT (mk_imp (concl theorem,record.nl_converted)) in
  let expanded = MP bridge theorem in
  let case_theorem = REWRITE_RULE [GSYM record.nl_expansion] expanded in
  let final =
    (SPEC_ALL o REWRITE_RULE [GSYM record.nl_reconstruction]) case_theorem in
  if hyp final <> [] || not (aconv (concl final) record.nl_target) then
    failwith "nl_final_thm_pad: final theorem does not match the target"
  else final;;

let nl_job_dump label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record0 = nl_record src index in
    if length (dest_list record0.nl_xx) > 6 then failwith "dimension above 6"
    else
    let record,pads = nl_pad_record record0 in
    let _ = nl_pads_tbl := (label,pads) :: !nl_pads_tbl in
    let fs = record.nl_functions in
    let pkgs,progs = nl_get_progs3 fs in
    let cell = nl_make_cell !nl_pp record in
    nl_prepared_tbl :=
      (label,{nl_prep_record = record; nl_prep_progs = progs;
              nl_prep_cell = cell}) :: !nl_prepared_tbl;
    nl_dump_cell label cell;
    (let rec find = function
       | [] -> None
       | (key,value) :: tail ->
           if nl_same_terms key fs then Some value else find tail in
     match find !nl_dumped_progs3 with
     | Some first -> print_endline ("NLSAME " ^ label ^ " " ^ first)
     | None ->
         nl_dumped_progs3 := (fs,label) :: !nl_dumped_progs3;
         let rec each k = function
           | [] -> ()
           | pkg :: tail -> nl_dump_pkg3 label k pkg; each (k + 1) tail in
         each 0 pkgs);
    print_endline ("NLDUMP_OK " ^ label ^ " functions=" ^
                   string_of_int (length fs) ^
                   " pads=" ^ string_of_int (length pads))
  with Failure msg -> print_endline ("NLDUMP_FAIL " ^ label ^ " :: " ^ msg);;

let nl_job_prove label tokens =
  try
    let p = List.assoc label !nl_prepared_tbl in
    let axioms_before = length (axioms ()) in
    let calls_before = !nl_compute_calls in
    let pass = nl_pass_thm4 p.nl_prep_progs p.nl_prep_cell tokens in
    let pads = try List.assoc label !nl_pads_tbl with Not_found -> [] in
    let final = nl_final_thm_pad p.nl_prep_record p.nl_prep_cell pass pads in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes route=v3" ^
       " tokens=" ^ string_of_int (length tokens) ^
       " calls=" ^ string_of_int (!nl_compute_calls - calls_before) ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)))
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: not prepared");;



print_endline "V3G_LOADED";;
