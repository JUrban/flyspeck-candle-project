(* Layer B, part 13: the step with shared certificate computation is the step of part C. *)

let X_KEPT3 = prove
 (`!g szs. x_kept3 g szs (x_certb g (x_choose g)) (x_lbvx g (x_choose g)) = x_kept g szs`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_kept3; x_kept] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[]);;

let X_STEP3 = prove
 (`!st szs arch. x_step3 st szs arch = x_step2 st szs arch`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_step3; x_step2; x_step3b; x_pruned; x_lbprune] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[X_KEPT3] THEN
  REPEAT(COND_CASES_TAC THEN ASM_REWRITE_TAC[]) THEN
  RULE_ASSUM_TAC(REWRITE_RULE[DE_MORGAN_THM]) THEN ASM_MESON_TAC[]);;

let X_RUN3 = prove
 (`!fuel st szs arch. x_run3 fuel st szs arch = x_run2 fuel st szs arch`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_run3; x_run2; X_STEP3]);;

print_endline "LAYB13_LOADED";;
