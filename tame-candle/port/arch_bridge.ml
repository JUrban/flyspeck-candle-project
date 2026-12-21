(* ========================================================================== *)
(* arch_bridge.ml: the archives of the four runs are parts of Flyspeck's      *)
(* archive.  For the full-build session, after the proof files (the constants *)
(* tri_archive, quad_archive, pent_archive, hex_archive exist there as        *)
(* definitions from the strings of the proof files).                          *)
(*                                                                            *)
(*   KS_TAME_STD   |- tame_archive_lists = [.. 19715 graphs, ordinary         *)
(*                    numerals ..]     (Flyspeck's definition, whose numbers  *)
(*                    are Arith_num digits D_k _0, converted number by number)*)
(*   KS_ARCH_SPLIT |- tame_archive_lists = APPEND tri_archive (APPEND         *)
(*                    quad_archive (APPEND pent_archive hex_archive))         *)
(*   KS_ARCH_MEM   |- (!y. MEM y tri_archive ==> MEM y tame_archive_lists) /\ *)
(*                    .. quad .. /\ .. pent .. /\ .. hex ..                   *)
(* Results are kept in refs (a top-level binding would print the archive).    *)
(* No axiom, no definition.                                                   *)
(* ========================================================================== *)

(* |- D_k _0 = k for the vertex numbers that occur (0 .. 20 is more than enough: the largest is 14) *)
let ks_raw_num_table =
  let nvar = rand (lhs (concl Arith_num.NUM_THM)) in
  map (fun k ->
         let raw = Arith_num.mk_small_numeral_array k in
         let d = rand raw in
         let th1 = Arith_num.NUM_TO_NUMERAL_CONV raw in
         let th0 = INST [d,nvar] Arith_num.NUM_THM in
         d, TRANS (SYM th0) th1)
      (0 -- 20);;
let ks_raw_num_conv tm =
  try assoc tm ks_raw_num_table with Failure _ -> failwith "ks_raw_num_conv: not a digit term 0..20";;

let ks_tame_std = ref TRUTH;;
ks_tame_std :=
  CONV_RULE (RAND_CONV (LIST_CONV (LIST_CONV (LIST_CONV ks_raw_num_conv))))
    Good_list_archive.archive_const_def;;
print_endline ("KSARCH std: graphs=" ^ string_of_int (length (dest_list (rand (concl (!ks_tame_std))))) ^
               " hyps=" ^ string_of_int (length (hyp (!ks_tame_std))));;

(* APPEND of literal lists, along the spine of the first list *)
let ks_append_conv =
  let nil_th = CONJUNCT1 APPEND and cons_th = CONJUNCT2 APPEND in
  let rec conv tm =
    if is_cons (lhand tm) then
      let th = REWR_CONV cons_th tm in
      TRANS th (RAND_CONV conv (rand (concl th)))
    else REWR_CONV nil_th tm in
  conv;;

let ks_arch_split = ref TRUTH;;
ks_arch_split :=
  (let tm = `APPEND tri_archive (APPEND quad_archive (APPEND pent_archive (hex_archive:((num)list)list)))` in
   let defs = [tri_archive; !rn_quad_def; !rn_pent_def; !rn_hex_def] in
   let th1 = PURE_ONCE_REWRITE_CONV defs tm in
   let th2 = (RAND_CONV (RAND_CONV ks_append_conv) THENC RAND_CONV ks_append_conv THENC ks_append_conv)
               (rand (concl th1)) in
   let th3 = TRANS th1 th2 in                       (* |- APPEND tri (...) = [literal] *)
   TRANS (!ks_tame_std) (SYM th3));;
print_endline ("KSARCH split: hyps=" ^ string_of_int (length (hyp (!ks_arch_split))) ^ " |- " ^
               string_of_term (concl (!ks_arch_split)));;

let KS_ARCH_MEM = prove
 (`(!y. MEM y tri_archive ==> MEM y tame_archive_lists) /\
   (!y. MEM y quad_archive ==> MEM y tame_archive_lists) /\
   (!y. MEM y pent_archive ==> MEM y tame_archive_lists) /\
   (!y. MEM y hex_archive ==> MEM y tame_archive_lists)`,
  PURE_ONCE_REWRITE_TAC[!ks_arch_split] THEN REWRITE_TAC[MEM_APPEND] THEN MESON_TAC[]);;
print_endline ("KSARCH_LOADED axioms=" ^ string_of_int (length (axioms ())));;
