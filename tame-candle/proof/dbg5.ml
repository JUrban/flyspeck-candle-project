tp_goal `!f1 f2 ph. x_isoprop f1 f2 ph ==> is_pr_Hom (\v. x_nthn ph v) (set_of_list f1) (set_of_list f2)`
 (REPEAT GEN_TAC THEN REWRITE_TAC[x_isoprop; is_pr_Hom; EQ_CLASS; IMAGE_INFIX] THEN
  DISCH_THEN(CONJUNCTS_THEN2 (ASSUME_TAC o MATCH_MP X_ALLMAPPED) (ASSUME_TAC o MATCH_MP X_ALLHIT)) THEN
  REWRITE_TAC[EXTENSION; IN_IMAGE; IN_SET_OF_LIST]);;
