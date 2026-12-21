(* final_shape_test.ml: the last steps with the missing results as ASSUMPTIONS (a test of the shapes only) *)
ks_cov_assume := true;;
ks_show "KSSHAPE tame" (ks_tame_thm ());;
ks_show "KSSHAPE kepler" (ks_kepler_thm (ASSUME `the_nonlinear_inequalities`));;
do_list (fun h -> print_endline ("KSSHAPE hypothesis: " ^ string_of_term h))
  (hyp (ks_kepler_thm (ASSUME `the_nonlinear_inequalities`)));;
ks_cov_assume := false;;
print_endline ("KSSHAPE end kept=" ^ string_of_int (length !ks_cov));;
