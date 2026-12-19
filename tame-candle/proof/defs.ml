(* Standalone copies of the Flyspeck definitions used by the tame-graph enumeration and by `tame`
   (text_formalization/tame/tame_defs.hl, tame_defs2.hl, import_tame_classification.hl), for proof development in a
   small core session.  Same constant names and the same defining equations; differences are noted (D):
     (D1) new_definition instead of new_definition'; no modules.
     (D2) core MAP / FILTER where the source writes the ssreflect map / filter (equal there by theorems).
     (D3) EL n l written directly where the source uses the infix  l #!# n  (C_EL).
     (D4) sumn is defined here by list recursion (in the source it is the ssreflect foldr addn 0).
     (D5) ITER, RTC come from the HOL Light library there (iterate.ml, Library/rstc.ml); POWER is copied from
          hypermap/hypermap.hl. *)

parse_as_infix ("::", (12, "right"));;
override_interface ("::", `CONS`);;

let ITER = prove_recursive_functions_exist num_RECURSION
  `(!f. ITER 0 f = \x:A. x) /\ (!f n. ITER (SUC n) f = \x:A. f (ITER n f x))`;;
let ITER = new_specification ["ITER"] ITER;;
let ITER = prove
 (`(!f (x:A). ITER 0 f x = x) /\ (!f n (x:A). ITER (SUC n) f x = f (ITER n f x))`,
  REWRITE_TAC[ITER]);;

let RTC_RULES,RTC_INDUCT,RTC_CASES = new_inductive_definition
  `(!x y. R x y ==> RTC R x y) /\
   (!x:A. RTC R x x) /\
   (!x y z. RTC R x y /\ RTC R y z ==> RTC R x z)`;;

let sumn = define `sumn [] = 0 /\ sumn (CONS (x:num) xs) = x + sumn xs`;;

let flatten = define `flatten [] = [] /\ flatten (CONS (x:A list) xs) = APPEND x (flatten xs)`;;

let the = new_definition `the s = @(x:A). (s = SOME x)`;;

let minimal_el = new_recursive_definition list_RECURSION
  `(minimal_el (f:A->num)  [] = CHOICE (UNIV:A->bool)) /\
    (minimal_el (f:A->num) ( (x:A) :: xs) = if (xs= []) then (x:A) else
        (let m = minimal_el f xs in (if(f x <= f m) then x else m)))`;;

let replace = new_recursive_definition list_RECURSION
   `(replace x ys [] = []) /\
     replace x ys ( (z:A) :: zs) =
            if (z = x) then APPEND ys zs else z:: (replace x ys zs)`;;

let split_at_rec = new_recursive_definition list_RECURSION
 `split_at_rec (c:A) bs [] = (bs,[]) /\
   split_at_rec c bs ((a:A) :: xs) =
  if (a = c) then (bs,xs) else split_at_rec c (APPEND bs [a]) xs`;;

let split_at = new_definition `split_at (c:A) xs = split_at_rec c [] xs`;;

let betwn = new_definition `betwn (vs:A list) (ram1:A) (ram2:A) =
    (let (pre1,post1) = split_at ram1 vs in
       if (ram2 IN set_of_list post1) then
         (let (pre2,post2) = split_at ram2 post1 in pre2)
       else (let (pre2,post2) = split_at ram2 pre1 in APPEND post1 pre2))`;;

let nextElem = new_recursive_definition list_RECURSION
  `nextElem [] (b:A) x = b /\
    nextElem (a :: aas) b x =
     if (x=a) then (if (aas = []) then b else HD aas) else nextElem aas b x`;;

let nextVertex = new_definition `nextVertex (vs:num list,f:bool) =
   nextElem vs (HD vs)`;;

let nextVertices = new_definition
 `nextVertices (f:(num list # bool)) (n:num) v =
    ITER n (nextVertex f) v`;;

new_type_abbrev("face",`:(num)list#bool`);;
new_type_abbrev("graph",`:((num)list#bool)list#num#(((num)list#bool)list)list#(num)list`);;

let faces = new_definition
 `faces  = FST:((num)list#bool)list#num#(((num)list#bool)list)list#(num)list ->
    ((num)list#bool)list`;;

let FACE = new_definition  `Face (a:num list) (b:bool) = (a,b)`;;

let FACES = new_definition `Faces g = set_of_list (faces g)`;;

let GRAPH = new_definition
  `Graph (fs:((num list # bool)list)) (n:num) (f:((num list # bool) list) list) (h:num list) =
  (fs,n,f,h)`;;

let setFinal = new_definition `setFinal (vs:num list ,f:bool) = (vs,T)`;;

