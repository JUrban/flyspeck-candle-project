open Candle_nl_stock_projection_plan_probe;;
print_endline "MARK legacy-begin";;
let legacy_result = M_verifier.m_p_verify_disj_raw0 6 6 formal_functions precision_tree xx1 zz1;;
print_endline "MARK legacy-end";;
