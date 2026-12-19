(* Layer B, part 5: isomorphism.  Flyspeck's definitions (tame_defs.hl: rotate1, rotate, __cong, inj_on;
   import_tame_classification.hl: ////, #?#, is_pr_Hom, is_pr_Iso, is_Iso, is_iso, iso_fgraph), copied, and the
   soundness of the typed test x_isotest / x_findiso. *)

let rotate1 = new_recursive_definition list_RECURSION
   `rotate1 ([]:A list) = [] /\
     rotate1 ((x:A) :: xs) = APPEND xs [x]`;;

let rotate = new_definition `rotate (n:num) (xs:A list) = (ITER n rotate1) xs`;;

let cong = new_definition `(__cong) (f1:A list) f2 <=> ?n. f2 = rotate n f1`;;

let inj_on = new_definition
  `inj_on (f:A->B) s = ( !x y. (s x /\ s y /\ (f x = f y)) ==> (x = y))`;;

parse_as_infix ("////", (14, "right"));;
let EQ_CLASS = new_definition ` ( //// ) A f = IMAGE (f:A->B) A`;;

parse_as_infix ("#?#",(16,"right"));;
let IMAGE_INFIX = new_definition `(  #?# ) f X = IMAGE (f:A->B) X`;;

let is_pr_Hom = new_definition `is_pr_Hom (phi:A->B) Fs1 Fs2 =
  ((( (MAP phi) #?# Fs1) //// (__cong)) = (Fs2 //// (__cong)))`;;

let is_pr_Iso = new_definition `is_pr_Iso (phi:A->B) Fs1 Fs2 =
 (is_pr_Hom phi Fs1 Fs2 /\ inj_on phi (UNIONS (IMAGE (\ f. set_of_list f) Fs1  )))`;;

let is_Iso = new_definition `is_Iso (phi:A->B) Fs1 Fs2 =
 (is_pr_Iso phi Fs1 Fs2 \/ is_pr_Iso phi Fs1 (REVERSE #?# Fs2))`;;

let is_iso = new_definition `is_iso (phi:A->B) Fs1 Fs2 =
  is_Iso phi (set_of_list Fs1) (set_of_list Fs2)`;;

let iso_fgraph = new_definition `iso_fgraph g1 g2 =
  (? (phi:A->B). is_iso phi g1 g2)`;;

(* ---- rotations ---- *)
let ITER_ADD2 = prove
 (`!m n (f:A->A) x. ITER (m + n) f x = ITER m f (ITER n f x)`,
  INDUCT_TAC THEN ASM_REWRITE_TAC[ADD_CLAUSES; ITER]);;

let ROTATE_ADD = prove
 (`!m n (l:A list). rotate (m + n) l = rotate m (rotate n l)`,
  REWRITE_TAC[rotate; ITER_ADD2]);;

let ROTATE_0 = prove
 (`!l:A list. rotate 0 l = l`,
  REWRITE_TAC[rotate; ITER]);;

let ROTATE_SUC = prove
 (`!n (l:A list). rotate (SUC n) l = rotate n (rotate1 l)`,
  REWRITE_TAC[rotate; ITER_ALT]);;

let ROTATE_NIL = prove
 (`!n. rotate n ([]:A list) = []`,
  INDUCT_TAC THEN ASM_REWRITE_TAC[ROTATE_0; ROTATE_SUC; rotate1]);;

let ROTATE_LENGTH_APPEND = prove
 (`!l m:A list. rotate (LENGTH l) (APPEND l m) = APPEND m l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[LENGTH; ROTATE_0; APPEND; APPEND_NIL; ROTATE_SUC; rotate1] THEN
  GEN_TAC THEN ASM_REWRITE_TAC[GSYM APPEND_ASSOC] THEN REWRITE_TAC[APPEND]);;

let ROTATE_LENGTH = prove
 (`!l:A list. rotate (LENGTH l) l = l`,
  GEN_TAC THEN MP_TAC(ISPECL [`l:A list`; `[]:A list`] ROTATE_LENGTH_APPEND) THEN
  REWRITE_TAC[APPEND_NIL; APPEND]);;

let LENGTH_ROTATE1 = prove
 (`!l:A list. LENGTH (rotate1 l) = LENGTH l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[rotate1; LENGTH; LENGTH_APPEND] THEN ARITH_TAC);;

