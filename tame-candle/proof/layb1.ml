(* Layer B, part 1: the typed functions of src/tame2a.sx are the Flyspeck functions (lists, replace, mapAt, betwn,
   nextElem).  Hand proofs in the typed world; the cval side is covered by the generated r_ theorems. *)

let X_LENN = prove
 (`!l. x_lenn l = LENGTH l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_lenn; LENGTH] THEN ARITH_TAC);;
let X_LENF = prove
 (`!l. x_lenf l = LENGTH l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_lenf; LENGTH] THEN ARITH_TAC);;
let X_LENC = prove
 (`!l. x_lenc l = LENGTH l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_lenc; LENGTH] THEN ARITH_TAC);;

let X_APPN = prove
 (`!l m. x_appn l m = APPEND l m`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_appn; APPEND]);;
let X_APPF = prove
 (`!l m. x_appf l m = APPEND l m`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_appf; APPEND]);;
let X_APPC = prove
 (`!l m. x_appc l m = APPEND l m`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_appc; APPEND]);;
let X_APPU = prove
 (`!l m. x_appu l m = APPEND l m`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_appu; APPEND]);;
let X_APPG = prove
 (`!l m. x_appg l m = APPEND l m`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_appg; APPEND]);;

let X_ISNILN = prove
 (`!l. x_isniln l <=> l = []`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_isniln; NOT_CONS_NIL]);;
let X_ISNILF = prove
 (`!l. x_isnilf l <=> l = []`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_isnilf; NOT_CONS_NIL]);;
let X_ISNILG = prove
 (`!l. x_isnilg l <=> l = []`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_isnilg; NOT_CONS_NIL]);;

let X_MEMN = prove
 (`!l x. x_memn l x <=> MEM x l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_memn; MEM]);;

let X_NTHN = prove
 (`!l i. i < LENGTH l ==> x_nthn l i = EL i l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[LENGTH; CONJUNCT1 LT] THEN GEN_TAC THEN
  STRUCT_CASES_TAC(SPEC `i:num` num_CASES) THEN
  REWRITE_TAC[x_nthn; EL; HD; TL; NOT_SUC; SUC_SUB1; LT_SUC] THEN ASM_SIMP_TAC[]);;
let X_NTHC = prove
 (`!l i. i < LENGTH l ==> x_nthc l i = EL i l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[LENGTH; CONJUNCT1 LT] THEN GEN_TAC THEN
  STRUCT_CASES_TAC(SPEC `i:num` num_CASES) THEN
  REWRITE_TAC[x_nthc; EL; HD; TL; NOT_SUC; SUC_SUB1; LT_SUC] THEN ASM_SIMP_TAC[]);;

let X_REVAPP = prove
 (`!l acc. x_revapp l acc = APPEND (REVERSE l) acc`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_revapp; REVERSE; APPEND; GSYM APPEND_ASSOC]);;

let LENGTH_X_TLN = prove
 (`!l. LENGTH (x_tln l) = LENGTH l - 1`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_tln; LENGTH; SUC_SUB1] THEN ARITH_TAC);;

let X_HDOR = prove
 (`!l b. x_hdor l b = if l = [] then b else HD l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_hdor; NOT_CONS_NIL; HD]);;

let X_LASTN = prove
 (`!l. ~(l = []) ==> x_lastn l = LAST l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[NOT_CONS_NIL; x_lastn; LAST; X_ISNILN] THEN
  COND_CASES_TAC THEN ASM_SIMP_TAC[]);;

let X_DROP_IOTA = prove
 (`!n m k. x_drop (iota m n) k = iota (m + k) (n - k)`,
  INDUCT_TAC THEN REWRITE_TAC[iota; x_drop; SUB_0] THEN REPEAT GEN_TAC THEN
  STRUCT_CASES_TAC(SPEC `k:num` num_CASES) THEN
  ASM_REWRITE_TAC[NOT_SUC; SUC_SUB1; ADD_CLAUSES; SUB_0; iota; SUB_SUC]);;

let X_IOTAL = prove
 (`!l m. x_iotal l m = iota m (LENGTH l)`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_iotal; LENGTH; iota; GSYM ADD1]);;

let X_REPLACE = prove
 (`!l x ys. x_replace l x ys = replace x ys l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_replace; replace; X_APPF]);;

let X_UPDREP = prove
 (`!l i x ys. x_updrep l i x ys =
              if i < LENGTH l then list_update l i (replace x ys (EL i l)) else l`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[x_updrep; LENGTH; CONJUNCT1 LT; list_update] THEN REPEAT GEN_TAC THEN
  STRUCT_CASES_TAC(SPEC `i:num` num_CASES) THEN
  ASM_REWRITE_TAC[NOT_SUC; SUC_SUB1; EL; HD; TL; LT_0; LT_SUC; X_REPLACE] THEN
  COND_CASES_TAC THEN REWRITE_TAC[]);;

let X_MAPAT = prove
 (`!ns fls x ys. x_mapat ns fls x ys = replacefacesAt ns x ys fls`,
  REWRITE_TAC[replacefacesAt] THEN LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_mapat; mapAt; X_UPDREP] THEN
  REPEAT GEN_TAC THEN COND_CASES_TAC THEN REWRITE_TAC[]);;

let X_MAPREPLACE = prove
 (`!l x ys. x_mapreplace l x ys = MAP (\fs. replace x ys fs) l`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_mapreplace; MAP; X_REPLACE]);;

let X_MAPCONST = prove
 (`!l x. x_mapconst l x = REPLICATE (LENGTH l) x`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_mapconst; LENGTH; REPLICATE]);;

let X_SPLIT = prove
 (`!l c bs. split_at_rec c bs l = (APPEND bs (x_splitpre l c), x_splitpost l c)`,
  LIST_INDUCT_TAC THEN REWRITE_TAC[split_at_rec; x_splitpre; x_splitpost; APPEND_NIL] THEN
  REPEAT GEN_TAC THEN COND_CASES_TAC THEN ASM_REWRITE_TAC[APPEND_NIL; GSYM APPEND_ASSOC; APPEND]);;

let X_BETWEEN = prove
 (`!vs r1 r2. x_between vs r1 r2 = betwn vs r1 r2`,
  REPEAT GEN_TAC THEN REWRITE_TAC[x_between; betwn; split_at; X_SPLIT; APPEND; X_MEMN; X_APPN; IN_SET_OF_LIST] THEN
  CONV_TAC(DEPTH_CONV let_CONV) THEN COND_CASES_TAC THEN REWRITE_TAC[]);;

let X_NEXTELEM = prove
 (`!l b x. x_nextelem l b x = nextElem l b x`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_nextelem; nextElem; X_HDOR]);;

let X_NEXTV = prove
 (`!f v. ~(FST f = []) ==> x_nextv f v = nextVertex f v`,
  REWRITE_TAC[FORALL_PAIR_THM; x_nextv; nextVertex; X_NEXTELEM; X_HDOR] THEN SIMP_TAC[]);;

let X_HNEW = prove
 (`!l i h1 h2 k. x_hnew l i h1 h2 k = MAP (\j. MIN (h1 + j + 1) (h2 + k - j)) (iota i (LENGTH l))`,
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[x_hnew; LENGTH; iota; MAP; GSYM ADD1] THEN
  REPEAT GEN_TAC THEN CONV_TAC(DEPTH_CONV let_CONV) THEN REWRITE_TAC[MIN; CONS_11; ADD1]);;

print_endline "LAYB1_LOADED";;
