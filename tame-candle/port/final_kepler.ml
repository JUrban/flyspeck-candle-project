(* final_kepler.ml: THE LAST STEP of the one-session proof.  For the main session when it holds
     Mk_all_ineq.the_nonlinear_inequalities : |- the_nonlinear_inequalities      (the last NL build action with
                                                                                  proved leaves, onesess/ks_step3.ml)
     the four results of the seed runs, kept by ks_cov_add ()                    (port/ks_cov.ml)
   ks_cov_assume is switched off first: a missing result is then a failure, not an assumption.
   Prints the two theorems with their numbers of hypotheses and the axioms of the session. *)
ks_cov_assume := false;;
let ks_final_tame = ks_tame_thm ();;
ks_show "KSFINAL tame" ks_final_tame;;
let ks_final_kepler = ks_kepler_thm Mk_all_ineq.the_nonlinear_inequalities;;
ks_show "KSFINAL kepler" ks_final_kepler;;
do_list (fun th -> print_endline ("KSFINAL axiom: " ^ string_of_term (concl th))) (axioms ());;
print_endline ("KSFINAL definition: " ^ string_of_thm The_main_statement.the_kepler_conjecture_def);;
print_endline ("KSFINAL end hyps=" ^ string_of_int (length (hyp ks_final_kepler)) ^
               " axioms=" ^ string_of_int (length (axioms ())) ^
               " deserialization_axiom=" ^ (if Serialization.has_deserialization_axiom () then "YES" else "no"));;
