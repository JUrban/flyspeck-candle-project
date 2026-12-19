(* rn_sub.ml: chunks with a SUB-ARCHIVE (only the archive graphs that the chunk's hints point to).
   Load after rn_driver.ml (lemmas first, then the driver side; switch on with  rn_sub_on <archive definition>  after
   rn_init, also in the middle of a run: the chunk theorems have the same form as the plain ones).  Why: the archive is an input of every Kernel.compute call and is converted at every
   call (0.55 s for the 1,253 Quad graphs, about 7 s for the 16,080 Pent graphs); a chunk uses a handful of them.
   The coverage statement stays about the WHOLE archive `big`:  only  !y. MEM y arch ==> MEM y big  is needed. *)

let RN_STEP2_SUB = prove
 (`!p st arch big.
      p <= 3 /\ (!y. MEM y arch ==> MEM y big)
      ==> inv3 p big st (x_step2 st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk:(graph)list`; `hs:(num#(num)list)list`; `ok:bool`; `cnt:num`;
                       `arch:((num list)list)list`; `big:((num list)list)list`] THEN
  STRIP_TAC THEN REWRITE_TAC[x_step2] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_ISNILG] THEN
  ASM_CASES_TAC `~ok \/ (stk:(graph)list) = []` THEN ASM_REWRITE_TAC[INV3_REFL] THEN
  FIRST_X_ASSUM(STRIP_ASSUME_TAC o REWRITE_RULE[DE_MORGAN_THM] o check (is_neg o concl)) THEN
  MP_TAC(ISPEC `stk:(graph)list` list_CASES) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(X_CHOOSE_THEN `g:graph` (X_CHOOSE_THEN `rest:(graph)list` SUBST_ALL_TAC)) THEN
  REWRITE_TAC[x_hdg; x_tlg; X_APPG] THEN
  COND_CASES_TAC THENL
   [ASM_REWRITE_TAC[inv3; ALL] THEN ASM_SIMP_TAC[X_PRUNED]; ALL_TAC] THEN
  COND_CASES_TAC THENL
   [COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv3; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL] THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP NOT_TAME_SMALL o check (is_disj o concl)) THEN SIMP_TAC[];
      ALL_TAC] THEN
    COND_CASES_TAC THENL
     [ASM_REWRITE_TAC[inv3; ALL] THEN DISCH_TAC THEN ASM_REWRITE_TAC[] THEN
      MATCH_MP_TAC COV_FINAL THEN ASM_REWRITE_TAC[GSYM X_FINAL; garch] THEN DISCH_TAC THEN
      FIRST_X_ASSUM(MP_TAC o MATCH_MP X_FINDISO) THEN REWRITE_TAC[X_MAPFST] THEN
      MATCH_MP_TAC MONO_EXISTS THEN GEN_TAC THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
      FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[];
      REWRITE_TAC[inv3]];
    ALL_TAC] THEN
  COND_CASES_TAC THENL
   [ASM_REWRITE_TAC[inv3; ALL; ALL_APPEND] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC KEPT_COVER THEN ASM_REWRITE_TAC[GSYM X_FINAL];
    REWRITE_TAC[inv3]]);;

