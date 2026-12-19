(* ========================================================================== *)
(* nljob: batch entry points used by the external driver (bin/nlbatch.py).    *)
(*   nl_job_source SID            : select and prepare a source               *)
(*   nl_job_dump LABEL INDEX      : prepare one record, print cell + programs *)
(*   nl_job_prove LABEL TOKENS    : prove the prepared record from a          *)
(*                                  certificate, print the result             *)
(* Every outcome is one marker line; failures never raise to the top level.  *)
(* ========================================================================== *)

let NL_CERT_PASS = prove
 (`!ps tokens c.
     nl_wfs ps /\
     nl_true (nl_cert tokens (Cexp_pair c (Cexp_num 0)) (nl_encps ps))
     ==> nl_pass ps c`,
  REPEAT STRIP_TAC THEN
  MP_TAC (SPEC `ps:((nlins)list)list` NL_CERT_OK) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN (MP_TAC o SPECL [`tokens:cval`;`Cexp_pair c (Cexp_num 0)`]) THEN
  ASM_REWRITE_TAC[nl_allpass] THEN SIMP_TAC[]);;

let NL_PASS_LIST = prove
 (`!ps c. nl_pass ps c ==> m_cell_list_pass (nl_funs ps) (nl_dom c)`,
  REWRITE_TAC[nl_pass; M_verifier.m_cell_list_pass]);;

let NL_PASS_SPLIT2 = prove
 (`!ps k c cl cr.
     nl_left k c = cl /\ nl_right k c = cr /\ nl_pass ps cl /\ nl_pass ps cr
     ==> nl_pass ps c`,
  REPEAT STRIP_TAC THEN MATCH_MP_TAC NL_PASS_SPLIT THEN
  EXISTS_TAC `k:cval` THEN ASM_REWRITE_TAC[]);;

(* ---- certificate trees ------------------------------------------------------- *)

type nl_tree = Nl_leaf of int | Nl_node of int * nl_tree * nl_tree;;

(* tokens in prefix order: leaf j -> j >= 0 ; split on axis k -> -k *)
let nl_tree_of_tokens tokens =
  let rec parse = function
    | [] -> failwith "nl_tree_of_tokens: truncated"
    | t :: rest ->
        if t >= 0 then Nl_leaf t,rest
        else
          let l,rest1 = parse rest in
          let r,rest2 = parse rest1 in
          Nl_node (0 - t,l,r),rest2 in
  let tree,rest = parse tokens in
  if rest <> [] then failwith "nl_tree_of_tokens: trailing tokens" else tree;;

let rec nl_tree_leaves = function
  | Nl_leaf _ -> 1
  | Nl_node (_,l,r) -> nl_tree_leaves l + nl_tree_leaves r;;

let rec nl_tree_tokens tree acc =
  match tree with
  | Nl_leaf j -> j :: acc
  | Nl_node (k,l,r) -> (0 - k) :: nl_tree_tokens l (nl_tree_tokens r acc);;

let nl_chunk_leaves = ref 1500;;
let nl_compute_calls = ref 0;;

(* |- nl_pass ps cell  for an explicit cell term *)
let rec nl_pass_tree progs cell_tm tree =
  let ps = progs.nl_ps_term in
  if nl_tree_leaves tree <= !nl_chunk_leaves then
    let tok = nl_cv_tokens (nl_tree_tokens tree []) in
    let lit = rand (concl progs.nl_ps_enc) in
    let stack = nl_cv_pair cell_tm `Cexp_num 0` in
    let call = list_mk_comb (`nl_cert`,[tok;stack;lit]) in
    let _ = nl_compute_calls := !nl_compute_calls + 1 in
    let cth = compute (nl_cert_eqs ()) call in
    if not (aconv (rand (concl cth)) `Cexp_num 1`) then
      failwith "certificate rejected" else
    let e1 = AP_TERM (list_mk_comb (`nl_cert`,[tok;stack])) progs.nl_ps_enc in
    let true_th =
      EQ_MP (SYM (AP_TERM `nl_true` (TRANS e1 cth))) NL_TRUE_ONE in
    MP (SPECL [ps;tok;cell_tm] NL_CERT_PASS) (CONJ progs.nl_ps_wfs true_th)
  else
    match tree with
    | Nl_leaf _ -> failwith "nl_pass_tree: impossible"
    | Nl_node (k,l,r) ->
        let ktm = nl_cv_num (Num.num_of_int k) in
        let lth = compute (nl_cert_eqs ()) (list_mk_comb (`nl_left`,[ktm;cell_tm])) in
        let rth = compute (nl_cert_eqs ()) (list_mk_comb (`nl_right`,[ktm;cell_tm])) in
        let pl = nl_pass_tree progs (rand (concl lth)) l in
        let pr = nl_pass_tree progs (rand (concl rth)) r in
        MATCH_MP NL_PASS_SPLIT2 (CONJ lth (CONJ rth (CONJ pl pr)));;

