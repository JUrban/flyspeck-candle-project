(* ========================================================================== *)
(* v2b: flagged Taylor jets  K = (flag, t)  (no cell bounds stored).          *)
(* The operations that need bounds over the cell complete their operands      *)
(* themselves (nl_jcomplete); linear operations never pay for a completion.   *)
(* ========================================================================== *)

let nl_kok = new_definition
 `nl_kok (c:cval) (f:real^6->real) (j:cval) <=>
    (nl_true (Cexp_fst j) ==> nl_tinv c f (Cexp_snd j))`;;

let NL_KOK_GARBAGE = prove
 (`!c f k. nl_kok c f (Cexp_num k)`,
  REWRITE_TAC[nl_kok; cexp_fst_def; NL_TRUE_NUM]);;

(* ---- leaves ------------------------------------------------------------------- *)

let nl_kconst = new_definition
 `nl_kconst (b:cval) = Cexp_pair (Cexp_num 1) (nl_tconst b)`;;

let NL_KCONST = prove
 (`!c k b. nl_in (&nl_sc) k b ==> nl_kok c (\x:real^6. k) (nl_kconst b)`,
  REPEAT STRIP_TAC THEN
  REWRITE_TAC[nl_kok; nl_kconst; cexp_fst_def; cexp_snd_def] THEN
  DISCH_TAC THEN MATCH_MP_TAC NL_TCONST THEN ASM_REWRITE_TAC[]);;

let nl_kvar_defs =
  map2
    (fun k tdef ->
      let tvar = rator (lhand (snd (dest_forall (concl tdef)))) in
      new_definition
        (mk_eq
          (mk_comb (mk_var (("nl_kvar" ^ string_of_int k),`:cval->cval`),
                    `c:cval`),
           subst [mk_comb (tvar,`c:cval`),`t:cval`]
            `Cexp_pair (Cexp_num 1) (t:cval)`)))
    nl_six nl_tvar_defs;;

let NL_KVARK =
  map2
    (fun def tth ->
      let lam = lhand (snd (dest_forall (concl tth))) in
      let jv = lhand (snd (dest_forall (concl def))) in
      prove
       (mk_forall (`c:cval`,list_mk_comb (`nl_kok`,[`c:cval`;lam;jv])),
        GEN_TAC THEN
        REWRITE_TAC[nl_kok; def; cexp_fst_def; cexp_snd_def] THEN
        DISCH_TAC THEN REWRITE_TAC[tth]))
    nl_kvar_defs NL_TVAR;;

let nl_kvar = new_definition
 `nl_kvar (c:cval) (k:cval) =
    Cexp_if (Cexp_eq k (Cexp_num 1)) (nl_kvar1 c)
   (Cexp_if (Cexp_eq k (Cexp_num 2)) (nl_kvar2 c)
   (Cexp_if (Cexp_eq k (Cexp_num 3)) (nl_kvar3 c)
   (Cexp_if (Cexp_eq k (Cexp_num 4)) (nl_kvar4 c)
   (Cexp_if (Cexp_eq k (Cexp_num 5)) (nl_kvar5 c) (nl_kvar6 c)))))`;;

