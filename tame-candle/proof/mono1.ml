(* Monotonicity of one generation step, part 1: lists.
   lsub l l'  = multiset inclusion, stated through sums:  !w. sumn (MAP w l) <= sumn (MAP w l'). *)

let G_SEL = prove
 (`faces (Graph fs n Fs h) = fs /\ countVertices (Graph fs n Fs h) = n /\
   faceListAt (Graph fs n Fs h) = Fs /\ heights (Graph fs n Fs h) = h`,
  REWRITE_TAC[faces; countVertices_def; faceListAt; heights; GRAPH]);;

let SUMN_APPEND = prove
 (`!a b. sumn (APPEND a b) = sumn a + sumn b`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[APPEND; sumn; ADD_CLAUSES; ADD_ASSOC]);;

let lsub = new_definition
 `lsub (l:A list) l' <=> !w. sumn (MAP w l) <= sumn (MAP w l')`;;

let LSUB_REFL = prove
 (`!l:A list. lsub l l`,
  REWRITE_TAC[lsub; LE_REFL]);;

let LSUB_TRANS = prove
 (`!a b c:A list. lsub a b /\ lsub b c ==> lsub a c`,
  REWRITE_TAC[lsub] THEN MESON_TAC[LE_TRANS]);;

let LSUB_CONS = prove
 (`!a b (x:A). lsub a b ==> lsub (CONS x a) (CONS x b)`,
  REWRITE_TAC[lsub; MAP; sumn; LE_ADD_LCANCEL] THEN MESON_TAC[]);;

let LSUB_CONS_R = prove
 (`!a b (x:A). lsub a b ==> lsub a (CONS x b)`,
  REWRITE_TAC[lsub; MAP; sumn] THEN MESON_TAC[LE_TRANS; LE_ADDR]);;

let LSUB_APPEND_R = prove
 (`!a b:A list. lsub b (APPEND a b)`,
  REWRITE_TAC[lsub; MAP_APPEND; SUMN_APPEND; LE_ADDR]);;

let SUMN_MAP_FILTER = prove
 (`!l (P:A->bool) w. sumn (MAP w (FILTER P l)) = sumn (MAP (\y. if P y then w y else 0) l)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[FILTER; MAP; sumn] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[MAP; sumn; ADD_CLAUSES]);;

let LSUB_FILTER = prove
 (`!a b (P:A->bool). lsub a b ==> lsub (FILTER P a) (FILTER P b)`,
  REWRITE_TAC[lsub; SUMN_MAP_FILTER] THEN MESON_TAC[]);;

let SUMN_MAP_ONE = prove
 (`!l:A list. sumn (MAP (\y. 1) l) = LENGTH l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[MAP; sumn; LENGTH] THEN ARITH_TAC);;

let LSUB_LENGTH = prove
 (`!a b:A list. lsub a b ==> LENGTH a <= LENGTH b`,
  REWRITE_TAC[lsub] THEN MESON_TAC[SUMN_MAP_ONE]);;

let SUMN_MAP_IND = prove
 (`!l (x:A). sumn (MAP (\y. if y = x then 1 else 0) l) = 0 <=> ~MEM x l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[MAP; sumn; MEM] THEN GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[ADD_CLAUSES; ADD_EQ_0; ARITH] THEN ASM_MESON_TAC[]);;

(* ---- replace ---- *)

let REPLACE_NOT_MEM = prove
 (`!l (x:A) ys. ~MEM x l ==> replace x ys l = l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[replace; MEM; DE_MORGAN_THM] THEN
  REPEAT STRIP_TAC THEN COND_CASES_TAC THENL [ASM_MESON_TAC[]; ASM_SIMP_TAC[]]);;

let LENGTH_REPLACE = prove
 (`!l (x:A) ys. 1 <= LENGTH ys ==> LENGTH l <= LENGTH (replace x ys l)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[replace; LENGTH; LE_REFL] THEN
  REPEAT STRIP_TAC THEN COND_CASES_TAC THEN ASM_SIMP_TAC[LENGTH; LENGTH_APPEND; LE_SUC] THEN
  ASM_ARITH_TAC);;

let FILTER_NONE = prove
 (`!l (P:A->bool). ALL (\y. ~P y) l ==> FILTER P l = []`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[ALL; FILTER] THEN REPEAT STRIP_TAC THEN ASM_SIMP_TAC[]);;

let LSUB_FILTER_REPLACE = prove
 (`!l (x:A) ys P. ~P x ==> lsub (FILTER P l) (FILTER P (replace x ys l))`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[replace; FILTER; LSUB_REFL] THEN
  REPEAT STRIP_TAC THEN ASM_CASES_TAC `h:A = x` THENL
   [ASM_REWRITE_TAC[FILTER_APPEND; LSUB_APPEND_R];
    ASM_REWRITE_TAC[FILTER] THEN COND_CASES_TAC THEN REWRITE_TAC[] THENL
     [MATCH_MP_TAC LSUB_CONS THEN FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[];
      FIRST_X_ASSUM MATCH_MP_TAC THEN ASM_REWRITE_TAC[]]]);;

(* a nonfinal face replaced by nonfinal faces: the final part of the list is unchanged *)
let FILTER_REPLACE_SAME = prove
 (`!l (x:A) ys P. ~P x /\ ALL (\y. ~P y) ys ==> FILTER P (replace x ys l) = FILTER P l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[replace; FILTER] THEN
  REPEAT STRIP_TAC THEN COND_CASES_TAC THENL
   [ASM_SIMP_TAC[FILTER_APPEND; FILTER_NONE; APPEND];
    REWRITE_TAC[FILTER] THEN COND_CASES_TAC THEN ASM_SIMP_TAC[]]);;

