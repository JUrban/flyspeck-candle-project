(* sp_layb22.ml -- soundness of the block-wise run x_run7b / x_run7w (src/sp_tame11.sx): the invariant inv7, whatever
   the early-return test says.  Load after sp_layb18.ml and sp_tame11_gen.ml.  No axioms, no definitions. *)

let RUN7B_INV = prove
 (`!p. p <= 3 ==> !fuel blk lim st arch. inv7 p arch st (x_run7b fuel blk lim st (upt 3 (SUC (maxGon p))) arch)`,
  GEN_TAC THEN DISCH_TAC THEN LIST_INDUCT_TAC THEN REWRITE_TAC[x_run7b] THENL
   [ASM_SIMP_TAC[RUN7_INV]; ALL_TAC] THEN
  REPEAT GEN_TAC THEN CONV_TAC(DEPTH_CONV let_CONV) THEN COND_CASES_TAC THEN ASM_REWRITE_TAC[] THEN
  MATCH_MP_TAC INV7_TRANS THEN EXISTS_TAC `x_run7b t blk lim st (upt 3 (SUC (maxGon p))) arch` THEN
  ASM_REWRITE_TAC[]);;

(* the shape of RUN7_INV, for the run function x_run7w blk lim of any block fuel and limit *)
let RUN7W_INV = prove
 (`!blk lim p. p <= 3 ==> !fuel st arch. inv7 p arch st (x_run7w blk lim fuel st (upt 3 (SUC (maxGon p))) arch)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[x_run7w] THEN ASM_SIMP_TAC[RUN7B_INV]);;

print_endline ("SP_LAYB22_LOADED axioms=" ^ string_of_int (length (axioms())));;
