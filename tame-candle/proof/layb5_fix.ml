let ISOTEST_SOUND = prove
 (`!f1 f2 ph. x_isotest f1 f2 ph ==> iso_fgraph f1 f2`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_isotest; iso_fgraph; is_iso; is_Iso; is_pr_Iso; X_UNIQN; X_ALLBELOWF; X_LENN] THEN
  DISCH_THEN(CONJUNCTS_THEN2 STRIP_ASSUME_TAC ASSUME_TAC) THEN EXISTS_TAC `\v. x_nthn ph v` THEN
  SUBGOAL_THEN `inj_on (\v. x_nthn ph v) (UNIONS (IMAGE (\f. set_of_list f) (set_of_list (f1:(num list)list))))`
   ASSUME_TAC THENL
   [REWRITE_TAC[inj_on] THEN REPEAT GEN_TAC THEN
    SUBGOAL_THEN `!x:num. UNIONS (IMAGE (\f. set_of_list f) (set_of_list (f1:(num list)list))) x ==> x < LENGTH (ph:num list)`
     ASSUME_TAC THENL
     [GEN_TAC THEN GEN_REWRITE_TAC LAND_CONV [GSYM IN] THEN
      REWRITE_TAC[IN_UNIONS; IN_IMAGE; IN_SET_OF_LIST] THEN STRIP_TAC THEN
      UNDISCH_TAC `ALL (\f. ALL (\v. v < LENGTH (ph:num list)) f) (f1:(num list)list)` THEN
      REWRITE_TAC[GSYM ALL_MEM] THEN ASM_MESON_TAC[IN_SET_OF_LIST];
      STRIP_TAC THEN MATCH_MP_TAC UNIQ_NTH THEN EXISTS_TAC `ph:num list` THEN ASM_SIMP_TAC[]];
    ALL_TAC] THEN
  FIRST_X_ASSUM(DISJ_CASES_TAC o check (is_disj o concl)) THENL
   [DISJ1_TAC THEN ASM_SIMP_TAC[ISOPROP_HOM];
    DISJ2_TAC THEN ASM_REWRITE_TAC[IMAGE_INFIX; GSYM SET_OF_LIST_MAP2; GSYM X_MAPREV] THEN
    ASM_SIMP_TAC[ISOPROP_HOM]]);;

let X_FINDISO = prove
 (`!arch k f1 ph. x_findiso arch k f1 ph ==> ?y. MEM y arch /\ iso_fgraph f1 y`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_findiso; MEM] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THENL [MESON_TAC[ISOTEST_SOUND]; ASM_MESON_TAC[]]);;
print_endline "LAYB5FIX_LOADED";;
