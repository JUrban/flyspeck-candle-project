let t9_src = nl_prepare_source "prep-4680581274 delta issue-cayleytr";;
let t9_rec = nl_record t9_src 0;;
print_endline ("T9 xx " ^ string_of_term t9_rec.nl_xx);;
print_endline ("T9 zz " ^ string_of_term t9_rec.nl_zz);;
print_endline ("T9 nfun " ^ string_of_int (length t9_rec.nl_functions));;
let t9_ins,t9_eq = nl_reify2 (hd t9_rec.nl_functions);;
do_list (fun i -> match i with Nl_const c -> (print_endline ("T9 const " ^ string_of_term c); (try let (p,n,r),th = nl_const_ball 10 c in print_endline ("T9   ok " ^ string_of_num p ^ " " ^ string_of_num n ^ " " ^ string_of_num r) with Failure m -> print_endline ("T9   FAIL " ^ m))) | _ -> ()) t9_ins;;
do_list (fun tm -> try let _ = nl_bounds_thms 10 tm in print_endline ("T9 bound ok " ^ string_of_term tm) with Failure m -> print_endline ("T9 bound FAIL " ^ string_of_term tm ^ " :: " ^ m)) (dest_list t9_rec.nl_xx @ dest_list t9_rec.nl_zz);;
