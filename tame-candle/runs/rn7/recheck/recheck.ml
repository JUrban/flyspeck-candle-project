(let rc_sp = splitlist dest_imp (concl (!rn7_link)) in
 let rc_ants = fst rc_sp and rc_goal = snd rc_sp in
 let rc_islink = length (!rn7_segs) > 0 in
 let rc_goal_str =
   (let h = fst (strip_comb rc_goal) in
    if is_const h && fst (dest_const h) = "covered" then string_of_term rc_goal
    else "E<hash=" ^ string_of_int (rn7_hash (rand rc_goal)) ^ ">") in
 (print_endline ("RN7RECHECKLINK held_by=" ^ (if !rn7_part_name = "" then "seed" else !rn7_part_name) ^
    " unfinished=" ^ (if rc_islink then "1" else "0") ^
    " parts=" ^ string_of_int (length rc_ants) ^ " hyps=" ^ string_of_int (length (hyp (!rn7_link))) ^
    " axioms=" ^ string_of_int (length (axioms())) ^
    " goal_is_own_part=" ^ (if rc_islink && not (!rn7_part_name = "") then (if aconv rc_goal (!rn7_part_goal) then "1" else "0") else "-") ^
    " hashes=" ^ itlist (fun a s -> string_of_int (rn7_hash (rand a)) ^ (if s = "" then "" else "," ^ s)) rc_ants "" ^
    " goal=" ^ rc_goal_str);
  (if not rc_islink && not (!rn7_part_name = "") then
     (let th = !rn7_part_result in
      print_endline ("RN7RECHECK name=" ^ !rn7_part_name ^ " j=" ^ string_of_int (!rn7_part_j) ^
        " of=" ^ string_of_int (length rc_ants) ^ " hyps=" ^ string_of_int (length (hyp th)) ^
        " is_antecedent=" ^ (if aconv (concl th) (el (!rn7_part_j - 1) rc_ants) then "1" else "0") ^
        " hash=" ^ string_of_int (rn7_hash (rand (concl th))) ^
        " pops=" ^ rn7_numstr (!rn7_cnt) ^ " hpos=" ^ string_of_int (!rn7_hpos)))
   else print_endline "RN7RECHECK none (not a finished part session)")));;
