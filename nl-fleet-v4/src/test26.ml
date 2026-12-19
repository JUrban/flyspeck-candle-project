let t26_ok name = try (let th = name () in print_endline ("T26 thm " ^ string_of_thm th)) with _ -> print_endline "T26 fail";;
t26_ok (fun () -> Sharp.QZECFIC_WT0_CORNER);;
t26_ok (fun () -> Sharp.GRKIBMP_B_V2_SHARP);;
t26_ok (fun () -> Sharp.TSKAJXY_RIBCYXU_SHARP);;
let t26_show name label =
  nl_job_source name;
  let r = nl_record (snd (hd !nl_cur_source)) 0 in
  print_endline ("T26 target " ^ string_of_term r.nl_target);
  print_endline ("T26 nfun " ^ string_of_int (length r.nl_functions));
  print_endline ("T26 standard " ^ string_of_term (concl r.nl_standard));
  print_endline ("T26 xx " ^ string_of_term r.nl_xx ^ " zz " ^ string_of_term r.nl_zz);
  nl_job_dump label 0;;
t26_show "prep-QZECFIC wt0 corner" "s13075";;
t26_show "prep-TSKAJXY-RIBCYXU sharp" "s13158";;
t26_show "prep-GRKIBMP B V2" "s11959";;
