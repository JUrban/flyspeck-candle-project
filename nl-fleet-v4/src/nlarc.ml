(* ========================================================================== *)
(* nlarc: records with asn / acs, without new instructions.                   *)
(*   For 1 - u^2 > 0:  asn u = atn (u * inv (sqrt (1 - u*u)))                 *)
(*                     acs u = pi/2 - atn (u * inv (sqrt (1 - u*u)))          *)
(* The functions are rewritten to the right-hand forms; the checker proves    *)
(* (1) the inequality for the rewritten functions and (2) for every argument  *)
(* u of asn/acs that  u*u - 1 < 0  on the whole domain; then the original     *)
(* functions agree with the rewritten ones on the domain.                     *)
(*                                                                            *)
(*   nl_arc_dump LABEL INDEX     prints the cell and the programs for the     *)
(*        rewritten functions (label LABEL) and one program per side          *)
(*        condition (labels LABEL_s0, LABEL_s1, ...)                          *)
(*   nl_arc_prove LABEL MAIN_TOKENS [SIDE_TOKENS; ...]                         *)
(* ========================================================================== *)

let NL_ASN_SIDE = prove
 (`!u. u * u - &1 < &0 ==> asn u = atn (u * inv (sqrt (&1 - u * u)))`,
  GEN_TAC THEN DISCH_TAC THEN
  SUBGOAL_THEN `-- &1 < u /\ u < &1` STRIP_ASSUME_TAC THENL
   [SUBGOAL_THEN `abs u < abs (&1)` MP_TAC THENL
     [REWRITE_TAC[REAL_LT_SQUARE_ABS; REAL_POW_2] THEN ASM_REAL_ARITH_TAC;
      REAL_ARITH_TAC];
    ASM_SIMP_TAC[ASN_ATN; real_div; REAL_POW_2]]);;

let NL_ACS_SIDE = prove
 (`!u. u * u - &1 < &0
       ==> acs u = pi / &2 - atn (u * inv (sqrt (&1 - u * u)))`,
  GEN_TAC THEN DISCH_TAC THEN
  SUBGOAL_THEN `-- &1 < u /\ u < &1` STRIP_ASSUME_TAC THENL
   [SUBGOAL_THEN `abs u < abs (&1)` MP_TAC THENL
     [REWRITE_TAC[REAL_LT_SQUARE_ABS; REAL_POW_2] THEN ASM_REAL_ARITH_TAC;
      REAL_ARITH_TAC];
    ASM_SIMP_TAC[ACS_ASN; REAL_LT_IMP_LE; GSYM NL_ASN_SIDE]]);;

(* the arguments of asn / acs in a term, innermost first *)
let nl_arc_args tm =
  let rec go tm acc =
    if is_comb tm then
      let f,x = dest_comb tm in
      let acc1 = go x (go f acc) in
      if is_const f &&
         (fst (dest_const f) = "asn" || fst (dest_const f) = "acs") &&
         not (exists (aconv x) acc1)
      then acc1 @ [x] else acc1
    else if is_abs tm then go (body tm) acc
    else acc in
  go tm [];;

(* the constant arc_hhn (not in the expansion list of nl_record; the proof is the
   production one, azure/flyspeck-nat/definitions.hl arc_hhn_alt) *)
let NL_ARC_HHN_ALT = prove
 (`arc_hhn = pi / &2 + atn((-- &5438 / &625) / sqrt(&53504 / &625))`,
  REWRITE_TAC[Sphere.arc_hhn; Sphere.arclength; Sphere.h0; Sphere.ups_x] THEN
  CONV_TAC REAL_RAT_REDUCE_CONV THEN
  REWRITE_TAC[Sphere.atn2] THEN CONV_TAC REAL_RAT_REDUCE_CONV THEN
  SUBGOAL_THEN `(&5438 / &625 < sqrt(&53504 / &625))` ASSUME_TAC THENL
   [SUBGOAL_THEN `&5438 / &625 = sqrt ((&5438 / &625) pow 2)`
      (fun th -> ONCE_REWRITE_TAC[th]) THENL
     [REWRITE_TAC[POW_2_SQRT_ABS] THEN REAL_ARITH_TAC; ALL_TAC] THEN
    REWRITE_TAC[SQRT_MONO_LT_EQ] THEN REAL_ARITH_TAC;
    ALL_TAC] THEN
  ASM_REWRITE_TAC[]);;

let nl_arc_hhn_rhs = rand (concl NL_ARC_HHN_ALT);;

(* rewrite asn u / acs u by the atn forms everywhere (plain term rewriting) *)
let nl_arc_rewrite tm =
  let rec go tm =
    if is_comb tm then
      let f,x = dest_comb tm in
      if is_const f && fst (dest_const f) = "asn" then
        let u = go x in rand (rand (concl (SPEC u NL_ASN_SIDE)))
      else if is_const f && fst (dest_const f) = "acs" then
        let u = go x in rand (rand (concl (SPEC u NL_ACS_SIDE)))
      else mk_comb (go f,go x)
    else if is_abs tm then let v,b = dest_abs tm in mk_abs (v,go b)
    else if is_const tm && fst (dest_const tm) = "arc_hhn" then nl_arc_hhn_rhs
    else tm in
  go tm;;

(* terms multiplied by the constant zero are dropped first (15865: the factor
   m4 = &0 multiplies a term whose reciprocal is not defined at a corner) *)
let nl_zero_conv =
  REWRITE_CONV[REAL_MUL_LZERO; REAL_MUL_RZERO; REAL_ADD_LID; REAL_ADD_RID];;

