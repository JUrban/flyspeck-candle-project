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
