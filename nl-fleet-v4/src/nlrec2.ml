(* ========================================================================== *)
(* nlrec2: per-record glue, part 2: reification with proof, program terms,    *)
(* well-formedness, real semantics and encoding of one function.              *)
(* ========================================================================== *)

(* ---- powers as products ----------------------------------------------------- *)

let nl_pow_cache = ref ([] : (int * thm) list);;

let nl_pow_thm n =
  try List.assoc n !nl_pow_cache with Failure _ | Not_found ->
  let x = `x:real` in
  let rec prod k =
    if k = 1 then x
    else if k mod 2 = 0 then
      let h = prod (k / 2) in mk_binop `( * ):real->real->real` h h
    else mk_binop `( * ):real->real->real` (prod (k - 1)) x in
  let th =
    prove (mk_eq (mk_binop `(pow):real->num->real` x (mk_small_numeral n),
                  prod n),
           REAL_ARITH_TAC) in
  nl_pow_cache := (n,th) :: !nl_pow_cache;
  th;;

(* ---- reification with proof --------------------------------------------------- *)

(* returns instructions (absolute register numbers) and |- body = body'      *)
let nl_reify2 fun_tm =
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
  and build tm =
    if closed tm then emit (Nl_const tm),REFL tm
    else if is_comb tm && is_comb (rator tm) &&
            is_const (rator (rator tm)) then
      let opc = rator (rator tm) in
      let op = fst (dest_const opc) in
      let a = rand (rator tm) and b = rand tm in
      if op = "$" then
        (if not (aconv a xvar) then nl_reify_fail tm
         else emit (Nl_var (dest_small_numeral b)),REFL tm)
      else if op = "real_add" then bin opc a b (fun p -> Nl_add p)
      else if op = "real_sub" then bin opc a b (fun p -> Nl_sub p)
      else if op = "real_mul" then bin opc a b (fun p -> Nl_mul p)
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
      if op = "real_neg" then un opc a (fun i -> Nl_neg i)
      else if op = "real_inv" then un opc a (fun i -> Nl_inv i)
      else if op = "sqrt" then un opc a (fun i -> Nl_sqrt i)
      else if op = "atn" then un opc a (fun i -> Nl_atn i)
      else nl_reify_fail tm
    else nl_reify_fail tm in
  let _,th = go body in
  rev !instrs,th;;

(* ---- program terms --------------------------------------------------------------- *)

let nl_ins_ty = `:nlins`;;

let nl_prog_terms pp instrs =
  let num k = mk_small_numeral k in
  let rec go k = function
    | [] -> []
    | ins :: tail ->
        let rel i = num (k - 1 - i) in
        let tm,aux =
          match ins with
          | Nl_const c ->
              let (p,n,r),th = nl_const_ball pp c in
              list_mk_comb (`NConst`,[c;nl_num_tm p;nl_num_tm n;nl_num_tm r]),
              Some th
          | Nl_var j -> mk_comb (`NVar`,num j),None
          | Nl_add (i,j) -> list_mk_comb (`NAdd`,[rel i;rel j]),None
          | Nl_sub (i,j) -> list_mk_comb (`NSub`,[rel i;rel j]),None
          | Nl_mul (i,j) -> list_mk_comb (`NMul`,[rel i;rel j]),None
          | Nl_neg i -> mk_comb (`NNeg`,rel i),None
          | Nl_inv i -> mk_comb (`NInv`,rel i),None
          | Nl_sqrt i -> mk_comb (`NSqrt`,rel i),None
          | Nl_atn i -> mk_comb (`NAtn`,rel i),None in
        (tm,aux) :: go (k + 1) tail in
  go 0 instrs;;

(* ---- well-formedness ---------------------------------------------------------------- *)

let NL_WFPROG_NIL = prove
 (`!m. nl_wfprog [] m <=> T`, REWRITE_TAC[nl_wfprog]);;
let NL_WFPROG_CONS = prove
 (`!ins rest m. nl_wfprog (CONS ins rest) m <=>
                nl_wf ins m /\ nl_wfprog rest (SUC m)`,
  REWRITE_TAC[nl_wfprog]);;

(* items: (instruction term, optional ball theorem) list; returns
   |- nl_wfprog [ins0; ...] 0                                                 *)
let nl_wfprog_thm items =
  let n = length items in
  let rec build k items =
    match items with
    | [] ->
        mk_list ([],nl_ins_ty),
        EQT_ELIM (SPEC (mk_small_numeral k) NL_WFPROG_NIL)
    | (ins,aux) :: tail ->
        let rest,rest_th = build (k + 1) tail in
        let ktm = mk_small_numeral k in
        let wf_tm = list_mk_comb (`nl_wf`,[ins;ktm]) in
        let wf_th =
          match aux with
          | Some ball_th -> EQ_MP (SYM (REWRITE_CONV[nl_wf] wf_tm)) ball_th
          | None ->
              EQT_ELIM ((REWRITE_CONV[nl_wf] THENC NUM_REDUCE_CONV) wf_tm) in
        let clause = SPECL [ins;rest;ktm] NL_WFPROG_CONS in
        let clause' =
          CONV_RULE (RAND_CONV (RAND_CONV (RAND_CONV NUM_SUC_CONV))) clause in
        mk_cons ins rest,EQ_MP (SYM clause') (CONJ wf_th rest_th) in
  let _ = n in
  build 0 items;;

(* ---- real semantics -------------------------------------------------------------------- *)

let NL_FRUN_NIL = prove
 (`!fs. nl_frun [] fs = fs`, REWRITE_TAC[nl_frun]);;
let NL_FRUN_CONS = prove
 (`!ins rest fs. nl_frun (CONS ins rest) fs =
                 nl_frun rest (CONS (nl_fsem ins fs) fs)`,
  REWRITE_TAC[nl_frun]);;

let NL_EL_0 = prove
 (`!h:A t. EL 0 (CONS h t) = h`,
  REWRITE_TAC[EL; HD]);;

let NL_EL_SUC = prove
 (`!n h:A t. EL (SUC n) (CONS h t) = EL n t`,
  REWRITE_TAC[EL; TL]);;

let nl_fty = `:real^6->real`;;

(* |- EL i fs = g  for an explicit list term fs *)
let rec nl_el_thm i fs =
  let h,t = dest_cons fs in
  if i = 0 then ISPECL [h;t] NL_EL_0
  else
    let itm = mk_small_numeral i in
    let suc = num_CONV itm in
    let th0 = AP_THM (AP_TERM `EL:num->(real^6->real)list->real^6->real` suc) fs in
    let th1 = ISPECL [rand (rand (concl suc));h;t] NL_EL_SUC in
    TRANS th0 (TRANS th1 (nl_el_thm (i - 1) t));;

(* |- nl_fsem ins fs = (\x. body)  with every EL looked up and beta-reduced   *)
let nl_fsem_thm ins fs =
  let cname = fst (dest_const (fst (strip_comb ins))) in
  let th0 =
    GEN_REWRITE_CONV I [nl_fsem] (list_mk_comb (`nl_fsem`,[ins;fs])) in
  let el_beta tm =
    (* tm = EL i fs x *)
    let el,x = dest_comb tm in
    let i = dest_small_numeral (lhand el) in
    let th1 = AP_THM (nl_el_thm i fs) x in
    TRANS th1 (BETA_CONV (rand (concl th1))) in
  let conv =
    if cname = "NConst" || cname = "NVar" then ALL_CONV
    else if cname = "NAdd" || cname = "NSub" || cname = "NMul" then
      ABS_CONV (COMB2_CONV (RAND_CONV el_beta) el_beta)
    else ABS_CONV (RAND_CONV el_beta) in
  CONV_RULE (RAND_CONV conv) th0;;

(* items: instruction terms in order; returns
   |- nl_frun [ins0; ...] [] = [g_last; ...; g_0]                             *)
let nl_frun_thm ins_terms =
  let prog = mk_list (ins_terms,nl_ins_ty) in
  let frun_c = `nl_frun` in
  let rec go th rest fs =
    match rest with
    | [] -> TRANS th (ISPEC fs NL_FRUN_NIL)
    | ins :: tail ->
        let rest_tm = mk_list (tail,nl_ins_ty) in
        let step = ISPECL [ins;rest_tm;fs] NL_FRUN_CONS in
        let sem = nl_fsem_thm ins fs in
        let g = rand (concl sem) in
        let cong =
          AP_TERM (mk_comb (frun_c,rest_tm))
            (AP_THM (AP_TERM `CONS:(real^6->real)->(real^6->real)list->(real^6->real)list` sem) fs) in
        go (TRANS th (TRANS step cong)) tail (mk_cons g fs) in
  let nil = mk_list ([],nl_fty) in
  go (REFL (list_mk_comb (frun_c,[prog;nil]))) ins_terms nil;;

print_endline "NLREC2_LOADED";;
