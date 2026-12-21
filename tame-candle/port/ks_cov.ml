(* ========================================================================== *)
(* ks_cov.ml: the four seed runs in ONE session and the final theorems.        *)
(* For the full-build session, after the proof files and port/arch_bridge.ml. *)
(*                                                                            *)
(* A finished run leaves |- covered (garch ARCH_p) p (Seed p) in rn7_result   *)
(* (proof/rn7_driver.ml); the next rn7_start overwrites the run state.        *)
(*   ks_cov_add ()      keeps the result of the run just finished under its p *)
(*                      (checked: no hypotheses, exactly the expected term)   *)
(*   ks_tame_thm ()     |- import_tame_classification   from the four kept    *)
(*                      results, CLASSIFICATION4 (proof/rn7_arch.ml) and      *)
(*                      KS_ARCH_MEM (port/arch_bridge.ml)                     *)
(*   ks_kepler_thm nl   |- the_kepler_conjecture   from ks_tame_thm (), the   *)
(*                      theorem nl : |- the_nonlinear_inequalities and        *)
(*                      The_kepler_conjecture.tame_nonlinear_imp_kepler_      *)
(*                      conjecture                                            *)
(* With ks_cov_assume = true (TESTS ONLY) a missing run result is ASSUMEd, so *)
(* that the shape of the final steps can be checked before the runs exist:    *)
(* the theorems then carry these assumptions as hypotheses.                   *)
(* No axiom, no definition.                                                   *)
(* ========================================================================== *)

let ks_cov = ref ([] : (int * thm) list);;
let ks_cov_assume = ref false;;

let ks_cov_terms =
  [0, `covered (garch tri_archive) 0 (Seed 0)`;
   1, `covered (garch quad_archive) 1 (Seed 1)`;
   2, `covered (garch pent_archive) 2 (Seed 2)`;
   3, `covered (garch hex_archive) 3 (Seed 3)`];;

let ks_cov_add () =
  let th = !rn7_result in
  let p = !rn7_p in
  if hyp th <> [] then failwith "ks_cov_add: the result has hypotheses" else
  if not (aconv (concl th) (assoc p ks_cov_terms)) then
    failwith "ks_cov_add: the result is not the expected statement for this p" else
  (ks_cov := (p,th) :: filter (fun (q,_) -> q <> p) !ks_cov;
   print_endline ("KSCOV p=" ^ string_of_int p ^ " kept=" ^ string_of_int (length !ks_cov) ^
                  " axioms=" ^ string_of_int (length (axioms ())) ^ " |- " ^ string_of_term (concl th)));;

let ks_cov_get p =
  try assoc p !ks_cov with Failure _ ->
    if !ks_cov_assume then ASSUME (assoc p ks_cov_terms)
    else failwith ("ks_cov_get: no result for p = " ^ string_of_int p);;

let ks_tame_thm () =
  let th4 = SPECL [`tri_archive`; `quad_archive`; `pent_archive`; `hex_archive`; `tame_archive_lists`]
                  CLASSIFICATION4 in
  let ante = end_itlist CONJ (CONJUNCTS KS_ARCH_MEM @ map ks_cov_get [0; 1; 2; 3]) in
  let th = MP th4 ante in
  (* |- !g. g IN PlaneGraphs /\ tame g ==> ?y. MEM y tame_archive_lists /\ iso_fgraph (fgraph g) y *)
  let def = PURE_REWRITE_RULE [The_kepler_conjecture.archive; IN_SET_OF_LIST]
              The_kepler_conjecture.import_tame_classification in
  (* |- import_tame_classification <=> !g. PlaneGraphs g /\ tame g ==> ?y. MEM y tame_archive_lists /\ .. *)
  let th' = PURE_REWRITE_RULE [IN] th in
  EQ_MP (SYM def) th';;

let ks_kepler_thm nl =
  MP The_kepler_conjecture.tame_nonlinear_imp_kepler_conjecture (CONJ (ks_tame_thm ()) nl);;

let ks_show name th =
  print_endline (name ^ " hyps=" ^ string_of_int (length (hyp th)) ^
                 " axioms=" ^ string_of_int (length (axioms ())) ^ " |- " ^ string_of_term (concl th));;

print_endline ("KS_COV_LOADED axioms=" ^ string_of_int (length (axioms ())));;