let LENGTH_ROTATE = prove
 (`!n (l:A list). LENGTH (rotate n l) = LENGTH l`,
  INDUCT_TAC THEN ASM_REWRITE_TAC[ROTATE_0; ROTATE_SUC; LENGTH_ROTATE1]);;

let ROTATE_MULT = prove
 (`!k (l:A list). rotate (k * LENGTH l) l = l`,
  INDUCT_TAC THEN REWRITE_TAC[MULT_CLAUSES; ROTATE_0] THEN GEN_TAC THEN
  ONCE_REWRITE_TAC[ADD_SYM] THEN REWRITE_TAC[ROTATE_ADD] THEN ASM_REWRITE_TAC[ROTATE_LENGTH]);;

(* every rotation can be undone by a rotation *)
let ROTATE_INV = prove
 (`!n (l:A list). ?j. rotate j (rotate n l) = l`,
  REPEAT GEN_TAC THEN EXISTS_TAC `n * (LENGTH (l:A list) - 1) + (if LENGTH l = 0 then 0 else 0)` THEN
  ASM_CASES_TAC `l:A list = []` THENL [ASM_REWRITE_TAC[ROTATE_NIL]; ALL_TAC] THEN
  REWRITE_TAC[ADD_CLAUSES; COND_ID; GSYM ROTATE_ADD] THEN
  SUBGOAL_THEN `n * (LENGTH (l:A list) - 1) + n = n * LENGTH l` SUBST1_TAC THENL
   [SUBGOAL_THEN `~(LENGTH (l:A list) = 0)` MP_TAC THENL [ASM_REWRITE_TAC[LENGTH_EQ_NIL]; ALL_TAC] THEN
    SPEC_TAC(`LENGTH (l:A list)`,`k:num`) THEN INDUCT_TAC THEN REWRITE_TAC[SUC_SUB1; MULT_CLAUSES] THEN ARITH_TAC;
    REWRITE_TAC[ROTATE_MULT]]);;

let CONG_ROT = prove
 (`!n (a:A list). (__cong) (rotate n a) = (__cong) a`,
  REPEAT GEN_TAC THEN REWRITE_TAC[FUN_EQ_THM; cong] THEN X_GEN_TAC `x:A list` THEN EQ_TAC THENL
   [MESON_TAC[ROTATE_ADD]; ALL_TAC] THEN
  DISCH_THEN(X_CHOOSE_THEN `m:num` SUBST1_TAC) THEN
  X_CHOOSE_TAC `j:num` (ISPECL [`n:num`; `a:A list`] ROTATE_INV) THEN
  EXISTS_TAC `m + j:num` THEN ASM_REWRITE_TAC[ROTATE_ADD]);;

(* ---- the typed test ---- *)
let X_ROT1 = prove
 (`!l. x_rot1 l = rotate1 l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_rot1; rotate1; X_APPN]);;

let X_ISROT = prove
 (`!cnt a b. x_isrot cnt a b ==> ?n. b = rotate n a`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_isrot] THEN REPEAT GEN_TAC THEN STRIP_TAC THENL
   [EXISTS_TAC `0` THEN ASM_REWRITE_TAC[ROTATE_0];
    FIRST_X_ASSUM(fun th -> FIRST_X_ASSUM(MP_TAC o MATCH_MP th)) THEN
    DISCH_THEN(X_CHOOSE_TAC `n:num`) THEN EXISTS_TAC `SUC n` THEN ASM_REWRITE_TAC[ROTATE_SUC; X_ROT1]]);;

let X_MAPPHI = prove
 (`!l ph. x_mapphi l ph = MAP (\v. x_nthn ph v) l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_mapphi; MAP]);;