(* ---- the relation between the face lists at one vertex ---- *)

let fq = new_definition
 `fq (l:(A#bool)list) l' <=>
     LENGTH l <= LENGTH l' /\ lsub (FILTER SND l) (FILTER SND l') /\ (ALL SND l ==> l' = l)`;;

let FQ_REFL = prove
 (`!l:(A#bool)list. fq l l`,
  REWRITE_TAC[fq; LE_REFL; LSUB_REFL]);;

let FQ_TRANS = prove
 (`!a b c:(A#bool)list. fq a b /\ fq b c ==> fq a c`,
  REWRITE_TAC[fq] THEN REPEAT STRIP_TAC THENL
   [ASM_MESON_TAC[LE_TRANS]; ASM_MESON_TAC[LSUB_TRANS]; ASM_MESON_TAC[]]);;

let FQ_REPLACE = prove
 (`!l (x:A#bool) ys. ~SND x /\ 1 <= LENGTH ys ==> fq l (replace x ys l)`,
  REPEAT STRIP_TAC THEN REWRITE_TAC[fq] THEN REPEAT CONJ_TAC THENL
   [ASM_SIMP_TAC[LENGTH_REPLACE];
    MATCH_MP_TAC LSUB_FILTER_REPLACE THEN ASM_REWRITE_TAC[];
    REWRITE_TAC[GSYM ALL_MEM] THEN DISCH_TAC THEN MATCH_MP_TAC REPLACE_NOT_MEM THEN
    ASM_MESON_TAC[]]);;

(* ---- list_update and mapAt ---- *)

let LENGTH_LIST_UPDATE = prove
 (`!xs i (v:A). LENGTH (list_update xs i v) = LENGTH xs`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[list_update; LENGTH] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THEN ASM_REWRITE_TAC[LENGTH]);;

let EL_LIST_UPDATE = prove
 (`!xs i j (v:A). j < LENGTH xs ==> EL j (list_update xs i v) = if j = i then v else EL j xs`,
  LIST_INDUCT_TAC THENL [REWRITE_TAC[LENGTH; LT]; ALL_TAC] THEN
  REPEAT GEN_TAC THEN REWRITE_TAC[list_update; LENGTH] THEN
  ASM_CASES_TAC `i = 0` THEN ASM_REWRITE_TAC[] THEN
  STRUCT_CASES_TAC(SPEC `j:num` num_CASES) THEN REWRITE_TAC[EL; HD; TL; NOT_SUC; LT_SUC] THENL
   [ASM_SIMP_TAC[ARITH_RULE `~(i = 0) ==> ~(0 = i)`];
    DISCH_TAC THEN ASM_SIMP_TAC[] THEN
    SUBGOAL_THEN `(SUC n = i) <=> (n = i - 1)` (fun th -> REWRITE_TAC[th]) THEN
    UNDISCH_TAC `~(i = 0)` THEN ARITH_TAC]);;

let MAPAT_REL = prove
 (`!(Q:A->A->bool) f.
      (!x. Q x x) /\ (!x y z. Q x y /\ Q y z ==> Q x z) /\ (!x. Q x (f x))
      ==> !ns xs. LENGTH (mapAt ns f xs) = LENGTH xs /\
                  (!v. v < LENGTH xs ==> Q (EL v xs) (EL v (mapAt ns f xs)))`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[mapAt] THEN
  GEN_TAC THEN COND_CASES_TAC THEN ASM_REWRITE_TAC[LENGTH_LIST_UPDATE] THEN
  REPEAT STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPEC `list_update xs h ((f:A->A) (EL h xs))`) THEN
  REWRITE_TAC[LENGTH_LIST_UPDATE] THEN
  DISCH_THEN(MP_TAC o SPEC `v:num` o CONJUNCT2) THEN ASM_SIMP_TAC[EL_LIST_UPDATE] THEN
  COND_CASES_TAC THEN ASM_MESON_TAC[]);;

let FQ_REPLACEFACESAT = prove
 (`!ns (x:(A)list#bool) ys Fs.
      ~SND x /\ 1 <= LENGTH ys
      ==> LENGTH (replacefacesAt ns x ys Fs) = LENGTH Fs /\
          (!v. v < LENGTH Fs ==> fq (EL v Fs) (EL v (replacefacesAt ns x ys Fs)))`,
  REPEAT GEN_TAC THEN STRIP_TAC THEN REWRITE_TAC[replacefacesAt] THEN
  MP_TAC(ISPECL [`fq:((A)list#bool)list->((A)list#bool)list->bool`;
                 `replace (x:(A)list#bool) ys`] MAPAT_REL) THEN
  ANTS_TAC THENL
   [REWRITE_TAC[FQ_REFL] THEN CONJ_TAC THENL [MESON_TAC[FQ_TRANS]; ASM_SIMP_TAC[FQ_REPLACE]];
    DISCH_THEN(fun th -> REWRITE_TAC[th])]);;

print_endline "MONO1_LOADED";;
