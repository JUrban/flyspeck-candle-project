(* rn7_hstr.ml: hints of a chunk as ONE STRING (an ML list literal costs the REPL about 17 ms per hint: measured on
   the p = 1 run, 16% of its time; a string literal costs nothing).  Load after rn7_fast.ml (and rn_frontier.ml for
   rn_dig).  Safe for a session that holds a run: only new functions.
     hint (k,[a;b;..])  ->  decimal k  ":"  one character per number (0-9 a-z A-Z = 0..61)  ";"
     rn7_step_s d "844:2301;0:;7:0;"  =  rn7_step d [(844,[2;3;0;1]); (0,[]); (7,[0])] *)
let rn7_dec10 = zip (explode "0123456789") (0 -- 9);;
let rec rn7_ph_num cs acc =
  match cs with
  | [] -> failwith "rn7_ph_num"
  | c :: t -> if c = ":" then (acc, t) else rn7_ph_num t (10 * acc + assoc c rn7_dec10);;
let rec rn7_ph_list cs acc =
  match cs with
  | [] -> failwith "rn7_ph_list"
  | c :: t -> if c = ";" then (rev acc, t) else rn7_ph_list t (rn_dig c :: acc);;
let rec rn7_ph_all cs acc =
  match cs with
  | [] -> rev acc
  | _ -> let (k, t1) = rn7_ph_num cs 0 in let (l, t2) = rn7_ph_list t1 [] in rn7_ph_all t2 ((k, l) :: acc);;
let rn7_parse_hints s = rn7_ph_all (explode s) [];;
let rn7_step_s d s = rn7_step d (rn7_parse_hints s);;
(if rn7_parse_hints "844:2301;0:;7:0;1252:dcbaZ;" = [(844,[2;3;0;1]); (0,[]); (7,[0]); (1252,[13;12;11;10;61])] &&
    rn7_parse_hints "" = []
 then print_endline "RN7HSTR ok" else print_endline "RN7HSTR TEST FAILED");;
print_endline "RN7_HSTR_LOADED";;