let countVertices_def = new_definition
  `countVertices (g:((num)list#bool)list#num#(((num)list#bool)list)list#(num)list)
  = FST (SND ( g))`;;

let iota = define `iota m (SUC n) = m :: iota (SUC m) n /\ iota m 0 = []`;;

let upt = new_definition `upt i j = iota i (j-i)`;;

let vertices_graph = new_definition
 `vertices_graph g = upt 0 (countVertices g)`;;

let vertices_set2 = new_definition
 `vertices_set2 (g:((num)list#bool)list#num#(((num)list#bool)list)list#(num)list)
  = set_of_list (vertices_graph g)`;;

let faceListAt = new_definition
  `faceListAt (g:((num)list#bool)list#num#(((num)list#bool)list)list#(num)list) = FST (SND (SND ( g)))`;;

let facesAt = new_definition
  `facesAt g v = EL v (faceListAt g )`;;

let heights = new_definition
  `heights (g:((num)list#bool)list#num#(((num)list#bool)list)list#(num)list) = SND(SND(SND(g)))`;;

let graphl = new_definition  `graphl n =
     (let vs = upt 0  n in
      let fs =  [(vs,T);(REVERSE vs,F)] in
        (Graph fs  n (REPLICATE n fs) (REPLICATE n 0)))`;;

let finals = new_definition `finals g =
   FILTER SND (faces g)`;;

let nonFinals = new_definition `nonFinals g =
   FILTER (\f. ~( SND f)) (faces g)`;;

let finalGraph = new_definition `finalGraph g = (nonFinals g = [])`;;

let makeFaceFinalFaceList = new_definition
  `makeFaceFinalFaceList f fs = replace f [setFinal f] fs`;;

let makeFaceFinal = new_definition
  `makeFaceFinal f g =
      Graph
        (makeFaceFinalFaceList f (faces g))
        (countVertices g)
        (MAP (\fs. makeFaceFinalFaceList f fs) (faceListAt g))
        (heights g)
      `;;

let fgraph = new_definition `fgraph g = MAP FST (faces g)`;;

let neighbors = new_definition
  `neighbors g v = MAP (\f. nextVertex f v )  (facesAt g v)`;;

let directedLength = new_definition `directedLength (f:num list # bool) a b =
  if (a=b) then 0 else LENGTH(betwn(FST f) a b) + 1`;;

let maxGon = new_definition `maxGon (p:num) = p + 3`;;

let seed_def = new_definition `Seed p = graphl (maxGon p)`;;

let RTranCl = new_definition `RTranCl (g:A -> A list) =
  UNCURRY    (RTC (\x y.  MEM y (g x)))`;;

(* ---- tame_defs2.hl ---- *)

let list_update = new_recursive_definition list_RECURSION
  `list_update [] i (v:A) = [] /\
   list_update (x :: xs) i (v:A) =
      if (i=0) then (v :: xs) else (x :: list_update xs (i-1) v)`;;

let mapAt = new_recursive_definition list_RECURSION
  `(mapAt [] (f:A->A) (xs:A list) = xs) /\
    (mapAt ((n:num) :: ns) (f:A->A) (xs:A list) = if (n < LENGTH xs)
       then mapAt ns f (list_update xs n (f (EL n xs))) else mapAt ns f xs)`;;

let hideDupsRec = new_recursive_definition list_RECURSION
  `hideDupsRec (a:A) [] = []  /\
    hideDupsRec a (b :: bs) =
      if (a = b) then NONE :: (hideDupsRec b bs)
      else  (SOME b) :: (hideDupsRec b bs)`;;

let hideDups = new_recursive_definition list_RECURSION
  `hideDups ([]:A list) = [] /\
    hideDups ((b:A) :: bs) = (SOME b) :: (hideDupsRec b bs)`;;

let indexToVertexList = new_definition `indexToVertexList f v is =
  hideDups (MAP (\k. nextVertices f k v) is)`;;

let height = new_definition `height g v = EL v (heights g)`;;

let heightsNewVertices = new_definition
  `heightsNewVertices h1 h2 n =
       MAP (\i. MIN  (h1 + i + 1) (h2 + n -i)  ) (upt 0  n)`;;

let minimalFace = new_definition
  `minimalFace = minimal_el (LENGTH o (FST:num list # bool -> num list))`;;

let minimalVertex = new_definition
  `minimalVertex g f = minimal_el (height g) (FST (f:num list # bool))`;;

let split_face = new_definition
 `split_face (f:num list # bool) ram1 ram2 newVs =
         (let vs = FST f in
          let f1 = APPEND [ram1] (APPEND (betwn vs ram1 ram2) [ram2]) in
          let f2 = APPEND [ram2] (APPEND (betwn vs ram2 ram1) [ram1]) in
          Face (APPEND (REVERSE newVs) f1) F,Face (APPEND f2 newVs) F)`;;

