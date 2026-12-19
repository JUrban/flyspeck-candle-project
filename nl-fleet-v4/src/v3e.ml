(* ========================================================================== *)
(* v2e: per-record glue for version-2 programs: reification (with PScale and  *)
(* PMulV), program terms, well-formedness, real semantics, packages, dumps    *)
(* for the search (csearch/nlsearch2), the certificate theorem and the batch  *)
(* entry points.  Replaces nl_job_dump / nl_job_prove of nljob.               *)
(* ========================================================================== *)

type nl_ins3 =
  | I3_const of term
  | I3_var of int
  | I3_add of int * int
  | I3_sub of int * int
  | I3_mul of int * int
  | I3_neg of int
  | I3_inv of int
  | I3_sqrt of int
  | I3_atn of int
  | I3_scale of term * int
  | I3_mulv of int * int
  | I3_matan of int;;

(* ---- reification with proof ----------------------------------------------------- *)

let nl_real_mul = `( * ):real->real->real`;;

(* returns instructions (absolute register numbers) and |- body = body'      *)
let nl_reify4 fun_tm =
  let xvar,body = dest_abs fun_tm in
  let instrs = ref [] and count = ref 0 and memo = ref [] in
  let emit ins =
    instrs := ins :: !instrs;
    count := !count + 1;
    !count - 1 in
  let rec lookup tm = function
    | [] -> None
    | (key,value) :: tail -> if aconv key tm then Some value else lookup tm tail in
  let closed tm = not (vfree_in xvar tm) in
  let var_index tm =
    if is_comb tm && is_comb (rator tm) && is_const (rator (rator tm)) &&
       fst (dest_const (rator (rator tm))) = "$" &&
       aconv (rand (rator tm)) xvar
    then dest_small_numeral (rand tm) else 0 in
  let rec go tm =
    match lookup tm !memo with
    | Some value -> value
    | None ->
        let value = build tm in
        memo := (tm,value) :: !memo;
        value
  and bin op a b ins =
    let i,tha = go a in
    let j,thb = go b in
    emit (ins (i,j)),MK_COMB (AP_TERM op tha,thb)
  and un op a ins =
    let i,tha = go a in
    emit (ins i),AP_TERM op tha
  and mul opc a b =
    (* a * b : constant or coordinate factor first, the other as a register *)
    if closed a then
      let j,thb = go b in
      emit (I3_scale (a,j)),AP_TERM (mk_comb (opc,a)) thb
    else if closed b then
      let i,tha = go a in
      emit (I3_scale (b,i)),
      TRANS (SPECL [a;b] REAL_MUL_SYM) (AP_TERM (mk_comb (opc,b)) tha)
    else if var_index a > 0 then
      let j,thb = go b in
      emit (I3_mulv (var_index a,j)),AP_TERM (mk_comb (opc,a)) thb
    else if var_index b > 0 then
      let i,tha = go a in
      emit (I3_mulv (var_index b,i)),
      TRANS (SPECL [a;b] REAL_MUL_SYM) (AP_TERM (mk_comb (opc,b)) tha)
    else bin opc a b (fun p -> I3_mul p)
  and build tm =
    if closed tm then emit (I3_const tm),REFL tm
    else if is_comb tm && is_comb (rator tm) &&
            is_const (rator (rator tm)) then
      let opc = rator (rator tm) in
      let op = fst (dest_const opc) in
      let a = rand (rator tm) and b = rand tm in
      if op = "$" then
        (if not (aconv a xvar) then nl_reify_fail tm
         else emit (I3_var (dest_small_numeral b)),REFL tm)
      else if op = "real_add" then bin opc a b (fun p -> I3_add p)
      else if op = "real_sub" then bin opc a b (fun p -> I3_sub p)
      else if op = "real_mul" then mul opc a b
      else if op = "real_div" then
        let th0 = SPECL [a;b] real_div in
        let i,th1 = go (rand (concl th0)) in
        i,TRANS th0 th1
      else if op = "real_pow" then
        let n = dest_small_numeral b in
        if n < 1 then nl_reify_fail tm else
        let th0 = INST [a,`x:real`] (nl_pow_thm n) in
        let i,th1 = go (rand (concl th0)) in
        i,TRANS th0 th1
      else nl_reify_fail tm
    else if is_comb tm && is_const (rator tm) then
      let opc = rator tm in
      let op = fst (dest_const opc) and a = rand tm in
      if op = "real_neg" then un opc a (fun i -> I3_neg i)
      else if op = "real_inv" then un opc a (fun i -> I3_inv i)
      else if op = "sqrt" then un opc a (fun i -> I3_sqrt i)
      else if op = "atn" then un opc a (fun i -> I3_atn i)
      else if op = "matan" then un opc a (fun i -> I3_matan i)
      else nl_reify_fail tm
    else nl_reify_fail tm in
  let _,th = go body in
  rev !instrs,th;;

(* ---- program terms ---------------------------------------------------------------- *)

let nl_op3_ty = `:nlop3`;;

let nl_prog_terms3 pp instrs =
  let num k = mk_small_numeral k in
  let rec go k = function
    | [] -> []
    | ins :: tail ->
        let rel i = num (k - 1 - i) in
        let tm,aux =
          match ins with
          | I3_const c ->
              let (p,n,r),th = nl_const_ball pp c in
              list_mk_comb (`PConst`,[c;nl_num_tm p;nl_num_tm n;nl_num_tm r]),
              Some th
          | I3_var j -> mk_comb (`PVar`,num j),None
          | I3_add (i,j) -> list_mk_comb (`PAdd`,[rel i;rel j]),None
          | I3_sub (i,j) -> list_mk_comb (`PSub`,[rel i;rel j]),None
          | I3_mul (i,j) -> list_mk_comb (`PMul`,[rel i;rel j]),None
          | I3_neg i -> mk_comb (`PNeg`,rel i),None
          | I3_inv i -> mk_comb (`PInv`,rel i),None
          | I3_sqrt i -> mk_comb (`PSqrt`,rel i),None
          | I3_atn i -> mk_comb (`PAtn`,rel i),None
          | I3_scale (c,i) ->
              let (p,n,r),th = nl_const_ball pp c in
              list_mk_comb (`PScale`,
                [c;nl_num_tm p;nl_num_tm n;nl_num_tm r;rel i]),
              Some th
          | I3_mulv (j,i) -> list_mk_comb (`PMulV`,[num j;rel i]),None
          | I3_matan i -> mk_comb (`PMatan`,rel i),None in
        (tm,aux) :: go (k + 1) tail in
  go 0 instrs;;

(* ---- well-formedness ----------------------------------------------------------------- *)

let NL_WFPROG3_NIL = prove
 (`!m. nl_wfprog3 [] m <=> T`, REWRITE_TAC[nl_wfprog3]);;
let NL_WFPROG3_CONS = prove
 (`!ins rest m. nl_wfprog3 (CONS ins rest) m <=>
                nl_wf3 ins m /\ nl_wfprog3 rest (SUC m)`,
  REWRITE_TAC[nl_wfprog3]);;

let nl_wfprog3_thm items =
  let rec build k items =
    match items with
    | [] ->
        mk_list ([],nl_op3_ty),
        EQT_ELIM (SPEC (mk_small_numeral k) NL_WFPROG3_NIL)
    | (ins,aux) :: tail ->
        let rest,rest_th = build (k + 1) tail in
        let ktm = mk_small_numeral k in
        let wf_tm = list_mk_comb (`nl_wf3`,[ins;ktm]) in
        let unfold = GEN_REWRITE_CONV I [nl_wf3] wf_tm in
        let rhs = rand (concl unfold) in
        let wf_th =
          match aux with
          | Some ball_th ->
              if is_conj rhs then
                EQ_MP (SYM unfold)
                  (CONJ ball_th (EQT_ELIM (NUM_REDUCE_CONV (rand rhs))))
              else EQ_MP (SYM unfold) ball_th
          | None -> EQ_MP (SYM unfold) (EQT_ELIM (NUM_REDUCE_CONV rhs)) in
        let clause = SPECL [ins;rest;ktm] NL_WFPROG3_CONS in
        let clause' =
          CONV_RULE (RAND_CONV (RAND_CONV (RAND_CONV NUM_SUC_CONV))) clause in
        mk_cons ins rest,EQ_MP (SYM clause') (CONJ wf_th rest_th) in
  build 0 items;;

(* ---- real semantics with function variables -------------------------------------- *)

let NL_FRUN3_NIL = prove
 (`!fs. nl_frun3 [] fs = fs`, REWRITE_TAC[nl_frun3]);;
let NL_FRUN3_CONS = prove
 (`!ins rest fs. nl_frun3 (CONS ins rest) fs =
                 nl_frun3 rest (CONS (nl_fsem3 ins fs) fs)`,
  REWRITE_TAC[nl_frun3]);;

let nl_frun3_const = `nl_frun3`;;
let nl_fsem3_const = `nl_fsem3`;;

(* Returns |- HD (nl_frun3 prog []) = G /\ ~(nl_frun3 prog [] = [])          *)
let nl_frun3_hd_thm ins_terms =
  let n = length ins_terms in
  if n = 0 then failwith "nl_frun3_hd_thm: empty program" else
  let nil = mk_list ([],nl_fty) in
  let rec fs_list k acc cur =
    if k > n then rev acc
    else fs_list (k + 1) (cur :: acc)
           (if k < n then mk_cons (nl_gvar k) cur else cur) in
  let fs = Array.of_list (fs_list 0 [] nil) in
  let rec rest_list items =
    match items with
    | [] -> [mk_list ([],nl_op3_ty)]
    | ins :: tail ->
        let below = rest_list tail in
        mk_cons ins (hd below) :: below in
  let rest = Array.of_list (rest_list ins_terms) in
  let lookup k tm =
    let el,x = dest_comb tm in
    let i = dest_small_numeral (lhand el) in
    let lem = nl_el_lemma i in
    let theta =
      (Array.get fs (k - 1 - i),nl_el_tvar) ::
      map (fun j -> nl_gvar (k - 1 - j),nl_el_hvar j) (0 -- i) in
    AP_THM (INST theta lem) x in
  let kind cname =
    if cname = "PConst" || cname = "PVar" then 0
    else if cname = "PAdd" || cname = "PSub" || cname = "PMul" then 2
    else 1 in
  let rec go k items th rhss =
    match items with
    | [] -> th,rev rhss
    | ins :: tail ->
        let fsk = Array.get fs k in
        let sem0 =
          GEN_REWRITE_CONV I [nl_fsem3]
            (list_mk_comb (nl_fsem3_const,[ins;fsk])) in
        let cname = fst (dest_const (fst (strip_comb ins))) in
        let conv =
          if kind cname = 0 then ALL_CONV
          else if kind cname = 2 then
            ABS_CONV (COMB2_CONV (RAND_CONV (lookup k)) (lookup k))
          else ABS_CONV (RAND_CONV (lookup k)) in
        let sem1 = CONV_RULE (RAND_CONV conv) sem0 in
        let rhs = rand (concl sem1) in
        let gk = nl_gvar k in
        let sem2 = TRANS sem1 (SYM (ASSUME (mk_eq (gk,rhs)))) in
        let rest1 = Array.get rest (k + 1) in
        let step = SPECL [ins;rest1;fsk] NL_FRUN3_CONS in
        let cong =
          AP_TERM (mk_comb (nl_frun3_const,rest1))
            (AP_THM (AP_TERM nl_cons_const sem2) fsk) in
        go (k + 1) tail (TRANS th (TRANS step cong))
           ((kind cname,ins,rhs) :: rhss) in
  let prog = Array.get rest 0 in
  let th0,rhss =
    go 0 ins_terms (REFL (list_mk_comb (nl_frun3_const,[prog;nil]))) [] in
  let th1 = TRANS th0 (SPEC (Array.get fs n) NL_FRUN3_NIL) in
  let both = MATCH_MP NL_HD_CONS th1 in
  let rec expand infos gs proofs =
    match infos with
    | [] -> rev gs,rev proofs
    | (kd,ins,rhs) :: tail ->
        let g,pf =
          if kd = 0 then rhs,REFL rhs
          else
            let x,body = dest_abs rhs in
            let args = snd (strip_comb ins) in
            let get i = List.nth gs i in                 (* gs is reversed *)
            let red =
              if kd = 2 then
                let opc = rator (rator body) in
                let i = dest_small_numeral (List.nth args 0)
                and j = dest_small_numeral (List.nth args 1) in
                ABS x (MK_COMB (AP_TERM opc (BETA_CONV (mk_comb (get i,x))),
                                BETA_CONV (mk_comb (get j,x))))
              else
                (* one register operand: the last argument of the instruction *)
                let opc = rator body in
                let i = dest_small_numeral (last args) in
                ABS x (AP_TERM opc (BETA_CONV (mk_comb (get i,x)))) in
            rand (concl red),SYM red in
        expand tail (g :: gs) (pf :: proofs) in
  let gs,proofs = expand rhss [] [] in
  let theta = map2 (fun g k -> g,nl_gvar k) gs (0 -- (n - 1)) in
  let inst = INST theta both in
  let final = itlist PROVE_HYP proofs inst in
  if hyp final <> [] then failwith "nl_frun3_hd_thm: hypotheses left"
  else final;;

(* ---- packages ------------------------------------------------------------------------ *)

type nl_pkg3 = {
  nl_pkg3_fun : term;
  nl_pkg3_instrs : nl_ins3 list;
  nl_pkg3_items : (term * thm option) list;
  nl_pkg3_prog : term;
  nl_pkg3_wf : thm;
  nl_pkg3_hd : thm;
  nl_pkg3_nonempty : thm;
};;

let nl_pkg3_cache = ref ([] : (term * nl_pkg3) list);;

let nl_make_pkg3 pp f =
  let instrs,eq = nl_reify4 f in
  let items = nl_prog_terms3 pp instrs in
  let prog,wf = nl_wfprog3_thm items in
  let both = nl_frun3_hd_thm (map fst items) in
  let xvar = fst (dest_abs f) in
  let hd_th = TRANS (CONJUNCT1 both) (ABS xvar (SYM eq)) in
  {nl_pkg3_fun = f; nl_pkg3_instrs = instrs; nl_pkg3_items = items;
   nl_pkg3_prog = prog; nl_pkg3_wf = wf; nl_pkg3_hd = hd_th;
   nl_pkg3_nonempty = CONJUNCT2 both};;

let nl_get_pkg3 pp f =
  let rec find = function
    | [] -> None
    | (key,value) :: tail -> if aconv key f then Some value else find tail in
  match find !nl_pkg3_cache with
  | Some pkg -> pkg
  | None ->
      let pkg = nl_make_pkg3 pp f in
      nl_pkg3_cache := (f,pkg) :: !nl_pkg3_cache;
      pkg;;

let nl_prog3_ty = `:(nlop3)list`;;

let NL_WFS3_NIL = prove (`nl_wfs3 []`, REWRITE_TAC[nl_wfs3; ALL]);;
let NL_WFS3_CONS = prove
 (`!p ps. nl_wfprog3 p 0 /\ ~(nl_frun3 p [] = []) /\ nl_wfs3 ps
          ==> nl_wfs3 (CONS p ps)`,
  SIMP_TAC[nl_wfs3; ALL]);;
let NL_FUNS3_NIL = prove (`nl_funs3 [] = []`, REWRITE_TAC[nl_funs3; MAP]);;
let NL_FUNS3_CONS = prove
 (`!p ps f fs. HD (nl_frun3 p []) = f /\ nl_funs3 ps = fs
               ==> nl_funs3 (CONS p ps) = CONS f fs`,
  SIMP_TAC[nl_funs3; MAP]);;

let nl_make_progs3 pkgs =
  let rec build = function
    | [] -> mk_list ([],nl_prog3_ty),NL_WFS3_NIL,NL_FUNS3_NIL
    | pkg :: tail ->
        let ps,wfs,funs = build tail in
        let wfs' =
          MATCH_MP NL_WFS3_CONS
            (CONJ pkg.nl_pkg3_wf (CONJ pkg.nl_pkg3_nonempty wfs)) in
        let funs' = MATCH_MP NL_FUNS3_CONS (CONJ pkg.nl_pkg3_hd funs) in
        mk_cons pkg.nl_pkg3_prog ps,wfs',funs' in
  let ps,wfs,funs = build pkgs in
  let enc =
    REWRITE_CONV[nl_encps3; nl_encp3; nl_enc3] (mk_comb (`nl_encps3`,ps)) in
  {nl_ps_term = ps; nl_ps_wfs = wfs; nl_ps_funs = funs; nl_ps_enc = enc};;

(* ---- dumps for the search (csearch/nlsearch2) ------------------------------------- *)

let nl_dump_pkg3 label k pkg =
  let name = label ^ " f" ^ string_of_int k in
  let nums args ks =
    end_itlist (fun a b -> a ^ " " ^ b)
      (map (fun i -> string_of_num (dest_numeral (List.nth args i))) ks) in
  print_endline
    ("NLPROG " ^ name ^ " " ^ string_of_int (length pkg.nl_pkg3_instrs));
  do_list
    (fun (ins,(tm,_)) ->
      let args = snd (strip_comb tm) in
      print_endline
        ("NLI " ^
         (match ins with
          | I3_const _ -> "C " ^ nums args [1;2;3]
          | I3_var j -> "V " ^ string_of_int j
          | I3_add (i,j) -> "A " ^ string_of_int i ^ " " ^ string_of_int j
          | I3_sub (i,j) -> "S " ^ string_of_int i ^ " " ^ string_of_int j
          | I3_mul (i,j) -> "M " ^ string_of_int i ^ " " ^ string_of_int j
          | I3_neg i -> "N " ^ string_of_int i
          | I3_inv i -> "I " ^ string_of_int i
          | I3_sqrt i -> "Q " ^ string_of_int i
          | I3_atn i -> "T " ^ string_of_int i
          | I3_scale (_,i) -> "K " ^ nums args [1;2;3] ^ " " ^ string_of_int i
          | I3_mulv (j,i) -> "W " ^ string_of_int j ^ " " ^ string_of_int i
          | I3_matan i -> "U " ^ string_of_int i)))
    (zip pkg.nl_pkg3_instrs pkg.nl_pkg3_items);
  print_endline ("NLPROG_END " ^ name);;

print_endline "V3E_PART1_LOADED";;
