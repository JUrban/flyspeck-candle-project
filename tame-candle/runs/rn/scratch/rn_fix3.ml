(* ---- driver side ---- *)
let rn_sub_inv = ref RN_RUN2_SUB;;        (* the invariant of the run function in !rn_runfn, shape of RN_RUN2_SUB *)
let rn_sub_gs = ref ([] : (term * thm * thm) list);;   (* per archive index: graph, |- MEM g ARCH, |- en_fgr g = cval *)
let rn_sub_rule = ref TRUTH;;
let rn_sub_rules_d = ref ([] : (int * thm) list);;
let rn_sub_arch = ref `T`;;
let rn_en_fgr = `en_list (en_list Cexp_num)`;;
let rn_sub_cons_clause = SPEC_ALL (ISPEC rn_en_fgr (CONJUNCT2 P_LIST));;
let rn_sub_nil_enc = rn_enc_conv `en_list (en_list (en_list Cexp_num)) []`;;
let rec rn_ins (k:int) l = match l with [] -> [k] | h :: t -> if k = h then l else if k < h then k :: l else h :: rn_ins k t;;
let rn_setify l = itlist rn_ins l [];;
let rec rn_index (k:int) l = match l with [] -> failwith "rn_index" | h :: t -> if h = k then 0 else 1 + rn_index k t;;
(* arch_def |- ARCH = [g0; g1; ...] (the definition of the archive constant of the running run) *)
let rn_sub_on arch_def =
  let arch_tm = lhs (concl arch_def) in
  let peel = SPEC_ALL RN_SUBL_PEEL in
  let rec go th acc =
    let l = rand (rator (concl th)) in
    if is_cons l then
      (let h = rand (rator l) and t = rand l in
       let r = MP (INST [arch_tm, `b:((num list)list)list`; h, `h:(num list)list`; t, `t:((num list)list)list`] peel) th in
       go (CONJUNCT2 r) ((h, CONJUNCT1 r, rn_enc_conv (mk_comb (rn_en_fgr, h))) :: acc))
    else rev acc in
  rn_sub_gs := go (MATCH_MP RN_SUBL_EQ arch_def) [];
  let (crun,xrun,r_thm,_) = !rn_runfn in
  let p = !rn_p in
  let g0 = SPEC_ALL (MP (ISPECL [crun; xrun] RN_CHUNK_SUB_GEN) (CONJ (PURE_REWRITE_RULE [GSYM rn_eng] r_thm) (!rn_sub_inv))) in
  let g1 = MP (INST [mk_small_numeral p, `p:num`; arch_tm, `big:((num list)list)list`] g0) (rn_le3 p) in
  let sizes_th = rn_sizes_thm p in
  let sizes_enc = TRANS (AP_TERM `en_list Cexp_num` sizes_th) (rn_enc_conv (mk_comb (`en_list Cexp_num`, rand (concl sizes_th)))) in
  rn_sub_rule := PURE_REWRITE_RULE [sizes_enc] (PURE_REWRITE_RULE [GSYM rn_subl] g1);
  rn_sub_rules_d := []; rn_sub_arch := arch_tm;
  rn_sub_prepare :=
    (fun d hints ->
       let rule_d =
         (try assoc d (!rn_sub_rules_d) with Failure _ ->
            let fuel_tm = rn_mk_nlist (map (fun _ -> 0) (1 -- d)) in
            let fuel_enc = rn_enc_conv (mk_comb (`en_list Cexp_num`, fuel_tm)) in
            let th = PURE_REWRITE_RULE [fuel_enc] (INST [fuel_tm, `fuel:num list`] (!rn_sub_rule)) in
            rn_sub_rules_d := (d, th) :: !rn_sub_rules_d; th) in
       let ks = rn_setify (map fst hints) in
       let big = !rn_sub_arch in
       let (sub_tm, sub_th, sub_enc) =
         itlist (fun k (tm, th, enc) ->
                   let (g, mem, encg) = el k (!rn_sub_gs) in
                   (mk_cons g tm,
                    MP (MP (INST [big, `b:((num list)list)list`; g, `g:(num list)list`; tm, `t:((num list)list)list`]
                                 (SPEC_ALL RN_SUBL_CONS)) mem) th,
                    TRANS (INST [g, `x:(num list)list`; tm, `xs:((num list)list)list`] rn_sub_cons_clause)
                          (MK_COMB (AP_TERM `Cexp_pair` encg, enc))))
                ks (`[]:((num list)list)list`, INST [big, `b:((num list)list)list`] (SPEC_ALL RN_SUBL_NIL), rn_sub_nil_enc) in
       (MP (INST [sub_tm, `arch:((num list)list)list`] rule_d) sub_th, sub_enc, map (fun (k,ph) -> (rn_index k ks, ph)) hints));
  rn_submode := true;
  print_endline ("RNSUB on: " ^ string_of_int (length (!rn_sub_gs)) ^ " archive graphs");;

print_endline ("RN_SUB_LOADED axioms=" ^ string_of_int (length (axioms())));;
