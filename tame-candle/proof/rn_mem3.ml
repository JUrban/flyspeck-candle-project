(* memory experiment 3 (destructive): the session holds the theorem of one monolithic p = 1 call (rn_mono_th: input
   term + result term, after  rn_mono 16  of rn_mono1.ml in a fresh session); ballast until the runtime gives up. *)
let rn_ballast3 = ref ([] : int list list);;
let rn_mk_ballast3 mb = let rec mk n acc = if n = 0 then acc else mk (n - 1) (n :: acc) in mk (mb * 43690) [];;
print_endline ("RNMEM3 start, theorem comb nodes " ^ string_of_int (rn_size (concl (!rn_mono_th))));;
for i = 1 to 60 do
  rn_ballast3 := rn_mk_ballast3 100 :: !rn_ballast3;
  print_endline ("RNMEM3 ballast_mb=" ^ string_of_int (i * 100))
done;;
