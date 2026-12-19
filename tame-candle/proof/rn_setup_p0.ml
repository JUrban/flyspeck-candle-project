(* p = 0: the Tri archive (constant tri_archive of final0.ml) *)
let rn_arch_enc_p0 = (PURE_REWRITE_CONV [tri_archive] THENC rn_enc_conv) `en_list (en_list (en_list Cexp_num)) tri_archive`;;
print_endline "RN_SETUP_P0_LOADED";;
