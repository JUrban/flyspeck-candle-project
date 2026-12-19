(* ---- cutting the top segment: its top m entries become a segment of their own ---- *)
(* generic form for m entries, built once per m with variables g1 .. gm, R, P (so that a cut costs one INST):
   |- cvall P (pairc g1 (.. (pairc gm R))) <=> cvall P (pairc g1 (.. (pairc gm (numc 0)))) /\ cvall P R *)
let rn_split_thms = ref ([] : (int * (term list * thm)) list);;
let rn_split_thm m =
  try assoc m (!rn_split_thms) with Failure _ ->
    let gs = map (fun i -> let nm = "g" ^ string_of_int i in mk_var (nm, `:cval`)) (1 -- m) in
    let base = SPEC_ALL RN_SPLIT_BASE and stepP = SPEC_ALL RN_SPLIT_STEP in
    let pc = `Cexp_pair` in
    let (_, _, th) =
      itlist (fun g (a, b, th) ->
                (mk_comb (mk_comb (pc, g), a), mk_comb (mk_comb (pc, g), b),
                 MP (INST [g, `g:cval`; a, `A:cval`; b, `B:cval`] stepP) th))
             gs (`Cexp_num 0`, `R:cval`, base) in
    rn_split_thms := (m, (gs, th)) :: !rn_split_thms; (gs, th);;
let rn_split m =
  let (seg, wf, n) = hd (!rn_segs) in
  let (gvars, gen) = rn_split_thm m in
  let rec take k t acc = if k = 0 then (t, rev acc) else take (k - 1) (rand t) (rand (rator t) :: acc) in
  let (rest, gts) = take m seg [] in
  let ins = (rest, `R:cval`) :: zip gts gvars in
  let eq_t = INST ((rn_tt, `P:graph->bool`) :: ins) gen and eq_c = INST ((!rn_covtm, `P:graph->bool`) :: ins) gen in
  let cj = EQ_MP eq_t wf in
  let conj = rand (concl eq_c) in
  let th = EQ_MP (SYM eq_c) (CONJ (ASSUME (lhand conj)) (ASSUME (rand conj))) in
  let top = rand (lhand conj) in
  rn_chain := PROVE_HYP th (!rn_chain);
  rn_segs := (top, CONJUNCT1 cj, m) :: (rest, CONJUNCT2 cj, n - m) :: tl (!rn_segs);;

