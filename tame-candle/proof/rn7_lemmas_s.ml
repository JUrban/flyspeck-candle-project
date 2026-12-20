(* rn7_lemmas_s.ml: the chunk lemma RN7_CHUNK_GEN of rn7_lemmas.ml for a run function with the invariant inv7s
   (sp_layb23.ml): the ok flag of the RESULT is arbitrary (okc), so a chunk that stopped (no hint left for a final
   graph) still gives   cvall7 (\e. T) W' /\ (cov W' ==> cov W).   Load after rn7_lemmas.ml and sp_layb23.ml. *)
let RN7_CHUNK_GEN_S = prove
 (`!crun xrun.
     (!fuel st szs arch.
         crun (en_list Cexp_num fuel)
              (en_prod (en_list rn_eng7)
                 (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num)) st)
              (en_list Cexp_num szs) (en_list (en_list (en_list Cexp_num)) arch) =
         en_prod (en_list rn_eng7)
                 (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num))
                 (xrun fuel st szs arch)) /\
     (!p. p <= 3 ==> !fuel st arch. inv7s p arch st (xrun fuel st (upt 3 (SUC (maxGon p))) arch))
     ==> !p fuel hs arch W c W' h' okc c'.
           p <= 3
           ==> cvall7 (\e. T) W
           ==> crun (en_list Cexp_num fuel)
                    (Cexp_pair W (Cexp_pair (en_list (en_prod Cexp_num (en_list Cexp_num)) hs)
                                            (Cexp_pair (Cexp_num 1) (Cexp_num c))))
                    (en_list Cexp_num (upt 3 (SUC (maxGon p)))) (en_list (en_list (en_list Cexp_num)) arch) =
               Cexp_pair W' (Cexp_pair h' (Cexp_pair okc c'))
           ==> cvall7 (\e. T) W' /\
               (cvall7 (\e. covered (garch arch) p (FST e)) W' ==> cvall7 (\e. covered (garch arch) p (FST e)) W)`,
  REPEAT GEN_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 ASSUME_TAC ASSUME_TAC) THEN REPEAT GEN_TAC THEN
  DISCH_TAC THEN DISCH_TAC THEN DISCH_TAC THEN
  FIRST_X_ASSUM(X_CHOOSE_THEN `stk:(xgt7)list` (CONJUNCTS_THEN2 (SUBST_ALL_TAC o SYM) (K ALL_TAC)) o
                GEN_REWRITE_RULE I [cvall7]) THEN
  FIRST_X_ASSUM(MP_TAC o check (is_eq o concl)) THEN
  SUBGOAL_THEN
   `Cexp_pair (en_list rn_eng7 stk)
              (Cexp_pair (en_list (en_prod Cexp_num (en_list Cexp_num)) hs) (Cexp_pair (Cexp_num 1) (Cexp_num c))) =
    en_prod (en_list rn_eng7)
            (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num))
            (stk,hs,T,c)`
   SUBST1_TAC THENL [REWRITE_TAC[P_PAIR; P_BOOL]; ALL_TAC] THEN
  ASM_REWRITE_TAC[] THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `p:num`) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`fuel:num list`; `(stk,hs,T,c):(xgt7)list#((num#(num)list)list#(bool#num))`;
                             `arch:((num list)list)list`]) THEN
  SPEC_TAC(`(xrun:(num)list->(xgt7)list#((num#(num)list)list#(bool#num))->(num)list->((num list)list)list->
                  (xgt7)list#((num#(num)list)list#(bool#num)))
            fuel (stk,hs,T,c) (upt 3 (SUC (maxGon p))) arch`,
           `r:(xgt7)list#((num#(num)list)list#(bool#num))`) THEN
  REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk':(xgt7)list`; `hs':(num#(num)list)list`; `ok':bool`; `cnt':num`] THEN
  REWRITE_TAC[inv7s; P_PAIR; CV_INJ] THEN
  DISCH_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 (SUBST_ALL_TAC o SYM) (K ALL_TAC)) THEN
  ASM_REWRITE_TAC[CVALL7_ENC; RN7_ALL_T]);;

print_endline ("RN7_LEMMAS_S_LOADED axioms=" ^ string_of_int (length (axioms())));;
