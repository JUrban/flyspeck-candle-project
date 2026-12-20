(* rn7_bounded.ml: the chunked driver (rn7_driver.ml / rn7_fast.ml) with the block-wise run function c_run7w
   (src/sp_tame11.sx, proof/sp_layb22.ml) in place of c_run7.  Load after rn7_fast.ml, sp_tame11_gen.ml, sp_layb22.ml.

     rn7_bounded b lim arch_enc
   makes c_run7w BLK LIM the run function of the driver, BLK = b zeros (a block is 2^b steps), LIM = lim zeros (a
   chunk returns after the first block that leaves more than lim entries in its stack segment, or an empty segment,
   or ok = 0).  The d of rn7_step d then counts BLOCKS: a chunk is at most 2^d blocks = 2^(d+b) steps.
   The chunk lemma is RN7_CHUNK_GEN as before (crun := c_run7w BLKCV LIMCV, xrun := x_run7w BLK LIM), so the theorems
   of the chunks have the same form and the function can be changed between two chunks of a run: the call rebuilds
   the rule of the run that the session holds (p = !rn7_p, archive of arch_enc).  Nothing else of the state changes. *)
let rn7_arch_enc_ref = ref TRUTH;;
let rn7_bparams = ref (0, 0);;
let rn7_bounded b lim arch_enc =
  let zeros n = rn7_mk_nlist (map (fun _ -> 0) (1 -- n)) in
  let blk = zeros b and limt = zeros lim in
  let enc l = TRANS (rn7_nl_enc l) (REFL (rand (concl (rn7_nl_enc l)))) in
  let blk_enc = enc blk and lim_enc = enc limt in
  let r0 = SPECL [blk; limt] r_run7w in
  let r1 = SUBS [blk_enc; lim_enc] r0 in
  let crun = list_mk_comb (`c_run7w`, [rand (concl blk_enc); rand (concl lim_enc)])
  and xrun = list_mk_comb (`x_run7w`, [blk; limt]) in
  let inv = SPECL [blk; limt] RUN7W_INV in
  rn7_runfn := (crun, xrun, r1, inv);
  rn7_arch_enc_ref := arch_enc; rn7_bparams := (b, lim);
  (* the rule of the current run, as rn7_init builds it *)
  let p = !rn7_p in
  let g0 = rn7_gen_rule () in
  let arch_tm = rand (lhs (concl arch_enc)) in
  let g1 = INST [mk_small_numeral p, `p:num`; arch_tm, `arch:((num list)list)list`] g0 in
  let sizes_th = rn7_sizes_thm p in
  let sizes_enc = TRANS (AP_TERM `en_list Cexp_num` sizes_th) (rn7_enc_conv (mk_comb (`en_list Cexp_num`, rand (concl sizes_th)))) in
  let g2 = MP g1 (rn7_le3 p) in
  let g3 = PURE_REWRITE_RULE [sizes_enc; arch_enc] g2 in
  rn7_rule := g3; rn7_rules_d := [];
  print_endline ("RN7BOUNDED b=" ^ string_of_int b ^ " lim=" ^ string_of_int lim ^ " p=" ^ string_of_int p ^
                 " hyps=" ^ string_of_int (length (hyp g3)));;

(* the plain machine again *)
let rn7_unbounded () =
  rn7_runfn := (`c_run7`, `x_run7`, r_run7, RUN7_INV); rn7_bparams := (0, 0);
  print_endline "RN7BOUNDED off (takes effect at the next rn7_start)";;

print_endline ("RN7_BOUNDED_LOADED axioms=" ^ string_of_int (length (axioms())));;
