(* rn7_arch.ml: coverage is monotone in the archive, and the classification from four runs that each use the archive
   of their own p (covered (garch a_p) p (Seed p)) with any archive that contains the four.
   Load after layb12.ml.  No axioms, no definitions. *)

let GARCH_MONO = prove
 (`!a b h. (!y. MEM y a ==> MEM y b) /\ garch a h ==> garch b h`,
  REPEAT GEN_TAC THEN REWRITE_TAC[garch] THEN
  DISCH_THEN(CONJUNCTS_THEN2 ASSUME_TAC (X_CHOOSE_THEN `y:(num list)list` STRIP_ASSUME_TAC)) THEN
  EXISTS_TAC `y:(num list)list` THEN ASM_SIMP_TAC[]);;

let COVERED_ARCH_MONO = prove
 (`!a b p g. (!y. MEM y a ==> MEM y b) /\ covered (garch a) p g ==> covered (garch b) p g`,
  REPEAT GEN_TAC THEN REWRITE_TAC[covered] THEN STRIP_TAC THEN X_GEN_TAC `h:graph` THEN DISCH_TAC THEN
  MATCH_MP_TAC GARCH_MONO THEN EXISTS_TAC `a:((num list)list)list` THEN CONJ_TAC THENL
   [FIRST_ASSUM ACCEPT_TAC; FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]);;

let CLASSIFICATION4 = prove
 (`!a0 a1 a2 a3 arch.
      (!y. MEM y a0 ==> MEM y arch) /\ (!y. MEM y a1 ==> MEM y arch) /\
      (!y. MEM y a2 ==> MEM y arch) /\ (!y. MEM y a3 ==> MEM y arch) /\
      covered (garch a0) 0 (Seed 0) /\ covered (garch a1) 1 (Seed 1) /\
      covered (garch a2) 2 (Seed 2) /\ covered (garch a3) 3 (Seed 3)
      ==> !g. g IN PlaneGraphs /\ tame g ==> ?y. MEM y arch /\ iso_fgraph (fgraph g) y`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN MATCH_MP_TAC CLASSIFICATION THEN
  REWRITE_TAC[ARITH_RULE `p <= 3 <=> p = 0 \/ p = 1 \/ p = 2 \/ p = 3`] THEN
  GEN_TAC THEN DISCH_THEN(REPEAT_TCL DISJ_CASES_THEN SUBST1_TAC) THEN
  MATCH_MP_TAC COVERED_ARCH_MONO THENL
   [EXISTS_TAC `a0:((num list)list)list`; EXISTS_TAC `a1:((num list)list)list`;
    EXISTS_TAC `a2:((num list)list)list`; EXISTS_TAC `a3:((num list)list)list`] THEN
  ASM_REWRITE_TAC[]);;

print_endline ("RN7_ARCH_LOADED axioms=" ^ string_of_int (length (axioms())));;
