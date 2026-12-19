(* ========================================================================== *)
(* nlreify: Flyspeck vector function term (\x:real^6. body) -> DAG program.   *)
(* Untrusted front end: every program is later tied to its function by a      *)
(* proved semantic equation.                                                  *)
(* ========================================================================== *)

type nl_ins =
  | Nl_const of term
  | Nl_var of int
  | Nl_add of int * int
  | Nl_sub of int * int
  | Nl_mul of int * int
  | Nl_neg of int
  | Nl_inv of int
  | Nl_sqrt of int
  | Nl_atn of int;;

let nl_reify_fail tm =
  failwith ("nl_reify: unsupported term: " ^ string_of_term tm);;

(* Returns the instruction list in execution order; the function value is the
   last instruction.  Register i is the result of instruction i (0-based).   *)
let nl_reify fun_tm =
  let xvar,body = dest_abs fun_tm in
  let instrs = ref [] and count = ref 0 and memo = ref [] in
  let emit ins =
    instrs := ins :: !instrs;
    count := !count + 1;
    !count - 1 in
  let rec lookup tm = function
    | [] -> -1
    | (key,index) :: tail -> if aconv key tm then index else lookup tm tail in
  let closed tm = not (vfree_in xvar tm) in
  let rec go tm =
    let found = lookup tm !memo in
    if found >= 0 then found else
    let index = build tm in
    memo := (tm,index) :: !memo;
    index
  and build tm =
    if closed tm then emit (Nl_const tm)
    else if is_comb tm && is_comb (rator tm) &&
            is_const (rator (rator tm)) then
      let op = fst (dest_const (rator (rator tm))) in
      let a = rand (rator tm) and b = rand tm in
      if op = "$" then
        (if not (aconv a xvar) then nl_reify_fail tm
         else emit (Nl_var (dest_small_numeral b)))
      else if op = "real_add" then
        let i = go a in let j = go b in emit (Nl_add (i,j))
      else if op = "real_sub" then
        let i = go a in let j = go b in emit (Nl_sub (i,j))
      else if op = "real_mul" then
        let i = go a in let j = go b in emit (Nl_mul (i,j))
      else if op = "real_div" then
        let i = go a in
        let j = go (mk_comb (`real_inv`,b)) in
        emit (Nl_mul (i,j))
      else if op = "real_pow" then
        let n = dest_small_numeral b in
        if n < 1 then nl_reify_fail tm else
        let i = go a in
        let rec power k =
          if k = 1 then i
          else if k mod 2 = 0 then
            let h = power (k / 2) in emit (Nl_mul (h,h))
          else
            let h = power (k - 1) in emit (Nl_mul (h,i)) in
        power n
      else nl_reify_fail tm
    else if is_comb tm && is_const (rator tm) then
      let op = fst (dest_const (rator tm)) and a = rand tm in
      if op = "real_neg" then let i = go a in emit (Nl_neg i)
      else if op = "real_inv" then let i = go a in emit (Nl_inv i)
      else if op = "sqrt" then let i = go a in emit (Nl_sqrt i)
      else if op = "atn" then let i = go a in emit (Nl_atn i)
      else nl_reify_fail tm
    else nl_reify_fail tm in
  let _ = go body in
  rev !instrs;;

(* Rational enclosure of a closed real term through the legacy evaluator.    *)
let nl_const_interval pp tm =
  let f = Eval_interval.build_interval_fun tm in
  Eval_interval.eval_interval_fun pp f [] [];;

let nl_const_cache = ref ([] : (term * (thm * num * num)) list);;

let nl_const_bounds pp tm =
  let rec find = function
    | [] -> None
    | (key,value) :: tail -> if aconv key tm then Some value else find tail in
  match find !nl_const_cache with
  | Some value -> value
  | None ->
      let th = nl_const_interval pp tm in
      let lo_tm,hi_tm = dest_pair (rand (concl th)) in
      let value =
        th,More_float.num_of_float_tm lo_tm,More_float.num_of_float_tm hi_tm in
      nl_const_cache := (tm,value) :: !nl_const_cache;
      value;;

let nl_string_of_rat q =
  string_of_num (numerator q) ^ "/" ^ string_of_num (denominator q);;

let nl_print_program label pp prog =
  print_endline
    ("NLPROG " ^ label ^ " " ^ string_of_int (length prog));
  do_list
    (fun ins ->
      print_endline
        ("NLI " ^
         (match ins with
          | Nl_const tm ->
              let _,lo,hi = nl_const_bounds pp tm in
              "C " ^ nl_string_of_rat lo ^ " " ^ nl_string_of_rat hi
          | Nl_var k -> "V " ^ string_of_int k
          | Nl_add (i,j) -> "A " ^ string_of_int i ^ " " ^ string_of_int j
          | Nl_sub (i,j) -> "S " ^ string_of_int i ^ " " ^ string_of_int j
          | Nl_mul (i,j) -> "M " ^ string_of_int i ^ " " ^ string_of_int j
          | Nl_neg i -> "N " ^ string_of_int i
          | Nl_inv i -> "I " ^ string_of_int i
          | Nl_sqrt i -> "Q " ^ string_of_int i
          | Nl_atn i -> "T " ^ string_of_int i)))
    prog;
  print_endline ("NLPROG_END " ^ label);;

let nl_print_domain label pp xx zz =
  let side lower tm =
    let _,lo,hi = nl_const_bounds pp tm in
    nl_string_of_rat (if lower then lo else hi) in
  print_endline
    ("NLDOM " ^ label ^ " " ^
     end_itlist (fun a b -> a ^ " " ^ b) (map (side true) (dest_list xx)) ^
     " | " ^
     end_itlist (fun a b -> a ^ " " ^ b) (map (side false) (dest_list zz)));;

let nl_print_record label pp record =
  nl_print_domain label pp record.nl_xx record.nl_zz;
  let rec each k = function
    | [] -> ()
    | f :: tail ->
        nl_print_program (label ^ " f" ^ string_of_int k) pp (nl_reify f);
        each (k + 1) tail in
  each 0 record.nl_functions;
  print_endline ("NLREC_END " ^ label);;

print_endline "NLREIFY_LOADED";;
