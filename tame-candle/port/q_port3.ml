print_endline ("KSQ Seq.sumn: " ^ string_of_thm Seq.sumn);;
print_endline ("KSQ Seq.foldr: " ^ string_of_thm Seq.foldr);;
print_endline ("KSQ Seq.flatten: " ^ string_of_thm Seq.flatten);;
print_endline ("KSQ sumn [] enc: " ^ String.concat " " (ks_tm_enc (rhs (concl Seq.sumn)) []));;
print_endline "KSQ end";;
