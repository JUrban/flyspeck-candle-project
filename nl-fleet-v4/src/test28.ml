let t28_stm =
  let j = 1 in
  let avs = map nl_avar nl_six and bvs = map nl_bvar nl_six in
  let t = `t:real` in
  let aj = nl_avar j and bj = nl_bvar j in
  let a = nl_vec6 avs and b = nl_vec6 bvs in
  let a' = nl_vec6 (nl_repl j t avs) and b' = nl_vec6 (nl_repl j t bvs) in
    vsubst [a,`a:real^6`; b,`b:real^6`; a',`a':real^6`; b',`b':real^6`;
            aj,`aj:real`; bj,`bj:real`; mk_small_numeral j,`j:num`]
     `interval [a:real^6,b] SUBSET interval [domain] /\
      diff2c_domain domain (f:real^6->real) /\
      (t = aj /\ (!y. y IN interval [domain] ==> partial j f y <= &0) \/
       t = bj /\ (!y. y IN interval [domain] ==> &0 <= partial j f y) \/
       aj = bj /\ t = aj) /\
      (!y. y IN interval [a':real^6,b'] ==> f y <= hi)
      ==> (!y. y IN interval [a,b] ==> f y <= hi)`;;
let t28_subst_eqs =
    REPEAT (FIRST_X_ASSUM (fun th ->
      if is_eq (concl th) then SUBST_ALL_TAC th else NO_TAC));;
g t28_stm;;
e (STRIP_TAC THEN t28_subst_eqs);;
