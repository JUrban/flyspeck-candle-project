(* ========================================================================== *)
(* nlrec1: per-record glue, part 1: constants, programs and their theorems.   *)
(* ========================================================================== *)

(* ---- legacy float -> rational numeral -------------------------------------- *)

let nl_is_raw_digits tm =
  let rec ok t =
    (is_const t && fst (dest_const t) = "_0") ||
    (is_comb t && is_const (rator t) &&
     (let name = fst (dest_const (rator t)) in
      String.length name >= 2 && String.sub name 0 1 = "D") &&
     ok (rand t)) in
  is_comb tm && ok tm;;

let NL_RAW_DIGITS_CONV tm =
  if not (nl_is_raw_digits tm) then failwith "NL_RAW_DIGITS_CONV" else
  let wrapped = INST [tm,`n:num`] Arith_num.NUM_THM in
  TRANS (SYM wrapped) (Arith_nat.NUM_TO_NUMERAL_CONV (lhand (concl wrapped)));;

(* the zero mantissa is the bare constant _0 (no digit to convert):
   _0 * x  becomes  0 * x                                                    *)
let NL_ZERO_EQ = SYM (SPEC `_0` NUMERAL);;

let NL_NUM_ZERO_CONV tm =
  if is_comb tm && is_comb (rator tm) && is_const (rator (rator tm)) &&
     fst (dest_const (rator (rator tm))) = "*" &&
     is_const (rand (rator tm)) && fst (dest_const (rand (rator tm))) = "_0"
  then LAND_CONV (K NL_ZERO_EQ) tm
  else failwith "NL_NUM_ZERO_CONV";;

let NL_FLOAT_RAT_CONV =
  REWRITE_CONV[Float_theory.float; Num_exp_theory.num_exp;
               Float_theory.min_exp_def] THENC
  ONCE_DEPTH_CONV NL_RAW_DIGITS_CONV THENC
  ONCE_DEPTH_CONV NL_NUM_ZERO_CONV THENC
  NUM_REDUCE_CONV THENC REAL_RAT_REDUCE_CONV;;

(* ---- ball of a closed real term from a legacy interval theorem ------------- *)

let NL_BALL_OF_BOUNDS = prove
 (`!k lo hi p n r.
     lo <= k /\ k <= hi /\
     (&p - &n) - &r <= lo * &nl_sc /\ hi * &nl_sc <= (&p - &n) + &r
     ==> abs (k * &nl_sc - (&p - &n)) <= &r`,
  REPEAT STRIP_TAC THEN
  SUBGOAL_THEN `lo * &nl_sc <= k * &nl_sc /\ k * &nl_sc <= hi * &nl_sc`
   MP_TAC THENL
   [CONJ_TAC THEN MATCH_MP_TAC REAL_LE_RMUL THEN ASM_REWRITE_TAC[REAL_POS];
    ASM_REAL_ARITH_TAC]);;

let nl_num_tm n = mk_numeral n;;

(* thm:  |- interval_arith k (lo_float,hi_float)
   returns (p,n,r) and  |- abs (k * &nl_sc - (&p - &n)) <= &r                *)
let nl_ball_of_interval th =
  let k = lhand (concl th) in
  let lo_f,hi_f = dest_pair (rand (concl th)) in
  let lo_eq = NL_FLOAT_RAT_CONV lo_f and hi_eq = NL_FLOAT_RAT_CONV hi_f in
  let lo_r = rand (concl lo_eq) and hi_r = rand (concl hi_eq) in
  let bounds = CONJ_PAIR (REWRITE_RULE[Interval_arith.interval_arith] th) in
  let lo_th = CONV_RULE (LAND_CONV (K lo_eq)) (fst bounds) and
      hi_th = CONV_RULE (RAND_CONV (K hi_eq)) (snd bounds) in
  let p,n,r = nl_pnr_of_bounds (rat_of_term lo_r) (rat_of_term hi_r) in
  let inst = SPECL [k;lo_r;hi_r;nl_num_tm p;nl_num_tm n;nl_num_tm r]
               NL_BALL_OF_BOUNDS in
  let side tm =
    EQT_ELIM ((REWRITE_CONV[nl_sc] THENC REAL_RAT_REDUCE_CONV) tm) in
  let ante = lhand (concl inst) in
  let conjs = conjuncts ante in
  let side1 = side (List.nth conjs 2) and side2 = side (List.nth conjs 3) in
  (p,n,r),MP inst (CONJ lo_th (CONJ hi_th (CONJ side1 side2)));;

let nl_const_ball_cache = ref ([] : (term * ((num * num * num) * thm)) list);;

let nl_const_ball pp tm =
  let rec find = function
    | [] -> None
    | (key,value) :: tail -> if aconv key tm then Some value else find tail in
  match find !nl_const_ball_cache with
  | Some value -> value
  | None ->
      let value = nl_ball_of_interval (nl_const_interval pp tm) in
      nl_const_ball_cache := (tm,value) :: !nl_const_ball_cache;
      value;;

print_endline "NLREC1_LOADED";;
