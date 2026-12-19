(* Layer B, part 7: the enumerator for all polygon sizes 3..6 and the children for every p <= 3. *)

let X_SNOCS = prove
 (`!r xs. x_snocs r xs = MAP (\n. APPEND xs [n]) r`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_snocs; MAP; X_APPN]);;

let X_ENUMAPPEND = prove
 (`!iss nmax. ALL (\is. ~(is = [])) iss
              ==> x_enumappend iss (iota 0 (SUC nmax)) = enumAppend nmax iss`,
  REWRITE_TAC[enumAppend] THEN LIST_INDUCT_TAC THEN REWRITE_TAC[x_enumappend; MAP; flatten; ALL; X_APPU] THEN
  REPEAT STRIP_TAC THEN ASM_SIMP_TAC[X_LASTN; X_SNOCS; X_DROP_IOTA; upt; ADD_CLAUSES]);;

let ENUMBASE_NONEMPTY = prove
 (`!nmax. ALL (\is. ~(is = [])) (enumBase nmax)`,
  REWRITE_TAC[enumBase; ALL_MAP; o_DEF; NOT_CONS_NIL; ALL_T]);;

let ENUMAPPEND_NONEMPTY = prove
 (`!iss nmax. ALL (\is. ~(is = [])) (enumAppend nmax iss)`,
  REWRITE_TAC[enumAppend] THEN LIST_INDUCT_TAC THEN
  ASM_REWRITE_TAC[MAP; flatten; ALL; ALL_APPEND; ALL_MAP; o_DEF; APPEND_EQ_NIL; NOT_CONS_NIL; ALL_T]);;

let POWER_NUM = prove
 (`(!(f:A->A) x. (f POWER 0) x = x) /\ (!(f:A->A) x. (f POWER 1) x = f x) /\
   (!(f:A->A) x. (f POWER 2) x = f (f x)) /\ (!(f:A->A) x. (f POWER 3) x = f (f (f x)))`,
  REWRITE_TAC[ARITH_RULE `1 = SUC 0 /\ 2 = SUC (SUC 0) /\ 3 = SUC (SUC (SUC 0))`; POWER; o_THM; I_THM]);;

let X_ENUMBASE = prove
 (`!nmax. x_singles (iota 0 (SUC nmax)) = enumBase nmax`,
  REWRITE_TAC[X_SINGLES; enumBase; upt; SUB_0]);;

let X_ENUMAPPEND1 = prove
 (`!nmax. x_enumappend (enumBase nmax) (iota 0 (SUC nmax)) = enumAppend nmax (enumBase nmax)`,
  GEN_TAC THEN MATCH_MP_TAC X_ENUMAPPEND THEN REWRITE_TAC[ENUMBASE_NONEMPTY]);;

let X_ENUMAPPEND2 = prove
 (`!nmax iss. x_enumappend (enumAppend nmax iss) (iota 0 (SUC nmax)) = enumAppend nmax (enumAppend nmax iss)`,
  REPEAT GEN_TAC THEN MATCH_MP_TAC X_ENUMAPPEND THEN REWRITE_TAC[ENUMAPPEND_NONEMPTY]);;

let X_ENUM = prove
 (`!inner outer. 3 <= inner /\ inner <= 6
                 ==> x_enum inner (iota 0 (SUC (outer - 2))) (outer - 1) = enumerator inner outer`,
  REPEAT GEN_TAC THEN
  DISCH_THEN(fun th -> SUBGOAL_THEN `inner = 3 \/ inner = 4 \/ inner = 5 \/ inner = 6` MP_TAC THENL
     [MP_TAC th THEN ARITH_TAC; ALL_TAC]) THEN
  STRIP_TAC THEN ASM_REWRITE_TAC[x_enum; enumerator] THEN CONV_TAC NUM_REDUCE_CONV THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN
  REWRITE_TAC[POWER_NUM; X_ENUMBASE; X_ENUMAPPEND1; X_ENUMAPPEND2; X_WRAP]);;

let X_GENSIZES = prove
 (`!szs g f v.
      vok g f /\ hok g f /\ MEM v (FST f) /\ ALL (\i. 3 <= i /\ i <= 6) szs /\
      x_enoks szs (iota 0 (SUC (LENGTH (FST f) - 2))) (LENGTH (FST f) - 1) (LENGTH (FST f))
      ==> x_gensizes szs g f (x_orbit (FST f) f v) (iota 0 (SUC (LENGTH (FST f) - 2))) (LENGTH (FST f) - 1) =
          flatten (MAP (\i. generatePolygon i v f g) szs)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_gensizes; x_enoks; MAP; flatten; ALL; X_APPG; X_ENOK] THEN
  REPEAT GEN_TAC THEN STRIP_TAC THEN
  FIRST_X_ASSUM(MP_TAC o SPECL [`g:graph`; `f:num list#bool`; `v:num`]) THEN ASM_REWRITE_TAC[] THEN
  DISCH_THEN SUBST1_TAC THEN AP_THM_TAC THEN AP_TERM_TAC THEN
  UNDISCH_TAC `ALL (\is. ALL (\k. k < LENGTH (FST (f:num list#bool))) is)
                   (x_enum h (iota 0 (SUC (LENGTH (FST f) - 2))) (LENGTH (FST f) - 1))` THEN
  ASM_SIMP_TAC[X_ENUM] THEN DISCH_TAC THEN
  MP_TAC(SPECL [`enumerator h (LENGTH (FST (f:num list#bool)))`; `g:graph`; `f:num list#bool`; `v:num`]
     X_GENPOLY) THEN
  ASM_REWRITE_TAC[GSYM AND_ALL; ENUM_NONEMPTY] THEN DISCH_THEN SUBST1_TAC THEN
  REWRITE_TAC[generatePolygon] THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[]);;

let SIZES_OK = prove
 (`!p. p <= 3 ==> ALL (\i. 3 <= i /\ i <= 6) (upt 3 (SUC (maxGon p)))`,
  REWRITE_TAC[GSYM ALL_MEM; upt; maxGon; MEM_IOTA] THEN ARITH_TAC);;

print_endline "LAYB7_LOADED";;
