(* ========================================================================== *)
(* nl6: flagged jets  J = (flag, body)  and the instruction-level operations. *)
(* ========================================================================== *)

let NL_BINV_TINV = prove
 (`!c f b. nl_binv c f b ==> nl_tinv c f (Cexp_fst b)`,
  SIMP_TAC[nl_binv]);;

let nl_jconst = new_definition
 `nl_jconst (c:cval) (b:cval) =
    Cexp_pair (Cexp_num 1) (nl_jcomplete c (nl_tconst b))`;;

let NL_JCONST = prove
 (`!c k b. nl_in (&nl_sc) k b ==> nl_jok c (\x:real^6. k) (nl_jconst c b)`,
  REPEAT STRIP_TAC THEN
  REWRITE_TAC[nl_jok; nl_jconst; cexp_fst_def; cexp_snd_def] THEN
  DISCH_TAC THEN MATCH_MP_TAC NL_JCOMPLETE THEN
  MATCH_MP_TAC NL_TCONST THEN ASM_REWRITE_TAC[]);;

let nl_jvar_defs =
  map2
    (fun k tdef ->
      let tvar = rator (lhand (snd (dest_forall (concl tdef)))) in
      new_definition
        (mk_eq
          (mk_comb (mk_var (("nl_jvar" ^ string_of_int k),`:cval->cval`),
                    `c:cval`),
           subst [mk_comb (tvar,`c:cval`),`t:cval`]
            `Cexp_pair (Cexp_num 1) (nl_jcomplete c t)`)))
    nl_six nl_tvar_defs;;

let NL_JVARK =
  map2
    (fun def tth ->
      let lam = lhand (snd (dest_forall (concl tth))) in
      let jv = lhand (snd (dest_forall (concl def))) in
      prove
       (mk_forall (`c:cval`,list_mk_comb (`nl_jok`,[`c:cval`;lam;jv])),
        GEN_TAC THEN
        REWRITE_TAC[nl_jok; def; cexp_fst_def; cexp_snd_def] THEN
        DISCH_TAC THEN MATCH_MP_TAC NL_JCOMPLETE THEN REWRITE_TAC[tth]))
    nl_jvar_defs NL_TVAR;;

let nl_jvar = new_definition
 `nl_jvar (c:cval) (k:cval) =
    Cexp_if (Cexp_eq k (Cexp_num 1)) (nl_jvar1 c)
   (Cexp_if (Cexp_eq k (Cexp_num 2)) (nl_jvar2 c)
   (Cexp_if (Cexp_eq k (Cexp_num 3)) (nl_jvar3 c)
   (Cexp_if (Cexp_eq k (Cexp_num 4)) (nl_jvar4 c)
   (Cexp_if (Cexp_eq k (Cexp_num 5)) (nl_jvar5 c) (nl_jvar6 c)))))`;;

let NL_IF_EQ_NUM = prove
 (`!a b (x:cval) y.
     Cexp_if (Cexp_eq (Cexp_num a) (Cexp_num b)) x y = if a = b then x else y`,
  REPEAT GEN_TAC THEN REWRITE_TAC[cexp_eq_def; injectivity "cval"] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[cexp_if_def]);;

