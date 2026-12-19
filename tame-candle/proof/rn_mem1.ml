(* memory experiment (destructive: ends with the death of the session).  Ballast = ML int lists, 24 bytes per cell.
   A fixed workload (p = 0, first 4,096 pops from the seed) is timed at growing ballast; then ballast is added in
   100 MB steps until the runtime gives up.  Read the timestamps of the RNMEM lines in the session log. *)
let rn_ballast = ref ([] : int list list);;
let rn_mk_ballast mb = let rec mk n acc = if n = 0 then acc else mk (n - 1) (n :: acc) in mk (mb * 43690) [];;
let rn_work tag =
  rn_limit := 0;
  print_endline ("RNMEM work start ballast_mb=" ^ tag);
  rn_init_seed 0 rn_arch_enc_p0;
  rn_chunk 12 [];
  print_endline ("RNMEM work end ballast_mb=" ^ tag);;
rn_work "0";;
rn_ballast := rn_mk_ballast 200 :: !rn_ballast;;
rn_work "200";;
rn_ballast := rn_mk_ballast 200 :: !rn_ballast;;
rn_work "400";;
rn_ballast := rn_mk_ballast 200 :: !rn_ballast;;
rn_work "600";;
print_endline "RNMEM filling";;
for i = 7 to 60 do
  rn_ballast := rn_mk_ballast 100 :: !rn_ballast;
  print_endline ("RNMEM ballast_mb=" ^ string_of_int (i * 100))
done;;
