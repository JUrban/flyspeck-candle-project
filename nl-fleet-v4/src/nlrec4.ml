(* ========================================================================== *)
(* nlrec4: fast per-source and per-record setup.                              *)
(*  - real semantics of a program proved with function variables and one     *)
(*    final instantiation (no inference walks over the expanded terms);      *)
(*  - cached rational bounds of domain terms and an explicit-number form of  *)
(*    the domain inclusion lemma.                                            *)
(* Replaces nl_make_pkg and nl_make_cell of nlrec3.                          *)
(* ========================================================================== *)

(* ---- generic list lookups ----------------------------------------------------- *)

let nl_el_hvar j = mk_var (("nlh" ^ string_of_int j),nl_fty);;
let nl_el_tvar = mk_var ("nlt",mk_type ("list",[nl_fty]));;
let nl_gvar k = mk_var (("nlg" ^ string_of_int k),nl_fty);;
let nl_el_const = `EL:num->(real^6->real)list->real^6->real`;;
let nl_cons_const =
  `CONS:(real^6->real)->(real^6->real)list->(real^6->real)list`;;

let nl_el_lemmas = ref ([] : (int * thm) list);;

(* |- EL i (CONS nlh0 (CONS nlh1 ... (CONS nlhi nlt))) = nlhi *)
let rec nl_el_lemma i =
  try List.assoc i !nl_el_lemmas with Failure _ | Not_found ->
  let th =
    if i = 0 then ISPECL [nl_el_hvar 0;nl_el_tvar] NL_EL_0
    else
      let prev = nl_el_lemma (i - 1) in
      let shift =
        INST (map (fun j -> nl_el_hvar (j + 1),nl_el_hvar j) (0 -- (i - 1)))
          prev in
      let tail = rand (lhand (concl shift)) in
      let full = mk_cons (nl_el_hvar 0) tail in
      let itm = mk_small_numeral i in
      let suc = num_CONV itm in
      let th0 = AP_THM (AP_TERM nl_el_const suc) full in
      let th1 =
        ISPECL [rand (rand (concl suc));nl_el_hvar 0;tail] NL_EL_SUC in
      TRANS th0 (TRANS th1 shift) in
  nl_el_lemmas := (i,th) :: !nl_el_lemmas;
  th;;

(* ---- real semantics with function variables ------------------------------------- *)

let nl_frun_const = `nl_frun`;;
let nl_fsem_const = `nl_fsem`;;

(* ins_terms: instruction terms in order (operands relative, de Bruijn).
   Returns |- HD (nl_frun prog []) = G /\ ~(nl_frun prog [] = [])
   where G = \x. <expanded expression of the last register>.               *)
