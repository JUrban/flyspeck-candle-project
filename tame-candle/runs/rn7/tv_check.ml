rn7_state ();;
print_endline ("TVCHECK okany=" ^ (if !rn7_okany then "1" else "0") ^ " halving=" ^ (if !rn7_halving then "1" else "0") ^ " limit=" ^ string_of_int (!rn7_limit) ^ " axioms=" ^ string_of_int (length (axioms())));;
