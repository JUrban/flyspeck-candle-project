(* ========================================================================== *)
(* ks_step3.ml: ONE SESSION FOR ALL OF FLYSPECK, the last build action with   *)
(* PROVED leaves.                                                             *)
(*                                                                            *)
(* The session's own nonlinear/break_case_exec.hl (the "normalized source"    *)
(* /project/worktrees/flyspeck-direct-action296-643bfd12/text_formalization/  *)
(* nonlinear/break_case_exec.hl, md5 0d5318622fed357ec0d60d42ad266cee) takes  *)
(* every leaf of a prepared inequality from the legacy import:                *)
(*   candle_nonlinear_import_leaves s i = ... Serialization.                  *)
(*       mk_nonlinear_legacy_ser_thm label tm ...   (axiom `deserialization`) *)
(* and has no other source of leaves.  The functions below are that file's    *)
(* prove_serialize_processed_idq / SERIAL_TAC / prove_serialized_idv /        *)
(* prove_prep, word for word, with ONE change: a leaf is the theorem the      *)
(* session keeps for (source, index) (ks_thms of ks_keep.ml), checked: no     *)
(* hypotheses, conclusion aconv to the requested term.  Everything else is    *)
(* the module's own code (mk_case_list, prove_iargs_cases, get_iarg,          *)
(* get_ineq, get_case, the LENGTH lemmas); the proof is made with TAC_PROOF.  *)
(* nonlinear/mk_all_ineq.hl is then run in the variant onesess/               *)
(* mk_all_ineq_ks.hl, which calls ks_prove_prep where the original calls      *)
(* Break_case_exec.prove_prep.                                                *)
(* No axiom, no definition, no new constant.                                  *)
(*                                                                            *)
(* ks_rehearsal (default false) is for a SPARE session only: a leaf the       *)
(* session does not keep is then taken from the legacy import, so that the    *)
(* whole last action can be rehearsed before the theorems exist.  With        *)
(* ks_rehearsal = false a missing leaf is a failure.                          *)
(* ========================================================================== *)

let ks_rehearsal = ref false;;
let ks_leaves_kept = ref 0;;         (* leaves taken from kept theorems *)
let ks_leaves_imported = ref 0;;     (* leaves taken from the legacy import (rehearsal only) *)

let ks_leaf s i tm =
  match (try Some (List.assoc (s,i) !ks_thms) with Not_found -> None) with
  | Some th ->
      if hyp th <> [] || not (aconv (concl th) tm) then
        failwith ("ks_leaf: the kept theorem is not the requested leaf: " ^ s ^ " " ^ string_of_int i)
      else (ks_leaves_kept := !ks_leaves_kept + 1; th)
  | None ->
      if not !ks_rehearsal then
        failwith ("ks_leaf: no theorem for " ^ s ^ " " ^ string_of_int i)
      else
        let label = "(" ^ s ^ "," ^ string_of_int i ^ "):" in
        let saved = !Serialization.use_serialization in
        let _ = Serialization.use_serialization := true in     (* the import needs it; rehearsal only *)
        let th = Serialization.mk_nonlinear_legacy_ser_thm label tm in
        let _ = Serialization.use_serialization := saved in
        (ks_leaves_imported := !ks_leaves_imported + 1; th);;

let rec ks_leaves s i = function
    [] -> []
  | tm :: rest ->
      let th = ks_leaf s i tm in
      th :: ks_leaves s (i + 1) rest;;

let ks_prove_serialize_processed_idq s t iarg =
  let cl = Break_case_exec.mk_case_list t iarg in
  let cthms = ks_leaves s 0 cl in
  let athm = Break_case_exec.prove_iargs_cases t iarg in
  let rthm = itlist (PROVE_HYP) cthms athm in
  let vthm = REWRITE_RULE
    [LENGTH; Break_case_exec.LENGTH_bisect_left; Break_case_exec.LENGTH_bisect_right;
     Break_case_exec.LENGTH_frac_left; Break_case_exec.LENGTH_frac_right]
    (DISCH_ALL rthm) in
    vthm;;

let ks_SERIAL_TAC s gl =
  let t = snd gl in
  let iarg = Break_case_exec.get_iarg s in
  let thm = ks_prove_serialize_processed_idq s t iarg in
    ACCEPT_TAC thm gl;;

let ks_prove_serialized_idv s =
  let t = Break_case_exec.get_ineq s in
  let di = `delta_ineq_v6:bool` in
  let (_,prep_tac,nd) = Break_case_exec.get_case s in
  let gt = if (nd s) then mk_imp(di,t) else t in
  let th = TAC_PROOF (([],gt), prep_tac s THEN ks_SERIAL_TAC s) in
  if hyp th <> [] || not (aconv (concl th) gt) then
    failwith ("ks_prove_serialized_idv: not the goal: " ^ s)
  else th;;

let ks_prove_prep s =
  let _ = print_endline ("KSPREP " ^ s) in
    try
      (s,ks_prove_serialized_idv s)
    with Failure m ->
      let _ = print_endline ("KSPREP FAIL " ^ s ^ " :: " ^ m) in
        ((m^s),TRUTH);;

(* the check that takes the place of the original's "23242 legacy imports" assertion *)
let ks_step3_check visits_before imports_before axioms_before =
  let imports = !Serialization.nonlinear_legacy_import_attempts - imports_before in
  let line =
    "KSSTEP3 leaves_kept=" ^ string_of_int !ks_leaves_kept ^
    " leaves_imported=" ^ string_of_int !ks_leaves_imported ^
    " legacy_import_attempts=" ^ string_of_int imports ^
    " leaf_visits=" ^
    string_of_int (!Break_case_exec.candle_nonlinear_iarg_leaf_visits - visits_before) ^
    " axioms=" ^ string_of_int (length (axioms ())) ^
    " axioms_before=" ^ string_of_int axioms_before ^
    " deserialization_axiom=" ^
    (if Serialization.has_deserialization_axiom () then "YES" else "no") ^
    " rehearsal=" ^ (if !ks_rehearsal then "YES" else "no") in
  let _ = print_endline line in
  if !ks_rehearsal then
    (!ks_leaves_kept + !ks_leaves_imported = 23242 ||
     failwith "ks_step3_check (rehearsal): not 23242 leaves")
  else
    (!ks_leaves_kept = 23242 && !ks_leaves_imported = 0 && imports = 0 &&
     length (axioms ()) = axioms_before &&
     not (Serialization.has_deserialization_axiom ()) ||
     failwith "ks_step3_check: the leaves are not 23242 kept theorems without import");;

print_endline ("KS_STEP3_LOADED axioms=" ^ string_of_int (length (axioms ())));;
