(* ========================================================================== *)
(* nlrec3: per-record glue, part 3: function packages, cells and domains,     *)
(* dumps for the external certificate search, and the final theorem.          *)
(* ========================================================================== *)

type nl_pkg = {
  nl_pkg_fun : term;
  nl_pkg_instrs : nl_ins list;
  nl_pkg_items : (term * thm option) list;
  nl_pkg_prog : term;
  nl_pkg_wf : thm;
  nl_pkg_hd : thm;
  nl_pkg_nonempty : thm;
};;

let nl_pkg_cache = ref ([] : (term * nl_pkg) list);;

let NL_HD_CONS = prove
 (`!l (h:A) t. l = CONS h t ==> HD l = h /\ ~(l = [])`,
  REPEAT GEN_TAC THEN DISCH_THEN SUBST1_TAC THEN
  REWRITE_TAC[HD; NOT_CONS_NIL]);;

let nl_make_pkg pp f =
  let instrs,eq = nl_reify2 f in
  let items = nl_prog_terms pp instrs in
  let prog,wf = nl_wfprog_thm items in
  let frun = nl_frun_thm (map fst items) in
  let g,rest = dest_cons (rand (concl frun)) in
  let both = MATCH_MP NL_HD_CONS frun in
  let xvar = fst (dest_abs f) in
  let hd_th = TRANS (CONJUNCT1 both) (ABS xvar (SYM eq)) in
  {nl_pkg_fun = f; nl_pkg_instrs = instrs; nl_pkg_items = items;
   nl_pkg_prog = prog; nl_pkg_wf = wf; nl_pkg_hd = hd_th;
   nl_pkg_nonempty = CONJUNCT2 both};;

let nl_get_pkg pp f =
  let rec find = function
    | [] -> None
    | (key,value) :: tail -> if aconv key f then Some value else find tail in
  match find !nl_pkg_cache with
  | Some pkg -> pkg
  | None ->
      let pkg = nl_make_pkg pp f in
      nl_pkg_cache := (f,pkg) :: !nl_pkg_cache;
      pkg;;

(* ---- theorems about the list of programs ------------------------------------ *)

let nl_prog_ty = `:(nlins)list`;;

type nl_progs = {
  nl_ps_term : term;
  nl_ps_wfs : thm;       (* |- nl_wfs ps *)
  nl_ps_funs : thm;      (* |- nl_funs ps = [f1; ...; fk] *)
  nl_ps_enc : thm;       (* |- nl_encps ps = literal *)
};;

let NL_WFS_NIL = prove (`nl_wfs []`, REWRITE_TAC[nl_wfs; ALL]);;
let NL_WFS_CONS = prove
 (`!p ps. nl_wfprog p 0 /\ ~(nl_frun p [] = []) /\ nl_wfs ps
          ==> nl_wfs (CONS p ps)`,
  SIMP_TAC[nl_wfs; ALL]);;
let NL_FUNS_NIL = prove (`nl_funs [] = []`, REWRITE_TAC[nl_funs; MAP]);;
let NL_FUNS_CONS = prove
 (`!p ps f fs. HD (nl_frun p []) = f /\ nl_funs ps = fs
               ==> nl_funs (CONS p ps) = CONS f fs`,
  SIMP_TAC[nl_funs; MAP]);;

let nl_make_progs pkgs =
  let rec build = function
    | [] -> mk_list ([],nl_prog_ty),NL_WFS_NIL,NL_FUNS_NIL
    | pkg :: tail ->
        let ps,wfs,funs = build tail in
        let wfs' =
          MATCH_MP NL_WFS_CONS
            (CONJ pkg.nl_pkg_wf (CONJ pkg.nl_pkg_nonempty wfs)) in
        let funs' = MATCH_MP NL_FUNS_CONS (CONJ pkg.nl_pkg_hd funs) in
        mk_cons pkg.nl_pkg_prog ps,wfs',funs' in
  let ps,wfs,funs = build pkgs in
  let enc = REWRITE_CONV[nl_encps; nl_encp; nl_enc] (mk_comb (`nl_encps`,ps)) in
  {nl_ps_term = ps; nl_ps_wfs = wfs; nl_ps_funs = funs; nl_ps_enc = enc};;

(* ---- cells and domains ---------------------------------------------------------- *)

