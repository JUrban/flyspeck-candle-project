(* heapprobe.ml: how much free heap does the session have?  Each step builds a list of N small integers
   (N cons cells of 3 words = 24 N bytes), prints a line and drops the list.  The log's time stamps show the
   collector's pauses; the number of steps between two pauses times 24 N bytes is the free space of the heap
   (semispace size minus live data), and the length of a pause grows with the live data.  Defines two functions,
   proves nothing. *)
let ks_probe_mk n = let rec mk n acc = if n = 0 then acc else mk (n - 1) (n :: acc) in mk n [];;
let ks_probe iters n =
  let rec go i = if i > iters then () else
    (let l = ks_probe_mk n in
     print_endline ("KSPROBE " ^ string_of_int i ^ " " ^ string_of_int (length l));
     go (i + 1)) in
  go 1;;
print_endline "KSPROBE begin";;
ks_probe 500 4000000;;
print_endline "KSPROBE end";;
