(* rn7_final.ml: from the result of a finished seed run (!rn7_result : |- covered (garch ARCH) p (Seed p)) the
   statement about the plane graphs of that p:
     |- !g. g IN planeGraphsP p /\ tame g ==> ?y. MEM y ARCH /\ iso_fgraph (fgraph g) y
   (PlaneGraphs = UNIONS (IMAGE planeGraphsP UNIV); CLASSIFYP is CLASSIFY0 of layb6.ml for any p).
   Load at the end of a run (after rn7_finish); no axioms, no definitions. *)
let CLASSIFYP = prove
 (`!arch p. covered (garch arch) p (Seed p)
            ==> !g. g IN planeGraphsP p /\ tame g ==> ?y. MEM y arch /\ iso_fgraph (fgraph g) y`,
  REPEAT GEN_TAC THEN REWRITE_TAC[covered; planeGraphsP_def; IN_ELIM_THM] THEN
  REWRITE_TAC[RTranCl; IN; UNCURRY_DEF; garch] THEN MESON_TAC[]);;
let rn7_tame_thm = ref TRUTH;;
let rn7_classify () =
  let th = MATCH_MP CLASSIFYP (!rn7_result) in
  rn7_tame_thm := th;
  print_endline ("RN7TAME hyps=" ^ string_of_int (length (hyp th)) ^ " axioms=" ^ string_of_int (length (axioms())) ^
                 " |- " ^ string_of_term (concl th));;
print_endline ("RN7_FINAL_LOADED axioms=" ^ string_of_int (length (axioms())));;