let NL_JVAR = prove
 (`!c j. 1 <= j /\ j <= 6 ==> nl_jok c (\x:real^6. x$j) (nl_jvar c (Cexp_num j))`,
  GEN_TAC THEN REWRITE_TAC[NL_FORALL_6'] THEN
  REWRITE_TAC[nl_jvar; NL_IF_EQ_NUM] THEN CONV_TAC NUM_REDUCE_CONV THEN
  REWRITE_TAC NL_JVARK);;

(* ---- binary operations ----------------------------------------------------- *)

let nl_jadd = new_definition
 `nl_jadd (c:cval) (a:cval) (b:cval) =
    Cexp_pair (nl_and (Cexp_fst a) (Cexp_fst b))
      (nl_jcomplete c (nl_tadd (Cexp_fst (Cexp_snd a)) (Cexp_fst (Cexp_snd b))))`;;

let nl_jsub = new_definition
 `nl_jsub (c:cval) (a:cval) (b:cval) =
    Cexp_pair (nl_and (Cexp_fst a) (Cexp_fst b))
      (nl_jcomplete c (nl_tsub (Cexp_fst (Cexp_snd a)) (Cexp_fst (Cexp_snd b))))`;;

let nl_jmul = new_definition
 `nl_jmul (c:cval) (a:cval) (b:cval) =
    Cexp_pair (nl_and (Cexp_fst a) (Cexp_fst b))
      (nl_jcomplete c (nl_tmul (Cexp_snd a) (Cexp_snd b)))`;;

let nl_jneg = new_definition
 `nl_jneg (c:cval) (a:cval) =
    Cexp_pair (Cexp_fst a) (nl_jcomplete c (nl_tneg (Cexp_fst (Cexp_snd a))))`;;

let NL_JBIN_TAC def lemma =
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_jok; def; cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN
  REPEAT STRIP_TAC THEN MATCH_MP_TAC NL_JCOMPLETE THEN
  MATCH_MP_TAC lemma THEN ASM_SIMP_TAC[NL_BINV_TINV];;

let NL_JADD = prove
 (`!c f g a b. nl_jok c f a /\ nl_jok c g b
               ==> nl_jok c (\x. f x + g x) (nl_jadd c a b)`,
  NL_JBIN_TAC nl_jadd NL_TADD);;

let NL_JSUB = prove
 (`!c f g a b. nl_jok c f a /\ nl_jok c g b
               ==> nl_jok c (\x. f x - g x) (nl_jsub c a b)`,
  NL_JBIN_TAC nl_jsub NL_TSUB);;

let NL_JMUL = prove
 (`!c f g a b. nl_jok c f a /\ nl_jok c g b
               ==> nl_jok c (\x. f x * g x) (nl_jmul c a b)`,
  NL_JBIN_TAC nl_jmul NL_TMUL);;

let NL_JNEG = prove
 (`!c f a. nl_jok c f a ==> nl_jok c (\x. --(f x)) (nl_jneg c a)`,
  NL_JBIN_TAC nl_jneg NL_TNEG);;

(* ---- unary operations with their own flags --------------------------------- *)

let nl_junary name top =
  new_definition
    (mk_eq (list_mk_comb (mk_var (name,`:cval->cval->cval`),[`c:cval`;`a:cval`]),
       subst [top,`top:cval->cval`]
        `Cexp_pair
           (nl_and (Cexp_fst a) (Cexp_fst ((top:cval->cval) (Cexp_snd a))))
           (nl_jcomplete c (Cexp_snd (top (Cexp_snd a))))`));;

let nl_jinv = nl_junary "nl_jinv" `nl_tinvop`;;
let nl_jsqrt = nl_junary "nl_jsqrt" `nl_tsqrtop`;;
let nl_jatn = nl_junary "nl_jatn" `nl_tatnop`;;

let NL_JUN_TAC def lemma =
  REPEAT GEN_TAC THEN
  REWRITE_TAC[nl_jok; def; cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN
  REPEAT STRIP_TAC THEN MATCH_MP_TAC NL_JCOMPLETE THEN
  MATCH_MP_TAC lemma THEN ASM_SIMP_TAC[];;

let NL_JINV = prove
 (`!c f a. nl_jok c f a ==> nl_jok c (\x. inv (f x)) (nl_jinv c a)`,
  NL_JUN_TAC nl_jinv NL_TINVOP);;

let NL_JSQRT = prove
 (`!c f a. nl_jok c f a ==> nl_jok c (\x. sqrt (f x)) (nl_jsqrt c a)`,
  NL_JUN_TAC nl_jsqrt NL_TSQRTOP);;

let NL_JATN = prove
 (`!c f a. nl_jok c f a ==> nl_jok c (\x. atn (f x)) (nl_jatn c a)`,
  NL_JUN_TAC nl_jatn NL_TATNOP);;

print_endline "NL6_LOADED";;
