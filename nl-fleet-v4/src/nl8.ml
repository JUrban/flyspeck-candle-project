(* ========================================================================== *)
(* nl8: cell bisection, certificate streams, disjunctions of functions and    *)
(* the top-level soundness theorem.                                           *)
(* ========================================================================== *)

(* ---- bisection of one coordinate ball --------------------------------------- *)

let nl_eleft = new_definition
 `nl_eleft (e:cval) =
    let yp = Cexp_fst (Cexp_fst e) in
    let yn = Cexp_snd (Cexp_fst e) in
    let w = Cexp_snd e in
    let h = Cexp_div (Cexp_add w (Cexp_num 1)) (Cexp_num 2) in
    Cexp_pair
      (Cexp_pair (Cexp_sub (Cexp_add yp h) (Cexp_add yn w))
                 (Cexp_sub (Cexp_add yn w) (Cexp_add yp h)))
      h`;;

let nl_eright = new_definition
 `nl_eright (e:cval) =
    let yp = Cexp_fst (Cexp_fst e) in
    let yn = Cexp_snd (Cexp_fst e) in
    let w = Cexp_snd e in
    let h = Cexp_div (Cexp_add w (Cexp_num 1)) (Cexp_num 2) in
    Cexp_pair
      (Cexp_pair (Cexp_sub (Cexp_add yp w) (Cexp_add yn h))
                 (Cexp_sub (Cexp_add yn h) (Cexp_add yp w)))
      h`;;

let NL_ESPLIT = prove
 (`!s x e. nl_in s x e ==> nl_in s x (nl_eleft e) \/ nl_in s x (nl_eright e)`,
  REPEAT GEN_TAC THEN NL_UNFOLD_TAC [nl_eleft; nl_eright] THEN
  REWRITE_TAC[NL_SUB_SUB; GSYM REAL_OF_NUM_ADD] THEN
  NL_GEN_BALL_TAC ("e","yp","yn","w") THEN REPEAT GEN_TAC THEN
  SUBGOAL_THEN `&w <= &2 * &((w + 1) DIV 2)` MP_TAC THENL
   [REWRITE_TAC[REAL_OF_NUM_MUL; REAL_OF_NUM_LE] THEN ARITH_TAC;
    REAL_ARITH_TAC]);;

(* ---- replacing one coordinate of a cell ------------------------------------- *)

let nl_cell_set k c v =
  let rec go j t =
    if j = k then
      (if k = 6 then v else nl_app2 nl_pairs v (nl_snd t))
    else nl_app2 nl_pairs (nl_fst t) (go (j + 1) (nl_snd t)) in
  go 1 c;;

let nl_cdef k = List.nth nl_cdefs (k - 1);;
let nl_cconst k = rator (lhand (snd (dest_forall (concl (nl_cdef k)))));;

let nl_left =
  let c = `c:cval` and k = `k:cval` in
  let branch j = nl_cell_set j c (mk_comb (`nl_eleft`,nl_cell_path j c)) in
  let rec go j =
    if j = 6 then branch 6
    else list_mk_comb (`Cexp_if`,
           [nl_app2 `Cexp_eq` k (nl_cv_num (Num.num_of_int j));branch j;
            go (j + 1)]) in
  new_definition (mk_eq (`(nl_left:cval->cval->cval) k c`,go 1));;

let nl_right =
  let c = `c:cval` and k = `k:cval` in
  let branch j = nl_cell_set j c (mk_comb (`nl_eright`,nl_cell_path j c)) in
  let rec go j =
    if j = 6 then branch 6
    else list_mk_comb (`Cexp_if`,
           [nl_app2 `Cexp_eq` k (nl_cv_num (Num.num_of_int j));branch j;
            go (j + 1)]) in
  new_definition (mk_eq (`(nl_right:cval->cval->cval) k c`,go 1));;

let NL_DOM_SPLIT = prove
 (`!k c x. x IN interval [nl_dom c]
           ==> x IN interval [nl_dom (nl_left k c)] \/
               x IN interval [nl_dom (nl_right k c)]`,
  let cond j =
    mk_comb (`nl_true`,
      nl_app2 `Cexp_eq` `k:cval` (nl_cv_num (Num.num_of_int j))) in
  let rec cases j =
    if j = 6 then ALL_TAC
    else ASM_CASES_TAC (cond j) THEN ASM_REWRITE_TAC[] THENL
           [ALL_TAC; cases (j + 1)] in
  REPEAT GEN_TAC THEN REWRITE_TAC[nl_left; nl_right; NL_IF] THEN
  cases 1 THEN
  REWRITE_TAC[NL_IN_DOM] THEN
  REWRITE_TAC (nl_cdefs @ [cexp_fst_def; cexp_snd_def]) THEN
  STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
  MATCH_MP_TAC NL_ESPLIT THEN ASM_REWRITE_TAC[]);;

(* ---- several functions --------------------------------------------------------- *)

let nl_encps = define
 `(nl_encps [] = Cexp_num 0) /\
  (nl_encps (CONS (p:(nlins)list) ps) = Cexp_pair (nl_encp p) (nl_encps ps))`;;

