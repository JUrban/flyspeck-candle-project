(* ========================================================================== *)
(* nl3: jets (cval layout, accessors, invariants).                            *)
(*                                                                            *)
(* Taylor part  t = (v, (g, h))   g = 6-tuple of balls, h = rows r1..r6,      *)
(*                                 r_i = i-tuple (h_i1 .. h_ii)               *)
(* body         b = (t, (V, G))   V ball, G 6-tuple                           *)
(* jet          J = (flag, b)                                                 *)
(* Tuples are right-nested pairs without terminator.                          *)
(* ========================================================================== *)

let nl_fst t = mk_comb (`Cexp_fst`,t);;
let nl_snd t = mk_comb (`Cexp_snd`,t);;
let rec nl_snds n t = if n = 0 then t else nl_snds (n - 1) (nl_snd t);;

(* k-th component (1-based) of a right-nested n-tuple *)
let nl_tup_get n k t =
  if k = n then nl_snds (n - 1) t else nl_fst (nl_snds (k - 1) t);;

let rec nl_mk_tup = function
  | [] -> failwith "nl_mk_tup"
  | [x] -> x
  | x :: tail -> list_mk_comb (`Cexp_pair`,[x;nl_mk_tup tail]);;

let nl_range a b = let rec go k = if k > b then [] else k :: go (k + 1) in go a;;
let nl_six = nl_range 1 6;;

(* accessors as ML term builders *)
let nl_tv t = nl_fst t;;
let nl_tgk k t = nl_tup_get 6 k (nl_fst (nl_snd t));;
let nl_thij i j t = nl_tup_get i j (nl_tup_get 6 i (nl_snd (nl_snd t)));;
(* symmetric access: entry for the unordered pair {i,j} *)
let nl_thsym i j t = if j <= i then nl_thij i j t else nl_thij j i t;;
let nl_bT b = nl_fst b;;
let nl_bV b = nl_fst (nl_snd b);;
let nl_bGk k b = nl_tup_get 6 k (nl_snd (nl_snd b));;

let nl_mk_list ty tms = mk_list (tms,ty);;

(* HOL constants for the list views *)
let nl_tg = new_definition
  (mk_eq (`(nl_tg:cval->(cval)list) t`,
          nl_mk_list `:cval` (map (fun k -> nl_tgk k `t:cval`) nl_six)));;

let nl_th = new_definition
  (mk_eq (`(nl_th:cval->((cval)list)list) t`,
          nl_mk_list `:(cval)list`
            (map (fun i ->
                   nl_mk_list `:cval`
                     (map (fun j -> nl_thij i j `t:cval`) (nl_range 1 i)))
                 nl_six)));;

let nl_bG = new_definition
  (mk_eq (`(nl_bG:cval->(cval)list) b`,
          nl_mk_list `:cval` (map (fun k -> nl_bGk k `b:cval`) nl_six)));;

(* invariants *)
let nl_tinv = new_definition
 `nl_tinv (c:cval) (f:real^6->real) (t:cval) <=>
    m_taylor_interval f (nl_dom c) (nl_ctr c) (nl_wid c)
      (nl_iv (Cexp_fst t)) (MAP nl_iv (nl_tg t)) (MAP (MAP nl_iv) (nl_th t))`;;

let nl_binv = new_definition
 `nl_binv (c:cval) (f:real^6->real) (b:cval) <=>
    nl_tinv c f (Cexp_fst b) /\
    m_bounded_on_int f (nl_dom c) (nl_iv (Cexp_fst (Cexp_snd b))) /\
    all_n 1 (MAP nl_iv (nl_bG b))
      (\i int. m_bounded_on_int (partial i f) (nl_dom c) int)`;;

let nl_jok = new_definition
 `nl_jok (c:cval) (f:real^6->real) (j:cval) <=>
    (nl_true (Cexp_fst j) ==> nl_binv c f (Cexp_snd j))`;;

(* upper magnitude of a ball *)
let nl_bup = new_definition
 `nl_bup (b:cval) = nl_bp b + nl_bn b + nl_br b`;;

let NL_BUP = prove
 (`!s x b. nl_in s x b ==> abs (x * s) <= &(nl_bup b)`,
  REPEAT GEN_TAC THEN
  REWRITE_TAC[NL_IN_EXPAND; nl_bup; GSYM REAL_OF_NUM_ADD] THEN
  NL_POS_TAC [`nl_bp b`;`nl_bn b`] THEN REAL_ARITH_TAC);;

print_endline "NL3A_LOADED";;