let nl_frun_hd_thm ins_terms =
  let n = length ins_terms in
  if n = 0 then failwith "nl_frun_hd_thm: empty program" else
  let nil = mk_list ([],nl_fty) in
  let rec fs_list k acc cur =
    if k > n then rev acc
    else fs_list (k + 1) (cur :: acc)
           (if k < n then mk_cons (nl_gvar k) cur else cur) in
  let fs = Array.of_list (fs_list 0 [] nil) in          (* fs.(k), k = 0..n *)
  let rec rest_list items =
    match items with
    | [] -> [mk_list ([],nl_ins_ty)]
    | ins :: tail ->
        let below = rest_list tail in
        mk_cons ins (hd below) :: below in
  let rest = Array.of_list (rest_list ins_terms) in     (* rest.(k), k = 0..n *)
  let lookup k tm =
    let el,x = dest_comb tm in
    let i = dest_small_numeral (lhand el) in
    let lem = nl_el_lemma i in
    let theta =
      (Array.get fs (k - 1 - i),nl_el_tvar) ::
      map (fun j -> nl_gvar (k - 1 - j),nl_el_hvar j) (0 -- i) in
    AP_THM (INST theta lem) x in
  let rec go k items th rhss =
    match items with
    | [] -> th,rev rhss
    | ins :: tail ->
        let fsk = Array.get fs k in
        let sem0 =
          GEN_REWRITE_CONV I [nl_fsem]
            (list_mk_comb (nl_fsem_const,[ins;fsk])) in
        let cname = fst (dest_const (fst (strip_comb ins))) in
        let conv =
          if cname = "NConst" || cname = "NVar" then ALL_CONV
          else if cname = "NAdd" || cname = "NSub" || cname = "NMul" then
            ABS_CONV (COMB2_CONV (RAND_CONV (lookup k)) (lookup k))
          else ABS_CONV (RAND_CONV (lookup k)) in
        let sem1 = CONV_RULE (RAND_CONV conv) sem0 in
        let rhs = rand (concl sem1) in
        let gk = nl_gvar k in
        let sem2 = TRANS sem1 (SYM (ASSUME (mk_eq (gk,rhs)))) in
        let rest1 = Array.get rest (k + 1) in
        let step = SPECL [ins;rest1;fsk] NL_FRUN_CONS in
        let cong =
          AP_TERM (mk_comb (nl_frun_const,rest1))
            (AP_THM (AP_TERM nl_cons_const sem2) fsk) in
        go (k + 1) tail (TRANS th (TRANS step cong)) ((cname,ins,rhs) :: rhss) in
  let prog = Array.get rest 0 in
  let th0,rhss =
    go 0 ins_terms (REFL (list_mk_comb (nl_frun_const,[prog;nil]))) [] in
  let th1 = TRANS th0 (SPEC (Array.get fs n) NL_FRUN_NIL) in
  let both = MATCH_MP NL_HD_CONS th1 in
  (* expanded functions and the proofs of the instantiated hypotheses *)
  let rec expand k infos gs proofs =
    match infos with
    | [] -> rev gs,rev proofs
    | (cname,ins,rhs) :: tail ->
        let g,pf =
          if cname = "NConst" || cname = "NVar" then rhs,REFL rhs
          else
            let x,body = dest_abs rhs in
            let args = snd (strip_comb ins) in
            let get i = List.nth gs i in                 (* gs is reversed *)
            let red =
              if cname = "NAdd" || cname = "NSub" || cname = "NMul" then
                let opc = rator (rator body) in
                let i = dest_small_numeral (List.nth args 0)
                and j = dest_small_numeral (List.nth args 1) in
                ABS x (MK_COMB (AP_TERM opc (BETA_CONV (mk_comb (get i,x))),
                                BETA_CONV (mk_comb (get j,x))))
              else
                let opc = rator body in
                let i = dest_small_numeral (List.nth args 0) in
                ABS x (AP_TERM opc (BETA_CONV (mk_comb (get i,x)))) in
            rand (concl red),SYM red in
        expand (k + 1) tail (g :: gs) (pf :: proofs) in
  let gs,proofs = expand 0 rhss [] [] in
  let theta = map2 (fun g k -> g,nl_gvar k) gs (0 -- (n - 1)) in
  let inst = INST theta both in
  let final = itlist PROVE_HYP proofs inst in
  if hyp final <> [] then failwith "nl_frun_hd_thm: hypotheses left"
  else final;;

let nl_make_pkg pp f =
  let instrs,eq = nl_reify2 f in
  let items = nl_prog_terms pp instrs in
  let prog,wf = nl_wfprog_thm items in
  let both = nl_frun_hd_thm (map fst items) in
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

(* ---- cached bounds of domain terms -------------------------------------------------- *)

let nl_bound_cache = ref ([] : (term * ((num * thm) * (num * thm))) list);;

(* ((lo, |- lo <= tm), (hi, |- tm <= hi)) with rational numeral bounds *)
let nl_bounds_thms pp tm =
  let rec find = function
    | [] -> None
    | (key,value) :: tail -> if aconv key tm then Some value else find tail in
  match find !nl_bound_cache with
  | Some value -> value
  | None ->
      let th = nl_const_interval pp tm in
      let lo_f,hi_f = dest_pair (rand (concl th)) in
      let both = REWRITE_RULE[Interval_arith.interval_arith] th in
      let eq_lo = NL_FLOAT_RAT_CONV lo_f and eq_hi = NL_FLOAT_RAT_CONV hi_f in
      let lo_th = CONV_RULE (LAND_CONV (K eq_lo)) (CONJUNCT1 both) in
      let hi_th = CONV_RULE (RAND_CONV (K eq_hi)) (CONJUNCT2 both) in
      let value =
        (rat_of_term (rand (concl eq_lo)),lo_th),
        (rat_of_term (rand (concl eq_hi)),hi_th) in
      nl_bound_cache := (tm,value) :: !nl_bound_cache;
      value;;