type nl_arc_prepared = {
  nl_arc_record : nl_record;        (* padded, original functions *)
  nl_arc_zero : thm list;           (* |- original function = simplified function *)
  nl_arc_pads : term list;
  nl_arc_main : nl_progs;           (* rewritten functions *)
  nl_arc_sides : nl_progs list;     (* one program list [u*u - 1] per argument *)
  nl_arc_cell : nl_cell;
};;

let nl_arc_tbl = ref ([] : (string * nl_arc_prepared) list);;

let nl_arc_dump label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record0 = nl_record src index in
    let record,pads = nl_pad_record record0 in
    let fs0 = record.nl_functions in
    let zero_eqs = map nl_zero_conv fs0 in
    let fs = map (rand o concl) zero_eqs in
    let xvar = fst (dest_abs (hd fs)) in
    let fs' = map nl_arc_rewrite fs in
    let args = itlist (fun f acc ->
                 let found = nl_arc_args (body f) in
                 acc @ filter (fun u -> not (exists (aconv u) acc)) found)
               (rev fs) [] in
    let side_fun u =
      mk_abs (xvar,
        mk_binop `(-):real->real->real`
          (mk_binop `( * ):real->real->real` (nl_arc_rewrite u) (nl_arc_rewrite u))
          `&1`) in
    let main_pkgs = map (nl_get_pkg3 !nl_pp) fs' in
    let main = nl_make_progs3 main_pkgs in
    let side_pkgs = map (fun u -> nl_get_pkg3 !nl_pp (side_fun u)) args in
    let sides = map (fun pkg -> nl_make_progs3 [pkg]) side_pkgs in
    let cell = nl_make_cell !nl_pp record in
    nl_arc_tbl :=
      (label,{nl_arc_record = record; nl_arc_zero = zero_eqs;
              nl_arc_pads = pads; nl_arc_main = main;
              nl_arc_sides = sides; nl_arc_cell = cell}) :: !nl_arc_tbl;
    nl_dump_cell label cell;
    (let rec each k = function
       | [] -> ()
       | pkg :: tail -> nl_dump_pkg3 label k pkg; each (k + 1) tail in
     each 0 main_pkgs);
    (let rec each k = function
       | [] -> ()
       | pkg :: tail ->
           let l = label ^ "_s" ^ string_of_int k in
           nl_dump_cell l cell; nl_dump_pkg3 l 0 pkg; each (k + 1) tail in
     each 0 side_pkgs);
    print_endline ("NLARC_DUMP_OK " ^ label ^ " functions=" ^
                   string_of_int (length fs) ^ " sides=" ^
                   string_of_int (length args))
  with Failure msg -> print_endline ("NLARC_DUMP_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLARC_DUMP_FAIL " ^ label ^ " :: Not_found");;

(* |- m_cell_list_pass [original functions] (nl_dom c) *)
let nl_arc_pass prep main_tokens side_tokens =
  let cell = prep.nl_arc_cell in
  let main_pass = nl_pass_thm5 prep.nl_arc_main cell main_tokens in
  let side_passes =
    map2 (fun progs toks -> nl_pass_thm5 progs cell toks)
      prep.nl_arc_sides side_tokens in
  let fs = map (rand o concl) prep.nl_arc_zero in
  let dom = rand (concl main_pass) in
  let goal =
    list_mk_comb (`m_cell_list_pass:(real^6->real)list->real^6#real^6->bool`,
                  [mk_list (fs,type_of (hd fs));dom]) in
  let unfold th = REWRITE_RULE[M_verifier.m_cell_list_pass; ITLIST] th in
  let facts = map unfold (main_pass :: side_passes) in
  let pass1 =
    if forall2 (fun f f' -> aconv f f') fs
         (dest_list (rand (rator (concl main_pass))))
    then main_pass else
    prove (goal,
      REWRITE_TAC[M_verifier.m_cell_list_pass; ITLIST] THEN
      X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN
      MAP_EVERY (fun th -> MP_TAC (SPEC `x:real^6` th)) facts THEN
      ASM_REWRITE_TAC[] THEN BETA_TAC THEN
      REPEAT DISCH_TAC THEN
      ASM_SIMP_TAC[NL_ASN_SIDE; NL_ACS_SIDE; NL_ARC_HHN_ALT] THEN
      FIRST_ASSUM ACCEPT_TAC) in
  (* back to the original functions: |- [original] = [simplified] *)
  let fty = type_of (hd fs) in
  let cons_tm = mk_const ("CONS",[fty,`:A`]) in
  let list_eq =
    itlist (fun eq acc -> MK_COMB (AP_TERM cons_tm eq,acc)) prep.nl_arc_zero
      (REFL (mk_list ([],fty))) in
  EQ_MP (SYM (AP_THM (AP_TERM (rator (rator (concl pass1))) list_eq) dom))
    pass1;;

let nl_arc_prove label main_tokens side_tokens =
  try
    let prep = List.assoc label !nl_arc_tbl in
    let axioms_before = length (axioms ()) in
    let pass = nl_arc_pass prep main_tokens side_tokens in
    let final =
      nl_final_thm_pad prep.nl_arc_record prep.nl_arc_cell pass
        prep.nl_arc_pads in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes route=v4arc" ^
       " tokens=" ^ string_of_int (length main_tokens) ^
       " sides=" ^ string_of_int (length side_tokens) ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)))
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: not prepared");;

print_endline "NLARC_LOADED";;
