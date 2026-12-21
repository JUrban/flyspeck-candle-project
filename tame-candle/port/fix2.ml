let flatten = prove
 (`flatten ([]:(A list)list) = [] /\ flatten (CONS (x:A list) xs) = APPEND x (flatten xs)`,
  REWRITE_TAC[Seq.flatten; Seq.foldr; Seq.cat; APPEND] THEN
  SPEC_TAC (`flatten (xs:(A list)list)`,`l:A list`) THEN SPEC_TAC (`x:A list`,`x:A list`) THEN
  LIST_INDUCT_TAC THEN ASM_REWRITE_TAC[Seq.cat; APPEND]);;

let RTC_CASES = prove
 (`!R (a0:A) a1. RTC R a0 a1 <=> R a0 a1 \/ a1 = a0 \/ (?y. RTC R a0 y /\ RTC R y a1)`,
  MESON_TAC[RTC_RULES; RTC_CASES]);;