let RN_RUN2_SUB = prove
 (`!p arch big.
      p <= 3 /\ (!y. MEM y arch ==> MEM y big)
      ==> !fuel st. inv3 p big st (x_run2 fuel st (upt 3 (SUC (maxGon p))) arch)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN LIST_INDUCT_TAC THEN REWRITE_TAC[x_run2] THEN GEN_TAC THENL
   [MATCH_MP_TAC RN_STEP2_SUB THEN ASM_REWRITE_TAC[];
    MATCH_MP_TAC INV3_TRANS THEN EXISTS_TAC `x_run2 t st (upt 3 (SUC (maxGon p))) arch` THEN ASM_REWRITE_TAC[]]);;

(* the chunk rule with a sub-archive, for any run function with a refinement theorem of the shape of r_run2 and an
   invariant theorem of the shape of RN_RUN2_SUB *)
let RN_CHUNK_SUB_GEN = prove
 (`!crun xrun.
     (!fuel st szs arch.
         crun (en_list Cexp_num fuel)
              (en_prod (en_list rn_eng)
                 (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num)) st)
              (en_list Cexp_num szs) (en_list (en_list (en_list Cexp_num)) arch) =
         en_prod (en_list rn_eng)
                 (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num))
                 (xrun fuel st szs arch)) /\
     (!p arch big. p <= 3 /\ (!y. MEM y arch ==> MEM y big)
                   ==> !fuel st. inv3 p big st (xrun fuel st (upt 3 (SUC (maxGon p))) arch))
     ==> !p fuel hs arch big W c W' h' c'.
           p <= 3
           ==> (!y. MEM y arch ==> MEM y big)
           ==> cvall (\g. T) W
           ==> crun (en_list Cexp_num fuel)
                    (Cexp_pair W (Cexp_pair (en_list (en_prod Cexp_num (en_list Cexp_num)) hs)
                                            (Cexp_pair (Cexp_num 1) (Cexp_num c))))
                    (en_list Cexp_num (upt 3 (SUC (maxGon p)))) (en_list (en_list (en_list Cexp_num)) arch) =
               Cexp_pair W' (Cexp_pair h' (Cexp_pair (Cexp_num 1) c'))
           ==> cvall (\g. T) W' /\
               (cvall (covered (garch big) p) W' ==> cvall (covered (garch big) p) W)`,
  REPEAT GEN_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 ASSUME_TAC ASSUME_TAC) THEN REPEAT GEN_TAC THEN
  DISCH_TAC THEN DISCH_TAC THEN DISCH_TAC THEN DISCH_TAC THEN
  FIRST_X_ASSUM(X_CHOOSE_THEN `stk:(graph)list` (CONJUNCTS_THEN2 (SUBST_ALL_TAC o SYM) (K ALL_TAC)) o
                GEN_REWRITE_RULE I [cvall]) THEN
  FIRST_X_ASSUM(MP_TAC o check (is_eq o concl)) THEN
  SUBGOAL_THEN
   `Cexp_pair (en_list rn_eng stk)
              (Cexp_pair (en_list (en_prod Cexp_num (en_list Cexp_num)) hs) (Cexp_pair (Cexp_num 1) (Cexp_num c))) =
    en_prod (en_list rn_eng)
            (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num))
            (stk,hs,T,c)`
   SUBST1_TAC THENL [REWRITE_TAC[P_PAIR; P_BOOL]; ALL_TAC] THEN
  FIRST_ASSUM(fun th -> GEN_REWRITE_TAC (LAND_CONV o LAND_CONV) [th]) THEN
  FIRST_X_ASSUM(MP_TAC o SPECL [`p:num`; `arch:((num list)list)list`; `big:((num list)list)list`]) THEN
  ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`fuel:num list`; `(stk,hs,T,c):(graph)list#((num#(num)list)list#(bool#num))`]) THEN
  SPEC_TAC(`(xrun:(num)list->(graph)list#((num#(num)list)list#(bool#num))->(num)list->((num list)list)list->
                  (graph)list#((num#(num)list)list#(bool#num)))
            fuel (stk,hs,T,c) (upt 3 (SUC (maxGon p))) arch`,
           `r:(graph)list#((num#(num)list)list#(bool#num))`) THEN
  REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk':(graph)list`; `hs':(num#(num)list)list`; `ok':bool`; `cnt':num`] THEN
  REWRITE_TAC[inv3; P_PAIR; CV_INJ] THEN
  BOOL_CASES_TAC `ok':bool` THEN REWRITE_TAC[en_bool; CV_INJ; ARITH] THEN
  DISCH_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 (SUBST_ALL_TAC o SYM) (K ALL_TAC)) THEN
  ASM_REWRITE_TAC[CVALL_ENC; RN_ALL_T]);;

(* membership of the sub-archive, built one graph at a time *)
let RN_SUB_NIL = prove
 (`!big:((num list)list)list. !y. MEM y [] ==> MEM y big`,
  REWRITE_TAC[MEM]);;
let RN_SUB_CONS = prove
 (`!big:((num list)list)list g t. MEM g big /\ (!y. MEM y t ==> MEM y big) ==> (!y. MEM y (CONS g t) ==> MEM y big)`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN GEN_TAC THEN REWRITE_TAC[MEM] THEN STRIP_TAC THEN ASM_SIMP_TAC[]);;
(* peeling the archive list: one MEM theorem per archive graph in one pass *)
let RN_SUB_PEEL = prove
 (`!big:((num list)list)list h t. (!y. MEM y (CONS h t) ==> MEM y big) ==> MEM h big /\ (!y. MEM y t ==> MEM y big)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN CONJ_TAC THENL [ALL_TAC; GEN_TAC THEN DISCH_TAC] THEN
  FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[MEM]);;

(* ---- the same without binders in the statements that the driver instantiates ---- *)
let rn_subl = new_definition
 `rn_subl (a:((num list)list)list) (b:((num list)list)list) <=> !y. MEM y a ==> MEM y b`;;
let RN_SUBL_NIL = prove
 (`!b. rn_subl [] b`,
  REWRITE_TAC[rn_subl; MEM]);;
let RN_SUBL_CONS = prove
 (`!b g t. MEM g b ==> rn_subl t b ==> rn_subl (CONS g t) b`,
  REWRITE_TAC[rn_subl; MEM] THEN REPEAT STRIP_TAC THEN ASM_SIMP_TAC[]);;
let RN_SUBL_PEEL = prove
 (`!b h t. rn_subl (CONS h t) b ==> MEM h b /\ rn_subl t b`,
  REWRITE_TAC[rn_subl; MEM] THEN REPEAT GEN_TAC THEN DISCH_TAC THEN
  CONJ_TAC THENL [ALL_TAC; GEN_TAC THEN DISCH_TAC] THEN
  FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[]);;
let RN_SUBL_EQ = prove
 (`!a b:((num list)list)list. a = b ==> rn_subl b a`,
  SIMP_TAC[rn_subl]);;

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
