let NL_POINT_BOX = prove
 (`!(f:real^6->real) a hi.
     f a <= hi ==> (!y. y IN interval [a,a] ==> f y <= hi)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN
  REWRITE_TAC[INTERVAL_SING; IN_SING] THEN GEN_TAC THEN
  DISCH_THEN SUBST1_TAC THEN ASM_REWRITE_TAC[]);;

(* point_th: |- f (vector US) <= &0  with US the corner chosen by the flags;
   result:   |- !y. y IN interval [vector XS, vector ZS] ==> f y <= &0        *)
let nl_mono_thm record progs cell flags point_th =
  let grad = nl_grad_thm progs cell flags in
  let d2 = CONJUNCT1 grad in
  let sprops = CONJUNCTS (CONJUNCT2 grad) in
  let f = rand (concl d2) in
  let dom = rand (rator (concl d2)) in
  let sign k flag =
    let th =
      REWRITE_RULE[nl_sprop; injectivity "cval"; ARITH_EQ]
        (List.nth sprops (k - 1)) in
    if flag = 0 then MATCH_MP NL_NEG_LE th
    else if flag = 1 then MATCH_MP NL_POS_LE th
    else TRUTH in
  let xs = dest_list record.nl_xx and zs = dest_list record.nl_zz in
  let inst_all avs bvs t th =
    INST ([f,`f:real^6->real`; dom,`domain:real^6#real^6`; `&0`,`hi:real`;
           t,`t:real`] @
          map2 (fun v k -> v,nl_avar k) avs nl_six @
          map2 (fun v k -> v,nl_bvar k) bvs nl_six) th in
  let rec walk k avs bvs sub =
    if k > 6 then
      (let a = nl_vec6 avs and b = nl_vec6 bvs in
       if not (aconv a b) then failwith "nl_mono_thm: the last box is not a point"
       else MP (ISPECL [f; a; `&0`] NL_POINT_BOX) point_th)
    else
      let flag = List.nth flags (k - 1) in
      let aj = List.nth avs (k - 1) and bj = List.nth bvs (k - 1) in
      let t = if flag = 1 then bj else aj in
      let avs' = nl_repl k t avs and bvs' = nl_repl k t bvs in
      let sp = inst_all avs bvs t (List.nth nl_subpeel_lemmas (k - 1)) in
      let sub' =
        MP sp (CONJ sub (CONJ (nl_le_const_thm aj t) (nl_le_const_thm t bj))) in
      let inner = walk (k + 1) avs' bvs' sub' in
      let pl = inst_all avs bvs t (List.nth nl_peel_lemmas (k - 1)) in
      let disj_tm = lhand (rand (rand (lhand (concl pl)))) in
      let d1,d23 = dest_disj disj_tm in
      let d2',d3 = dest_disj d23 in
      let disj_th =
        if flag = 0 then DISJ1 (CONJ (REFL aj) (sign k 0)) d23
        else if flag = 1 then DISJ2 d1 (DISJ1 (CONJ (REFL bj) (sign k 1)) d3)
        else if aconv aj bj then DISJ2 d1 (DISJ2 d2' (CONJ (REFL aj) (REFL aj)))
        else failwith ("nl_mono_thm: coordinate " ^ string_of_int k ^
                       " is not degenerate") in
      MP pl (CONJ sub (CONJ d2 (CONJ disj_th inner))) in
  walk 1 xs zs cell.nl_cell_subset;;

(* ---- the value at the corner ---------------------------------------------------- *)

(* corner: (name, term) for the variables of the target; sharp: |- E[corner] = &0
   or |- E[corner] <= &0 with E the left side of the target's inequality.
   us: the corner in the record's bound terms (one per variable of the padded
   vector).  Result: |- f (vector us) <= &0                                   *)
