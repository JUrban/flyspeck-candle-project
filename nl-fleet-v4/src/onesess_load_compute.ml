loads "/project/flyspeck-candle-nlwork/root1/candle/compute.ml";;
print_endline ("QCOMPUTE axioms=" ^ string_of_int (length (axioms())) ^ " Cexp_mul=" ^ (try (let _ = get_const_type "Cexp_mul" in "yes") with _ -> "no"));;