let nl_pass_thm2 progs cell tokens =
  let tree = nl_tree_of_tokens tokens in
  let pass = nl_pass_tree progs cell.nl_cell_term tree in
  CONV_RULE (RATOR_CONV (RAND_CONV (K progs.nl_ps_funs)))
    (MATCH_MP NL_PASS_LIST pass);;

(* ---- job state ------------------------------------------------------------------ *)

let nl_pp = ref 10;;

type nl_prepared = {
  nl_prep_record : nl_record;
  nl_prep_progs : nl_progs;
  nl_prep_cell : nl_cell;
};;

let nl_cur_source = ref ([] : (string * nl_source) list);;
let nl_prepared_tbl = ref ([] : (string * nl_prepared) list);;
let nl_progs_cache = ref ([] : (term list * (nl_pkg list * nl_progs)) list);;
let nl_dumped_progs = ref ([] : (term list * string) list);;

let nl_same_terms l1 l2 =
  length l1 = length l2 && forall2 aconv l1 l2;;

let nl_job_source sid =
  try
    nl_prepared_tbl := [];
    nl_progs_cache := [];
    nl_dumped_progs := [];
    nl_pkg_cache := [];
    let src = nl_prepare_source sid in
    nl_cur_source := [sid,src];
    print_endline
      ("NLSOURCE_OK " ^ string_of_int (length src.nl_cases) ^ " " ^ sid)
  with Failure msg -> print_endline ("NLSOURCE_FAIL " ^ sid ^ " :: " ^ msg);;

let nl_get_progs fs =
  let rec find = function
    | [] -> None
    | (key,value) :: tail ->
        if nl_same_terms key fs then Some value else find tail in
  match find !nl_progs_cache with
  | Some value -> value
  | None ->
      let pkgs = map (nl_get_pkg !nl_pp) fs in
      let value = pkgs,nl_make_progs pkgs in
      nl_progs_cache := (fs,value) :: !nl_progs_cache;
      value;;

let nl_job_dump label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record = nl_record src index in
    if length (dest_list record.nl_xx) <> 6 then failwith "dimension is not 6"
    else
    let fs = record.nl_functions in
    let pkgs,progs = nl_get_progs fs in
    let cell = nl_make_cell !nl_pp record in
    nl_prepared_tbl :=
      (label,{nl_prep_record = record; nl_prep_progs = progs;
              nl_prep_cell = cell}) :: !nl_prepared_tbl;
    nl_dump_cell label cell;
    (let rec find = function
       | [] -> None
       | (key,value) :: tail ->
           if nl_same_terms key fs then Some value else find tail in
     match find !nl_dumped_progs with
     | Some first -> print_endline ("NLSAME " ^ label ^ " " ^ first)
     | None ->
         nl_dumped_progs := (fs,label) :: !nl_dumped_progs;
         let rec each k = function
           | [] -> ()
           | pkg :: tail -> nl_dump_pkg label k pkg; each (k + 1) tail in
         each 0 pkgs);
    print_endline ("NLDUMP_OK " ^ label ^ " functions=" ^
                   string_of_int (length fs))
  with Failure msg -> print_endline ("NLDUMP_FAIL " ^ label ^ " :: " ^ msg);;

let nl_job_prove label tokens =
  try
    let p = List.assoc label !nl_prepared_tbl in
    let axioms_before = length (axioms ()) in
    let calls_before = !nl_compute_calls in
    let pass = nl_pass_thm2 p.nl_prep_progs p.nl_prep_cell tokens in
    let final = nl_final_thm p.nl_prep_record p.nl_prep_cell pass in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes" ^
       " tokens=" ^ string_of_int (length tokens) ^
       " calls=" ^ string_of_int (!nl_compute_calls - calls_before) ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)))
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: not prepared");;

let nl_job_forget label =
  nl_prepared_tbl := filter (fun (l,_) -> l <> label) !nl_prepared_tbl;;

print_endline "NLJOB_LOADED";;
