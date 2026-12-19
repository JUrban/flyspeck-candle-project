(* memory experiment 2 (destructive): how much heap does ONE monolithic p = 1 input term take?  Needs rn_mono1.ml.
   The term is built and kept; then ballast (24 bytes per cell) is added in 100 MB steps until the runtime gives up.
   Compare the last RNMEM2 line with the 1,800 MB that fit without the term (rn_mem1.ml). *)
let rn_m2 = ref `T`;;
let rn_ballast2 = ref ([] : int list list);;
let rn_mk_ballast2 mb = let rec mk n acc = if n = 0 then acc else mk (n - 1) (n :: acc) in mk (mb * 43690) [];;
print_endline "RNMEM2 build start";;
rn_m2 := rn_mono_tm 1 16 (!rn_mono_hints) tg_arch_p1;;
print_endline "RNMEM2 built";;
for i = 1 to 60 do
  rn_ballast2 := rn_mk_ballast2 100 :: !rn_ballast2;
  print_endline ("RNMEM2 ballast_mb=" ^ string_of_int (i * 100))
done;;
