(* ========================================================================== *)
(* nl1b: ball operations (cval) and their soundness.                          *)
(* ========================================================================== *)

let NL_IN_EXPAND = prove
 (`!s x b. nl_in s x b <=>
           abs (x * s - (&(nl_bp b) - &(nl_bn b))) <= &(nl_br b)`,
  REWRITE_TAC[nl_in; nl_bm]);;

(* Unfold a goal/assumption about nl_in over explicit ball constructors.     *)
let NL_UNFOLD_TAC defs =
  REWRITE_TAC (defs @ [NL_IN_EXPAND]) THEN
  CONV_TAC (TOP_DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[NL_BALL_PROJ] THEN
  REWRITE_TAC[nl_bp; nl_bn; nl_br] THEN
  REWRITE_TAC NL_CVN;;

(* Generalize the six numbers of two balls a, b to plain variables.          *)
let NL_GEN_BALL_TAC (a,ap,an,ar) =
  let a' = mk_var (a,`:cval`) in
  let gen tm v = SPEC_TAC (tm,mk_var (v,`:num`)) in
  gen (mk_comb (`nl_cvn`,mk_comb (`Cexp_fst`,mk_comb (`Cexp_fst`,a')))) ap THEN
  gen (mk_comb (`nl_cvn`,mk_comb (`Cexp_snd`,mk_comb (`Cexp_fst`,a')))) an THEN
  gen (mk_comb (`nl_cvn`,mk_comb (`Cexp_snd`,a'))) ar;;

let NL_POS_TAC tms = MAP_EVERY (fun t -> MP_TAC (SPEC t REAL_POS)) tms;;

(* ---- raw product: scale s * s ------------------------------------------ *)

let nl_bmulraw = new_definition
 `nl_bmulraw (a:cval) (b:cval) =
    let ap = Cexp_fst (Cexp_fst a) in
    let an = Cexp_snd (Cexp_fst a) in
    let bp = Cexp_fst (Cexp_fst b) in
    let bn = Cexp_snd (Cexp_fst b) in
    let pp = Cexp_add (Cexp_mul ap bp) (Cexp_mul an bn) in
    let nn = Cexp_add (Cexp_mul ap bn) (Cexp_mul an bp) in
    Cexp_pair (Cexp_pair pp nn)
      (Cexp_sub
        (Cexp_mul (Cexp_add (Cexp_add ap an) (Cexp_snd a))
                  (Cexp_add (Cexp_add bp bn) (Cexp_snd b)))
        (Cexp_add pp nn))`;;

let NL_BMULRAW = prove
 (`!s x y a b.
     nl_in s x a /\ nl_in s y b ==> nl_in (s * s) (x * y) (nl_bmulraw a b)`,
  REPEAT GEN_TAC THEN NL_UNFOLD_TAC [nl_bmulraw] THEN
  NL_GEN_BALL_TAC ("a","ap","an","ar") THEN
  NL_GEN_BALL_TAC ("b","bp","bn","br") THEN
  REPEAT GEN_TAC THEN STRIP_TAC THEN
  SUBGOAL_THEN
   `((ap:num) * bp + an * bn) + (ap * bn + an * bp) <=
    ((ap + an) + ar) * ((bp + bn) + br)`
   (fun th -> REWRITE_TAC[GSYM (MATCH_MP REAL_OF_NUM_SUB th)]) THENL
   [REWRITE_TAC[LEFT_ADD_DISTRIB; RIGHT_ADD_DISTRIB] THEN ARITH_TAC;
    ALL_TAC] THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_ADD; GSYM REAL_OF_NUM_MUL] THEN
  MP_TAC (SPECL [`x:real`;`y:real`;`s:real`;`&ap - &an`;`&bp - &bn`;
                 `&ar`;`&br`;`&ap + &an`;`&bp + &bn`] NL_REAL_MUL_BALL) THEN
  ASM_REWRITE_TAC[] THEN ANTS_TAC THENL
   [NL_POS_TAC [`ap:num`;`an:num`;`bp:num`;`bn:num`] THEN REAL_ARITH_TAC;
    MATCH_MP_TAC (REAL_ARITH
      `a = a' /\ b = b' ==> abs (z - a) <= b ==> abs (z - a') <= b'`) THEN
    CONJ_TAC THEN REAL_ARITH_TAC]);;

(* ---- addition, negation, subtraction (any common scale) ---------------- *)

let nl_badd = new_definition
 `nl_badd (a:cval) (b:cval) =
    Cexp_pair
      (Cexp_pair (Cexp_add (Cexp_fst (Cexp_fst a)) (Cexp_fst (Cexp_fst b)))
                 (Cexp_add (Cexp_snd (Cexp_fst a)) (Cexp_snd (Cexp_fst b))))
      (Cexp_add (Cexp_snd a) (Cexp_snd b))`;;

let NL_BADD = prove
 (`!s x y a b. nl_in s x a /\ nl_in s y b ==> nl_in s (x + y) (nl_badd a b)`,
  REPEAT GEN_TAC THEN NL_UNFOLD_TAC [nl_badd] THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN REAL_ARITH_TAC);;

let nl_bneg = new_definition
 `nl_bneg (a:cval) =
    Cexp_pair (Cexp_pair (Cexp_snd (Cexp_fst a)) (Cexp_fst (Cexp_fst a)))
              (Cexp_snd a)`;;

let NL_BNEG = prove
 (`!s x a. nl_in s x a ==> nl_in s (--x) (nl_bneg a)`,
  REPEAT GEN_TAC THEN NL_UNFOLD_TAC [nl_bneg] THEN REAL_ARITH_TAC);;

let nl_bsub = new_definition
 `nl_bsub (a:cval) (b:cval) =
    Cexp_pair
      (Cexp_pair (Cexp_add (Cexp_fst (Cexp_fst a)) (Cexp_snd (Cexp_fst b)))
                 (Cexp_add (Cexp_snd (Cexp_fst a)) (Cexp_fst (Cexp_fst b))))
      (Cexp_add (Cexp_snd a) (Cexp_snd b))`;;

let NL_BSUB = prove
 (`!s x y a b. nl_in s x a /\ nl_in s y b ==> nl_in s (x - y) (nl_bsub a b)`,
  REPEAT GEN_TAC THEN NL_UNFOLD_TAC [nl_bsub] THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_ADD] THEN REAL_ARITH_TAC);;

(* ---- rounding from scale s * sc to scale s ------------------------------ *)

let nl_bround = new_definition
 `nl_bround (a:cval) =
    Cexp_pair
      (Cexp_pair
        (Cexp_div (Cexp_sub (Cexp_fst (Cexp_fst a)) (Cexp_snd (Cexp_fst a)))
                  (Cexp_num nl_sc))
        (Cexp_div (Cexp_sub (Cexp_snd (Cexp_fst a)) (Cexp_fst (Cexp_fst a)))
                  (Cexp_num nl_sc)))
      (Cexp_add (Cexp_div (Cexp_snd a) (Cexp_num nl_sc)) (Cexp_num 2))`;;

let NL_ABS_SCALE = prove
 (`!a b k:real. &0 < k /\ abs (a * k) <= b * k ==> abs a <= b`,
  REPEAT GEN_TAC THEN REWRITE_TAC[REAL_ABS_MUL] THEN STRIP_TAC THEN
  SUBGOAL_THEN `abs k = k` ASSUME_TAC THENL
   [ASM_REAL_ARITH_TAC; ALL_TAC] THEN
  FIRST_X_ASSUM (fun th -> RULE_ASSUM_TAC (REWRITE_RULE[th])) THEN
  ASM_MESON_TAC[REAL_LE_RMUL_EQ]);;

let NL_ROUND_LEMMA = prove
 (`!p n r k z:real.
     ~(k = 0) /\ abs (z * &k - (&p - &n)) <= &r
     ==> abs (z - (&((p - n) DIV k) - &((n - p) DIV k))) <= &(r DIV k + 2)`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN `&0 < &k` ASSUME_TAC THENL
   [REWRITE_TAC[REAL_OF_NUM_LT] THEN ASM_ARITH_TAC; ALL_TAC] THEN
  MATCH_MP_TAC NL_ABS_SCALE THEN
  EXISTS_TAC `&k` THEN ASM_REWRITE_TAC[] THEN
  REWRITE_TAC[GSYM REAL_OF_NUM_ADD; REAL_SUB_RDISTRIB; REAL_ADD_RDISTRIB] THEN
  MP_TAC (SPECL [`r:num`;`k:num`] NL_DIV_BOUNDS) THEN
  MP_TAC (SPECL [`p - n:num`;`k:num`] NL_DIV_BOUNDS) THEN
  MP_TAC (SPECL [`n - p:num`;`k:num`] NL_DIV_BOUNDS) THEN
  ASM_REWRITE_TAC[] THEN
  DISJ_CASES_TAC (SPECL [`n:num`;`p:num`] LE_CASES) THENL
   [SUBGOAL_THEN `n - p = 0` SUBST1_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
    FIRST_ASSUM (fun th ->
      REWRITE_TAC[GSYM (MATCH_MP REAL_OF_NUM_SUB th)]) THEN
    REWRITE_TAC[NL_DIV_ZERO] THEN
    UNDISCH_TAC `abs (z * &k - (&p - &n)) <= &r` THEN
    UNDISCH_TAC `&0 < &k` THEN REAL_ARITH_TAC;
    SUBGOAL_THEN `p - n = 0` SUBST1_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
    FIRST_ASSUM (fun th ->
      REWRITE_TAC[GSYM (MATCH_MP REAL_OF_NUM_SUB th)]) THEN
    REWRITE_TAC[NL_DIV_ZERO] THEN
    UNDISCH_TAC `abs (z * &k - (&p - &n)) <= &r` THEN
    UNDISCH_TAC `&0 < &k` THEN REAL_ARITH_TAC]);;

let NL_BROUND = prove
 (`!s x a. nl_in (s * &nl_sc) x a ==> nl_in s x (nl_bround a)`,
  REPEAT GEN_TAC THEN NL_UNFOLD_TAC [nl_bround] THEN
  REWRITE_TAC[REAL_MUL_ASSOC] THEN DISCH_TAC THEN
  MATCH_MP_TAC NL_ROUND_LEMMA THEN ASM_REWRITE_TAC[NL_SC_POS]);;

let nl_bmul = new_definition
 `nl_bmul (a:cval) (b:cval) = nl_bround (nl_bmulraw a b)`;;

let NL_BMUL = prove
 (`!x y a b. nl_in (&nl_sc) x a /\ nl_in (&nl_sc) y b
             ==> nl_in (&nl_sc) (x * y) (nl_bmul a b)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[nl_bmul] THEN
  MATCH_MP_TAC NL_BROUND THEN MATCH_MP_TAC NL_BMULRAW THEN
  ASM_REWRITE_TAC[]);;


(* ---- normalization of the mid pair (keeps the denoted set) ---------------- *)

let nl_bnorm = new_definition
 `nl_bnorm (a:cval) =
    Cexp_pair
      (Cexp_pair (Cexp_sub (Cexp_fst (Cexp_fst a)) (Cexp_snd (Cexp_fst a)))
                 (Cexp_sub (Cexp_snd (Cexp_fst a)) (Cexp_fst (Cexp_fst a))))
      (Cexp_snd a)`;;

let NL_SUB_SUB = prove
 (`!p n:num. &(p - n) - &(n - p) = &p - &n`,
  REPEAT GEN_TAC THEN
  DISJ_CASES_TAC (SPECL [`n:num`;`p:num`] LE_CASES) THENL
   [SUBGOAL_THEN `n - p = 0` SUBST1_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
    ASM_SIMP_TAC[GSYM REAL_OF_NUM_SUB] THEN REAL_ARITH_TAC;
    SUBGOAL_THEN `p - n = 0` SUBST1_TAC THENL [ASM_ARITH_TAC; ALL_TAC] THEN
    ASM_SIMP_TAC[GSYM REAL_OF_NUM_SUB] THEN REAL_ARITH_TAC]);;

let NL_BNORM = prove
 (`!s x a. nl_in s x a ==> nl_in s x (nl_bnorm a)`,
  REPEAT GEN_TAC THEN NL_UNFOLD_TAC [nl_bnorm] THEN
  REWRITE_TAC[NL_SUB_SUB]);;

let nl_baddn = new_definition
 `nl_baddn (a:cval) (b:cval) = nl_bnorm (nl_badd a b)`;;

let nl_bsubn = new_definition
 `nl_bsubn (a:cval) (b:cval) = nl_bnorm (nl_bsub a b)`;;

let NL_BADDN = prove
 (`!s x y a b. nl_in s x a /\ nl_in s y b ==> nl_in s (x + y) (nl_baddn a b)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[nl_baddn] THEN
  MATCH_MP_TAC NL_BNORM THEN MATCH_MP_TAC NL_BADD THEN ASM_REWRITE_TAC[]);;

let NL_BSUBN = prove
 (`!s x y a b. nl_in s x a /\ nl_in s y b ==> nl_in s (x - y) (nl_bsubn a b)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[nl_bsubn] THEN
  MATCH_MP_TAC NL_BNORM THEN MATCH_MP_TAC NL_BSUB THEN ASM_REWRITE_TAC[]);;

print_endline "NL1B_LOADED";;
