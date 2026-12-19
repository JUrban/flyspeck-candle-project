(* ========================================================================== *)
(* v2f: code equations of the version-2 checker and the batch entry points    *)
(* (nl_job_source / nl_job_dump / nl_job_prove are rebound to version 2).     *)
(* Derived from nl_eqs.ml and nljob.ml.                                       *)
(* ========================================================================== *)

let NL_RUN3_COMPUTE = prove
 (`!c prog regs.
     nl_run3 c prog regs =
     Cexp_if (Cexp_ispair prog)
       (nl_run3 c (Cexp_snd prog)
          (Cexp_pair (nl_step3 c (Cexp_fst prog) regs) regs))
       regs`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `prog:cval` THEN
  REWRITE_TAC[nl_run3; cexp_if_def; cexp_ispair_def; cexp_fst_def;
              cexp_snd_def]);;

let nl_code_defs3x () =
  [nl_and; nl_bmulraw; nl_badd; nl_bneg; nl_bsub; nl_bround; NL_BMUL_FAST;
   nl_bnorm; NL_BADDN_FAST; NL_BSUBN_FAST; nl_up; NL_JCOMPLETE_FAST;
   nl_tadd; nl_tsub; nl_tneg; nl_gmul; nl_hmul; nl_tmul; nl_tconst] @
  nl_tvar_defs @
  [nl_bdouble; nl_binvpos; nl_brecip; nl_isqrt_step; NL_ISQRT_LOOP_COMPUTE;
   nl_isqrt; nl_bsqrt; NL_TCOMP_FAST; nl_bpos; nl_tinvop; nl_tsqrtop;
   nl_bhalf; nl_atn_poly; nl_batn; nl_tatnop; nl_tscale;
   nl_bmat; nl_mat_poly; nl_dmat_poly; nl_bsmall; nl_bmat0; nl_bmatx;
   nl_bgtm1; nl_tmatop] @
  nl_tmulv_defs @ [nl_kconst] @ nl_kvar_defs @
  [nl_kvar; nl_kadd; nl_ksub; nl_kneg; nl_kscale; nl_kmul] @
  nl_kmulv_defs @
  [nl_kmulv; nl_kinv; nl_ksqrt; nl_katn; nl_kmat; NL_NTH4; nl_step3;
   NL_RUN3_COMPUTE; nl_bnegtest; nl_ketok3; nl_cellok3;
   nl_eleft; nl_eright; nl_left; nl_right; NL_CERT_COMPUTE_V3];;

let nl_cert_eqs3_cache = ref ([] : thm list);;
let nl_cert_eqs3x () =
  if !nl_cert_eqs3_cache <> [] then !nl_cert_eqs3_cache else
  let eqs =
    map (fun th -> REWRITE_RULE[nl_sc] (SPEC_ALL th)) (nl_code_defs3x ()) in
  nl_cert_eqs3_cache := eqs;
  eqs;;

let nl_progs3_cache = ref ([] : (term list * (nl_pkg3 list * nl_progs)) list);;

let NL_CERT_PASS_V3 = prove
 (`!ps tokens c.
     nl_wfs3 ps /\
     nl_true (nl_cert3 tokens (Cexp_pair c (Cexp_num 0)) (nl_encps3 ps))
     ==> nl_pass3 ps c`,
  REPEAT STRIP_TAC THEN
  MP_TAC (SPEC `ps:((nlop3)list)list` NL_CERT_OK_V3) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN (MP_TAC o SPECL [`tokens:cval`;`Cexp_pair c (Cexp_num 0)`]) THEN
  ASM_REWRITE_TAC[nl_allpass3] THEN SIMP_TAC[]);;

let NL_PASS_LIST_V3 = prove
 (`!ps c. nl_pass3 ps c ==> m_cell_list_pass (nl_funs3 ps) (nl_dom c)`,
  REWRITE_TAC[nl_pass3; M_verifier.m_cell_list_pass]);;

let NL_PASS_SPLIT2_V3 = prove
 (`!ps k c cl cr.
     nl_left k c = cl /\ nl_right k c = cr /\ nl_pass3 ps cl /\ nl_pass3 ps cr
     ==> nl_pass3 ps c`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC NL_PASS_SPLIT_V3 THEN
  EXISTS_TAC `k:cval` THEN ASM_REWRITE_TAC[]);;