let nl_point_thm record pads us corner sharp =
  let f =
    match record.nl_functions with
    | [f] -> f
    | _ -> failwith "nl_point_thm: one function expected" in
  let vars = M_taylor.dest_vector record.nl_variable_vector in
  let sigma_of v =
    if exists (aconv v) pads then `&0`,v
    else
      (try List.assoc (fst (dest_var v)) corner,v
       with Not_found -> failwith ("nl_point_thm: no value for " ^
                                   fst (dest_var v))) in
  let all_vars = union (frees record.nl_target) vars in
  let sigma = map sigma_of all_vars in
  let t1 = INST sigma (TRANS record.nl_reconstruction record.nl_expansion) in
  let target_s = lhand (concl t1) in
  let recon_s = INST sigma record.nl_reconstruction in
  let target_th =
    prove (target_s,
      REWRITE_TAC[recon_s] THEN
      REWRITE_TAC[Sphere.ineq; sharp; REAL_LE_REFL]) in
  let conv_s = EQ_MP t1 target_th in
  let split = PURE_REWRITE_CONV[IMP_IMP; GSYM CONJ_ASSOC] (concl conv_s) in
  let imp = EQ_MP split conv_s in
  let cond = lhand (concl imp) in
  let cond_th =
    end_itlist CONJ
      (map (fun c -> nl_le_const_thm (lhand c) (rand c)) (conjuncts cond)) in
  let ineq_th = MP imp cond_th in
  let ineq,_,_ = M_verifier_main.dest_ineq record.nl_converted in
  let std = INST sigma (nl_standard_eq ineq) in
  let e_th = EQ_MP std ineq_th in                 (* |- e[u] <= &0 *)
  (* f (vector u's) = e[u], then the corner in the record's bound terms *)
  let u_terms = map (fun v -> fst (sigma_of v)) vars in
  let fu = mk_comb (f,nl_vec6 u_terms) in
  let beta = (BETA_CONV THENC PURE_REWRITE_CONV nl_comp6) fu in
  let le_u =
    EQ_MP (SYM (AP_THM (AP_TERM nl_le_real_tm beta) `&0`)) e_th in
  let eqs =
    map2 (fun u_rec u ->
      if aconv u_rec u then REFL u_rec
      else EQT_ELIM (REAL_RAT_REDUCE_CONV (mk_eq (u_rec,u)))) us u_terms in
  let list_eq =
    itlist (fun eq acc -> MK_COMB (AP_TERM `CONS:real->(real)list->(real)list` eq,acc))
      eqs (REFL `[]:(real)list`) in
  let vec_eq = AP_TERM (rator (nl_vec6 us)) list_eq in
  EQ_MP (SYM (AP_THM (AP_TERM nl_le_real_tm (AP_TERM f vec_eq)) `&0`)) le_u;;

(* ---- from the box to the stated inequality --------------------------------------- *)

let nl_sharp_final record cell mono pads =
  let v1 = record.nl_variable_vector in
  let th1 = SPEC v1 mono in
  let th2 =
    CONV_RULE (RAND_CONV (LAND_CONV (BETA_CONV THENC PURE_REWRITE_CONV nl_comp6)))
      th1 in
  let th3 =
    CONV_RULE (LAND_CONV (REWRITE_CONV ([IN_INTERVAL; nl_dim6; nl_all6] @ nl_comp6)))
      th2 in
  let ineq,_,_ = M_verifier_main.dest_ineq record.nl_converted in
  let std = nl_standard_eq ineq in
  let ante = lhand (concl th3) in
  let th4 = DISCH ante (EQ_MP (SYM std) (UNDISCH th3)) in
  let theorem =
    if pads = [] then th4
    else REWRITE_RULE[REAL_LE_REFL] (INST (map (fun d -> `&0`,d) pads) th4) in
  let bridge = TAUT (mk_imp (concl theorem,record.nl_converted)) in
  let expanded = MP bridge theorem in
  let case_theorem = REWRITE_RULE [GSYM record.nl_expansion] expanded in
  let final =
    (SPEC_ALL o REWRITE_RULE [GSYM record.nl_reconstruction]) case_theorem in
  if hyp final <> [] || not (aconv (concl final) record.nl_target) then
    failwith "nl_sharp_final: final theorem does not match the target"
  else final;;

(* ---- one monotone box --------------------------------------------------------------- *)

let nl_mono_case target flags corner sharp =
  let record0 = nl_record_term target in
  let record,pads = nl_pad_record record0 in
  let fs = record.nl_functions in
  let _,progs = nl_get_progs3 fs in
  let cell = nl_make_cell !nl_pp record in
  let flags6 = flags @ map (fun _ -> 2) pads in
  let xs = dest_list record.nl_xx and zs = dest_list record.nl_zz in
  let us = map2 (fun fl (x,z) -> if fl = 1 then z else x) flags6 (zip xs zs) in
  let point_th = nl_point_thm record pads us corner sharp in
  let mono = nl_mono_thm record progs cell flags6 point_th in
  nl_sharp_final record cell mono pads;;

print_endline "NLSHARP2_LOADED";;
(* ========================================================================== *)
(* nlsharp4: the five sharp records (native: azure/flyspeck-nat/              *)
(* sharp_ineqs.hl).  A record is split as there: one box around the sharp     *)
(* point, proved by monotonicity (nlsharp1/2) with the value at the point     *)
(* (nlsharp3), and ordinary sub-boxes proved by the checker; the pieces are   *)
(* put together by case splits on the variables.                              *)
(*                                                                            *)
(*   nl_sharp_begin G INDEX      (after nl_job_source) the record's target    *)
(*   nl_sharp_mono G             the monotone box                             *)
(*   nl_sharp_dump G K           prepare and dump ordinary sub-box K (1,2,..) *)
(*                               label "<G>_c<K>"; then the search, the       *)
(*                               tokens by nl_tok_add and                     *)
(*   nl_sharp_prove_buf G K      proves it                                    *)
(*   nl_sharp_finish G           |- target                                    *)
(* ========================================================================== *)

let nl_ineqm_parts target =
  let head,args = strip_comb target in
  match args with
  | [vars; bounds; body] -> head,vars,dest_list bounds,body
  | _ -> failwith "nl_ineqm_parts: not an ineqm term";;

(* changes: (k, lower option, upper option) *)
let nl_with_bounds target changes =
  let head,vars,bounds,body = nl_ineqm_parts target in
  let change k b =
    let lo,hi = dest_pair b in
    let rec find = function
      | [] -> b
      | (k',lo',hi') :: tail ->
          if k' = k then
            mk_pair ((match lo' with Some t -> t | None -> lo),
                     (match hi' with Some t -> t | None -> hi))
          else find tail in
    find changes in
  let bounds' = map2 change (1 -- length bounds) bounds in
  list_mk_comb (head,[vars; mk_list (bounds',type_of (hd bounds)); body]);;

type nl_sharp_plan = {
  nl_sp_mono : (int * term option * term option) list;
  nl_sp_flags : int list;
  nl_sp_corner : (string * term) list;
  nl_sp_point : thm;                 (* azure statement, with lets *)
  nl_sp_others : (int * term option * term option) list list;
  nl_sp_splits : (string * term) list;
};;

let nl_corner l = map2 (fun k t -> ("x" ^ string_of_int k),t) (1 -- 6) l;;

let nl_sharp_plans =
  let c799 = `#7.99` and c2001 = `#2.001 * #2.001` and c201 = `#2.01 * #2.01` in
  let four = `&4` and one = `&1` and eight = `&8` in
  ["13158",
   {nl_sp_mono = []; nl_sp_flags = [0;0;0;0;0;0];
    nl_sp_corner = nl_corner [four;four;four;four;four;four];
    nl_sp_point = TSKAJXY_RIBCYXU_SHARP; nl_sp_others = []; nl_sp_splits = []};
   "13075",
   {nl_sp_mono = []; nl_sp_flags = [0;0;0];
    nl_sp_corner = nl_corner [one;one;one;four;four;four];
    nl_sp_point = QZECFIC_WT0_CORNER; nl_sp_others = []; nl_sp_splits = []};
   "11959",
   {nl_sp_mono = [1,Some c799,None]; nl_sp_flags = [1];
    nl_sp_corner = nl_corner [eight;one;one;one;one;one];
    nl_sp_point = GRKIBMP_B_V2_SHARP;
    nl_sp_others = [[1,None,Some c799]]; nl_sp_splits = ["x1",c799]};
   "13077",
   {nl_sp_mono = [1,Some c799,None; 4,None,Some c2001];
    nl_sp_flags = [1;0;0;0;0;0];
    nl_sp_corner = nl_corner [eight;four;four;four;four;four];
    nl_sp_point = TSKAJXY_IYOUOBF_SHARP_V2;
    nl_sp_others = [[1,None,Some c799]; [4,Some c2001,None]];
    nl_sp_splits = ["x1",c799; "x4",c2001]};
   "11966",
   {nl_sp_mono = [1,None,Some c201; 2,None,Some c201; 3,None,Some c201];
    nl_sp_flags = [0;0;0;2;2;2];
    nl_sp_corner = nl_corner [four;four;four;four;four;four];
    nl_sp_point = OMKYNLT_3336871894_SHARP;
    nl_sp_others = [[1,Some c201,None]; [2,Some c201,None]; [3,Some c201,None]];
    nl_sp_splits = ["x1",c201; "x2",c201; "x3",c201]}];;

let nl_sharp_targets = ref ([] : (string * term) list);;
let nl_thm_tbl = ref ([] : (string * thm) list);;

let nl_sharp_begin g index =
  try
    let src = snd (hd !nl_cur_source) in
    let target = List.nth src.nl_cases index in
    nl_sharp_targets := (g,target) :: !nl_sharp_targets;
    let plan = List.assoc g nl_sharp_plans in
    print_endline ("NLSHARP_BEGIN " ^ g ^ " others=" ^
                   string_of_int (length plan.nl_sp_others))
  with Failure msg -> print_endline ("NLSHARP_FAIL " ^ g ^ " begin :: " ^ msg)
     | Not_found -> print_endline ("NLSHARP_FAIL " ^ g ^ " begin :: no plan");;

(* |- E[corner] = &0  for the left side E of the target's inequality *)
let nl_sharp_point_thm target plan =
  let _,_,_,body = nl_ineqm_parts target in
  let e = lhand body in
  let sigma =
    map (fun v -> List.assoc (fst (dest_var v)) plan.nl_sp_corner,v) (frees e) in
  let goal = mk_eq (vsubst sigma e,`&0`) in
  let azure = CONV_RULE (DEPTH_CONV let_CONV) plan.nl_sp_point in
  if aconv (concl azure) goal then azure else
  try prove (goal,REWRITE_TAC[azure])
  with Failure _ -> prove (goal,MP_TAC azure THEN REAL_ARITH_TAC);;

let nl_sharp_mono g =
  try
    let target = List.assoc g !nl_sharp_targets in
    let plan = List.assoc g nl_sharp_plans in
    let axioms_before = length (axioms ()) in
    let case = nl_with_bounds target plan.nl_sp_mono in
    let point = nl_sharp_point_thm target plan in
    let th = nl_mono_case case plan.nl_sp_flags plan.nl_sp_corner point in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    (nl_thm_tbl := ((g ^ "_c0"),th) :: !nl_thm_tbl;
     print_endline ("NLSHARP_MONO_OK " ^ g ^ " hyps=" ^
                    string_of_int (length (hyp th))))
  with Failure msg -> print_endline ("NLSHARP_FAIL " ^ g ^ " mono :: " ^ msg)
     | Not_found -> print_endline ("NLSHARP_FAIL " ^ g ^ " mono :: Not_found");;

(* ---- ordinary sub-boxes ------------------------------------------------------------ *)

let nl_term_dump label target =
  try
    let record0 = nl_record_term target in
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
    (let rec each k = function
       | [] -> ()
       | pkg :: tail -> nl_dump_pkg3 label k pkg; each (k + 1) tail in
     each 0 pkgs);
    print_endline ("NLDUMP_OK " ^ label ^ " functions=" ^
                   string_of_int (length fs) ^
                   " pads=" ^ string_of_int (length pads))
  with Failure msg -> print_endline ("NLDUMP_FAIL " ^ label ^ " :: " ^ msg);;

let nl_term_prove label tokens =
  try
    let p = List.assoc label !nl_prepared_tbl in
    let axioms_before = length (axioms ()) in
    let pass = nl_pass_thm5 p.nl_prep_progs p.nl_prep_cell tokens in
    let pads = try List.assoc label !nl_pads_tbl with Not_found -> [] in
    let final = nl_final_thm_pad p.nl_prep_record p.nl_prep_cell pass pads in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    (nl_thm_tbl := (label,final) :: !nl_thm_tbl;
     print_endline
       ("NLPROVED " ^ label ^
        " hyps=" ^ string_of_int (length (hyp final)) ^
        " target=yes route=v4 tokens=" ^ string_of_int (length tokens) ^
        " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final))))
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: not prepared");;

let nl_sharp_label g k = g ^ "_c" ^ string_of_int k;;

let nl_sharp_dump g k =
  try
    let target = List.assoc g !nl_sharp_targets in
    let plan = List.assoc g nl_sharp_plans in
    nl_term_dump (nl_sharp_label g k)
      (nl_with_bounds target (List.nth plan.nl_sp_others (k - 1)))
  with Failure msg -> print_endline ("NLDUMP_FAIL " ^ nl_sharp_label g k ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLDUMP_FAIL " ^ nl_sharp_label g k ^ " :: Not_found");;

let nl_sharp_prove_buf g k =
  let tokens = itlist (fun piece acc -> piece @ acc) (rev !nl_tok_buf) [] in
  nl_tok_buf := [];
  nl_term_prove (nl_sharp_label g k) tokens;;

(* ---- the pieces together ------------------------------------------------------------- *)

let nl_sharp_unfold tm =
  (Candle_cv_flyspeck_direct_source_compat.candle_direct_ineqm_conv THENC
   REWRITE_CONV[Sphere.ineq]) tm;;

let nl_sharp_combine target case_thms splits =
  let cases' = map (fun th -> EQ_MP (nl_sharp_unfold (concl th)) th) case_thms in
  let teq = nl_sharp_unfold target in
  let goal = rand (concl teq) in
  let split_tac (name,c) =
    DISJ_CASES_TAC (SPECL [mk_var (name,`:real`); c] REAL_LE_TOTAL) in
  let th =
    prove (goal,
      REPEAT STRIP_TAC THEN MAP_EVERY split_tac splits THEN
      FIRST (map (fun th -> MP_TAC th THEN ASM_REWRITE_TAC[] THEN NO_TAC)
               cases')) in
  EQ_MP (SYM teq) th;;

let nl_sharp_finish g =
  try
    let target = List.assoc g !nl_sharp_targets in
    let plan = List.assoc g nl_sharp_plans in
    let axioms_before = length (axioms ()) in
    let labels = map (nl_sharp_label g) (0 -- length plan.nl_sp_others) in
    let ths = map (fun l -> List.assoc l !nl_thm_tbl) labels in
    let final =
      if plan.nl_sp_others = [] then hd ths
      else nl_sharp_combine target ths plan.nl_sp_splits in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    if hyp final <> [] || not (aconv (concl final) target) then
      failwith "the final theorem does not match the target" else
    print_endline
      ("NLPROVED g" ^ g ^ " hyps=0 target=yes route=v4sharp pieces=" ^
       string_of_int (length ths) ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)))
  with Failure msg -> print_endline ("NLPROVE_FAIL g" ^ g ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL g" ^ g ^ " :: a piece is missing");;

print_endline "NLSHARP4_LOADED";;
nl_job_source "prep-QZECFIC wt0 corner";;
nl_sharp_begin "13075" 0;;
nl_sharp_mono "13075";;
nl_sharp_finish "13075";;
