(* p = 0 test of the chunked path: Tri archive *)
let rn_arch_enc_p0 = (PURE_REWRITE_CONV [tri_archive] THENC rn_enc_conv) `en_list (en_list (en_list Cexp_num)) tri_archive`;;
print_endline "RNMARK init0 start";;
rn_init_seed 0 rn_arch_enc_p0;;
print_endline "RNMARK init0 done";;
rn_chunk 4 [];;
print_endline "RNMARK d4 done";;
rn_chunk 4 [];;
print_endline "RNMARK d4 again done";;
rn_chunk 12 [];;
print_endline "RNMARK d12 done";;
print_endline ("RNHYPS " ^ string_of_int (length (hyp (!rn_chain))));;