let X_ANYROT = prove
 (`!fs a. x_anyrot fs a ==> ?f'. MEM f' fs /\ ?n. f' = rotate n a`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_anyrot; MEM] THEN REPEAT GEN_TAC THEN STRIP_TAC THENL
   [ASM_MESON_TAC[X_ISROT]; ASM_MESON_TAC[]]);;

let X_ALLMAPPED = prove
 (`!f1 f2 ph. x_allmapped f1 f2 ph
              ==> !f. MEM f f1 ==> ?f'. MEM f' f2 /\ ?n. f' = rotate n (MAP (\v. x_nthn ph v) f)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_allmapped; MEM; X_MAPPHI] THEN REPEAT GEN_TAC THEN STRIP_TAC THEN
  GEN_TAC THEN STRIP_TAC THENL
   [ASM_REWRITE_TAC[] THEN MATCH_MP_TAC X_ANYROT THEN ASM_REWRITE_TAC[];
    ASM_MESON_TAC[]]);;

let X_ANYPRE = prove
 (`!f1 b ph. x_anypre f1 b ph ==> ?f. MEM f f1 /\ ?n. b = rotate n (MAP (\v. x_nthn ph v) f)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_anypre; MEM; X_MAPPHI] THEN REPEAT GEN_TAC THEN STRIP_TAC THENL
   [ASM_MESON_TAC[X_ISROT]; ASM_MESON_TAC[]]);;

let X_ALLHIT = prove
 (`!f2 f1 ph. x_allhit f2 f1 ph
              ==> !b. MEM b f2 ==> ?f. MEM f f1 /\ ?n. b = rotate n (MAP (\v. x_nthn ph v) f)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_allhit; MEM] THEN REPEAT GEN_TAC THEN STRIP_TAC THEN
  GEN_TAC THEN STRIP_TAC THENL
   [ASM_REWRITE_TAC[] THEN MATCH_MP_TAC X_ANYPRE THEN ASM_REWRITE_TAC[];
    ASM_MESON_TAC[]]);;

let ISOPROP_HOM = prove
 (`!f1 f2 ph. x_isoprop f1 f2 ph ==> is_pr_Hom (\v. x_nthn ph v) (set_of_list f1) (set_of_list f2)`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_isoprop; is_pr_Hom; EQ_CLASS; IMAGE_INFIX] THEN
  DISCH_THEN(fun th ->
    let tha = MATCH_MP X_ALLMAPPED (CONJUNCT1 th) and thb = MATCH_MP X_ALLHIT (CONJUNCT2 th) in
    GEN_REWRITE_TAC I [EXTENSION] THEN REWRITE_TAC[IN_IMAGE; IN_SET_OF_LIST] THEN
    X_GEN_TAC `c:num list->bool` THEN EQ_TAC THENL
     [DISCH_THEN(X_CHOOSE_THEN `a:num list` (CONJUNCTS_THEN2 SUBST1_TAC
        (X_CHOOSE_THEN `f:num list` (CONJUNCTS_THEN2 SUBST1_TAC (MP_TAC o MATCH_MP tha))))) THEN
      MESON_TAC[CONG_ROT];
      DISCH_THEN(X_CHOOSE_THEN `b:num list` (CONJUNCTS_THEN2 SUBST1_TAC (MP_TAC o MATCH_MP thb))) THEN
      MESON_TAC[CONG_ROT]]));;

(* injectivity of v |-> nthn ph v below the length of a duplicate-free ph *)
let X_NTHN_MEM = prove
 (`!l i. i < LENGTH l ==> MEM (x_nthn l i) l`,
  SIMP_TAC[X_NTHN; MEM_EL]);;

let UNIQ_NTH = prove
 (`!l i j. uniq l /\ i < LENGTH l /\ j < LENGTH l /\ x_nthn l i = x_nthn l j ==> i = j`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[LENGTH; CONJUNCT1 LT; uniq] THEN REPEAT GEN_TAC THEN
  STRUCT_CASES_TAC(SPEC `i:num` num_CASES) THEN STRUCT_CASES_TAC(SPEC `j:num` num_CASES) THEN
  REWRITE_TAC[x_nthn; NOT_SUC; SUC_SUB1; LT_SUC; SUC_INJ] THEN
  ASM_MESON_TAC[X_NTHN_MEM]);;

let X_UNIQN = prove
 (`!l. x_uniqn l <=> uniq l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_uniqn; uniq; X_MEMN]);;

