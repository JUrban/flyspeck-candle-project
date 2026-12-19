tp_goal `!g. x_shapeok g [3] ==> x_children g [3] = next_plane 0 g`
 (GEN_TAC THEN
  REWRITE_TAC[x_shapeok; x_children; next_plane; x_enoks; x_gensizes; UPT_3_0; MAP; flatten; APPEND_NIL;
              X_ISNILF; X_ISNILN; X_NONFINALS; X_APPG; X_LENN; X_LENC; X_ALLBELOW; X_ALLNONEMPTY; X_ENOK;
              nonFinals; faces; X_IOTAL; LENGTH; LENGTH_X_TLN] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[GSYM heights; GSYM faceListAt] THEN
  ABBREV_TAC `fs = FILTER (\f:num list#bool. ~SND f) (FST (g:graph))` THEN
  ASM_CASES_TAC `fs:(num list#bool)list = []` THEN ASM_REWRITE_TAC[] THEN
  ASM_SIMP_TAC[X_MINFACE; GSYM minimalFace] THEN
  ABBREV_TAC `f = minimalFace (fs:(num list#bool)list)`);;