let NL_KVAR = prove
 (`!c j. 1 <= j /\ j <= 6 ==> nl_kok c (\x:real^6. x$j) (nl_kvar c (Cexp_num j))`,
  GEN_TAC THEN REWRITE_TAC[NL_FORALL_6'] THEN
  REWRITE_TAC[nl_kvar; NL_IF_EQ_NUM] THEN CONV_TAC NUM_REDUCE_CONV THEN
  REWRITE_TAC NL_KVARK);;

(* ---- linear operations ---------------------------------------------------------- *)

let nl_kadd = new_definition
 `nl_kadd (a:cval) (b:cval) =
    Cexp_pair (nl_and (Cexp_fst a) (Cexp_fst b))
      (nl_tadd (Cexp_snd a) (Cexp_snd b))`;;

let nl_ksub = new_definition
 `nl_ksub (a:cval) (b:cval) =
    Cexp_pair (nl_and (Cexp_fst a) (Cexp_fst b))
      (nl_tsub (Cexp_snd a) (Cexp_snd b))`;;

let nl_kneg = new_definition
 `nl_kneg (a:cval) = Cexp_pair (Cexp_fst a) (nl_tneg (Cexp_snd a))`;;

let nl_kscale = new_definition
 `nl_kscale (kb:cval) (a:cval) =
    Cexp_pair (Cexp_fst a) (nl_tscale kb (Cexp_snd a))`;;

let NL_KLIN_TAC def lemma =
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_kok; def; cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN
  REPEAT STRIP_TAC THEN MATCH_MP_TAC lemma THEN ASM_SIMP_TAC[];;

let NL_KADD = prove
 (`!c f g a b. nl_kok c f a /\ nl_kok c g b
               ==> nl_kok c (\x. f x + g x) (nl_kadd a b)`,
  NL_KLIN_TAC nl_kadd NL_TADD);;

let NL_KSUB = prove
 (`!c f g a b. nl_kok c f a /\ nl_kok c g b
               ==> nl_kok c (\x. f x - g x) (nl_ksub a b)`,
  NL_KLIN_TAC nl_ksub NL_TSUB);;

let NL_KNEG = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. --(f x)) (nl_kneg a)`,
  NL_KLIN_TAC nl_kneg NL_TNEG);;

let NL_KSCALE = prove
 (`!c k kb g a. nl_in (&nl_sc) k kb /\ nl_kok c g a
                ==> nl_kok c (\x. k * g x) (nl_kscale kb a)`,
  NL_KLIN_TAC nl_kscale NL_TSCALE);;

(* ---- products -------------------------------------------------------------------- *)

let nl_kmul = new_definition
 `nl_kmul (c:cval) (a:cval) (b:cval) =
    Cexp_pair (nl_and (Cexp_fst a) (Cexp_fst b))
      (nl_tmul (nl_jcomplete c (Cexp_snd a)) (nl_jcomplete c (Cexp_snd b)))`;;

let NL_KMUL = prove
 (`!c f g a b. nl_kok c f a /\ nl_kok c g b
               ==> nl_kok c (\x. f x * g x) (nl_kmul c a b)`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_kok; nl_kmul; cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN
  REPEAT STRIP_TAC THEN MATCH_MP_TAC NL_TMUL THEN CONJ_TAC THEN
  MATCH_MP_TAC NL_JCOMPLETE THEN ASM_SIMP_TAC[]);;

let nl_kmulv_defs =
  map2
    (fun k tdef ->
      let tm = rator (rator (lhand (snd (strip_forall (concl tdef))))) in
      new_definition
        (mk_eq
          (list_mk_comb
             (mk_var (("nl_kmulv" ^ string_of_int k),`:cval->cval->cval`),
              [`c:cval`;`a:cval`]),
           subst [tm,`tm:cval->cval->cval`]
            `Cexp_pair (Cexp_fst a)
               ((tm:cval->cval->cval) c (nl_jcomplete c (Cexp_snd a)))`)))
    nl_six nl_tmulv_defs;;

let NL_KMULVK =
  map2
    (fun def tth ->
      let _,body = strip_forall (concl tth) in
      let lam = rand (rator (rand body)) in
      let jv = lhand (snd (strip_forall (concl def))) in
      prove
       (list_mk_forall ([`c:cval`;`g:real^6->real`;`a:cval`],
          mk_imp (`nl_kok c g a`,list_mk_comb (`nl_kok`,[`c:cval`;lam;jv]))),
        REPEAT GEN_TAC THEN
        REWRITE_TAC[nl_kok; def; cexp_fst_def; cexp_snd_def] THEN
        REPEAT STRIP_TAC THEN MATCH_MP_TAC tth THEN
        MATCH_MP_TAC NL_JCOMPLETE THEN ASM_SIMP_TAC[]))
    nl_kmulv_defs NL_TMULV;;

let nl_kmulv = new_definition
 `nl_kmulv (c:cval) (k:cval) (a:cval) =
    Cexp_if (Cexp_eq k (Cexp_num 1)) (nl_kmulv1 c a)
   (Cexp_if (Cexp_eq k (Cexp_num 2)) (nl_kmulv2 c a)
   (Cexp_if (Cexp_eq k (Cexp_num 3)) (nl_kmulv3 c a)
   (Cexp_if (Cexp_eq k (Cexp_num 4)) (nl_kmulv4 c a)
   (Cexp_if (Cexp_eq k (Cexp_num 5)) (nl_kmulv5 c a) (nl_kmulv6 c a)))))`;;

let NL_KMULV = prove
 (`!c g a j. 1 <= j /\ j <= 6 /\ nl_kok c g a
             ==> nl_kok c (\x:real^6. x$j * g x) (nl_kmulv c (Cexp_num j) a)`,
  GEN_TAC THEN GEN_TAC THEN GEN_TAC THEN
  REWRITE_TAC[TAUT `a /\ b /\ c ==> d <=> c ==> a /\ b ==> d`] THEN
  GEN_TAC THEN DISCH_TAC THEN SPEC_TAC (`j:num`,`j:num`) THEN
  REWRITE_TAC[NL_FORALL_6'] THEN
  REWRITE_TAC[nl_kmulv; NL_IF_EQ_NUM] THEN CONV_TAC NUM_REDUCE_CONV THEN
  REPEAT CONJ_TAC THEN
  FIRST (map (fun th -> MATCH_MP_TAC th THEN FIRST_ASSUM ACCEPT_TAC)
             NL_KMULVK));;

(* ---- unary operations with their own flags (the operation runs once) ----------- *)

let nl_kunary name top =
  new_definition
    (mk_eq (list_mk_comb (mk_var (name,`:cval->cval->cval`),[`c:cval`;`a:cval`]),
       subst [top,`top:cval->cval`]
        `let r = (top:cval->cval) (nl_jcomplete c (Cexp_snd a)) in
         Cexp_pair (nl_and (Cexp_fst a) (Cexp_fst r)) (Cexp_snd r)`));;

let nl_kinv = nl_kunary "nl_kinv" `nl_tinvop`;;
let nl_ksqrt = nl_kunary "nl_ksqrt" `nl_tsqrtop`;;
let nl_katn = nl_kunary "nl_katn" `nl_tatnop`;;

let NL_KUN_TAC def lemma =
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_kok; def] THEN CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN
  REPEAT STRIP_TAC THEN MATCH_MP_TAC lemma THEN ASM_REWRITE_TAC[] THEN
  MATCH_MP_TAC NL_JCOMPLETE THEN ASM_SIMP_TAC[];;

let NL_KINV = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. inv (f x)) (nl_kinv c a)`,
  NL_KUN_TAC nl_kinv NL_TINVOP);;

let NL_KSQRT = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. sqrt (f x)) (nl_ksqrt c a)`,
  NL_KUN_TAC nl_ksqrt NL_TSQRTOP);;

let NL_KATN = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. atn (f x)) (nl_katn c a)`,
  NL_KUN_TAC nl_katn NL_TATNOP);;

print_endline "V2B_LOADED";;
