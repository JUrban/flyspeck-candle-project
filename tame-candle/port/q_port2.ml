print_endline ("KSQ default type of x + 1: " ^ string_of_type (type_of `x + 1`));;
print_endline ("KSQ type of [1;2]: " ^ string_of_type (type_of `[1;2]`));;
print_endline ("KSQ raw 14: " ^ String.concat " " (ks_tm_enc (Arith_num.mk_small_numeral_array 14) []));;
print_endline ("KSQ raw 16: " ^ String.concat " " (ks_tm_enc (Arith_num.mk_small_numeral_array 16) []));;
let _ = Arith_num.NUM_TO_NUMERAL_CONV;;
let _ = Arith_num.NUMERAL_TO_NUM_CONV;;
print_endline ("KSQ conv 14: " ^ string_of_thm (Arith_num.NUM_TO_NUMERAL_CONV (Arith_num.mk_small_numeral_array 14)));;
print_endline "KSQ end";;
