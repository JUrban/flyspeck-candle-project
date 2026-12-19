(* ========================================================================== *)
(* v3a: matan of a jet with a positive argument.                              *)
(*   matan x   = atn (sqrt x) * inv (sqrt x)                       (0 < x)    *)
(*   dmatan x  = inv (2 x (x + 1)) - atn (sqrt x) * inv (2 x sqrt x)          *)
(*   |ddmatan x| <= 0.65                                    (library bound)   *)
(* Used by v3b for balls that are not inside (-1/8, 1/8).                      *)
(* ========================================================================== *)

let NL_MK_MATAN = NL_UNCURRY (INST_TYPE [`:6`,`:N`] Nl_templates.NL_MK_MATAN);;

let NL_MATAN_POS = prove
 (`!x. &0 < x ==> matan x = atn (sqrt x) * inv (sqrt x)`,
  GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[Matan.matan; real_div] THEN
  ASM_SIMP_TAC[REAL_LT_IMP_NZ; real_gt]);;

let NL_DMATAN_POS = prove
 (`!x. &0 < x
       ==> dmatan x =
           inv (&2 * (x * (x + &1))) - atn (sqrt x) * inv (&2 * (x * sqrt x))`,
  GEN_TAC THEN DISCH_TAC THEN REWRITE_TAC[Matan.dmatan] THEN
  ASM_SIMP_TAC[Matan.matan_real_derivative_gt0; real_div]);;

let nl_r65_ball =
  `Cexp_pair (Cexp_pair (Cexp_num 0) (Cexp_num 0)) (Cexp_num 714682558055)`;;

let NL_DDMATAN_IN = prove
 (mk_forall (`x:real`,
    mk_imp (`&0 < x`,
      list_mk_comb (`nl_in`,[`&nl_sc`;`ddmatan x`;nl_r65_ball]))),
  GEN_TAC THEN DISCH_TAC THEN
  REWRITE_TAC[NL_IN_EXPAND; NL_BALL_PROJ; NL_CVN_NUM; nl_sc;
              Matan.ddmatan] THEN
  MP_TAC (SPEC `x:real` Matan.matan_d2_bound) THEN
  ANTS_TAC THENL
   [REWRITE_TAC[DECIMAL] THEN ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  REWRITE_TAC[DECIMAL] THEN REAL_ARITH_TAC);;

let NL_POS_GT = prove
 (`!i. interval_pos i ==> interval_gt (-- &1) i`,
  REWRITE_TAC[FORALL_PAIR_THM; Interval_arith.interval_pos;
              Interval_arith.interval_gt] THEN
  REAL_ARITH_TAC);;

let NL_IN_POS = prove
 (`!x b. nl_true (nl_bpos b) /\ nl_in (&nl_sc) x b ==> &0 < x`,
  REPEAT GEN_TAC THEN
  DISCH_THEN (CONJUNCTS_THEN2 (MP_TAC o MATCH_MP NL_BPOS) MP_TAC) THEN
  REWRITE_TAC[GSYM NL_IV] THEN
  SPEC_TAC (`nl_iv b`,`i:real#real`) THEN
  REWRITE_TAC[FORALL_PAIR_THM; Interval_arith.interval_pos;
              Interval_arith.interval_arith] THEN
  REAL_ARITH_TAC);;

(* ---- matan and its derivative on a positive ball ------------------------------ *)

let nl_bmat = new_definition
 (subst [nl_one_ball,`onb:cval`]
 `nl_bmat (b:cval) =
    let s = nl_bsqrt b in
    let t = nl_batn (Cexp_snd s) in
    let q = nl_brecip (Cexp_snd s) in
    let e = nl_brecip (nl_bdouble (nl_bmul b (nl_badd b onb))) in
    let h = nl_brecip (nl_bdouble (nl_bmul b (Cexp_snd s))) in
    Cexp_pair
      (nl_and (Cexp_fst s) (nl_and (Cexp_fst t) (nl_and (Cexp_fst q)
        (nl_and (Cexp_fst e) (nl_and (Cexp_fst h) (nl_bpos b))))))
      (Cexp_pair (nl_bmul (Cexp_snd t) (Cexp_snd q))
                 (nl_bsubn (Cexp_snd e)
                           (nl_bmul (Cexp_snd t) (Cexp_snd h))))`);;

let NL_BMAT = prove
 (`!x b. nl_true (Cexp_fst (nl_bmat b)) /\ nl_in (&nl_sc) x b
         ==> &0 < x /\
             nl_in (&nl_sc) (matan x) (Cexp_fst (Cexp_snd (nl_bmat b))) /\
             nl_in (&nl_sc) (dmatan x) (Cexp_snd (Cexp_snd (nl_bmat b)))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_bmat] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def; NL_TRUE_AND] THEN STRIP_TAC THEN
  SUBGOAL_THEN `&0 < x` ASSUME_TAC THENL
   [MATCH_MP_TAC NL_IN_POS THEN EXISTS_TAC `b:cval` THEN ASM_REWRITE_TAC[];
    ALL_TAC] THEN
  ASM_SIMP_TAC[NL_MATAN_POS; NL_DMATAN_POS] THEN
  CONJ_TAC THEN NL_IN4_TAC);;

print_endline "V3A_LOADED";;
