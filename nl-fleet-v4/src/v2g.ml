(* ========================================================================== *)
(* v2g: faster code equations for Kernel.compute.  Every equation here is a   *)
(* proved theorem  f args = body'  whose two sides have the same full         *)
(* expansion; nothing changes in the functions or in their soundness proofs.  *)
(*   - nl_bmul, nl_baddn, nl_bsubn: one function body instead of three calls  *)
(*   - nl_nth: no pair test per step                                          *)
(*   - nl_jcomplete: widths and Hessian magnitudes are computed once          *)
(*   - nl_tcomp: the products dd2 * G_j are computed once per j               *)
(* ========================================================================== *)

let NL_FAST_TAC defs =
  REPEAT GEN_TAC THEN REWRITE_TAC defs THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC (defs @ [cexp_fst_def; cexp_snd_def]);;

let NL_BMUL_FAST = prove
 (`!a b. nl_bmul a b =
     let ap = Cexp_fst (Cexp_fst a) in
     let an = Cexp_snd (Cexp_fst a) in
     let bp = Cexp_fst (Cexp_fst b) in
     let bn = Cexp_snd (Cexp_fst b) in
     let pp = Cexp_add (Cexp_mul ap bp) (Cexp_mul an bn) in
     let nn = Cexp_add (Cexp_mul ap bn) (Cexp_mul an bp) in
     Cexp_pair
       (Cexp_pair (Cexp_div (Cexp_sub pp nn) (Cexp_num nl_sc))
                  (Cexp_div (Cexp_sub nn pp) (Cexp_num nl_sc)))
       (Cexp_add
          (Cexp_div
             (Cexp_sub
                (Cexp_mul (Cexp_add (Cexp_add ap an) (Cexp_snd a))
                          (Cexp_add (Cexp_add bp bn) (Cexp_snd b)))
                (Cexp_add pp nn))
             (Cexp_num nl_sc))
          (Cexp_num 2))`,
  NL_FAST_TAC [nl_bmul; nl_bround; nl_bmulraw]);;

let NL_BADDN_FAST = prove
 (`!a b. nl_baddn a b =
     let p = Cexp_add (Cexp_fst (Cexp_fst a)) (Cexp_fst (Cexp_fst b)) in
     let n = Cexp_add (Cexp_snd (Cexp_fst a)) (Cexp_snd (Cexp_fst b)) in
     Cexp_pair (Cexp_pair (Cexp_sub p n) (Cexp_sub n p))
               (Cexp_add (Cexp_snd a) (Cexp_snd b))`,
  NL_FAST_TAC [nl_baddn; nl_bnorm; nl_badd]);;

let NL_BSUBN_FAST = prove
 (`!a b. nl_bsubn a b =
     let p = Cexp_add (Cexp_fst (Cexp_fst a)) (Cexp_snd (Cexp_fst b)) in
     let n = Cexp_add (Cexp_snd (Cexp_fst a)) (Cexp_fst (Cexp_fst b)) in
     Cexp_pair (Cexp_pair (Cexp_sub p n) (Cexp_sub n p))
               (Cexp_add (Cexp_snd a) (Cexp_snd b))`,
  NL_FAST_TAC [nl_bsubn; nl_bnorm; nl_bsub]);;

let NL_NTH_FAST = prove
 (`!rs i.
     nl_nth rs i =
     Cexp_if (Cexp_eq i (Cexp_num 0)) (Cexp_fst rs)
       (nl_nth (Cexp_snd rs) (Cexp_sub i (Cexp_num 1)))`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `rs:cval` THEN
  REWRITE_TAC[nl_nth; cexp_fst_def; cexp_snd_def; NL_IF; COND_ID]);;

(* ---- completion ------------------------------------------------------------------ *)

let NL_JCOMPLETE_FAST =
  let t = `t:cval` and c = `c:cval` in
  let cv s = mk_var (s,`:cval`) in
  let wvar k = cv ("w" ^ string_of_int k) in
  let pvar i = cv ("p" ^ string_of_int i) in
  let uvar i j =
    if j <= i then cv ("u" ^ string_of_int i ^ string_of_int j)
    else cv ("u" ^ string_of_int j ^ string_of_int i) in
  let sc = `Cexp_num nl_sc` in
  let cdiv a b = list_mk_comb (`Cexp_div`,[a;b]) in
  let cadd a b = list_mk_comb (`Cexp_add`,[a;b]) in
  let cmul a b = list_mk_comb (`Cexp_mul`,[a;b]) in
  let up a = mk_comb (`nl_up`,a) in
  let pdef i =
    cadd (cdiv (nl_rsum (fun j -> cmul (wvar j) (uvar i j))) sc)
         `Cexp_num 1` in
  let edef =
    cadd
      (cdiv
        (cadd (nl_rsum (fun k -> cmul (wvar k) (up (nl_tgk k t))))
              (cdiv (cadd (nl_rsum (fun k -> cmul (wvar k) (pvar k)))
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
  let with_p = itlist (fun i b -> mk_let1 (pvar i) (pdef i) b) nl_six with_e in
  let with_u =
    itlist (fun (i,j) b -> mk_let1 (uvar i j) (up (nl_thij i j t)) b)
      nl_idx with_p in
  let with_w =
    itlist (fun k b -> mk_let1 (wvar k) (nl_cell_w k c) b) nl_six with_u in
  prove
   (list_mk_forall ([c;t],
      mk_eq (`(nl_jcomplete:cval->cval->cval) c t`,with_w)),
    NL_FAST_TAC [nl_jcomplete; nl_wdot; nl_wdotn; nl_up]);;

(* ---- composition ------------------------------------------------------------------- *)

let NL_TCOMP_FAST =
  let a = `a:cval` in
  let ta = nl_bT a in
  let mvar j = mk_var (("m" ^ string_of_int j),`:cval`) in
  let body =
    nl_mk_t `uc:cval`
      (fun k -> nl_app2 `nl_bmul` `d1c:cval` (nl_tgk k ta))
      (fun i j ->
        mk_comb (`nl_bround`,
          nl_app2 `nl_badd`
            (nl_app2 `nl_bmulraw` (mvar j) (nl_bGk i a))
            (nl_app2 `nl_bmulraw` `dd1:cval` (nl_thij i j ta)))) in
  let with_m =
    itlist (fun j b ->
             mk_let ([mvar j,nl_app2 `nl_bmul` `dd2:cval` (nl_bGk j a)],b))
      nl_six body in
  prove
   (list_mk_forall ([`uc:cval`;`d1c:cval`;`dd1:cval`;`dd2:cval`;a],
      mk_eq (`(nl_tcomp:cval->cval->cval->cval->cval->cval) uc d1c dd1 dd2 a`,
             with_m)),
    NL_FAST_TAC [nl_tcomp; nl_hcomp]);;

(* ---- the equation list ---------------------------------------------------------------- *)

let nl_code_defs3 () =
  [nl_and; nl_bmulraw; nl_badd; nl_bneg; nl_bsub; nl_bround; NL_BMUL_FAST;
   nl_bnorm; NL_BADDN_FAST; NL_BSUBN_FAST; nl_up; NL_JCOMPLETE_FAST;
   nl_tadd; nl_tsub; nl_tneg; nl_gmul; nl_hmul; nl_tmul; nl_tconst] @
  nl_tvar_defs @
  [nl_bdouble; nl_binvpos; nl_brecip; nl_isqrt_step; NL_ISQRT_LOOP_COMPUTE;
   nl_isqrt; nl_bsqrt; NL_TCOMP_FAST; nl_bpos; nl_tinvop; nl_tsqrtop;
   nl_bhalf; nl_atn_poly; nl_batn; nl_tatnop; nl_tscale] @
  nl_tmulv_defs @ [nl_kconst] @ nl_kvar_defs @
  [nl_kvar; nl_kadd; nl_ksub; nl_kneg; nl_kscale; nl_kmul] @
  nl_kmulv_defs @
  [nl_kmulv; nl_kinv; nl_ksqrt; nl_katn; NL_NTH_FAST; nl_step2;
   NL_RUN2_COMPUTE; nl_bnegtest; nl_ketok; nl_cellok2;
   nl_eleft; nl_eright; nl_left; nl_right; NL_CERT_COMPUTE_V2];;

let nl_cert_eqs3 () =
  map (fun th -> REWRITE_RULE[nl_sc] (SPEC_ALL th)) (nl_code_defs3 ());;

(* switch the batch entry points to the fast equations *)
let nl_use_fast_eqs () = nl_cert_eqs2_cache := nl_cert_eqs3 ();;

print_endline "V2G_LOADED";;
