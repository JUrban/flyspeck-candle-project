let rn_work tag =
  rn_limit := 0;
  print_endline ("RNMEM work start " ^ tag);
  rn_init_seed 0 rn_arch_enc_p0;
  rn_chunk 12 [];
  print_endline ("RNMEM work end " ^ tag);;
rn_work "a";;
rn_work "b";;
rn_work "c";;
rn_chunk 12 [];;
rn_chunk 12 [];;
rn_chunk 14 [];;
