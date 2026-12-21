(* fsbridge.ml (first version generated from port/defs_names.txt, then edited by hand).  For the full-build session, IN PLACE OF proof/defs.ml:
   every ML name that proof/defs.ml binds is bound here to a theorem about FLYSPECK'S OWN constant, obtained from
   Flyspeck's definition by rewriting its notation (ssreflect map / filter, the infix #!#, ~=) into the core
   notation that the tame development was written in.  No definition, no axiom.
   port/defs_sigs.ml then prints the signature of each; they must equal the signatures of proof/defs.ml's
   theorems in the small tame session. *)
parse_as_infix ("::", (12, "right"));;
override_interface ("::", `CONS`);;
parse_as_infix("POWER",(24,"right"));;
new_type_abbrev("face",`:(num)list#bool`);;
new_type_abbrev("graph",`:((num)list#bool)list#num#(((num)list#bool)list)list#(num)list`);;

let KS_MAP_EQ = prove
 (`map = (MAP:(A->B)->(A)list->(B)list)`,
  REWRITE_TAC[FUN_EQ_THM] THEN GEN_TAC THEN LIST_INDUCT_TAC THEN
  ASM_REWRITE_TAC[Seq.map; MAP]);;
let KS_FILTER_EQ = prove
 (`filter = (FILTER:(A->bool)->(A)list->(A)list)`,
  REWRITE_TAC[FUN_EQ_THM] THEN GEN_TAC THEN LIST_INDUCT_TAC THEN
  ASM_REWRITE_TAC[Seq.filter; FILTER]);;
let ks_fs_rules = [KS_MAP_EQ; KS_FILTER_EQ; Tame_defs2.C_EL; Tame_defs2.not_equal];;
let ks_fs th = PURE_REWRITE_RULE ks_fs_rules th;;

let ITER = prove
 (`(!f (x:A). ITER 0 f x = x) /\ (!f n (x:A). ITER (SUC n) f x = f (ITER n f x))`,
  REWRITE_TAC[ITER]);;
let sumn = prove
 (`sumn [] = 0 /\ sumn (CONS (x:num) xs) = x + sumn xs`,
  REWRITE_TAC[Seq.sumn; Seq.foldr]);;
let flatten = prove
 (`flatten ([]:(A list)list) = [] /\ flatten (CONS (x:A list) xs) = APPEND x (flatten xs)`,
  REWRITE_TAC[Seq.flatten; Seq.foldr; Seq.cat; APPEND] THEN
  SPEC_TAC (`flatten (xs:(A list)list)`,`l:A list`) THEN SPEC_TAC (`x:A list`,`x:A list`) THEN
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[Seq.cat; APPEND]);;

(* RTC_RULES and RTC_INDUCT are the library's (Library/rstc.ml), alpha-equivalent to the theorems that
   new_inductive_definition gives in proof/defs.ml.  The library's RTC_CASES is a different statement; the form of
   proof/defs.ml is proved here (no proof file uses it). *)
let RTC_CASES = prove
 (`!R (a0:A) a1. RTC R a0 a1 <=> R a0 a1 \/ a1 = a0 \/ (?y. RTC R a0 y /\ RTC R y a1)`,
  MESON_TAC[RTC_RULES; RTC_CASES]);;

