let nl_all_sources =
  let rec uniq seen = function
    | [] -> rev seen
    | (s,_) :: tail -> if List.mem s seen then uniq seen tail else uniq (s :: seen) tail in
  uniq [] Break_case_exec.all_parameters;;
print_endline ("NLDUMP sources " ^ string_of_int (length nl_all_sources));;
let nl_dump_source k sid =
  print_endline ("NLSRC_BEGIN " ^ string_of_int k ^ " " ^ sid);
  (try
     let src = nl_prepare_source sid in
     print_endline ("NLSRC_CASES " ^ string_of_int k ^ " " ^ string_of_int (length src.nl_cases));
     nl_print_record ("s" ^ string_of_int k ^ "_0") 10 (nl_record src 0)
   with Failure msg -> print_endline ("NLSRC_FAIL " ^ string_of_int k ^ " " ^ msg));
  print_endline ("NLSRC_END " ^ string_of_int k);;
let rec nl_dump_all k = function
  | [] -> ()
  | sid :: tail -> nl_dump_source k sid; nl_dump_all (k + 1) tail;;
nl_dump_all 0 nl_all_sources;;
print_endline "NLDUMP_DONE";;