let NL_DOM_SUBSET = prove
 (`!c x1 x2 x3 x4 x5 x6 z1 z2 z3 z4 z5 z6.
     FST (nl_iv (nl_c1 c)) <= x1 /\ z1 <= SND (nl_iv (nl_c1 c)) /\
     FST (nl_iv (nl_c2 c)) <= x2 /\ z2 <= SND (nl_iv (nl_c2 c)) /\
     FST (nl_iv (nl_c3 c)) <= x3 /\ z3 <= SND (nl_iv (nl_c3 c)) /\
     FST (nl_iv (nl_c4 c)) <= x4 /\ z4 <= SND (nl_iv (nl_c4 c)) /\
     FST (nl_iv (nl_c5 c)) <= x5 /\ z5 <= SND (nl_iv (nl_c5 c)) /\
     FST (nl_iv (nl_c6 c)) <= x6 /\ z6 <= SND (nl_iv (nl_c6 c))
     ==> interval [(vector [x1;x2;x3;x4;x5;x6]):real^6,
                   (vector [z1;z2;z3;z4;z5;z6]):real^6]
         SUBSET interval [nl_dom c]`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[SUBSET; nl_dom; IN_INTERVAL; NL_DIM6; NL_FORALL_6'] THEN
  REWRITE_TAC NL_VEC6 THEN REAL_ARITH_TAC);;

let NL_CELL_EVAL_CONV =
  REWRITE_CONV (nl_cdefs @ [cexp_fst_def; cexp_snd_def; nl_iv; nl_bm; nl_bp;
                            nl_bn; nl_br; nl_cvn; FST; SND; nl_sc]) THENC
  REAL_RAT_REDUCE_CONV;;

type nl_cell = {
  nl_cell_term : term;
  nl_cell_pnr : (num * num * num) list;
  nl_cell_subset : thm;
};;

let nl_make_cell pp record =
  let xs = dest_list record.nl_xx and zs = dest_list record.nl_zz in
  let lo_of tm =
    let th = nl_const_interval pp tm in
    let lo_f = fst (dest_pair (rand (concl th))) in
    let eq = NL_FLOAT_RAT_CONV lo_f in
    let bound = CONJUNCT1 (REWRITE_RULE[Interval_arith.interval_arith] th) in
    rat_of_term (rand (concl eq)),CONV_RULE (LAND_CONV (K eq)) bound in
  let hi_of tm =
    let th = nl_const_interval pp tm in
    let hi_f = snd (dest_pair (rand (concl th))) in
    let eq = NL_FLOAT_RAT_CONV hi_f in
    let bound = CONJUNCT2 (REWRITE_RULE[Interval_arith.interval_arith] th) in
    rat_of_term (rand (concl eq)),CONV_RULE (RAND_CONV (K eq)) bound in
  let los = map lo_of xs and his = map hi_of zs in
  let pnrs = map2 (fun (lo,_) (hi,_) -> nl_pnr_of_bounds lo hi) los his in
  let cell = nl_cv_tuple (map nl_cv_ball pnrs) in
  let inst = SPECL (cell :: xs @ zs) NL_DOM_SUBSET in
  let premises = conjuncts (lhand (concl inst)) in
  let prove_lo prem (_,bound) =
    (* prem: FST (nl_iv (nl_ck cell)) <= x ; bound: |- lo_r <= x *)
    let ev = NL_CELL_EVAL_CONV (lhand prem) in
    let a = rand (concl ev) in
    let le = EQT_ELIM (REAL_RAT_REDUCE_CONV
               (mk_binop `(<=):real->real->bool` a (lhand (concl bound)))) in
    CONV_RULE (LAND_CONV (K (SYM ev))) (MATCH_MP REAL_LE_TRANS (CONJ le bound)) in
  let prove_hi prem (_,bound) =
    let ev = NL_CELL_EVAL_CONV (rand prem) in
    let b = rand (concl ev) in
    let le = EQT_ELIM (REAL_RAT_REDUCE_CONV
               (mk_binop `(<=):real->real->bool` (rand (concl bound)) b)) in
    CONV_RULE (RAND_CONV (K (SYM ev))) (MATCH_MP REAL_LE_TRANS (CONJ bound le)) in
  let rec pair_up prems los his =
    match prems,los,his with
    | p1 :: p2 :: rest,lo :: los',hi :: his' ->
        prove_lo p1 lo :: prove_hi p2 hi :: pair_up rest los' his'
    | [],[],[] -> []
    | _ -> failwith "nl_make_cell: shape" in
  let ths = pair_up premises los his in
  {nl_cell_term = cell; nl_cell_pnr = pnrs;
   nl_cell_subset = MP inst (end_itlist CONJ ths)};;

(* ---- dumps for the external search ------------------------------------------------ *)

let nl_dump_pkg label k pkg =
  let name = label ^ " f" ^ string_of_int k in
  print_endline ("NLPROG " ^ name ^ " " ^ string_of_int (length pkg.nl_pkg_instrs));
  do_list
    (fun (ins,(tm,_)) ->
      print_endline
        ("NLI " ^
         (match ins with
          | Nl_const _ ->
              let args = snd (strip_comb tm) in
              "C " ^ string_of_num (dest_numeral (List.nth args 1)) ^ " " ^
              string_of_num (dest_numeral (List.nth args 2)) ^ " " ^
              string_of_num (dest_numeral (List.nth args 3))
          | Nl_var j -> "V " ^ string_of_int j
          | Nl_add (i,j) -> "A " ^ string_of_int i ^ " " ^ string_of_int j
          | Nl_sub (i,j) -> "S " ^ string_of_int i ^ " " ^ string_of_int j
          | Nl_mul (i,j) -> "M " ^ string_of_int i ^ " " ^ string_of_int j
          | Nl_neg i -> "N " ^ string_of_int i
          | Nl_inv i -> "I " ^ string_of_int i
          | Nl_sqrt i -> "Q " ^ string_of_int i
          | Nl_atn i -> "T " ^ string_of_int i)))
    (zip pkg.nl_pkg_instrs pkg.nl_pkg_items);
  print_endline ("NLPROG_END " ^ name);;

let nl_dump_cell label cell =
  print_endline
    ("NLCELL " ^ label ^ " " ^
     end_itlist (fun a b -> a ^ " " ^ b)
       (map (fun (p,n,r) ->
              string_of_num p ^ " " ^ string_of_num n ^ " " ^ string_of_num r)
            cell.nl_cell_pnr));;

(* ---- compute and final assembly ------------------------------------------------------ *)

let nl_cert_eqs_cache = ref ([] : thm list);;
let nl_cert_eqs () =
  if !nl_cert_eqs_cache <> [] then !nl_cert_eqs_cache else
  let eqs =
    nl_code_eqs () @
    map (fun th -> REWRITE_RULE[nl_sc] (SPEC_ALL th))
      [nl_eleft; nl_eright; nl_left; nl_right; NL_CERT_COMPUTE] in
  nl_cert_eqs_cache := eqs;
  eqs;;

(* tokens: leaf j -> j >= 0 ; split on axis k -> -k *)
let nl_cv_tokens tokens =
  let small k = nl_cv_num (Num.num_of_int k) in
  nl_cv_list
    (map (fun t ->
           if t >= 0 then nl_cv_pair (small 0) (small t)
           else nl_cv_pair (small 1) (small (0 - t)))
         tokens);;

let NL_TRUE_ONE = prove
 (`nl_true (Cexp_num 1)`, REWRITE_TAC[NL_TRUE_NUM] THEN ARITH_TAC);;

(* |- m_cell_list_pass [f1; ...; fk] (nl_dom cell) *)
let nl_pass_thm progs cell tokens =
  let tok = nl_cv_tokens tokens in
  let lit = rand (concl progs.nl_ps_enc) in
  let stack = nl_cv_pair cell.nl_cell_term `Cexp_num 0` in
  let call = list_mk_comb (`nl_cert`,[tok;stack;lit]) in
  let cth = compute (nl_cert_eqs ()) call in
  if not (aconv (rand (concl cth)) `Cexp_num 1`) then
    failwith "nl_pass_thm: certificate rejected" else
  let call' = list_mk_comb (`nl_cert`,
                [tok;stack;mk_comb (`nl_encps`,progs.nl_ps_term)]) in
  let e1 = AP_TERM (list_mk_comb (`nl_cert`,[tok;stack])) progs.nl_ps_enc in
  let true_th =
    EQ_MP (SYM (AP_TERM `nl_true` (TRANS e1 cth))) NL_TRUE_ONE in
  let _ = call' in
  let pass =
    MP (SPECL [progs.nl_ps_term;tok;cell.nl_cell_term] NL_CERT_SOUND)
       (CONJ progs.nl_ps_wfs true_th) in
  CONV_RULE (RATOR_CONV (RAND_CONV (K progs.nl_ps_funs))) pass;;

let nl_final_thm record cell pass =
  let expanded_general =
    M_verifier_main.normalize_disj_result true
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

print_endline "NLREC3_LOADED";;
