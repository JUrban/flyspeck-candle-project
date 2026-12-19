let POLY_SKIP = prove
 (`!G p g f vos vs.
     ~SND f /\ MEM f (faces g) /\ cert g vs /\
     squanderTarget <= lbv g vs + squanderFace (LENGTH (FST (sdf f (countVertices g) (the (HD vos)) 0 (TL vos))))
     ==> covered G p (subdivFace g f vos)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[covered] THEN X_GEN_TAC `h:graph` THEN STRIP_TAC THEN
  FIRST_ASSUM(ASSUME_TAC o MATCH_MP RTC_MONO) THEN
  MP_TAC(SPECL [`TL (vos:(num option)list)`; `g:graph`; `f:num list#bool`; `the (HD (vos:(num option)list))`; `0`]
     SUBDIVFACE0_MONO) THEN
  MP_TAC(SPECL [`TL (vos:(num option)list)`; `g:graph`; `f:num list#bool`; `the (HD (vos:(num option)list))`; `0`]
     SUBDIV_FINAL_FACE) THEN
  ASM_REWRITE_TAC[GSYM subdivFace] THEN REPEAT DISCH_TAC THEN
  MP_TAC(SPECL [`g:graph`; `h:graph`; `vs:num list`;
                `setFinal (sdf f (countVertices g) (the (HD (vos:(num option)list))) 0 (TL vos))`] LB_SOUND2) THEN
  REWRITE_TAC[SETFINAL] THEN ANTS_TAC THENL
   [ASM_REWRITE_TAC[] THEN CONJ_TAC THENL
     [ASM_MESON_TAC[MONO_TRANS];
      MATCH_MP_TAC LSUB_TRANS THEN EXISTS_TAC `FILTER SND (faces (subdivFace g f vos))` THEN
      ASM_REWRITE_TAC[] THEN UNDISCH_TAC `mono (subdivFace g f vos) h` THEN SIMP_TAC[mono]];
    ASM_REWRITE_TAC[GSYM NOT_LE]]);;

print_endline "MONO4FIX_LOADED";;
