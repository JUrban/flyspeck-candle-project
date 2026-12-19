(* rn_frontier.ml: moving a frontier (stack) between sessions as ML data.  Load after rn_driver.ml.
   A graph as ML data: (faces, countVertices, faceListAt, heights) with faces : (int list * bool) list. *)
let rec rn_join l = match l with [] -> "" | [x] -> x | x :: t -> x ^ ";" ^ rn_join t;;
let rn_els tm = let rec els t = if rn_is_pair t then rand (rator t) :: els (rand t) else [] in els tm;;
let rn_s_num tm = rn_numstr (rand tm);;
let rn_s_list f tm = "[" ^ rn_join (map f (rn_els tm)) ^ "]";;
let rn_s_face tm = "(" ^ rn_s_list rn_s_num (rand (rator tm)) ^ "," ^ (if aconv (rand tm) `Cexp_num 1` then "true" else "false") ^ ")";;
let rn_s_graph tm =
  let fs = rand (rator tm) and r1 = rand tm in
  let n = rand (rator r1) and r2 = rand r1 in
  "(" ^ rn_s_list rn_s_face fs ^ "," ^ rn_s_num n ^ "," ^ rn_s_list (rn_s_list rn_s_face) (rand (rator r2)) ^ "," ^
  rn_s_list rn_s_num (rand r2) ^ ")";;
(* prints the whole stack, top first, one line per graph: RNG <index> <segment> <ML data> *)
let rn_print_frontier () =
  let i = ref 0 and j = ref 0 in
  do_list (fun (seg, _, _, _) ->
             do_list (fun g -> print_endline ("RNG " ^ string_of_int (!i) ^ " " ^ string_of_int (!j) ^ " " ^ rn_s_graph g);
                               i := !i + 1) (rn_els seg);
             j := !j + 1) (!rn_segs);
  print_endline ("RNGEND " ^ string_of_int (!i) ^ " graphs in " ^ string_of_int (!j) ^ " segments, pops=" ^ rn_numstr (!rn_cnt));;

let rn_mk_face (vs, b) = mk_pair (rn_mk_nlist vs, if b then `T` else `F`);;
let rn_mk_faces fs = mk_list (map rn_mk_face fs, `:num list#bool`);;
let rn_mk_graph (fs, n, fls, hts) =
  mk_pair (rn_mk_faces fs, mk_pair (mk_small_numeral n,
    mk_pair (mk_list (map rn_mk_faces fls, `:(num list#bool)list`), rn_mk_nlist hts)));;
let rn_fr = ref ([] : ((int list * bool) list * int * (int list * bool) list list * int list) list);;
(* start a run from a stack given as ML data (a part of a frontier): the result of the finished run is
   |- ALL (covered (garch ARCH) p) [g_a; ...; g_b] *)
let rn_init_stack p arch_enc data =
  let stk = mk_list (map rn_mk_graph data, `:graph`) in
  rn_init p arch_enc (rn_enc_conv (mk_comb (`en_list rn_eng`, stk)));;
(* Fast transfer: one STRING per graph (ML list literals of this size take the REPL about 5 s per graph, a string
   literal milliseconds).  bin/rn_drive.py writes the strings from the text dump:
     graph = faces n fls heights;  faces = face* "!";  face = vertex* ("#" final | "$" not final);
     fls = faces* "%";  heights = digit* "!";  one character per number: 0-9 a-z A-Z for 0..61 *)
let rn_digits = zip (explode "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ") (0 -- 61);;
let rn_dig c = assoc c rn_digits;;
let rec rn_p_nums cs acc =
  match cs with
  | [] -> failwith "rn_p_nums"
  | c :: t -> if c = "#" || c = "$" || c = "!" then (rev acc, c, t) else rn_p_nums t (rn_dig c :: acc);;
let rec rn_p_faces cs acc =
  if hd cs = "!" then (rev acc, tl cs) else
  let (vs, term, t) = rn_p_nums cs [] in rn_p_faces t ((vs, term = "#") :: acc);;
let rec rn_p_fls cs acc =
  if hd cs = "%" then (rev acc, tl cs) else
  let (fs, t) = rn_p_faces cs [] in rn_p_fls t (fs :: acc);;
let rn_p_graph s =
  let (fs, t1) = rn_p_faces (explode s) [] in
  let (fls, t2) = rn_p_fls (tl t1) [] in
  let (hts, _, _) = rn_p_nums t2 [] in
  (fs, rn_dig (hd t1), fls, hts);;
let rn_frs = ref ([] : string list);;      (* the driver conses the graphs on: the last graph first *)
let rn_init_strs p arch_enc = rn_init_stack p arch_enc (map rn_p_graph (rev (!rn_frs)));;
(* archives as strings (bin/rn_mkarch.py): a graph = faces, each face ended by "#", the graph by "!" *)
let rn_arch_strs = ref ([] : string list);;
let rec rn_p_graphs cs acc =
  match cs with
  | [] -> rev acc
  | _ -> let (fs, t) = rn_p_faces cs [] in rn_p_graphs t (map fst fs :: acc);;
let rn_arch_of_strs () = itlist (fun s acc -> rn_p_graphs (explode s) [] @ acc) (rev (!rn_arch_strs)) [];;
let rn_mk_fgr g = mk_list (map rn_mk_nlist g, `:num list`);;
(* defines the constant NAME = the archive; returns (|- NAME = [..], |- en_list (en_list (en_list Cexp_num)) NAME =
   <cval>).  Keep the results in refs: a top-level binding would print the whole archive. *)
let rn_def_arch name data =
  let def = new_definition (mk_eq (mk_var (name, `:((num list)list)list`), mk_list (map rn_mk_fgr data, `:(num list)list`))) in
  (def, (PURE_REWRITE_CONV [def] THENC rn_enc_conv) (mk_comb (`en_list (en_list (en_list Cexp_num))`, lhs (concl def))));;
print_endline "RN_FRONTIER_LOADED";;
