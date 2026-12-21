let sumn = prove
 (`sumn [] = 0 /\ sumn (CONS (x:num) xs) = x + sumn xs`,
  REWRITE_TAC[Seq.sumn; Seq.foldr]);;
