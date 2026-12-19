print_endline ("NLPARAMS count " ^ string_of_int (length Break_case_exec.all_parameters));;
let rec nl_dump_params k = function
  | [] -> ()
  | (s,i) :: tail ->
      print_endline ("NLPARAM\t" ^ string_of_int k ^ "\t" ^ s ^ "\t" ^ string_of_int i);
      nl_dump_params (k + 1) tail;;
nl_dump_params 0 Break_case_exec.all_parameters;;
print_endline "NLPARAMS end";;
