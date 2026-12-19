(* ========================================================================== *)
(* nl1: mid-rad fixed-point balls in cval and their soundness.                *)
(*                                                                            *)
(* A ball is  Cexp_pair (Cexp_pair p n) r  and, at real scale s, contains x   *)
(* iff  abs (x * s - (&p - &n)) <= &r.                                        *)
(* ========================================================================== *)

let nl_sc = new_definition `nl_sc = 1099511627776`;;

let NL_SC_POS = prove
 (`0 < nl_sc /\ ~(nl_sc = 0)`,
  REWRITE_TAC[nl_sc] THEN ARITH_TAC);;

let NL_SC_RPOS = prove
 (`&0 < &nl_sc`,
  REWRITE_TAC[REAL_OF_NUM_LT; NL_SC_POS]);;

let nl_bp = new_definition `nl_bp (b:cval) = nl_cvn (Cexp_fst (Cexp_fst b))`;;
let nl_bn = new_definition `nl_bn (b:cval) = nl_cvn (Cexp_snd (Cexp_fst b))`;;
let nl_br = new_definition `nl_br (b:cval) = nl_cvn (Cexp_snd b)`;;
let nl_bm = new_definition `nl_bm (b:cval) = &(nl_bp b) - &(nl_bn b)`;;

let nl_in = new_definition
 `nl_in (s:real) (x:real) (b:cval) <=> abs (x * s - nl_bm b) <= &(nl_br b)`;;

let NL_BALL_PROJ = prove
 (`(!p n r. nl_bp (Cexp_pair (Cexp_pair p n) r) = nl_cvn p) /\
   (!p n r. nl_bn (Cexp_pair (Cexp_pair p n) r) = nl_cvn n) /\
   (!p n r. nl_br (Cexp_pair (Cexp_pair p n) r) = nl_cvn r)`,
  REWRITE_TAC[nl_bp; nl_bn; nl_br; cexp_fst_def; cexp_snd_def]);;

(* ------------------------------------------------------------------------ *)
(* Real lemmas.                                                               *)
(* ------------------------------------------------------------------------ *)

let NL_REAL_MUL_BALL = prove
 (`!x y s a b r1 r2 al be.
     abs (x * s - a) <= r1 /\ abs (y * s - b) <= r2 /\
     abs a <= al /\ abs b <= be
     ==> abs ((x * y) * (s * s) - a * b) <= (al + r1) * (be + r2) - al * be`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN
   `(x * y) * (s * s) - a * b =
    (x * s - a) * (y * s - b) + a * (y * s - b) + b * (x * s - a)`
   SUBST1_TAC THENL [REAL_ARITH_TAC; ALL_TAC] THEN
  MATCH_MP_TAC REAL_LE_TRANS THEN
  EXISTS_TAC
   `abs (x * s - a) * abs (y * s - b) + abs a * abs (y * s - b) +
    abs b * abs (x * s - a)` THEN
  CONJ_TAC THENL
   [REWRITE_TAC[GSYM REAL_ABS_MUL] THEN REAL_ARITH_TAC; ALL_TAC] THEN
  SUBGOAL_THEN
   `(al + r1) * (be + r2) - al * be = r1 * r2 + al * r2 + be * r1`
   SUBST1_TAC THENL [REAL_ARITH_TAC; ALL_TAC] THEN
  REPEAT (MATCH_MP_TAC REAL_LE_ADD2 THEN CONJ_TAC) THEN
  MATCH_MP_TAC REAL_LE_MUL2 THEN ASM_REWRITE_TAC[REAL_ABS_POS]);;

(* Floor division of a natural: &(a DIV k) * &k <= &a < &(a DIV k) * &k + &k *)
let NL_DIV_BOUNDS = prove
 (`!a k. ~(k = 0)
         ==> &(a DIV k) * &k <= &a /\ &a < &(a DIV k) * &k + &k`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN
  REWRITE_TAC[REAL_OF_NUM_MUL; REAL_OF_NUM_ADD; REAL_OF_NUM_LE;
              REAL_OF_NUM_LT] THEN
  MP_TAC (SPECL [`a:num`;`k:num`] DIVISION) THEN ASM_REWRITE_TAC[] THEN
  ABBREV_TAC `q = a DIV k` THEN ABBREV_TAC `m = a MOD k` THEN
  ARITH_TAC);;

print_endline "NL1A_LOADED";;
