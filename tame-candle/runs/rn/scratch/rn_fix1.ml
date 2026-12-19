let CVALL_ENC = prove
 (`!P stk. cvall P (en_list rn_eng stk) <=> ALL P stk`,
  REPEAT GEN_TAC THEN REWRITE_TAC[cvall; RN_STACK_INJ] THEN EQ_TAC THENL
   [DISCH_THEN(X_CHOOSE_THEN `s1:(graph)list` (CONJUNCTS_THEN2 (SUBST1_TAC o SYM) ACCEPT_TAC));
    DISCH_TAC THEN EXISTS_TAC `stk:(graph)list` THEN ASM_REWRITE_TAC[]]);;

(* One chunk, for any run function crun/xrun with a refinement theorem of the shape of r_run2 and an invariant
   theorem of the shape of RUN2_INV. *)
let RN_CHUNK_GEN = prove
 (`!crun xrun.
     (!fuel st szs arch.
         crun (en_list Cexp_num fuel)
              (en_prod (en_list rn_eng)
                 (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num)) st)
              (en_list Cexp_num szs) (en_list (en_list (en_list Cexp_num)) arch) =
         en_prod (en_list rn_eng)
                 (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num))
                 (xrun fuel st szs arch)) /\
     (!p. p <= 3 ==> !fuel st arch. inv3 p arch st (xrun fuel st (upt 3 (SUC (maxGon p))) arch))
     ==> !p fuel hs arch W c W' h' c'.
           p <= 3
           ==> cvall (\g. T) W
           ==> crun (en_list Cexp_num fuel)
                    (Cexp_pair W (Cexp_pair (en_list (en_prod Cexp_num (en_list Cexp_num)) hs)
                                            (Cexp_pair (Cexp_num 1) (Cexp_num c))))
                    (en_list Cexp_num (upt 3 (SUC (maxGon p)))) (en_list (en_list (en_list Cexp_num)) arch) =
               Cexp_pair W' (Cexp_pair h' (Cexp_pair (Cexp_num 1) c'))
           ==> cvall (\g. T) W' /\
               (cvall (covered (garch arch) p) W' ==> cvall (covered (garch arch) p) W)`,
  REPEAT GEN_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 ASSUME_TAC ASSUME_TAC) THEN REPEAT GEN_TAC THEN
  DISCH_TAC THEN DISCH_TAC THEN DISCH_TAC THEN
  FIRST_X_ASSUM(X_CHOOSE_THEN `stk:(graph)list` (CONJUNCTS_THEN2 (SUBST_ALL_TAC o SYM) (K ALL_TAC)) o
                GEN_REWRITE_RULE I [cvall]) THEN
  FIRST_X_ASSUM(MP_TAC o check (is_eq o concl)) THEN
  SUBGOAL_THEN
   `Cexp_pair (en_list rn_eng stk)
              (Cexp_pair (en_list (en_prod Cexp_num (en_list Cexp_num)) hs) (Cexp_pair (Cexp_num 1) (Cexp_num c))) =
    en_prod (en_list rn_eng)
            (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num))
            (stk,hs,T,c)`
   SUBST1_TAC THENL [REWRITE_TAC[P_PAIR; P_BOOL]; ALL_TAC] THEN
  ASM_REWRITE_TAC[] THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `p:num`) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN(MP_TAC o SPECL [`fuel:num list`; `(stk,hs,T,c):(graph)list#((num#(num)list)list#(bool#num))`;
                             `arch:((num list)list)list`]) THEN
  SPEC_TAC(`(xrun:(num)list->(graph)list#((num#(num)list)list#(bool#num))->(num)list->((num list)list)list->
                  (graph)list#((num#(num)list)list#(bool#num)))
            fuel (stk,hs,T,c) (upt 3 (SUC (maxGon p))) arch`,
           `r:(graph)list#((num#(num)list)list#(bool#num))`) THEN
  REWRITE_TAC[FORALL_PAIR_THM] THEN
  MAP_EVERY X_GEN_TAC [`stk':(graph)list`; `hs':(num#(num)list)list`; `ok':bool`; `cnt':num`] THEN
  REWRITE_TAC[inv3; P_PAIR; CV_INJ] THEN
  BOOL_CASES_TAC `ok':bool` THEN REWRITE_TAC[en_bool; CV_INJ; ARITH] THEN
  DISCH_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 (SUBST_ALL_TAC o SYM) (K ALL_TAC)) THEN
  ASM_REWRITE_TAC[CVALL_ENC; RN_ALL_T]);;

print_endline ("RN_LEMMAS_LOADED axioms=" ^ string_of_int (length (axioms())));;
