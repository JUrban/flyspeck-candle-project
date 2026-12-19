let t22_show name =
  nl_job_source name;
  let r = nl_record (snd (hd !nl_cur_source)) 0 in
  print_endline ("T22 target " ^ string_of_term r.nl_target);
  do_list (fun f -> print_endline ("T22 f " ^ string_of_term f)) r.nl_functions;
  print_endline ("T22 xx " ^ string_of_term r.nl_xx ^ " zz " ^ string_of_term r.nl_zz);;
t22_show "prep-6096597438 b";;
t22_show "prep-1965189142 a";;
