(* statements of the theorems of sp_layb20.ml / sp_layb21.ml named in SPEED.md *)
sp_show "MINVH" MINVH;; sp_show "SUBDIVP" SUBDIVP;; sp_show "SUBDIVFACEP" SUBDIVFACEP;; sp_show "DEGBAD_COVER" DEGBAD_COVER;;
sp_show "DEGBADP_COVER" DEGBADP_COVER;; sp_show "SCANAT_COVER" SCANAT_COVER;; sp_show "GENPOLY9_COVER" GENPOLY9_COVER;;
sp_show "STEP9_INV" STEP9_INV;; sp_show "COVER_FROM_RUN9" COVER_FROM_RUN9;;
sp_show "GENPOLY10_COVER" GENPOLY10_COVER;; sp_show "CHILDREN10_COVER" CHILDREN10_COVER;; sp_show "STEP10_INV" STEP10_INV;;
sp_show "RUN10_INV" RUN10_INV;; sp_show "COVER_PARTIAL10" COVER_PARTIAL10;; sp_show "COVER_FROM_RUN10" COVER_FROM_RUN10;;
print_endline ("SPTHM axioms " ^ string_of_int (length (axioms())));;