(* |- nl_pass3 ps cell  for an explicit cell term *)
let rec nl_pass_tree3 progs cell_tm tree =
  let ps = progs.nl_ps_term in
  if nl_tree_leaves tree <= !nl_chunk_leaves then
    let tok = nl_cv_tokens (nl_tree_tokens tree []) in
    let lit = rand (concl progs.nl_ps_enc) in
    let stack = nl_cv_pair cell_tm `Cexp_num 0` in
    let call = list_mk_comb (`nl_cert3`,[tok;stack;lit]) in
    let _ = nl_compute_calls := !nl_compute_calls + 1 in
    let cth = compute (nl_cert_eqs3x ()) call in
    if not (aconv (rand (concl cth)) `Cexp_num 1`) then
      failwith "certificate rejected" else
    let e1 = AP_TERM (list_mk_comb (`nl_cert3`,[tok;stack])) progs.nl_ps_enc in
    let true_th =
      EQ_MP (SYM (AP_TERM `nl_true` (TRANS e1 cth))) NL_TRUE_ONE in
    MP (SPECL [ps;tok;cell_tm] NL_CERT_PASS_V3) (CONJ progs.nl_ps_wfs true_th)
  else
    match tree with
    | Nl_leaf _ -> failwith "nl_pass_tree3: impossible"
    | Nl_node (k,l,r) ->
        let ktm = nl_cv_num (Num.num_of_int k) in
        let lth = compute (nl_cert_eqs3x ()) (list_mk_comb (`nl_left`,[ktm;cell_tm])) in
        let rth = compute (nl_cert_eqs3x ()) (list_mk_comb (`nl_right`,[ktm;cell_tm])) in
        let pl = nl_pass_tree3 progs (rand (concl lth)) l in
        let pr = nl_pass_tree3 progs (rand (concl rth)) r in
        MATCH_MP NL_PASS_SPLIT2_V3 (CONJ lth (CONJ rth (CONJ pl pr)));;

let nl_pass_thm4 progs cell tokens =
  let tree = nl_tree_of_tokens tokens in
  let pass = nl_pass_tree3 progs cell.nl_cell_term tree in
  CONV_RULE (RATOR_CONV (RAND_CONV (K progs.nl_ps_funs)))
    (MATCH_MP NL_PASS_LIST_V3 pass);;

(* ---- job state ------------------------------------------------------------------ *)


let nl_dumped_progs3 = ref ([] : (term list * string) list);;

let nl_job_source sid =
  try
    nl_prepared_tbl := [];
    nl_progs3_cache := [];
    nl_dumped_progs3 := [];
    nl_pkg3_cache := [];
    let src = nl_prepare_source sid in
    nl_cur_source := [sid,src];
    print_endline
      ("NLSOURCE_OK " ^ string_of_int (length src.nl_cases) ^ " " ^ sid)
  with Failure msg -> print_endline ("NLSOURCE_FAIL " ^ sid ^ " :: " ^ msg);;

let nl_get_progs3 fs =
  let rec find = function
    | [] -> None
    | (key,value) :: tail ->
        if nl_same_terms key fs then Some value else find tail in
  match find !nl_progs3_cache with
  | Some value -> value
  | None ->
      let pkgs = map (nl_get_pkg3 !nl_pp) fs in
      let value = pkgs,nl_make_progs3 pkgs in
      nl_progs3_cache := (fs,value) :: !nl_progs3_cache;
      value;;

let nl_job_dump label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record = nl_record src index in
    if length (dest_list record.nl_xx) <> 6 then failwith "dimension is not 6"
    else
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
                   string_of_int (length fs))
  with Failure msg -> print_endline ("NLDUMP_FAIL " ^ label ^ " :: " ^ msg);;

let nl_job_prove label tokens =
  try
    let p = List.assoc label !nl_prepared_tbl in
    let axioms_before = length (axioms ()) in
    let calls_before = !nl_compute_calls in
    let pass = nl_pass_thm4 p.nl_prep_progs p.nl_prep_cell tokens in
    let final = nl_final_thm p.nl_prep_record p.nl_prep_cell pass in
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


print_endline "V3F_LOADED";;