let nl_funs = new_definition
 `nl_funs (ps:((nlins)list)list) = MAP (\p. HD (nl_frun p [])) ps`;;

let nl_wfs = new_definition
 `nl_wfs (ps:((nlins)list)list) <=>
    ALL (\p. nl_wfprog p 0 /\ ~(nl_frun p [] = [])) ps`;;

let nl_pass = new_definition
 `nl_pass (ps:((nlins)list)list) (c:cval) <=>
    !x. x IN interval [nl_dom c]
        ==> ITLIST (\f r. f x < &0 \/ r) (nl_funs ps) F`;;

let NL_NTH_PROGS = prove
 (`!ps i. nl_nth (nl_encps ps) i = Cexp_num 0 \/
          ?p. MEM p ps /\ nl_nth (nl_encps ps) i = nl_encp p`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[nl_encps; nl_nth; MEM] THEN
  GEN_TAC THEN REWRITE_TAC[NL_IF] THEN COND_CASES_TAC THENL
   [DISJ2_TAC THEN EXISTS_TAC `h:(nlins)list` THEN REWRITE_TAC[];
    FIRST_X_ASSUM (STRIP_ASSUME_TAC o SPEC `Cexp_sub i (Cexp_num 1)`) THEN
    ASM_REWRITE_TAC[] THEN DISJ2_TAC THEN
    EXISTS_TAC `p:(nlins)list` THEN ASM_REWRITE_TAC[]]);;

let NL_CELLOK_GARBAGE = prove
 (`!c. ~nl_true (nl_cellok c (Cexp_num 0))`,
  REWRITE_TAC[nl_cellok; nl_run; nl_jetok; cexp_fst_def; NL_TRUE_AND;
              NL_TRUE_NUM]);;

let NL_ITLIST_MEM = prove
 (`!ps (p:(nlins)list) x.
     MEM p ps /\ HD (nl_frun p []) x < &0
     ==> ITLIST (\f r. f x < &0 \/ r) (nl_funs ps) F`,
  REWRITE_TAC[nl_funs] THEN LIST_INDUCT_TAC THEN
  REWRITE_TAC[MEM; MAP; ITLIST] THEN REPEAT STRIP_TAC THENL
   [DISJ1_TAC THEN ASM_MESON_TAC[];
    DISJ2_TAC THEN FIRST_X_ASSUM MATCH_MP_TAC THEN
    EXISTS_TAC `p:(nlins)list` THEN ASM_REWRITE_TAC[]]);;

let NL_LEAF_PASS = prove
 (`!ps c i. nl_wfs ps /\ nl_true (nl_cellok c (nl_nth (nl_encps ps) i))
            ==> nl_pass ps c`,
  REPEAT GEN_TAC THEN
  DISJ_CASES_TAC (SPECL [`ps:((nlins)list)list`;`i:cval`] NL_NTH_PROGS) THENL
   [ASM_REWRITE_TAC[NL_CELLOK_GARBAGE]; ALL_TAC] THEN
  FIRST_X_ASSUM (X_CHOOSE_THEN `p:(nlins)list` STRIP_ASSUME_TAC) THEN
  ASM_REWRITE_TAC[nl_wfs; GSYM ALL_MEM; nl_pass] THEN STRIP_TAC THEN
  FIRST_X_ASSUM (MP_TAC o SPEC `p:(nlins)list`) THEN ASM_REWRITE_TAC[] THEN
  STRIP_TAC THEN X_GEN_TAC `x:real^6` THEN DISCH_TAC THEN
  MATCH_MP_TAC NL_ITLIST_MEM THEN EXISTS_TAC `p:(nlins)list` THEN
  ASM_REWRITE_TAC[] THEN
  MP_TAC (SPECL [`c:cval`; `p:(nlins)list`;
                 `HD (nl_frun (p:(nlins)list) [])`;
                 `TL (nl_frun (p:(nlins)list) [])`] NL_CELLOK) THEN
  ASM_REWRITE_TAC[] THEN ANTS_TAC THENL
   [UNDISCH_TAC `~(nl_frun (p:(nlins)list) [] = [])` THEN
    SPEC_TAC (`nl_frun (p:(nlins)list) []`,`l:(real^6->real)list`) THEN
    LIST_INDUCT_TAC THEN REWRITE_TAC[HD; TL];
    DISCH_THEN MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]);;

let NL_PASS_SPLIT = prove
 (`!ps k c. nl_pass ps (nl_left k c) /\ nl_pass ps (nl_right k c)
            ==> nl_pass ps c`,
  REWRITE_TAC[nl_pass] THEN REPEAT STRIP_TAC THEN
  MP_TAC (SPECL [`k:cval`;`c:cval`;`x:real^6`] NL_DOM_SPLIT) THEN
  ASM_REWRITE_TAC[] THEN STRIP_TAC THEN ASM_SIMP_TAC[]);;

(* ---- certificate streams -------------------------------------------------------- *)

