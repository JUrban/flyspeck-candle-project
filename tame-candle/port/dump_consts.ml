(* dump_consts.ml: one line per constant of the session *)
print_endline ("KSCONSTS begin " ^ string_of_int (length (constants ())));;
do_list (fun (name,_) -> print_endline ("KSC " ^ name)) (constants ());;
print_endline "KSCONSTS end";;
