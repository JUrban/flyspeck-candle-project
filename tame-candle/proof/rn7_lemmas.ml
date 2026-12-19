(* rn7_lemmas.ml: the chunk lemmas of rn_lemmas.ml (RUNS.md) for the machine c_run7 / x_run7 of SPEED.md, whose stack
   entries are (graph, (table, facesum)) with table and facesum as unproved advice (type xgt7, invariant inv7).
   Load after sp_layb18.ml (and its predecessors of SPEED.md section 6).  No axioms; two definitions.

     cvall7 P s  <=>  s is the encoding of a list of entries all of which satisfy P
   A chunk (one Kernel.compute call of c_run7 on a segment W of the stack, with its own hints) gives
     cvall7 (\e. T) W' /\ (cvall7 (\e. covered (garch arch) p (FST e)) W' ==> cvall7 (\e. covered (garch arch) p (FST e)) W). *)

let rn_eng7 = new_definition
 `rn_eng7 = en_prod (en_prod (en_list (en_prod (en_list Cexp_num) en_bool))
                             (en_prod Cexp_num (en_prod (en_list (en_list (en_prod (en_list Cexp_num) en_bool)))
                                                        (en_list Cexp_num))))
                    (en_prod (en_list (en_prod Cexp_num (en_prod Cexp_num (en_list Cexp_num)))) Cexp_num)`;;

let cvall7 = new_definition
 `cvall7 (P:xgt7->bool) (s:cval) <=> ?stk. en_list rn_eng7 stk = s /\ ALL P stk`;;

let RN7_ENG_INJ =
  let inj_nlist = MATCH_MP EN_LIST_INJ EN_NUM_INJ in
  let inj_face = MATCH_MP EN_PROD_INJ (CONJ inj_nlist EN_BOOL_INJ) in
  let inj_faces = MATCH_MP EN_LIST_INJ inj_face in
  let inj_graph = MATCH_MP EN_PROD_INJ (CONJ inj_faces (MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ
                    (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_faces) inj_nlist))))) in
  let inj_tab = MATCH_MP EN_LIST_INJ (MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ (MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ inj_nlist)))) in
  let inj_gt = MATCH_MP EN_PROD_INJ (CONJ inj_graph (MATCH_MP EN_PROD_INJ (CONJ inj_tab EN_NUM_INJ))) in
  let th = CONV_RULE (DEPTH_CONV ETA_CONV) inj_gt in
  prove
   (`!x y. rn_eng7 x = rn_eng7 y <=> x = y`,
    REWRITE_TAC[rn_eng7] THEN ACCEPT_TAC th);;

let RN7_STACK_INJ = MATCH_MP EN_LIST_INJ RN7_ENG_INJ;;

