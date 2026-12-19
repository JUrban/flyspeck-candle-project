(* ========================================================================== *)
(* nl3d: the completion step in cval.                                         *)
(* ========================================================================== *)

let nl_up = new_definition
 `nl_up (b:cval) =
    Cexp_add (Cexp_add (Cexp_fst (Cexp_fst b)) (Cexp_snd (Cexp_fst b)))
             (Cexp_snd b)`;;

let NL_CVN_UP = prove
 (`!b. nl_cvn (nl_up b) = nl_bup b`,
  REWRITE_TAC[nl_up; nl_bup; nl_bp; nl_bn; nl_br] THEN REWRITE_TAC NL_CVN THEN
  ARITH_TAC);;

let nl_cell_w k c = nl_snd (nl_cell_path k c);;

let NL_CVN_CELLW = prove
 (list_mk_conj
   (map (fun k ->
          mk_eq (mk_comb (`nl_cvn`,nl_cell_w k `c:cval`),
                 mk_comb (`nl_br`,
                   mk_comb (mk_const (("nl_c" ^ string_of_int k),[]),`c:cval`))))
        nl_six),
  REWRITE_TAC (nl_br :: nl_cdefs));;

let nl_rsum mk_term =
  let terms = map mk_term nl_six in
  end_itlist (fun a b -> list_mk_comb (`Cexp_add`,[a;b])) terms;;

let nl_wdot = new_definition
  (mk_eq
    (`(nl_wdot:cval->cval->cval->cval->cval->cval->cval->cval)
        c a1 a2 a3 a4 a5 a6`,
     nl_rsum (fun k ->
       list_mk_comb (`Cexp_mul`,
         [nl_cell_w k `c:cval`;
          mk_comb (`nl_up`,mk_var (("a" ^ string_of_int k),`:cval`))]))));;

let nl_wdotn = new_definition
  (mk_eq
    (`(nl_wdotn:cval->cval->cval->cval->cval->cval->cval->cval)
        c a1 a2 a3 a4 a5 a6`,
     nl_rsum (fun k ->
       list_mk_comb (`Cexp_mul`,
         [nl_cell_w k `c:cval`;mk_var (("a" ^ string_of_int k),`:cval`)]))));;

let NL_CVN_WDOT = prove
 (`!c a1 a2 a3 a4 a5 a6.
     nl_cvn (nl_wdot c a1 a2 a3 a4 a5 a6) =
     nl_br (nl_c1 c) * nl_bup a1 + nl_br (nl_c2 c) * nl_bup a2 +
     nl_br (nl_c3 c) * nl_bup a3 + nl_br (nl_c4 c) * nl_bup a4 +
     nl_br (nl_c5 c) * nl_bup a5 + nl_br (nl_c6 c) * nl_bup a6`,
  REWRITE_TAC[nl_wdot] THEN REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[NL_CVN_UP; NL_CVN_CELLW]);;

let NL_CVN_WDOTN = prove
 (`!c a1 a2 a3 a4 a5 a6.
     nl_cvn (nl_wdotn c a1 a2 a3 a4 a5 a6) =
     nl_br (nl_c1 c) * nl_cvn a1 + nl_br (nl_c2 c) * nl_cvn a2 +
     nl_br (nl_c3 c) * nl_cvn a3 + nl_br (nl_c4 c) * nl_cvn a4 +
     nl_br (nl_c5 c) * nl_cvn a5 + nl_br (nl_c6 c) * nl_cvn a6`,
  REWRITE_TAC[nl_wdotn] THEN REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[NL_CVN_CELLW]);;

(* widen a ball's radius *)
let nl_widen b e =
  list_mk_comb (`Cexp_pair`,
    [nl_fst b;list_mk_comb (`Cexp_add`,[nl_snd b;e])]);;

let NL_WIDEN_IV = prove
 (`!b e. nl_iv (Cexp_pair (Cexp_fst b) (Cexp_add (Cexp_snd b) e)) =
         (FST (nl_iv b) - &(nl_cvn e) / &nl_sc,
          SND (nl_iv b) + &(nl_cvn e) / &nl_sc)`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_iv; nl_bm; nl_bp; nl_bn; nl_br; cexp_fst_def; cexp_snd_def;
              FST; SND; PAIR_EQ] THEN
  REWRITE_TAC NL_CVN THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_ADD; real_div] THEN REAL_ARITH_TAC);;

let nl_jcomplete =
  let t = `t:cval` and c = `c:cval` in
  let pvar i = mk_var (("p" ^ string_of_int i),`:cval`) in
  let sc = `Cexp_num nl_sc` in
  let cdiv a b = list_mk_comb (`Cexp_div`,[a;b]) in
  let cadd a b = list_mk_comb (`Cexp_add`,[a;b]) in
  let pdef i =
    cadd (cdiv (list_mk_comb (`nl_wdot`,
                  c :: map (fun j -> nl_thsym i j t) nl_six)) sc)
         `Cexp_num 1` in
  let edef =
    cadd
      (cdiv
        (cadd (list_mk_comb (`nl_wdot`,c :: map (fun k -> nl_tgk k t) nl_six))
              (cdiv (cadd (list_mk_comb (`nl_wdotn`,c :: map pvar nl_six))
                          `Cexp_num 1`)
                    `Cexp_num 2`))
        sc)
      `Cexp_num 1` in
  let evar = `e:cval` in
  let body =
    list_mk_comb (`Cexp_pair`,
      [t;
       list_mk_comb (`Cexp_pair`,
         [nl_widen (nl_tv t) evar;
          nl_mk_tup (map (fun k -> nl_widen (nl_tgk k t) (pvar k)) nl_six)])]) in
  let mk_let1 v d b = mk_let ([v,d],b) in
  let with_e = mk_let1 evar edef body in
  let rec wrap i body =
    if i = 0 then body
    else wrap (i - 1) (mk_let1 (pvar i) (pdef i) body) in
  new_definition
    (mk_eq (`(nl_jcomplete:cval->cval->cval) c t`,wrap 6 with_e));;

print_endline "NL3D_LOADED";;
