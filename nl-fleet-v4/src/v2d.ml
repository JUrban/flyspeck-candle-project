(* ========================================================================== *)
(* v2d: several functions and certificate streams for version-2 programs.     *)
(* Generated from nl8.ml by renaming (the cell-splitting part of nl8 is       *)
(* shared).                                                                   *)
(* ========================================================================== *)


(* ---- several functions --------------------------------------------------------- *)

let nl_encps2 = define
 `(nl_encps2 [] = Cexp_num 0) /\
  (nl_encps2 (CONS (p:(nlop)list) ps) = Cexp_pair (nl_encp2 p) (nl_encps2 ps))`;;

let nl_funs2 = new_definition
 `nl_funs2 (ps:((nlop)list)list) = MAP (\p. HD (nl_frun2 p [])) ps`;;

let nl_wfs2 = new_definition
 `nl_wfs2 (ps:((nlop)list)list) <=>
    ALL (\p. nl_wfprog2 p 0 /\ ~(nl_frun2 p [] = [])) ps`;;

let nl_pass2 = new_definition
 `nl_pass2 (ps:((nlop)list)list) (c:cval) <=>
    !x. x IN interval [nl_dom c]
        ==> ITLIST (\f r. f x < &0 \/ r) (nl_funs2 ps) F`;;

let NL_NTH_PROGS_V2 = prove
 (`!ps i. nl_nth (nl_encps2 ps) i = Cexp_num 0 \/
          ?p. MEM p ps /\ nl_nth (nl_encps2 ps) i = nl_encp2 p`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[nl_encps2; nl_nth; MEM] THEN
  GEN_TAC THEN REWRITE_TAC[NL_IF] THEN COND_CASES_TAC THENL
   [DISJ2_TAC THEN EXISTS_TAC `h:(nlop)list` THEN REWRITE_TAC[];
    FIRST_X_ASSUM (STRIP_ASSUME_TAC o SPEC `Cexp_sub i (Cexp_num 1)`) THEN
    ASM_REWRITE_TAC[] THEN DISJ2_TAC THEN
    EXISTS_TAC `p:(nlop)list` THEN ASM_REWRITE_TAC[]]);;

let NL_CELLOK_GARBAGE_V2 = prove
 (`!c. ~nl_true (nl_cellok2 c (Cexp_num 0))`,
  REWRITE_TAC[nl_cellok2; nl_run2; nl_ketok; cexp_fst_def; NL_TRUE_AND;
              NL_TRUE_NUM]);;

let NL_ITLIST_MEM_V2 = prove
 (`!ps (p:(nlop)list) x.
     MEM p ps /\ HD (nl_frun2 p []) x < &0
     ==> ITLIST (\f r. f x < &0 \/ r) (nl_funs2 ps) F`,
  REWRITE_TAC[nl_funs2] THEN LIST_INDUCT_TAC THEN
  REWRITE_TAC[MEM; MAP; ITLIST] THEN REPEAT STRIP_TAC THENL
   [DISJ1_TAC THEN ASM_MESON_TAC[];
    DISJ2_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN
    EXISTS_TAC `p:(nlop)list` THEN ASM_REWRITE_TAC[]]);;

let NL_LEAF_PASS_V2 = prove
 (`!ps c i. nl_wfs2 ps /\ nl_true (nl_cellok2 c (nl_nth (nl_encps2 ps) i))
            ==> nl_pass2 ps c`,
  REPEAT GEN_TAC THEN
  DISJ_CASES_TAC (SPECL [`ps:((nlop)list)list`;`i:cval`] NL_NTH_PROGS_V2) THENL
   [ASM_REWRITE_TAC[NL_CELLOK_GARBAGE_V2]; ALL_TAC] THEN
  FIRST_X_ASSUM (X_CHOOSE_THEN `p:(nlop)list` STRIP_ASSUME_TAC) THEN
  ASM_REWRITE_TAC[nl_wfs2; GSYM ALL_MEM; nl_pass2] THEN STRIP_TAC THEN
  FIRST_X_ASSUM (MP_TAC o SPEC `p:(nlop)list`) THEN ASM_REWRITE_TAC[] THEN
  STRIP_TAC THEN X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN
  MATCH_MP_TAC NL_ITLIST_MEM_V2 THEN EXISTS_TAC `p:(nlop)list` THEN
  ASM_REWRITE_TAC[] THEN
  MP_TAC (SPECL [`c:cval`; `p:(nlop)list`;
                 `HD (nl_frun2 (p:(nlop)list) [])`;
                 `TL (nl_frun2 (p:(nlop)list) [])`] NL_CELLOK_V2) THEN
  ASM_REWRITE_TAC[] THEN ANTS_TAC THENL
   [UNDISCH_TAC `~(nl_frun2 (p:(nlop)list) [] = [])` THEN
    SPEC_TAC (`nl_frun2 (p:(nlop)list) []`,`l:(real^6->real)list`) THEN
    LIST_INDUCT_TAC THEN REWRITE_TAC[HD; TL];
    DISCH_THEN MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]);;

let NL_PASS_SPLIT_V2 = prove
 (`!ps k c. nl_pass2 ps (nl_left k c) /\ nl_pass2 ps (nl_right k c)
            ==> nl_pass2 ps c`,
  REWRITE_TAC[nl_pass2] THEN REPEAT STRIP_TAC THEN
  MP_TAC (SPECL [`k:cval`;`c:cval`;`x:real^6`] NL_DOM_SPLIT) THEN
  ASM_REWRITE_TAC[] THEN STRIP_TAC THEN ASM_SIMP_TAC[]);;

