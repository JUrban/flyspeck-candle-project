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

(* APPEND of a literal list and any list, by halving (as rn7_list_enc of proof/rn7_opt.ml: in Candle a TRANS costs
   time proportional to its middle term, so no step may carry the rest of the list):
     ks_app_lit [e1;..;en]  =  |- APPEND [e1;..;en] l = CONS e1 (.. (CONS en l))     with the variable l free *)
let ks_app_cons = prove
 (`APPEND (CONS (h:((num)list)list) t) l = CONS h (APPEND t l)`, REWRITE_TAC[APPEND]);;
let ks_app_nil = prove(`APPEND ([]:(((num)list)list)list) l = l`, REWRITE_TAC[APPEND]);;
let ks_app_h = `h:((num)list)list` and ks_app_t = `t:(((num)list)list)list`;;
let ks_app_l = `l:(((num)list)list)list`;;
let ks_app_consc = `CONS:((num)list)list->(((num)list)list)list->(((num)list)list)list`;;
let ks_app_lit lit =
  let items = dest_list lit in
  let wrap es th = itlist (fun e th -> AP_TERM (mk_comb (ks_app_consc, e)) th) es th in
  let leaf e = (INST [e, ks_app_h] ks_app_cons, [e]) in
  (* (|- APPEND (e1 :: .. :: en :: t) l = e1 :: .. :: en :: APPEND t l, [e1;..;en]) with t, l free *)
  let merge (thA, esA) (thB, esB) =
    let lB = rand (rator (lhs (concl thB))) in               (* e_{k+1} :: .. :: e_n :: t *)
    let thA' = INST [lB, ks_app_t] thA in
    (TRANS thA' (wrap esA thB), esA @ esB) in
  let rec go its n =
    if n = 1 then leaf (hd its) else
    let k = n / 2 in
    let (a, b) = chop_list k its in
    merge (go a k) (go b (n - k)) in
  if items = [] then ks_app_nil else
  let (th, es) = go items (length items) in
  let th0 = INST [`[]:(((num)list)list)list`, ks_app_t] th in
  TRANS th0 (wrap es ks_app_nil);;

let ks_arch_split = ref TRUTH;;
ks_arch_split :=
  (let lit th = rand (concl th) in
   let d0 = tri_archive and d1 = !rn_quad_def and d2 = !rn_pent_def and d3 = !rn_hex_def in
   let l0 = lit d0 and l1 = lit d1 and l2 = lit d2 and l3 = lit d3 in
   let app = `APPEND:(((num)list)list)list->(((num)list)list)list->(((num)list)list)list` in
   let wrap es th = itlist (fun e th -> AP_TERM (mk_comb (ks_app_consc, e)) th) es th in
   (* literals: APPEND l2 l3, then APPEND l1 (..), then APPEND l0 (..), each a literal *)
   let s2 = INST [l3, ks_app_l] (ks_app_lit l2) in                       (* |- APPEND l2 l3 = l2 ++ l3 *)
   let s1a = INST [lhs (concl s2), ks_app_l] (ks_app_lit l1) in          (* |- APPEND l1 (APPEND l2 l3) = l1 ::: APPEND l2 l3 *)
   let s1 = TRANS s1a (wrap (dest_list l1) s2) in
   let s0a = INST [lhs (concl s1), ks_app_l] (ks_app_lit l0) in
   let s0 = TRANS s0a (wrap (dest_list l0) s1) in                        (* |- APPEND l0 (APPEND l1 (APPEND l2 l3)) = literal *)
   (* the constants in place of their literals *)
   let c23 = MK_COMB (AP_TERM app d2, d3) in
   let c123 = MK_COMB (AP_TERM app d1, c23) in
   let c0123 = MK_COMB (AP_TERM app d0, c123) in                         (* |- APPEND tri (APPEND quad (APPEND pent hex)) = APPEND l0 (..) *)
   let th3 = TRANS c0123 s0 in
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
