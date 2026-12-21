#!/usr/bin/env bash
# rehearse_step3.sh NAME GUARD_GB : REHEARSAL of the last build action in a SPARE session NAME restored from
# ckpt/ksnl_0 (full build + Solovyev's library + my NL sources, no kept theorems): onesess/ks_step3.ml with
# ks_rehearsal := true (every leaf from the legacy import -> the spare session gets the axiom `deserialization`;
# it is never used for anything else), then onesess/mk_all_ineq_ks.hl.  Shows that the variant file runs to its
# end in this environment and how long it takes.  The session is stopped below GUARD_GB of available memory.
# Output: onesess/rehearsal.out ; log: onesess/rehearsal.log
set -u
N=/project/flyspeck-candle-nlwork; O=$N/onesess; S=$1; guard=$2; L=$O/rehearsal.log
RT=/project/flyspeck-candle-runs/nonpromotable-dev-link-cc36ecadd-1109fdf-attempt-001
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
say() { echo "$(date -u +%FT%TZ) $S $*" >> $L; }
avail() { awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo; }
cd $N
[ -e live/$S ] && { say "live/$S exists"; exit 2; }
ROOT=$RT bin/live.sh start $S ksnl_0 >> $L 2>&1 || { say "start failed"; exit 2; }
say "started from ksnl_0 (available $(avail)G)"
printf 'ks_rehearsal := true;;\nprint_endline ("KS_REHEARSAL_ON axioms=" ^ string_of_int (length (axioms ())));;\n' > $O/rehearsal_on.ml
LINES_MAX=20 COLS=300 timeout 300 bin/live.sh send $S $O/ks_step3.ml 200 | grep -a "KS_STEP3_LOADED\|ERROR\|EXCEPTION" >> $L
LINES_MAX=20 COLS=300 timeout 300 bin/live.sh send $S $O/rehearsal_on.ml 200 | grep -a "KS_REHEARSAL_ON\|ERROR\|EXCEPTION" >> $L
say "sending mk_all_ineq_ks.hl"
LINES_MAX=100000000 COLS=400 timeout 36000 bin/live.sh send $S $O/mk_all_ineq_ks.hl 35000 > $O/rehearsal.out 2>&1 &
spid=$!
while kill -0 $spid 2>/dev/null; do          # memory guard while the file runs
  if [ "$(avail)" -lt "$guard" ]; then
    kill $spid 2>/dev/null; bin/live.sh stop $S > /dev/null 2>&1; sleep 3; mv live/$S live/old/$S.$(date +%s)
    say "available $(avail)G < $guard: session stopped, rehearsal abandoned"; exit 3
  fi
  sleep 5
done
wait $spid
say "send ended: KSSTEP3 lines $(grep -a -c 'KSSTEP3' $O/rehearsal.out), errors $(grep -a -c 'ERROR\|EXCEPTION' $O/rehearsal.out), still running $(grep -a -c 'STILL RUNNING' $O/rehearsal.out)"
printf 'print_endline ("KS_REHEARSAL_END axioms=" ^ string_of_int (length (axioms ())) ^ " hyps=" ^ string_of_int (length (hyp Mk_all_ineq.the_nonlinear_inequalities)) ^ " concl=" ^ string_of_term (concl Mk_all_ineq.the_nonlinear_inequalities));;\n' > $O/rehearsal_end.ml
[ -d live/$S ] && LINES_MAX=20 COLS=300 timeout 300 bin/live.sh send $S $O/rehearsal_end.ml 200 | grep -a "KS_REHEARSAL_END\|ERROR\|EXCEPTION" >> $L
say "done (session left running)"
