(* ========================================================================== *)
(* nl5b: reciprocal of a ball (flagged).                                      *)
(* ========================================================================== *)

let nl_binvpos = new_definition
 `nl_binvpos (l:cval) (h:cval) =
    let a = Cexp_div (Cexp_mul (Cexp_num nl_sc) (Cexp_num nl_sc)) h in
    let b = Cexp_add (Cexp_div (Cexp_mul (Cexp_num nl_sc) (Cexp_num nl_sc)) l)
                     (Cexp_num 1) in
    let m = Cexp_div (Cexp_add a b) (Cexp_num 2) in
    Cexp_pair m (Cexp_sub b m)`;;

let NL_MIDRAD = prove
 (`!a b y:real m. &a <= y /\ y <= &b /\ m = (a + b) DIV 2
     ==> abs (y - &m) <= &(b - m)`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN `a <= b:num` ASSUME_TAC THENL
   [REWRITE_TAC[GSYM REAL_OF_NUM_LE] THEN ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  SUBGOAL_THEN `2 * m <= a + b /\ m <= b:num` STRIP_ASSUME_TAC THENL
   [ASM_REWRITE_TAC[] THEN ASM_ARITH_TAC; ALL_TAC] THEN
  FIRST_ASSUM (fun th -> REWRITE_TAC[GSYM (MATCH_MP REAL_OF_NUM_SUB th)]) THEN
  FIRST_X_ASSUM (MP_TAC o REWRITE_RULE[GSYM REAL_OF_NUM_LE]) THEN
  FIRST_X_ASSUM (MP_TAC o REWRITE_RULE[GSYM REAL_OF_NUM_LE;
     GSYM REAL_OF_NUM_ADD; GSYM REAL_OF_NUM_MUL]) THEN
  UNDISCH_TAC `&a <= y:real` THEN UNDISCH_TAC `y <= &b:real` THEN
  REAL_ARITH_TAC);;

let NL_BINVPOS = prove
 (`!l h X:real.
     &0 < &(nl_cvn l) /\ &(nl_cvn l) <= X /\ X <= &(nl_cvn h)
     ==> abs (inv (X / &nl_sc) * &nl_sc -
              &(nl_cvn (Cexp_fst (nl_binvpos l h))))
         <= &(nl_cvn (Cexp_snd (nl_binvpos l h)))`,
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_binvpos] THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[cexp_fst_def; cexp_snd_def] THEN REWRITE_TAC NL_CVN THEN
  SPEC_TAC (`nl_cvn l`,`ll:num`) THEN SPEC_TAC (`nl_cvn h`,`hh:num`) THEN
  REPEAT GEN_TAC THEN STRIP_TAC THEN
  MATCH_MP_TAC NL_MIDRAD THEN
  EXISTS_TAC `(nl_sc * nl_sc) DIV hh` THEN REWRITE_TAC[] THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN
  MATCH_MP_TAC (REAL_ARITH `a <= y /\ y <= b ==> a <= y /\ y <= b`) THEN
  MATCH_MP_TAC NL_INV_RANGE THEN
  MAP_EVERY EXISTS_TAC [`&ll`;`&hh`] THEN
  ASM_REWRITE_TAC[NL_SC_RPOS; REAL_POS] THEN
  SUBGOAL_THEN `~(ll = 0) /\ ~(hh = 0)` STRIP_ASSUME_TAC THENL
   [REWRITE_TAC[GSYM REAL_OF_NUM_EQ] THEN ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  MP_TAC (SPECL [`nl_sc * nl_sc`;`hh:num`] NL_DIV_BOUNDS) THEN
  MP_TAC (SPECL [`nl_sc * nl_sc`;`ll:num`] NL_DIV_BOUNDS) THEN
  ASM_REWRITE_TAC[GSYM REAL_OF_NUM_MUL] THEN
  REWRITE_TAC[REAL_ADD_RDISTRIB] THEN
  MP_TAC (SPEC `(nl_sc * nl_sc) DIV ll` REAL_POS) THEN
  REAL_ARITH_TAC);;

print_endline "NL5B_LOADED";;