let replacefacesAt = new_definition
  `replacefacesAt ns (f:(A) list # bool) fs Fs = mapAt ns (replace f fs) Fs`;;

let duplicateEdge = new_definition `duplicateEdge g f a b <=>
   (2 <= directedLength f a b /\ 2 <= directedLength f b a /\
    b IN set_of_list (neighbors g a))`;;

let containsUnacceptableEdgeSnd = new_recursive_definition list_RECURSION
  `containsUnacceptableEdgeSnd N (v:num) [] = F /\
    (containsUnacceptableEdgeSnd N v (w :: ws) =
  if (ws = []) then F else
    (let w' = HD ws in
     let ws' = TL ws in
  if (v < w /\ w < w' /\ N w w') then T
  else containsUnacceptableEdgeSnd N w ws))`;;

let containsUnacceptableEdge = new_recursive_definition list_RECURSION
  `containsUnacceptableEdge N [] = F /\
  containsUnacceptableEdge N (v :: vs) =
  if (vs = []) then F else
    (let w = HD vs in
     let ws = TL vs in
       if ((v:num) < w /\ N v w) then T else containsUnacceptableEdgeSnd N v vs)`;;

let containsDuplicateEdge = new_definition
  `containsDuplicateEdge g f v is = containsUnacceptableEdge
    (\i j. duplicateEdge g f (nextVertices f i v ) (nextVertices f j v)) is`;;

let splitFace = new_definition
  `splitFace g ram1 ram2 oldF newVs =
         (let fs = faces g in
          let n = countVertices g in
          let Fs = faceListAt g in
          let h = heights g in
          let vs1 = betwn (FST oldF) ram1 ram2 in
          let vs2 = betwn (FST oldF) ram2 ram1 in
          let f1,f2 = split_face oldF ram1 ram2 newVs in
          let Fs = replacefacesAt vs1 oldF [f1] Fs in
          let Fs = replacefacesAt vs2 oldF [f2] Fs in
          let Fs = replacefacesAt [ram1] oldF [f2; f1] Fs in
          let Fs = replacefacesAt [ram2] oldF [f1; f2] Fs in
          let Fs = APPEND Fs (REPLICATE (LENGTH newVs) [f1; f2]) in
          f1,
          f2,
          Graph (APPEND (replace oldF [f2] fs) [f1]) (n + LENGTH newVs) Fs
          (APPEND h
          (heightsNewVertices (EL ram1 h) (EL ram2 h) (LENGTH newVs))))`;;

let subdivFace0 = new_recursive_definition list_RECURSION
  `subdivFace0 g f u n [] = makeFaceFinal f g /\
    subdivFace0 g f u n (vo :: vos) =
      if (vo = NONE) then subdivFace0 g f u (SUC n) vos else
        (let v = the vo in
           if (nextVertex f u = v /\ n = 0) then subdivFace0 g f v 0 vos
           else
             (let ws = upt (countVertices g) (countVertices g + n) in
              let (f1,f2,g') = splitFace g u v f ws in
                subdivFace0 g' f2 v 0 vos))`;;

let subdivFace = new_definition
  `subdivFace g f vos = subdivFace0 g f (the(HD vos)) 0 (TL vos)`;;

parse_as_infix("POWER",(24,"right"));;

let POWER = new_recursive_definition num_RECURSION
  `(!(f:A->A). f POWER 0  = I) /\
   (!(f:A->A) (n:num). f POWER (SUC n) = (f POWER n) o f)`;;

let enumBase = new_definition
  `enumBase nmax = MAP (\i. [i]) (upt 0  (SUC nmax))`;;

let enumAppend = new_definition
  `enumAppend nmax iss =
         flatten
         (MAP (\is. MAP (\n. APPEND is [n]) (upt (LAST is) (SUC nmax))) iss)`;;

let enumerator = new_definition
   `enumerator inner outer =
         (let nmax = outer - 2 in
          let k = inner - 3 in
          MAP (\is. APPEND [0] (APPEND is [outer - 1]))
          ((enumAppend nmax POWER k) (enumBase nmax)))`;;

let generatePolygon = new_definition
  `generatePolygon n v (f:(num)list#bool) g =
  (let enumeration = enumerator n (LENGTH (FST f)) in
   let enumeration = FILTER (\is. ~(containsDuplicateEdge g f v is)) enumeration in
   let vertexLists = MAP (\is. indexToVertexList f v is) enumeration in
     MAP (\vs. subdivFace g f vs) vertexLists)`;;

