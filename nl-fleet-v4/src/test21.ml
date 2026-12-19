nl_job_source "prep-SDCCMGA a";;
let t21_rec0 = nl_record (snd (hd !nl_cur_source)) 0;;
let t21_rec,t21_pads = nl_pad_record t21_rec0;;
print_endline ("T21 nfun " ^ string_of_int (length t21_rec.nl_functions));;
do_list (fun f -> print_endline ("T21 f " ^ string_of_term f)) t21_rec.nl_functions;;
let t21_fs = map nl_arc_rewrite t21_rec.nl_functions;;
do_list (fun f -> print_endline ("T21 f' " ^ string_of_term f)) t21_fs;;
let t21_try f =
  let ins,_ = nl_reify4 f in
  do_list (fun i -> match i with
     | I3_const c -> (try let _ = nl_const_ball 10 c in print_endline ("T21 const ok " ^ string_of_term c)
                      with Failure m -> print_endline ("T21 const FAIL " ^ string_of_term c ^ " :: " ^ m)
                         | Not_found -> print_endline ("T21 const NOTFOUND " ^ string_of_term c))
     | I3_scale (c,_) -> (try let _ = nl_const_ball 10 c in print_endline ("T21 scale ok " ^ string_of_term c)
                      with Failure m -> print_endline ("T21 scale FAIL " ^ string_of_term c ^ " :: " ^ m)
                         | Not_found -> print_endline ("T21 scale NOTFOUND " ^ string_of_term c))
     | _ -> ()) ins;;
do_list t21_try t21_fs;;
print_endline ("T21 xx " ^ string_of_term t21_rec.nl_xx ^ " zz " ^ string_of_term t21_rec.nl_zz);;