(* ---- domain inclusion with explicit numbers ---------------------------------------- *)

let NL_DOM_SUBSET_PNR =
  let num_var s k = mk_var ((s ^ string_of_int k),`:num`) in
  let real_var s k = mk_var ((s ^ string_of_int k),`:real`) in
  let ks = 1 -- 6 in
  let ps = map (num_var "p") ks and ns = map (num_var "n") ks
  and rs = map (num_var "r") ks in
  let xs = map (real_var "x") ks and zs = map (real_var "z") ks in
  let ball p n r =
    nl_cv_pair (nl_cv_pair (mk_comb (`Cexp_num`,p)) (mk_comb (`Cexp_num`,n)))
               (mk_comb (`Cexp_num`,r)) in
  let cell = nl_cv_tuple (map2 (fun p (n,r) -> ball p n r) ps (zip ns rs)) in
  let th = SPECL (cell :: xs @ zs) NL_DOM_SUBSET in
  let th' =
    CONV_RULE (LAND_CONV (REWRITE_CONV
      (nl_cdefs @ [cexp_fst_def; cexp_snd_def; nl_iv; nl_bm; nl_bp; nl_bn;
                   nl_br; nl_cvn; FST; SND]))) th in
  GENL (ps @ ns @ rs @ xs @ zs) th';;

let NL_PNR_EVAL_CONV = REWRITE_CONV[nl_sc] THENC REAL_RAT_REDUCE_CONV;;

let nl_le_real = `(<=):real->real->bool`;;

let nl_make_cell pp record =
  let xs = dest_list record.nl_xx and zs = dest_list record.nl_zz in
  let los = map (fun tm -> fst (nl_bounds_thms pp tm)) xs
  and his = map (fun tm -> snd (nl_bounds_thms pp tm)) zs in
  let pnrs = map2 (fun (lo,_) (hi,_) -> nl_pnr_of_bounds lo hi) los his in
  let cell = nl_cv_tuple (map nl_cv_ball pnrs) in
  let nums f = map (fun pnr -> mk_numeral (f pnr)) pnrs in
  let inst =
    SPECL (nums (fun (p,_,_) -> p) @ nums (fun (_,n,_) -> n) @
           nums (fun (_,_,r) -> r) @ xs @ zs) NL_DOM_SUBSET_PNR in
  let premises = conjuncts (lhand (concl inst)) in
  let prove_lo prem (_,bound) =
    let ev = NL_PNR_EVAL_CONV (lhand prem) in
    let a = rand (concl ev) in
    let le = EQT_ELIM (REAL_RAT_REDUCE_CONV
               (mk_binop nl_le_real a (lhand (concl bound)))) in
    CONV_RULE (LAND_CONV (K (SYM ev))) (MATCH_MP REAL_LE_TRANS (CONJ le bound)) in
  let prove_hi prem (_,bound) =
    let ev = NL_PNR_EVAL_CONV (rand prem) in
    let b = rand (concl ev) in
    let le = EQT_ELIM (REAL_RAT_REDUCE_CONV
               (mk_binop nl_le_real (rand (concl bound)) b)) in
    CONV_RULE (RAND_CONV (K (SYM ev))) (MATCH_MP REAL_LE_TRANS (CONJ bound le)) in
  let rec pair_up prems los his =
    match prems,los,his with
    | p1 :: p2 :: rest,lo :: los',hi :: his' ->
        prove_lo p1 lo :: prove_hi p2 hi :: pair_up rest los' his'
    | [],[],[] -> []
    | _ -> failwith "nl_make_cell: shape" in
  let ths = pair_up premises los his in
  let subset = MP inst (end_itlist CONJ ths) in
  let cell' = rand (hd (dest_list (rand (rand (concl subset))))) in
  if not (aconv cell cell') then failwith "nl_make_cell: cell mismatch" else
  {nl_cell_term = cell; nl_cell_pnr = pnrs; nl_cell_subset = subset};;

print_endline "NLREC4_LOADED";;