let next_plane = new_definition
  `next_plane p g =
  (let fs = nonFinals g in
     if (fs = []) then [] else
       (let f = minimalFace fs in
        let v = minimalVertex g f in
          (flatten (MAP (\i. generatePolygon i v f g)
                      (upt 3 (SUC (maxGon p))) ))))`;;

let planeGraphsP_def = new_definition
  `planeGraphsP p =
   { g | (Seed p,g) IN RTranCl (next_plane p)  /\ finalGraph g} `;;

let planeGraphs_def = new_definition
  `PlaneGraphs = UNIONS (IMAGE planeGraphsP UNIV)`;;

(* ---- import_tame_classification.hl ---- *)

let degree = new_definition `degree g v = LENGTH(facesAt g v)`;;

let tri = new_definition  `tri g v =
    LENGTH(FILTER (\f. SND f /\ LENGTH(FST f)=3) (facesAt g v))`;;

let quad = new_definition  `quad g v =
    LENGTH(FILTER (\f. SND f /\ LENGTH(FST f)=4) (facesAt g v))`;;

let except = new_definition  `except g v =
    LENGTH(FILTER (\f. SND f /\ 5 <= LENGTH(FST f)) (facesAt g v))`;;

let vertextype = new_definition `vertextype g v =
    (tri g v, quad g v, except g v)`;;

let squanderTarget = new_definition `squanderTarget = 15410`;;

let excessTCount = new_definition `excessTCount = 6295`;;

let squanderVertex = new_definition `squanderVertex p q =
  if (p=0 /\ q=3) then 6177 else
    if (p=0 /\ q=4) then 9696 else
      if (p=1 /\ q=2) then 6557 else
        if (p=1 /\ q=3) then 6176 else
          if (p=2 /\ q=1) then 7967 else
            if (p=2 /\ q=2) then 4116 else
              if (p=2 /\ q=3) then 12846 else
                if (p=3 /\ q=1) then 3106 else
                  if (p=3 /\ q=2) then 8165 else
                    if (p=4 /\ q=0) then 3466 else
                      if (p=4 /\ q=1) then 3655 else
                        if (p=5 /\ q=0) then 395 else
                          if (p=5 /\ q=1) then 11354 else
                            if (p=6 /\ q=0) then 6854 else
                              if (p=7 /\ q=0) then 14493 else squanderTarget`;;

let squanderFace = new_definition `squanderFace n =
  if (n=3) then 0 else
    if (n=4) then 2058 else
      if (n=5) then 4819 else
        if (n=6) then 7120 else squanderTarget`;;

let admissible1 = new_definition `admissible1 w g =
  (!f. f IN Faces g ==> squanderFace (LENGTH (FST (f:num list # bool))) <= w f)`;;

let admissible2 = new_definition  `admissible2 w g =
  (!v. v IN vertices_set2 g ==> (except g v = 0) ==>
     squanderVertex (tri g v) (quad g v) <= sumn (MAP (\ f. w f) (facesAt g v)))`;;

let triangle = new_definition `triangle (f:num list # bool) = (LENGTH (FST f) = 3)`;;

let admissible3 = new_definition `admissible3 w g =
  (!v. (v IN vertices_set2 g) ==> (vertextype g v = (5,0,1)) ==>
     (sumn (MAP (\ f. w f) (FILTER triangle (facesAt g v))) >= excessTCount))`;;

let admissible' = new_definition `admissible' w g =
  (admissible1 w g /\
  admissible2 w g /\ admissible3 w g) `;;

let tame9a = new_definition `tame9a g =
  (!f. (f IN Faces g) ==>
     3 <= LENGTH(FST f) /\ LENGTH(FST (f:num list # bool)) <= 6)`;;

let tame10 = new_definition `tame10 g =
  (let n = countVertices g in
     13 <= n /\ n <= 15)`;;

let tame11a = new_definition  `tame11a g =
  (!v. (v IN vertices_set2 g) ==>  3 <= degree g v)`;;

let tame11b = new_definition  `tame11b g =
  (!v. v IN vertices_set2 g ==>
     degree g v <= (if (except g v = 0) then 7 else 6))`;;

let tame12o = new_definition `tame12o g =
  (!v. v IN vertices_set2 g ==>
     (~(except g v = 0) /\ degree g v = 6) ==> (vertextype g v = (5,0,1)))`;;

let tame13a = new_definition `tame13a g =
  (?w. admissible' w g /\ sumn (MAP (\ f. w f) (faces g)) < squanderTarget)`;;

let tame = new_definition `tame g =
  (tame9a g /\ tame10 g/\ tame11a g/\
    tame11b g/\ tame12o g/\ tame13a g)`;;

print_endline "DEFS_LOADED";;