let RN7_ALL_T = prove
 (`!l:(xgt7)list. ALL (\e. T) l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[ALL]);;

let CVALL7_NIL = prove
 (`!P. cvall7 P (Cexp_num 0)`,
  GEN_TAC THEN REWRITE_TAC[cvall7] THEN EXISTS_TAC `[]:(xgt7)list` THEN REWRITE_TAC[en_list; ALL]);;

let CVALL7_ENC = prove
 (`!P stk. cvall7 P (en_list rn_eng7 stk) <=> ALL P stk`,
  REPEAT GEN_TAC THEN REWRITE_TAC[cvall7; RN7_STACK_INJ] THEN EQ_TAC THENL
   [DISCH_THEN(X_CHOOSE_THEN `s1:(xgt7)list` (CONJUNCTS_THEN2 (SUBST1_TAC o SYM) ACCEPT_TAC));
    DISCH_TAC THEN EXISTS_TAC `stk:(xgt7)list` THEN ASM_REWRITE_TAC[]]);;

let CVALL7_CONS = prove
 (`!P g r. cvall7 P (Cexp_pair g r) <=> cvall7 P (Cexp_pair g (Cexp_num 0)) /\ cvall7 P r`,
  REPEAT GEN_TAC THEN REWRITE_TAC[cvall7] THEN EQ_TAC THENL
   [DISCH_THEN(X_CHOOSE_THEN `s1:(xgt7)list` MP_TAC) THEN
    STRUCT_CASES_TAC(ISPEC `s1:(xgt7)list` list_CASES) THEN
    REWRITE_TAC[en_list; CV_DIST; GSYM CV_DIST; CV_INJ; ALL] THEN STRIP_TAC THEN CONJ_TAC THENL
     [EXISTS_TAC `[h:xgt7]`; EXISTS_TAC `t:(xgt7)list`] THEN
    ASM_REWRITE_TAC[en_list; ALL; CV_INJ];
    DISCH_THEN(CONJUNCTS_THEN2 (X_CHOOSE_THEN `s1:(xgt7)list` MP_TAC)
                               (X_CHOOSE_THEN `s2:(xgt7)list` STRIP_ASSUME_TAC)) THEN
    STRUCT_CASES_TAC(ISPEC `s1:(xgt7)list` list_CASES) THEN
    REWRITE_TAC[en_list; CV_DIST; GSYM CV_DIST; CV_INJ; ALL] THEN STRIP_TAC THEN
    EXISTS_TAC `CONS (h:xgt7) s2` THEN ASM_REWRITE_TAC[en_list; ALL; CV_INJ]]);;

(* cutting a segment: B = g1 :: ... :: gm :: R,  A = g1 :: ... :: gm :: nil *)
let RN7_SPLIT_BASE = prove
 (`!P R. cvall7 P R <=> cvall7 P (Cexp_num 0) /\ cvall7 P R`,
  REWRITE_TAC[CVALL7_NIL]);;

let RN7_SPLIT_STEP = prove
 (`!P g A R B. (cvall7 P B <=> cvall7 P A /\ cvall7 P R)
               ==> (cvall7 P (Cexp_pair g B) <=> cvall7 P (Cexp_pair g A) /\ cvall7 P R)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN
  GEN_REWRITE_TAC LAND_CONV [CVALL7_CONS] THEN GEN_REWRITE_TAC (RAND_CONV o LAND_CONV) [CVALL7_CONS] THEN
  ASM_REWRITE_TAC[CONJ_ASSOC]);;

(* One chunk, for any run function crun/xrun with a refinement theorem of the shape of r_run7 and an invariant
   theorem of the shape of RUN7_INV. *)
let RN7_CHUNK_GEN = prove
 (`!crun xrun.
     (!fuel st szs arch.
         crun (en_list Cexp_num fuel)
              (en_prod (en_list rn_eng7)
                 (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num)) st)
              (en_list Cexp_num szs) (en_list (en_list (en_list Cexp_num)) arch) =
         en_prod (en_list rn_eng7)
                 (en_prod (en_list (en_prod Cexp_num (en_list Cexp_num))) (en_prod en_bool Cexp_num))
                 (xrun fuel st szs arch)) /\
     (!p. p <= 3 ==> !fuel st arch. inv7 p arch st (xrun fuel st (upt 3 (SUC (maxGon p))) arch))
     ==> !p fuel hs arch W c W' h' c'.
           p <= 3
           ==> cvall7 (\e. T) W
           ==> crun (en_list Cexp_num fuel)
                    (Cexp_pair W (Cexp_pair (en_list (en_prod Cexp_num (en_list Cexp_num)) hs)
                                            (Cexp_pair (Cexp_num 1) (Cexp_num c))))
                    (en_list Cexp_num (upt 3 (SUC (maxGon p)))) (en_list (en_list (en_list Cexp_num)) arch) =
               Cexp_pair W' (Cexp_pair h' (Cexp_pair (Cexp_num 1) c'))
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
  REWRITE_TAC[inv7; P_PAIR; CV_INJ] THEN
  BOOL_CASES_TAC `ok':bool` THEN REWRITE_TAC[en_bool; CV_INJ; ARITH] THEN
  DISCH_TAC THEN DISCH_THEN(CONJUNCTS_THEN2 (SUBST_ALL_TAC o SYM) (K ALL_TAC)) THEN
  ASM_REWRITE_TAC[CVALL7_ENC; RN7_ALL_T]);;

print_endline ("RN7_LEMMAS_LOADED axioms=" ^ string_of_int (length (axioms())));;
