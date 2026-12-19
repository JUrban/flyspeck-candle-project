(* ========================================================================== *)
(* nlsharp2: drivers for the monotonicity argument (nlsharp1.ml).             *)
(*                                                                            *)
(*   nl_record_term TARGET        the record of an arbitrary ineqm term       *)
(*   nl_mono_case TARGET FLAGS CORNER SHARP                                    *)
(*       |- TARGET  for a non-strict inequality  E <= &0  on a box where the  *)
(*       function is monotone in every non-degenerate variable:               *)
(*       FLAGS  one code per variable of the function, in the order of the    *)
(*              variable vector: 0 decreasing (maximum at the lower end),     *)
(*              1 increasing (maximum at the upper end), 2 degenerate bounds  *)
(*       CORNER (name, value) for x1 .. x6: the point of the maximum          *)
(*       SHARP  |- E[CORNER] = &0  (or <= &0), E the unexpanded left side     *)
(* ========================================================================== *)

let nl_record_term target =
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
  {nl_rec_source = "term"; nl_rec_index = 0;
   nl_target = target; nl_reconstruction = reconstruction;
   nl_expansion = expansion; nl_converted = converted;
   nl_standard = standard; nl_functions = functions;
   nl_variable_vector = variable_vector;
   nl_xx = Misc_vars.mk_real_list xx0; nl_zz = Misc_vars.mk_real_list zz0};;

(* |- ineq <=> e <= &0  (the equation inside M_verifier_main.mk_standard_ineq) *)
let nl_standard_eq ineq =
  let lemma_lt = REAL_ARITH `a < b <=> a - b < &0`
  and lemma_le = REAL_ARITH `a <= b <=> a - b <= &0` in
  let th0 =
    (REWRITE_CONV([real_gt; real_ge; real_div] @ [REAL_POW_1;real_pow]) THENC
     DEPTH_CONV let_CONV) ineq in
  let th1 =
    (ONCE_REWRITE_CONV[lemma_le] THENC ONCE_REWRITE_CONV[lemma_lt] THENC
     PURE_REWRITE_CONV[REAL_NEG_0; REAL_SUB_RZERO; REAL_SUB_LZERO])
      (rand (concl th0)) in
  TRANS th0 th1;;

(* ---- the gradient signs on a cell ----------------------------------------------- *)

let nl_sharp_eqs_cache = ref ([] : thm list);;
let nl_sharp_eqs () =
  if !nl_sharp_eqs_cache <> [] then !nl_sharp_eqs_cache else
  let eqs =
    nl_cert_eqs4 () @
    map (fun th -> REWRITE_RULE[nl_sc] (SPEC_ALL th))
      [nl_sgn; nl_gsgn; nl_gtest4b; nl_gtest4] in
  nl_sharp_eqs_cache := eqs;
  eqs;;

(* |- diff2c_domain (nl_dom c) f /\ nl_sprop s1 (nl_dom c) (partial 1 f) /\ ... *)
let nl_grad_thm progs cell flags =
  let ps = progs.nl_ps_term in
  let p =
    match dest_list ps with
    | [p] -> p
    | _ -> failwith "nl_grad_thm: one function expected" in
  let f = hd (dest_list (rand (concl progs.nl_ps_funs))) in
  let lit = rand (concl progs.nl_ps_enc) in
  let p0 = rand (rator lit) in
  let ss = map (fun k -> nl_cv_num (Num.num_of_int k)) flags in
  let c = cell.nl_cell_term in
  let call = list_mk_comb (`nl_gtest4`,c :: ss @ [p0]) in
  let cth = compute (nl_sharp_eqs ()) call in
  if not (aconv (rand (concl cth)) `Cexp_num 1`) then
    failwith "nl_grad_thm: the sign test is rejected" else
  let e0 =
    TRANS (AP_TERM `Cexp_fst` progs.nl_ps_enc)
      (REWRITE_CONV[cexp_fst_def] (mk_comb (`Cexp_fst`,lit))) in
  let e1 = AP_TERM (list_mk_comb (`nl_gtest4`,c :: ss)) e0 in
  let true_th = EQ_MP (SYM (AP_TERM `nl_true` (TRANS e1 cth))) NL_TRUE_ONE in
  MP (SPECL ([p;f;c] @ ss) NL_GTEST_V4)
     (CONJ progs.nl_ps_wfs (CONJ progs.nl_ps_funs true_th));;

let NL_NEG_LE = prove
 (`!(d:real^6#real^6) j f.
     (!y. y IN interval [d] ==> partial j f y < &0)
     ==> (!y. y IN interval [d] ==> partial j f y <= &0)`,
  MESON_TAC[REAL_LT_IMP_LE]);;

let NL_POS_LE = prove
 (`!(d:real^6#real^6) j f.
     (!y. y IN interval [d] ==> &0 < partial j f y)
     ==> (!y. y IN interval [d] ==> &0 <= partial j f y)`,
  MESON_TAC[REAL_LT_IMP_LE]);;

let nl_le_real_tm = `(<=):real->real->bool`;;

(* |- a <= b  for closed terms *)
let nl_le_const_thm a b =
  if aconv a b then SPEC a REAL_LE_REFL else
  let tm = mk_binop nl_le_real_tm a b in
  try EQT_ELIM (REAL_RAT_REDUCE_CONV tm) with Failure _ -> REAL_ARITH tm;;

(* ---- the box ---------------------------------------------------------------------- *)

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
