(* ========================================================================== *)
(* nlprof: per-function profile of Kernel.compute code equations.             *)
(* Untrusted diagnostic interpreter; never produces theorems.                 *)
(* ========================================================================== *)

type nlp_v = Nlp_n of num | Nlp_p of nlp_v * nlp_v;;

type nlp_e =
  | Nlp_const of num
  | Nlp_var of int
  | Nlp_pair of nlp_e * nlp_e
  | Nlp_bin of int * nlp_e * nlp_e
  | Nlp_un of int * nlp_e
  | Nlp_if of nlp_e * nlp_e * nlp_e
  | Nlp_let of nlp_e * nlp_e
  | Nlp_app of int * nlp_e list;;

let nlp_binops =
  ["Cexp_add",0;"Cexp_sub",1;"Cexp_mul",2;"Cexp_div",3;"Cexp_mod",4;
   "Cexp_less",5;"Cexp_eq",6];;
let nlp_unops = ["Cexp_fst",0;"Cexp_snd",1;"Cexp_ispair",2];;

let rec nlp_index item index = function
  | [] -> failwith ("nlprof: missing function " ^ item)
  | head :: tail ->
      if item = head then index else nlp_index item (index + 1) tail;;

let rec nlp_var_index item index = function
  | [] -> failwith "nlprof: free variable"
  | head :: tail ->
      if aconv item head then index else nlp_var_index item (index + 1) tail;;

let nlp_compile_with names =
  let rec compile variables tm =
    if is_var tm then Nlp_var (nlp_var_index tm 0 variables)
    else if is_comb tm && is_abs (rator tm) then
      let variable,body = dest_abs (rator tm) in
      Nlp_let (compile variables (rand tm),compile (variable :: variables) body)
    else
      let operator,arguments = strip_comb tm in
      if not (is_const operator) then failwith "nlprof: unsupported operator";
      let name = fst (dest_const operator) in
      if name = "LET" then
        (match arguments with
         | [abstraction;value] ->
             let variable,body = dest_abs abstraction in
             Nlp_let (compile variables value,
                      compile (variable :: variables) body)
         | _ -> failwith "nlprof: malformed LET")
      else if name = "Cexp_num" then
        (match arguments with
         | [value] -> Nlp_const (dest_numeral value)
         | _ -> failwith "nlprof: malformed Cexp_num")
      else if name = "Cexp_pair" then
        (match arguments with
         | [left;right] ->
             Nlp_pair (compile variables left,compile variables right)
         | _ -> failwith "nlprof: malformed Cexp_pair")
      else if name = "Cexp_if" then
        (match arguments with
         | [c;y;n] ->
             Nlp_if (compile variables c,compile variables y,
                     compile variables n)
         | _ -> failwith "nlprof: malformed Cexp_if")
      else if List.mem_assoc name nlp_binops then
        (match arguments with
         | [left;right] ->
             Nlp_bin (List.assoc name nlp_binops,
                      compile variables left,compile variables right)
         | _ -> failwith "nlprof: malformed binop")
      else if List.mem_assoc name nlp_unops then
        (match arguments with
         | [value] -> Nlp_un (List.assoc name nlp_unops,compile variables value)
         | _ -> failwith "nlprof: malformed unop")
      else
        Nlp_app (nlp_index name 0 names,map (compile variables) arguments) in
  compile;;

let nlp_program equations =
  let rewritten = map (REWRITE_RULE [LET_END_DEF]) equations in
  let parsed =
    map
      (fun theorem ->
        let lhs,rhs = dest_eq (concl (SPEC_ALL theorem)) in
        let operator,arguments = strip_comb lhs in
        fst (dest_const operator),arguments,rhs)
      rewritten in
  let names = map (fun (name,_,_) -> name) parsed in
  let compile = nlp_compile_with names in
  let bodies =
    Array.of_list (map (fun (_,variables,rhs) -> compile variables rhs) parsed) in
  names,bodies;;

let rec nlp_size = function
  | Nlp_const _ -> 1
  | Nlp_var _ -> 1
  | Nlp_pair (a,b) -> 1 + nlp_size a + nlp_size b
  | Nlp_bin (_,a,b) -> 1 + nlp_size a + nlp_size b
  | Nlp_un (_,a) -> 1 + nlp_size a
  | Nlp_if (a,b,c) -> 1 + nlp_size a + nlp_size b + nlp_size c
  | Nlp_let (a,b) -> 1 + nlp_size a + nlp_size b
  | Nlp_app (_,args) -> itlist (fun a n -> n + nlp_size a) args 1;;

let rec nlp_value_term = function
  | Nlp_n value -> mk_comb (`Cexp_num`,mk_numeral value)
  | Nlp_p (left,right) ->
      list_mk_comb (`Cexp_pair`,[nlp_value_term left;nlp_value_term right]);;

(* Runs [tm] and returns (value, rows) where each row is
   (name, calls, self_nodes, inclusive_nodes, self_mul, self_divmod).       *)
