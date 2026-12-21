#!/usr/bin/env python3
"""mk_all_ineq_ks_gen.py: writes onesess/mk_all_ineq_ks.hl = the last build action's file as the full-build session
loads it (the "normalized source" below, md5 checked) with three changes, each applied exactly once, and
onesess/mk_all_ineq_ks.diff.  See onesess/ks_step3.ml."""
import hashlib, subprocess
SRC = '/project/worktrees/flyspeck-direct-action296-643bfd12/text_formalization/nonlinear/mk_all_ineq.hl'
OUT = '/project/flyspeck-candle-nlwork/onesess/mk_all_ineq_ks.hl'
s = open(SRC).read()
assert hashlib.md5(s.encode()).hexdigest() == 'e335cb02c223ba4a0f748a62e7b48d87'

def change(old, new):
    global s
    assert s.count(old) == 1, old[:60]
    s = s.replace(old, new)

# 1. the leaves: kept theorems in place of the legacy import.  Serialization is not forced on: it was needed for
#    the import only, and the kept theorems were checked against targets computed with the session's setting.
change('''let prep_nonlinear_thml  =
    let backup_serialization = !Serialization.use_serialization in
    let _ = Serialization.use_serialization:= true in
    let v = map Break_case_exec.prove_prep Break_case_exec.all_idv in
    let _ = Serialization.use_serialization := backup_serialization in
       v;;
''', '''(* ONE-SESSION VARIANT (onesess/mk_all_ineq_ks.hl): ks_prove_prep (onesess/ks_step3.ml) in place of
   Break_case_exec.prove_prep: the same reconstruction, every leaf a theorem proved and kept in this session.
   Serialization is not forced on (the original needs it for the import only). *)
let ks_visits_before = !Break_case_exec.candle_nonlinear_iarg_leaf_visits;;
let ks_imports_before = !Serialization.nonlinear_legacy_import_attempts;;
let ks_axioms_before = length (axioms ());;
let ks_reset_leaf_counters = (ks_leaves_kept := 0; ks_leaves_imported := 0);;

let prep_nonlinear_thml  =
    let v = map ks_prove_prep Break_case_exec.all_idv in
       v;;
''')
# 2. the leaf-visit count: counted from the start of this run (the counter is a session-wide ref)
change('''  !Break_case_exec.candle_nonlinear_iarg_leaf_visits =
    candle_mk_all_expected_iarg_leaf_visits ||
''', '''  !Break_case_exec.candle_nonlinear_iarg_leaf_visits - ks_visits_before =
    candle_mk_all_expected_iarg_leaf_visits ||
''')
# 3. the import count: no import at all, 23242 kept leaves
change('''let _ =
  !Serialization.nonlinear_legacy_import_attempts = 23242 &&
  !Serialization.nonlinear_legacy_import_successes = 23242 ||
  failwith "nonlinear legacy import coverage mismatch";;
''', '''(* ONE-SESSION VARIANT: in place of "23242 legacy imports": 23242 kept leaves, no import, no new axiom *)
let _ = ks_step3_check ks_visits_before ks_imports_before ks_axioms_before;;
''')
open(OUT, 'w').write(s)
d = subprocess.run(['diff', '-u', '--label', 'loaded: ' + SRC, '--label', 'variant: onesess/mk_all_ineq_ks.hl', SRC, OUT],
                   capture_output=True, text=True).stdout
open(OUT[:-3] + '.diff', 'w').write(d)
print('written', OUT, 'diff lines', d.count('\n'))