let nl_cert = define
 `(nl_cert (Cexp_num z) (stack:cval) (progs:cval) =
     Cexp_if (Cexp_ispair stack) (Cexp_num 0) (Cexp_num 1)) /\
  (nl_cert (Cexp_pair tok rest) stack progs =
     Cexp_if (Cexp_ispair stack)
       (Cexp_if (Cexp_eq (Cexp_fst tok) (Cexp_num 0))
          (Cexp_if (nl_cellok (Cexp_fst stack) (nl_nth progs (Cexp_snd tok)))
             (nl_cert rest (Cexp_snd stack) progs)
             (Cexp_num 0))
          (nl_cert rest
             (Cexp_pair (nl_left (Cexp_snd tok) (Cexp_fst stack))
                (Cexp_pair (nl_right (Cexp_snd tok) (Cexp_fst stack))
                           (Cexp_snd stack)))
             progs))
       (Cexp_num 0))`;;

let nl_allpass = define
 `(nl_allpass (ps:((nlins)list)list) (Cexp_num k) <=> T) /\
  (nl_allpass ps (Cexp_pair c rest) <=> nl_pass ps c /\ nl_allpass ps rest)`;;

let NL_CERT_OK = prove
 (`!ps. nl_wfs ps
        ==> !tokens stack. nl_true (nl_cert tokens stack (nl_encps ps))
                           ==> nl_allpass ps stack`,
  GEN_TAC THEN DISCH_TAC THEN MATCH_MP_TAC cval_INDUCT THEN CONJ_TAC THENL
   [GEN_TAC THEN GEN_TAC THEN NL_CVAL_CASES_TAC `stack:cval` THEN
    REWRITE_TAC[nl_cert; nl_allpass; cexp_ispair_def; cexp_if_def;
                NL_TRUE_NUM; NL_IF] THEN
    CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[NL_TRUE_NUM];
    ALL_TAC] THEN
  MAP_EVERY X_GEN_TAC [`tok:cval`;`rest:cval`] THEN
  DISCH_THEN (ASSUME_TAC o CONJUNCT2) THEN GEN_TAC THEN
  NL_CVAL_CASES_TAC `stack:cval` THEN
  REWRITE_TAC[nl_cert; nl_allpass; cexp_ispair_def; cexp_if_def;
              cexp_fst_def; cexp_snd_def; NL_TRUE_NUM; NL_IF] THEN
  CONV_TAC NUM_REDUCE_CONV THEN REWRITE_TAC[NL_TRUE_NUM] THEN
  REPEAT COND_CASES_TAC THEN REWRITE_TAC[NL_TRUE_NUM] THENL
   [DISCH_TAC THEN CONJ_TAC THENL
     [MATCH_MP_TAC NL_LEAF_PASS THEN
      EXISTS_TAC `Cexp_snd tok` THEN ASM_REWRITE_TAC[];
      FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[]];
    DISCH_THEN (fun th -> FIRST_X_ASSUM (MP_TAC o C MATCH_MP th)) THEN
    REWRITE_TAC[nl_allpass] THEN STRIP_TAC THEN ASM_REWRITE_TAC[] THEN
    MATCH_MP_TAC NL_PASS_SPLIT THEN EXISTS_TAC `Cexp_snd tok` THEN
    ASM_REWRITE_TAC[]]);;

let NL_CERT_SOUND = prove
 (`!ps tokens c.
     nl_wfs ps /\
     nl_true (nl_cert tokens (Cexp_pair c (Cexp_num 0)) (nl_encps ps))
     ==> m_cell_list_pass (nl_funs ps) (nl_dom c)`,
  REPEAT STRIP_TAC THEN
  MP_TAC (SPEC `ps:((nlins)list)list` NL_CERT_OK) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN (MP_TAC o SPECL [`tokens:cval`;`Cexp_pair c (Cexp_num 0)`]) THEN
  ASM_REWRITE_TAC[nl_allpass; nl_pass; M_verifier.m_cell_list_pass]);;

let NL_CERT_COMPUTE = prove
 (`!tokens stack progs.
     nl_cert tokens stack progs =
     Cexp_if (Cexp_ispair tokens)
       (Cexp_if (Cexp_ispair stack)
          (Cexp_if (Cexp_eq (Cexp_fst (Cexp_fst tokens)) (Cexp_num 0))
             (Cexp_if (nl_cellok (Cexp_fst stack)
                         (nl_nth progs (Cexp_snd (Cexp_fst tokens))))
                (nl_cert (Cexp_snd tokens) (Cexp_snd stack) progs)
                (Cexp_num 0))
             (nl_cert (Cexp_snd tokens)
                (Cexp_pair (nl_left (Cexp_snd (Cexp_fst tokens)) (Cexp_fst stack))
                   (Cexp_pair (nl_right (Cexp_snd (Cexp_fst tokens))
                                 (Cexp_fst stack))
                              (Cexp_snd stack)))
                progs))
          (Cexp_num 0))
       (Cexp_if (Cexp_ispair stack) (Cexp_num 0) (Cexp_num 1))`,
  REPEAT GEN_TAC THEN NL_CVAL_CASES_TAC `tokens:cval` THEN
  REWRITE_TAC[nl_cert; cexp_if_def; cexp_ispair_def; cexp_fst_def;
              cexp_snd_def]);;

print_endline "NL8_LOADED";;
