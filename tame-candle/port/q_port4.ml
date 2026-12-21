print_endline ("KSQ RTC_INDUCT: " ^ string_of_thm RTC_INDUCT);;
print_endline ("KSQ RTC_CASES: " ^ string_of_thm RTC_CASES);;
print_endline ("KSQ RTC_RULES: " ^ string_of_thm RTC_RULES);;
print_endline ("KSQ flatten: " ^ String.concat " " (ks_tm_enc (concl flatten) []));;
print_endline ("KSQ planeGraphsP_def: " ^ string_of_thm planeGraphsP_def);;
print_endline ("KSQ planeGraphsP_def enc: " ^ String.concat " " (ks_tm_enc (concl planeGraphsP_def) []));;
print_endline ("KSQ planeGraphs_def: " ^ string_of_thm planeGraphs_def);;
print_endline "KSQ end";;
