(* ========================================================================== *)
(* nl_eqs: code equations for Kernel.compute and term builders for inputs.    *)
(* ========================================================================== *)

let NL_RUN_COMPUTE = prove
 (`!c prog regs.
     nl_run c prog regs =
     Cexp_if (Cexp_ispair prog)
       (nl_run c (Cexp_snd prog)
          (Cexp_pair (nl_step c (Cexp_fst prog) regs) regs))
       regs`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `prog:cval` THEN
  REWRITE_TAC[nl_run; cexp_if_def; cexp_ispair_def; cexp_fst_def;
              cexp_snd_def]);;

let NL_NTH_COMPUTE = prove
 (`!rs i.
     nl_nth rs i =
     Cexp_if (Cexp_ispair rs)
       (Cexp_if (Cexp_eq i (Cexp_num 0)) (Cexp_fst rs)
          (nl_nth (Cexp_snd rs) (Cexp_sub i (Cexp_num 1))))
       (Cexp_num 0)`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `rs:cval` THEN
  REWRITE_TAC[nl_nth; cexp_if_def; cexp_ispair_def; cexp_fst_def;
              cexp_snd_def]);;

let nl_code_defs () =
  [nl_and; nl_bmulraw; nl_badd; nl_bneg; nl_bsub; nl_bround; nl_bmul;
   nl_bnorm; nl_baddn; nl_bsubn; nl_up; nl_wdot; nl_wdotn; nl_jcomplete;
   nl_tadd; nl_tsub; nl_tneg; nl_gmul; nl_hmul; nl_tmul; nl_tconst] @
  nl_tvar_defs @
  [nl_bdouble; nl_binvpos; nl_brecip; nl_isqrt_step; NL_ISQRT_LOOP_COMPUTE;
   nl_isqrt; nl_bsqrt; nl_hcomp; nl_tcomp; nl_bpos; nl_tinvop; nl_tsqrtop;
   nl_bhalf; nl_atn_poly; nl_batn; nl_tatnop; nl_jconst] @
  nl_jvar_defs @
  [nl_jvar; nl_jadd; nl_jsub; nl_jmul; nl_jneg; nl_jinv; nl_jsqrt; nl_jatn;
   NL_NTH_COMPUTE; nl_step; NL_RUN_COMPUTE; nl_bnegtest; nl_jetok; nl_cellok];;

let nl_code_eqs () =
  map (fun th -> REWRITE_RULE[nl_sc] (SPEC_ALL th)) (nl_code_defs ());;

(* ---- ML-side numbers ------------------------------------------------------ *)

let nl_sc_num = Num.num_of_string "1099511627776";;
let nl_zero_num = Num.num_of_int 0;;

let nl_cv_num n = mk_comb (`Cexp_num`,mk_numeral n);;
let nl_cv_pair a b = list_mk_comb (`Cexp_pair`,[a;b]);;

(* (p,n,r) for the scaled integer interval [lo_s, hi_s] *)
let nl_pnr_of_scaled lo_s hi_s =
  let two = Num.num_of_int 2 in
  let m = Num.floor_num ((lo_s +/ hi_s) // two) in
  let r = Num.max_num (m -/ lo_s) (hi_s -/ m) in
  (if m >=/ nl_zero_num then m else nl_zero_num),
  (if m >=/ nl_zero_num then nl_zero_num else Num.minus_num m),r;;

let nl_pnr_of_bounds lo hi =
  nl_pnr_of_scaled (Num.floor_num (lo */ nl_sc_num))
                   (Num.ceiling_num (hi */ nl_sc_num));;

let nl_cv_ball (p,n,r) =
  nl_cv_pair (nl_cv_pair (nl_cv_num p) (nl_cv_num n)) (nl_cv_num r);;

let rec nl_cv_tuple = function
  | [] -> failwith "nl_cv_tuple"
  | [x] -> x
  | x :: tail -> nl_cv_pair x (nl_cv_tuple tail);;

let rec nl_cv_list = function
  | [] -> `Cexp_num 0`
  | x :: tail -> nl_cv_pair x (nl_cv_list tail);;

(* cell from six (lo,hi) rational pairs *)
let nl_cv_cell bounds =
  nl_cv_tuple (map (fun (lo,hi) -> nl_cv_ball (nl_pnr_of_bounds lo hi)) bounds);;

(* encoded program from reifier instructions; const balls via const_pnr *)
let nl_cv_prog const_pnr instrs =
  let small k = nl_cv_num (Num.num_of_int k) in
  let rec go k = function
    | [] -> []
    | ins :: tail ->
        let rel i = small (k - 1 - i) in
        let enc =
          match ins with
          | Nl_const tm -> nl_cv_pair (small 0) (nl_cv_ball (const_pnr tm))
          | Nl_var j -> nl_cv_pair (small 1) (small j)
          | Nl_add (i,j) -> nl_cv_pair (small 2) (nl_cv_pair (rel i) (rel j))
          | Nl_sub (i,j) -> nl_cv_pair (small 3) (nl_cv_pair (rel i) (rel j))
          | Nl_mul (i,j) -> nl_cv_pair (small 4) (nl_cv_pair (rel i) (rel j))
          | Nl_neg i -> nl_cv_pair (small 5) (rel i)
          | Nl_inv i -> nl_cv_pair (small 6) (rel i)
          | Nl_sqrt i -> nl_cv_pair (small 7) (rel i)
          | Nl_atn i -> nl_cv_pair (small 8) (rel i) in
        enc :: go (k + 1) tail in
  nl_cv_list (go 0 instrs);;

let nl_const_pnr pp tm =
  let _,lo,hi = nl_const_bounds pp tm in nl_pnr_of_bounds lo hi;;

print_endline "NL_EQS_LOADED";;
