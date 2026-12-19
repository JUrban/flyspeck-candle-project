(* rn_lemmas.ml: lemmas for CHUNKED runs of the worklist machine (RUNS.md).
   Load after layb12 (checkpoint tproof6).  No axioms, no new constants besides two definitions.

   The chain of chunk theorems lives at the cval level, so a stack is never decoded between chunks:
     cvall P s  <=>  s is the encoding of a list of graphs all of which satisfy P
   A chunk (one Kernel.compute call of c_run2 on a segment W of the stack, with its own hints) gives
     cvall (\g. T) W' /\ (cvall (covered (garch arch) p) W' ==> cvall (covered (garch arch) p) W)
   and a stack segment can be cut in two (RN_SPLIT_STEP), so that only its top part is passed to the next call. *)

let rn_eng = new_definition
 `rn_eng = en_prod (en_list (en_prod (en_list Cexp_num) en_bool))
                   (en_prod Cexp_num (en_prod (en_list (en_list (en_prod (en_list Cexp_num) en_bool))) (en_list Cexp_num)))`;;

let cvall = new_definition
 `cvall (P:graph->bool) (s:cval) <=> ?stk. en_list rn_eng stk = s /\ ALL P stk`;;

let RN_ENG_INJ =
  let inj_nlist = MATCH_MP EN_LIST_INJ EN_NUM_INJ in
  let inj_face = MATCH_MP EN_PROD_INJ (CONJ inj_nlist EN_BOOL_INJ) in
  let inj_faces = MATCH_MP EN_LIST_INJ inj_face in
  let inj_graph = MATCH_MP EN_PROD_INJ (CONJ inj_faces (MATCH_MP EN_PROD_INJ (CONJ EN_NUM_INJ
                    (MATCH_MP EN_PROD_INJ (CONJ (MATCH_MP EN_LIST_INJ inj_faces) inj_nlist))))) in
  let th = CONV_RULE (DEPTH_CONV ETA_CONV) inj_graph in
  prove
   (`!x y. rn_eng x = rn_eng y <=> x = y`,
    REWRITE_TAC[rn_eng] THEN ACCEPT_TAC th);;

let RN_STACK_INJ = MATCH_MP EN_LIST_INJ RN_ENG_INJ;;

let RN_ALL_T = prove
 (`!l:(graph)list. ALL (\g. T) l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[ALL]);;

let CVALL_NIL = prove
 (`!P. cvall P (Cexp_num 0)`,
  GEN_TAC THEN REWRITE_TAC[cvall] THEN EXISTS_TAC `[]:(graph)list` THEN REWRITE_TAC[en_list; ALL]);;

let CVALL_ENC = prove
 (`!P stk. cvall P (en_list rn_eng stk) <=> ALL P stk`,
  REPEAT GEN_TAC THEN REWRITE_TAC[cvall; RN_STACK_INJ] THEN EQ_TAC THENL
   [DISCH_THEN(X_CHOOSE_THEN `s1:(graph)list` (CONJUNCTS_THEN2 (SUBST1_TAC o SYM) ACCEPT_TAC));
    DISCH_TAC THEN EXISTS_TAC `stk:(graph)list` THEN ASM_REWRITE_TAC[]]);;

let CVALL_CONS = prove
 (`!P g r. cvall P (Cexp_pair g r) <=> cvall P (Cexp_pair g (Cexp_num 0)) /\ cvall P r`,
  REPEAT GEN_TAC THEN REWRITE_TAC[cvall] THEN EQ_TAC THENL
   [DISCH_THEN(X_CHOOSE_THEN `s1:(graph)list` MP_TAC) THEN
    STRUCT_CASES_TAC(ISPEC `s1:(graph)list` list_CASES) THEN
    REWRITE_TAC[en_list; CV_DIST; GSYM CV_DIST; CV_INJ; ALL] THEN STRIP_TAC THEN CONJ_TAC THENL
     [EXISTS_TAC `[h:graph]`; EXISTS_TAC `t:(graph)list`] THEN
    ASM_REWRITE_TAC[en_list; ALL; CV_INJ];
    DISCH_THEN(CONJUNCTS_THEN2 (X_CHOOSE_THEN `s1:(graph)list` MP_TAC)
                               (X_CHOOSE_THEN `s2:(graph)list` STRIP_ASSUME_TAC)) THEN
    STRUCT_CASES_TAC(ISPEC `s1:(graph)list` list_CASES) THEN
    REWRITE_TAC[en_list; CV_DIST; GSYM CV_DIST; CV_INJ; ALL] THEN STRIP_TAC THEN
    EXISTS_TAC `CONS (h:graph) s2` THEN ASM_REWRITE_TAC[en_list; ALL; CV_INJ]]);;

(* cutting a segment: B = g1 :: ... :: gm :: R,  A = g1 :: ... :: gm :: nil *)
let RN_SPLIT_BASE = prove
 (`!P R. cvall P R <=> cvall P (Cexp_num 0) /\ cvall P R`,
  REWRITE_TAC[CVALL_NIL]);;

let RN_SPLIT_STEP = prove
 (`!P g A R B. (cvall P B <=> cvall P A /\ cvall P R)
               ==> (cvall P (Cexp_pair g B) <=> cvall P (Cexp_pair g A) /\ cvall P R)`,
  REPEAT GEN_TAC THEN DISCH_TAC THEN
  GEN_REWRITE_TAC LAND_CONV [CVALL_CONS] THEN GEN_REWRITE_TAC (RAND_CONV o LAND_CONV) [CVALL_CONS] THEN
  ASM_REWRITE_TAC[CONJ_ASSOC]);;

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
