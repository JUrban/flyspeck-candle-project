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
print_endline ("T11 conv " ^ string_of_thm (NL_FLOAT_RAT_CONV t10_lo));;
let t11_b = nl_ball_of_interval (nl_const_interval 10 `&0`);;
print_endline ("T11 ball " ^ string_of_thm (snd t11_b));;
print_endline ("T11 six " ^ string_of_thm (snd (nl_ball_of_interval (nl_const_interval 10 `-- #6.0`))));;
