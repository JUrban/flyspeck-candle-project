let nl_same_terms l1 l2 =
  length l1 = length l2 && forall2 aconv l1 l2;;

let nl_job_source sid =
  try
    nl_prepared_tbl := [];
    nl_progs_cache := [];
    nl_dumped_progs := [];
    nl_pkg_cache := [];
    let src = nl_prepare_source sid in
    nl_cur_source := [sid,src];
    print_endline
      ("NLSOURCE_OK " ^ string_of_int (length src.nl_cases) ^ " " ^ sid)
  with Failure msg -> print_endline ("NLSOURCE_FAIL " ^ sid ^ " :: " ^ msg);;

let nl_get_progs fs =
  let rec find = function
    | [] -> None
    | (key,value) :: tail ->
        if nl_same_terms key fs then Some value else find tail in
  match find !nl_progs_cache with
  | Some value -> value
  | None ->
      let pkgs = map (nl_get_pkg !nl_pp) fs in
      let value = pkgs,nl_make_progs pkgs in
      nl_progs_cache := (fs,value) :: !nl_progs_cache;
      value;;

let nl_job_dump label index =
  try
    let src = snd (hd !nl_cur_source) in
    let record = nl_record src index in
    if length (dest_list record.nl_xx) <> 6 then failwith "dimension is not 6"
    else
    let fs = record.nl_functions in
    let pkgs,progs = nl_get_progs fs in
    let cell = nl_make_cell !nl_pp record in
    nl_prepared_tbl :=
      (label,{nl_prep_record = record; nl_prep_progs = progs;
              nl_prep_cell = cell}) :: !nl_prepared_tbl;
    nl_dump_cell label cell;
    (let rec find = function
       | [] -> None
       | (key,value) :: tail ->
           if nl_same_terms key fs then Some value else find tail in
     match find !nl_dumped_progs with
     | Some first -> print_endline ("NLSAME " ^ label ^ " " ^ first)
     | None ->
         nl_dumped_progs := (fs,label) :: !nl_dumped_progs;
         let rec each k = function
           | [] -> ()
           | pkg :: tail -> nl_dump_pkg label k pkg; each (k + 1) tail in
         each 0 pkgs);
    print_endline ("NLDUMP_OK " ^ label ^ " functions=" ^
                   string_of_int (length fs))
  with Failure msg -> print_endline ("NLDUMP_FAIL " ^ label ^ " :: " ^ msg);;

let nl_job_prove label tokens =
  try
    let p = List.assoc label !nl_prepared_tbl in
    let axioms_before = length (axioms ()) in
    let calls_before = !nl_compute_calls in
    let pass = nl_pass_thm2 p.nl_prep_progs p.nl_prep_cell tokens in
    let final = nl_final_thm p.nl_prep_record p.nl_prep_cell pass in
    if length (axioms ()) <> axioms_before then failwith "axiom growth" else
    print_endline
      ("NLPROVED " ^ label ^
       " hyps=" ^ string_of_int (length (hyp final)) ^
       " target=yes" ^
       " tokens=" ^ string_of_int (length tokens) ^
       " calls=" ^ string_of_int (!nl_compute_calls - calls_before) ^
       " digest=" ^ Digest.to_hex (Digest.string (string_of_thm final)))
  with Failure msg -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: " ^ msg)
     | Not_found -> print_endline ("NLPROVE_FAIL " ^ label ^ " :: not prepared");;

let nl_job_forget label =
  nl_prepared_tbl := filter (fun (l,_) -> l <> label) !nl_prepared_tbl;;

print_endline "NLJOB_LOADED";;
