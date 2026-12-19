let NL_BMATX = prove
 (`!x b. nl_true (Cexp_fst (nl_bmatx b)) /\ nl_in (&nl_sc) x b
         ==> -- &1 / &5 <= x /\
             nl_in (&nl_sc) (matan x) (Cexp_fst (Cexp_snd (nl_bmatx b))) /\
             nl_in (&nl_sc) (dmatan x) (Cexp_snd (Cexp_snd (nl_bmatx b)))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bmatx; NL_IF] THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN (fun th ->
    MP_TAC (try MATCH_MP NL_BMAT0 th with Failure _ -> MATCH_MP NL_BMAT th)) THEN
  STRIP_TAC THEN ASM_REWRITE_TAC[] THEN ASM_REAL_ARITH_TAC);;

let NL_DDMATAN_IN2 = prove
 (mk_forall (`x:real`,
    mk_imp (`-- &1 / &5 <= x`,
      list_mk_comb (`nl_in`,[`&nl_sc`;`ddmatan x`;nl_r65_ball]))),
  GEN_TAC THEN DISCH_TAC THEN
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM; nl_sc;
              Matan.ddmatan] THEN
  MP_TAC (SPEC `x:real` Matan.matan_d2_bound) THEN
  ANTS_TAC THENL
   [REWRITE_TAC[DECIMAL] THEN ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  REWRITE_TAC[DECIMAL] THEN REAL_ARITH_TAC);;

(* the cell range of the argument stays above -1 *)
let nl_bgtm1 = new_definition
 `nl_bgtm1 (b:cval) =
    Cexp_less (Cexp_add (Cexp_snd (Cexp_fst b)) (Cexp_snd b))
              (Cexp_add (Cexp_fst (Cexp_fst b)) (Cexp_num nl_sc))`;;

let NL_BGTM1 = prove
 (`!b. nl_true (nl_bgtm1 b) ==> interval_gt (-- &1) (nl_iv b)`,
  GEN_TAC THEN REWRITE_TAC[nl_bgtm1] THEN
  DISCH_THEN (MP_TAC o MATCH_MP NL_TRUE_LESS) THEN
  REWRITE_TAC NL_CVN THEN REWRITE_TAC[GSYM nl_bp; GSYM nl_bn; GSYM nl_br] THEN
  REWRITE_TAC[nl_iv; nl_bm; Interval_arith.interval_gt;
              GSYM REAL_OF_NUM_LT; GSYM REAL_OF_NUM_ADD] THEN
  SIMP_TAC[REAL_LT_RDIV_EQ; NL_SC_RPOS] THEN REAL_ARITH_TAC);;

(* ---- the Taylor operation ----------------------------------------------------------------- *)

let nl_tmatop = new_definition
 (subst [nl_va,`va:cval`; nl_dv,`dv:cval`; nl_r65_ball,`r65:cval`]
 `nl_tmatop (a:cval) =
    let m1 = nl_bmatx va in
    let m2 = nl_bmatx dv in
    Cexp_pair
      (nl_and (nl_bgtm1 dv) (nl_and (Cexp_fst m1) (Cexp_fst m2)))
      (nl_tcomp (Cexp_fst (Cexp_snd m1)) (Cexp_snd (Cexp_snd m1))
                (Cexp_snd (Cexp_snd m2)) r65 a)`);;

let NL_TMATOP = prove
 (`!c f a. nl_binv c f a /\ nl_true (Cexp_fst (nl_tmatop a))
           ==> nl_tinv c (\x. matan (f x)) (Cexp_snd (nl_tmatop a))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_tmatop] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  FIRST_ASSUM (fun th ->
    if nl_is_binv th then STRIP_ASSUME_TAC (NL_NORM_RULE th) else NO_TAC) THEN
  MP_TAC (ISPECL
      [`c:cval`; `f:real^6->real`; `a:cval`;
       subst [nl_va,`va:cval`] `Cexp_fst (Cexp_snd (nl_bmatx va))`;
       subst [nl_va,`va:cval`] `Cexp_snd (Cexp_snd (nl_bmatx va))`;
       subst [nl_dv,`dv:cval`] `Cexp_snd (Cexp_snd (nl_bmatx dv))`;
       nl_r65_ball;
       `matan ((f:real^6->real) (nl_ctr c))`;
       `dmatan ((f:real^6->real) (nl_ctr c))`;
       `dmatan`; `ddmatan`] NL_TCOMP) THEN
  ANTS_TAC THENL
   [ASM_REWRITE_TAC[] THEN
    MP_TAC (ISPECL [`(f:real^6->real) (nl_ctr c)`; nl_va] NL_BMATX) THEN
    ASM_REWRITE_TAC[] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN NL_SPEC_X_TAC THEN
    MP_TAC (ISPECL [`(f:real^6->real) x`; nl_dv] NL_BMATX) THEN
    ASM_REWRITE_TAC[] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC NL_DDMATAN_IN2 THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  STRIP_TAC THEN REWRITE_TAC[nl_tinv] THEN MATCH_MP_TAC NL_MK_MATAN THEN
  EXISTS_TAC (mk_comb (`nl_iv`,nl_dv)) THEN
  ASM_REWRITE_TAC[NL_CELL_DOMAIN; NL_IV] THEN
  MATCH_MP_TAC NL_BGTM1 THEN ASM_REWRITE_TAC[]);;

(* ---- the jet operation ------------------------------------------------------------------------ *)

let nl_kmat = nl_kunary "nl_kmat" `nl_tmatop`;;

let NL_KMAT = prove
 (`!c f a. nl_kok c f a ==> nl_kok c (\x. matan (f x)) (nl_kmat c a)`,
  NL_KUN_TAC nl_kmat NL_TMATOP);;

print_endline "V3B_LOADED";;
