(* kssig.ml: a signature of a theorem that does not depend on the printer, on the parser settings of the session or
   on the names of bound variables: MD5 of a prefix encoding of the hypotheses and the conclusion (constant names
   with their types, free variable names with their types, bound variables as de Bruijn indices with the type of
   the binder).  Used to compare a theorem of the small tame session with the theorem of the same name in the
   full-build session: equal signatures = alpha-equivalent theorems.  Defines functions only. *)
let rec ks_ty_enc ty acc =
  if is_vartype ty then ("'" ^ dest_vartype ty) :: acc
  else let name,args = dest_type ty in
       ("(" ^ name) :: itlist ks_ty_enc args (")" :: acc);;
let rec ks_tm_enc_env env tm acc =
  if is_var tm then
    (let rec idx k l = match l with
       | [] -> None
       | v :: rest -> if v = tm then Some k else idx (k + 1) rest in
     match idx 0 env with
     | Some k -> ("B" ^ string_of_int k ^ ";") :: acc
     | None -> let name,ty = dest_var tm in ("V" ^ name ^ ":") :: ks_ty_enc ty (";" :: acc))
  else if is_const tm then
    (let name,ty = dest_const tm in ("C" ^ name ^ ":") :: ks_ty_enc ty (";" :: acc))
  else if is_comb tm then
    (let f,x = dest_comb tm in "@" :: ks_tm_enc_env env f (ks_tm_enc_env env x acc))
  else
    (let v,b = dest_abs tm in "L" :: ks_ty_enc (type_of v) (";" :: ks_tm_enc_env (v :: env) b acc));;
let ks_tm_enc tm acc = ks_tm_enc_env [] tm acc;;
let ks_sig th =
  let parts = itlist ks_tm_enc (hyp th) ("|-" :: ks_tm_enc (concl th) []) in
  Digest.to_hex (Digest.string (String.concat "" parts));;
let ks_sig_line name th =
  print_endline ("KSSIG " ^ name ^ " hyps=" ^ string_of_int (length (hyp th)) ^ " " ^ ks_sig th);;
print_endline "KSSIG_LOADED";;