let X_ALLBELOWF = prove
 (`!fs m. x_allbelowf fs m <=> ALL (\f. ALL (\v. v < m) f) fs`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_allbelowf; ALL; X_ALLBELOW]);;

let X_MAPREV = prove
 (`!fs. x_maprev fs = MAP REVERSE fs`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_maprev; MAP; X_REVAPP; APPEND_NIL]);;

let SET_OF_LIST_MAP2 = prove
 (`!(f:A->B) l. set_of_list (MAP f l) = IMAGE f (set_of_list l)`,
  GEN_TAC THEN LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[MAP; set_of_list; IMAGE_CLAUSES]);;

let ISOTEST_SOUND = prove
 (`!f1 f2 ph. x_isotest f1 f2 ph ==> iso_fgraph f1 f2`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_isotest; iso_fgraph; is_iso; is_Iso; is_pr_Iso; X_UNIQN; X_ALLBELOWF; X_LENN] THEN
  DISCH_THEN(CONJUNCTS_THEN2 STRIP_ASSUME_TAC ASSUME_TAC) THEN EXISTS_TAC `\v. x_nthn ph v` THEN
  SUBGOAL_THEN `inj_on (\v. x_nthn ph v) (UNIONS (IMAGE (\f. set_of_list f) (set_of_list (f1:(num list)list))))`
   ASSUME_TAC THENL
   [REWRITE_TAC[inj_on] THEN REPEAT GEN_TAC THEN
    SUBGOAL_THEN `!x:num. UNIONS (IMAGE (\f. set_of_list f) (set_of_list (f1:(num list)list))) x ==> x < LENGTH (ph:num list)`
     ASSUME_TAC THENL
     [GEN_TAC THEN GEN_REWRITE_TAC LAND_CONV [GSYM IN] THEN
      REWRITE_TAC[IN_UNIONS; IN_IMAGE; IN_SET_OF_LIST] THEN STRIP_TAC THEN
      UNDISCH_TAC `ALL (\f. ALL (\v. v < LENGTH (ph:num list)) f) (f1:(num list)list)` THEN
      REWRITE_TAC[GSYM ALL_MEM] THEN ASM_MESON_TAC[IN_SET_OF_LIST];
      STRIP_TAC THEN MATCH_MP_TAC UNIQ_NTH THEN EXISTS_TAC `ph:num list` THEN ASM_SIMP_TAC[]];
    ALL_TAC] THEN
  FIRST_X_ASSUM(DISJ_CASES_TAC o check (is_disj o concl)) THENL
   [DISJ1_TAC THEN ASM_SIMP_TAC[ISOPROP_HOM];
    DISJ2_TAC THEN ASM_REWRITE_TAC[IMAGE_INFIX; GSYM SET_OF_LIST_MAP2; GSYM X_MAPREV] THEN
    ASM_SIMP_TAC[ISOPROP_HOM]]);;

let X_FINDISO = prove
 (`!arch k f1 ph. x_findiso arch k f1 ph ==> ?y. MEM y arch /\ iso_fgraph f1 y`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_findiso; MEM] THEN REPEAT GEN_TAC THEN
  COND_CASES_TAC THENL [MESON_TAC[ISOTEST_SOUND]; ASM_MESON_TAC[]]);;

let X_MAPFST = prove
 (`!g. x_mapfst (FST g) = fgraph g`,
  REWRITE_TAC[fgraph; faces] THEN GEN_TAC THEN SPEC_TAC(`FST (g:graph)`,`l:(num list#bool)list`) THEN
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_mapfst; MAP]);;

print_endline "LAYB5_LOADED";;
