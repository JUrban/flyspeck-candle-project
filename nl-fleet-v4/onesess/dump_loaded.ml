print_endline ("DUMPLOADED begin n=" ^ string_of_int (List.length !loaded_files));;
do_list (fun (a,b) -> print_endline ("LF " ^ a ^ " " ^ b)) (rev (!loaded_files));;
print_endline "DUMPLOADED end";;
print_endline ("DUMPACT begin n=" ^ string_of_int (List.length !candle_flyspeck_stratum_action_events));;
do_list (fun (i,(a,b),d,k) -> print_endline ("ACT " ^ string_of_int i ^ " " ^ a ^ " " ^ b ^ " " ^ k ^ " delta=" ^ string_of_int (List.length d))) (rev (!candle_flyspeck_stratum_action_events));;
print_endline "DUMPACT end";;