(* ---- certificate streams -------------------------------------------------------- *)

let nl_cert2 = define
 `(nl_cert2 (Cexp_num z) (stack:cval) (progs:cval) =
     Cexp_if (Cexp_ispair stack) (Cexp_num 0) (Cexp_num 1)) /\
  (nl_cert2 (Cexp_pair tok rest) stack progs =
     Cexp_if (Cexp_ispair stack)
       (Cexp_if (Cexp_eq (Cexp_fst tok) (Cexp_num 0))
          (Cexp_if (nl_cellok2 (Cexp_fst stack) (nl_nth progs (Cexp_snd tok)))
             (nl_cert2 rest (Cexp_snd stack) progs)
             (Cexp_num 0))
          (nl_cert2 rest
             (Cexp_pair (nl_left (Cexp_snd tok) (Cexp_fst stack))
                (Cexp_pair (nl_right (Cexp_snd tok) (Cexp_fst stack))
                           (Cexp_snd stack)))
             progs))
       (Cexp_num 0))`;;

let nl_allpass2 = define
 `(nl_allpass2 (ps:((nlop)list)list) (Cexp_num k) <=> T) /\
  (nl_allpass2 ps (Cexp_pair c rest) <=> nl_pass2 ps c /\ nl_allpass2 ps rest)`;;

let NL_CERT_OK_V2 = prove
 (`!ps. nl_wfs2 ps
        ==> !tokens stack. nl_true (nl_cert2 tokens stack (nl_encps2 ps))
                           ==> nl_allpass2 ps stack`,
  GEN_TAC THEN DISCH_TAC THEN MATCH_MP_TAC cval_INDUCT THEN CONJ_TAC THENL
   [GEN_TAC THEN GEN_TAC THEN NL_CVAL_CASES_TAC `stack:cval` THEN
    REWRITE_TAC[nl_cert2; nl_allpass2; cexp_ispair_def; cexp_if_def;
                NL_TRUE_NUM; NL_IF] THEN
    CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[NL_TRUE_NUM];
    ALL_TAC] THEN
  MAP_EVERY X_GEN_TAC [`tok:cval`;`rest:cval`] THEN
  DISCH_THEN (ASSUME_TAC o CONJUNCT2) THEN GEN_TAC THEN
  NL_CVAL_CASES_TAC `stack:cval` THEN
  REWRITE_TAC[nl_cert2; nl_allpass2; cexp_ispair_def; cexp_if_def;
              cexp_fst_def; cexp_snd_def; NL_TRUE_NUM; NL_IF] THEN
  CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[NL_TRUE_NUM] THEN
  REPEAT COND_CASES_TAC THEN REWRITE_TAC[NL_TRUE_NUM] THENL
   [DISCH_TAC THEN CONJ_TAC THENL
     [MATCH_MP_TAC NL_LEAF_PASS_V2 THEN
      EXISTS_TAC `Cexp_snd tok` THEN ASM_REWRITE_TAC[];
      FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[]];
    DISCH_THEN (fun th -> FIRST_X_ASSUM (MP_TAC o C MATCH_MP th)) THEN
    REWRITE_TAC[nl_allpass2] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC NL_PASS_SPLIT_V2 THEN EXISTS_TAC `Cexp_snd tok` THEN
    ASM_REWRITE_TAC[]]);;

let NL_CERT_SOUND_V2 = prove
 (`!ps tokens c.
     nl_wfs2 ps /\
     nl_true (nl_cert2 tokens (Cexp_pair c (Cexp_num 0)) (nl_encps2 ps))
     ==> m_cell_list_pass (nl_funs2 ps) (nl_dom c)`,
  REPEAT STRIP_TAC THEN
  MP_TAC (SPEC `ps:((nlop)list)list` NL_CERT_OK_V2) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN (MP_TAC o SPECL [`tokens:cval`;`Cexp_pair c (Cexp_num 0)`]) THEN
  ASM_REWRITE_TAC[nl_allpass2; nl_pass2; M_verifier.m_cell_list_pass]);;

let NL_CERT_COMPUTE_V2 = prove
 (`!tokens stack progs.
     nl_cert2 tokens stack progs =
     Cexp_if (Cexp_ispair tokens)
       (Cexp_if (Cexp_ispair stack)
          (Cexp_if (Cexp_eq (Cexp_fst (Cexp_fst tokens)) (Cexp_num 0))
             (Cexp_if (nl_cellok2 (Cexp_fst stack)
                         (nl_nth progs (Cexp_snd (Cexp_fst tokens))))
                (nl_cert2 (Cexp_snd tokens) (Cexp_snd stack) progs)
                (Cexp_num 0))
             (nl_cert2 (Cexp_snd tokens)
                (Cexp_pair (nl_left (Cexp_snd (Cexp_fst tokens)) (Cexp_fst stack))
                   (Cexp_pair (nl_right (Cexp_snd (Cexp_fst tokens))
                                 (Cexp_fst stack))
                              (Cexp_snd stack)))
                progs))
          (Cexp_num 0))
       (Cexp_if (Cexp_ispair stack) (Cexp_num 0) (Cexp_num 1))`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `tokens:cval` THEN
  REWRITE_TAC[nl_cert2; cexp_if_def; cexp_ispair_def; cexp_fst_def;
              cexp_snd_def]);;

print_endline "V2D_LOADED";;