let nlp_run (names,bodies) tm =
  let n = Array.length bodies in
  let self = Array.make (n + 1) 0 and calls = Array.make (n + 1) 0 and
      incl = Array.make (n + 1) 0 and active = Array.make (n + 1) 0 and
      smul = Array.make (n + 1) 0 and sdiv = Array.make (n + 1) 0 in
  let total = ref 0 in
  let zero = Num.num_of_int 0 and one = Num.num_of_int 1 in
  let rec lookup index = function
    | [] -> failwith "nlprof: environment underflow"
    | head :: tail -> if index = 0 then head else lookup (index - 1) tail in
  let as_num = function Nlp_n k -> k | Nlp_p _ -> zero in
  let rec veq left right =
    match left,right with
    | Nlp_n x,Nlp_n y -> Num.eq_num x y
    | Nlp_p (a,b),Nlp_p (c,d) -> veq a c && veq b d
    | _ -> false in
  let rec ev cur env e =
    total := !total + 1;
    Array.set self cur (Array.get self cur + 1);
    match e with
    | Nlp_const k -> Nlp_n k
    | Nlp_var index -> lookup index env
    | Nlp_pair (a,b) ->
        let x = ev cur env a in
        let y = ev cur env b in
        Nlp_p (x,y)
    | Nlp_bin (op,a,b) ->
        let x = ev cur env a in
        let y = ev cur env b in
        if op = 6 then Nlp_n (if veq x y then one else zero)
        else if op = 5 then
          (match x,y with
           | Nlp_n p,Nlp_n q -> Nlp_n (if Num.lt_num p q then one else zero)
           | _ -> Nlp_n zero)
        else
          let p = as_num x and q = as_num y in
          if op = 0 then Nlp_n (Num.add_num p q)
          else if op = 1 then
            Nlp_n (if Num.lt_num p q then zero else Num.sub_num p q)
          else if op = 2 then
            (Array.set smul cur (Array.get smul cur + 1);
             Nlp_n (Num.mul_num p q))
          else if op = 3 then
            (Array.set sdiv cur (Array.get sdiv cur + 1);
             Nlp_n (if Num.eq_num q zero then zero else Num.quo_num p q))
          else
            (Array.set sdiv cur (Array.get sdiv cur + 1);
             Nlp_n (if Num.eq_num q zero then p else Num.mod_num p q))
    | Nlp_un (op,a) ->
        let x = ev cur env a in
        if op = 0 then (match x with Nlp_p (l,_) -> l | _ -> Nlp_n zero)
        else if op = 1 then (match x with Nlp_p (_,r) -> r | _ -> Nlp_n zero)
        else (match x with Nlp_p _ -> Nlp_n one | _ -> Nlp_n zero)
    | Nlp_if (c,y,z) ->
        (match ev cur env c with
         | Nlp_n k when not (Num.eq_num k zero) -> ev cur env y
         | _ -> ev cur env z)
    | Nlp_let (value,body) ->
        let result = ev cur env value in
        ev cur (result :: env) body
    | Nlp_app (f,arguments) ->
        let values = map (ev cur env) arguments in
        Array.set calls f (Array.get calls f + 1);
        let outer = (Array.get active f = 0) in
        let start = !total in
        Array.set active f (Array.get active f + 1);
        let result = ev f values (Array.get bodies f) in
        Array.set active f (Array.get active f - 1);
        if outer then
          Array.set incl f (Array.get incl f + (!total - start));
        result in
  let expression = nlp_compile_with names [] tm in
  let value = ev n [] expression in
  let rec rows index = function
    | [] -> []
    | name :: tail ->
        (name,Array.get calls index,Array.get self index,
         Array.get incl index,Array.get smul index,Array.get sdiv index) ::
        rows (index + 1) tail in
  value,!total,rows 0 names;;

let nlp_report label limit (value,total,rows) =
  let sorted = sort (fun (_,_,a,_,_,_) (_,_,b,_,_,_) -> a > b) rows in
  let rec take k = function
    | [] -> []
    | head :: tail -> if k = 0 then [] else head :: take (k - 1) tail in
  print_endline ("NLPROF " ^ label ^ " total_nodes=" ^ string_of_int total);
  do_list
    (fun (name,calls,self,incl,mul,div) ->
      print_endline
        ("NLPROF_ROW " ^ label ^ " self=" ^ string_of_int self ^
         " incl=" ^ string_of_int incl ^ " calls=" ^ string_of_int calls ^
         " mul=" ^ string_of_int mul ^ " divmod=" ^ string_of_int div ^
         " " ^ name))
    (take limit sorted);;

print_endline "NLPROF_LOADED";;
open Candle_nl_stock_projection_plan_probe;;
open Candle_nl_stock_projection_cells_139514;;
open Candle_nl_stock_projection_repaired_plan_139514;;
open Candle_cv_analytic_expr_jet_prove;;
open Candle_cv_analytic_expr_stable_program_data;;
open Candle_cv_analytic_expr_taylor_model_program_fixed_outer_variable_raw_prove;;
open Candle_cv_analytic_expr_taylor_model_program_fixed_outer_variable_complete_compute;;
let rec nl_take k l = if k = 0 then [] else match l with [] -> [] | h :: t -> h :: nl_take (k-1) t;;
let cells4 = nl_take 4 repaired_cells;;
print_endline "MARK encode-begin";;
let jobs4 = candle_q_dim_taylor_model_fixed_outer_variable_raw_encode_cells_six cells4;;
print_endline "MARK encode-end";;
let eqs = candle_cv_q_dim_taylor_model_fixed_outer_variable_complete_compute_eqs ();;
print_endline ("MARK eqs=" ^ string_of_int (length eqs));;
let call4 = list_mk_comb (`candle_cv_fso_variable_raw_jobs_check`, [prepared.program_representation_term; jobs4]);;
print_endline "MARK compute-begin";;
let th4 = candle_q_dim_analytic_jet_compute eqs call4;;
print_endline "MARK compute-end";;
print_endline (string_of_term (rand (concl th4)));;
let prog = nlp_program eqs;;
print_endline "MARK prof-begin";;
let res4 = nlp_run prog call4;;
print_endline "MARK prof-end";;
nlp_report "c4" 80 res4;;