let the = ks_fs Tame_defs.the;;
let minimal_el = ks_fs Tame_defs.minimal_el;;
let replace = ks_fs Tame_defs.replace;;
let split_at_rec = ks_fs Tame_defs.split_at_rec;;
let split_at = ks_fs Tame_defs.split_at;;
let betwn = ks_fs Tame_defs.betwn;;
let nextElem = ks_fs Tame_defs.nextElem;;
let nextVertex = ks_fs Tame_defs.nextVertex;;
let nextVertices = ks_fs Tame_defs.nextVertices;;
let faces = ks_fs Tame_defs.faces;;
let FACE = ks_fs Tame_defs.FACE;;
let FACES = ks_fs Tame_defs.FACES;;
let GRAPH = ks_fs Tame_defs.GRAPH;;
let setFinal = ks_fs Tame_defs.setFinal;;
let countVertices_def = ks_fs Tame_defs.countVertices_def;;
let iota = ks_fs Tame_defs.iota;;
let upt = ks_fs Tame_defs.upt;;
let vertices_graph = ks_fs Tame_defs.vertices_graph;;
let vertices_set2 = ks_fs Tame_defs.vertices_set2;;
let faceListAt = ks_fs Tame_defs.faceListAt;;
let facesAt = ks_fs Tame_defs.facesAt;;
let heights = ks_fs Tame_defs.heights;;
let graphl = ks_fs Tame_defs.graphl;;
let finals = ks_fs Tame_defs.finals;;
let nonFinals = ks_fs Tame_defs.nonFinals;;
let finalGraph = ks_fs Tame_defs.finalGraph;;
let makeFaceFinalFaceList = ks_fs Tame_defs.makeFaceFinalFaceList;;
let makeFaceFinal = ks_fs Tame_defs.makeFaceFinal;;
let fgraph = ks_fs Tame_defs.fgraph;;
let neighbors = ks_fs Tame_defs.neighbors;;
let directedLength = ks_fs Tame_defs.directedLength;;
let maxGon = ks_fs Tame_defs.maxGon;;
let seed_def = ks_fs Tame_defs.SEED;;
let RTranCl = ks_fs Tame_defs.RTranCl;;
let list_update = ks_fs Tame_defs2.list_update;;
let mapAt = ks_fs Tame_defs2.mapAt;;
let hideDupsRec = ks_fs Tame_defs2.hideDupsRec;;
let hideDups = ks_fs Tame_defs2.hideDups;;
let indexToVertexList = ks_fs Tame_defs2.indexToVertexList;;
let height = ks_fs Tame_defs2.height;;
let heightsNewVertices = ks_fs Tame_defs2.heightsNewVertices;;
let minimalFace = ks_fs Tame_defs2.minimalFace;;
let minimalVertex = ks_fs Tame_defs2.minimalVertex;;
let split_face = ks_fs Tame_defs2.split_face;;
let replacefacesAt = ks_fs Tame_defs2.replacefacesAt;;
let duplicateEdge = ks_fs Tame_defs2.duplicateEdge;;
let containsUnacceptableEdgeSnd = ks_fs Tame_defs2.containsUnacceptableEdgeSnd;;
let containsUnacceptableEdge = ks_fs Tame_defs2.containsUnacceptableEdge;;
let containsDuplicateEdge = ks_fs Tame_defs2.containsDuplicateEdge;;
let splitFace = ks_fs Tame_defs2.splitFace;;
let subdivFace0 = ks_fs Tame_defs2.subdivFace0;;
let subdivFace = ks_fs Tame_defs2.subdivFace;;
let POWER = ks_fs Hypermap.POWER;;
let enumBase = ks_fs Tame_defs2.enumBase;;
let enumAppend = ks_fs Tame_defs2.enumAppend;;
let enumerator = ks_fs Tame_defs2.enumerator;;
let generatePolygon = ks_fs Tame_defs2.generatePolygon;;
let next_plane = ks_fs Tame_defs2.next_plane;;
let planeGraphsP_def = ks_fs Tame_defs2.PlaneGraphsP;;
let planeGraphs_def = ks_fs Tame_defs2.PlaneGraphs;;
let degree = ks_fs Import_tame_classification.degree;;
let tri = ks_fs Import_tame_classification.tri;;
let quad = ks_fs Import_tame_classification.quad;;
let except = ks_fs Import_tame_classification.except;;
let vertextype = ks_fs Import_tame_classification.vertextype;;
let squanderTarget = ks_fs Import_tame_classification.squanderTarget;;
let excessTCount = ks_fs Import_tame_classification.excessTCount;;
let squanderVertex = ks_fs Import_tame_classification.squanderVertex;;
let squanderFace = ks_fs Import_tame_classification.squanderFace;;
let admissible1 = ks_fs Import_tame_classification.admissible1;;
let admissible2 = ks_fs Import_tame_classification.admissible2;;
let triangle = ks_fs Import_tame_classification.triangle;;
let admissible3 = ks_fs Import_tame_classification.admissible3;;
let admissible' = ks_fs Import_tame_classification.admissible';;
let tame9a = ks_fs Import_tame_classification.tame9a;;
let tame10 = ks_fs Import_tame_classification.tame10;;
let tame11a = ks_fs Import_tame_classification.tame11a;;
let tame11b = ks_fs Import_tame_classification.tame11b;;
let tame12o = ks_fs Import_tame_classification.tame12o;;
let tame13a = ks_fs Import_tame_classification.tame13a;;
let tame = ks_fs Import_tame_classification.tame;;
print_endline "FSBRIDGE_LOADED";;
