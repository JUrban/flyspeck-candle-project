#!/usr/bin/env bash
# step3_run.sh NAME GUARD_GB MIN_START_GB : THE LAST NL BUILD ACTION WITH PROVED LEAVES in the main session.
# Precondition: the replay is complete (onesess/state.json: last_ckpt = ksnl_all, the session keeps 23242 theorems).
#   1. (restore ksnl_all if the session does not run)
#   2. the session must keep 23242 theorems and have 3 axioms (ks_list)
#   3. onesess/ks_step3.ml (ks_rehearsal stays false), then onesess/mk_all_ineq_ks.hl (time limit 10 h)
#   4. checks: the line "KSSTEP3 leaves_kept=23242 leaves_imported=0 legacy_import_attempts=0 ... axioms=3
#      axioms_before=3 deserialization_axiom=no rehearsal=no", no "KSPREP FAIL", and
#      Mk_all_ineq.the_nonlinear_inequalities : |- the_nonlinear_inequalities without hypotheses, 3 axioms
#   5. checkpoint ks_nl (the session must still run), recorded in onesess/state.json
# Below GUARD_GB of available memory the session is stopped and the action starts again from ksnl_all when
# MIN_START_GB are available (the action cannot be resumed in the middle).
# Exit 0: done.  Exit 2: a check failed (the session is left running for inspection).
# Log: onesess/step3.log ; output of the action: onesess/step3.out
set -u
N=/project/flyspeck-candle-nlwork; O=$N/onesess; S=$1; guard=$2; minstart=$3; L=$O/step3.log
RT=/project/flyspeck-candle-runs/nonpromotable-dev-link-cc36ecadd-1109fdf-attempt-001
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
say() { echo "$(date -u +%FT%TZ) $S $*" >> $L; }
avail() { awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo; }
alive() { timeout 20 dmtcp_command --port "$(cat $N/live/$S/coord.port 2>/dev/null)" -s 2>/dev/null | grep -q "NUM_PEERS=1"; }
send() { LINES_MAX=100000000 COLS=600 timeout $(( $2 + 120 )) $N/bin/live.sh send $S $1 $2; }
strip() { sed 's/\x1b\[[0-9;]*m//g'; }
cd $N
ck=$(python3 -I -c "import json; print(json.load(open('$O/state.json'))['last_ckpt'])")
[ "$ck" = ksnl_all ] || { say "last checkpoint is $ck, not ksnl_all: the replay is not complete"; exit 2; }
while true; do
  if ! alive; then
    while [ "$(avail)" -lt "$minstart" ]; do sleep 30; done
    [ -d live/$S ] && mv live/$S live/old/$S.$(date +%s)
    say "restoring ksnl_all (available $(avail)G)"
    ROOT=$RT bin/live.sh start $S ksnl_all >> $L 2>&1 || { say "restore failed"; sleep 120; continue; }
  fi
  printf 'ks_list ();;\n' > $O/step3_q1.ml
  n=$(send $O/step3_q1.ml 1800 | strip | grep -a -o "KSLIST_END [0-9]* axioms=[0-9]*" | tail -n 1)
  say "before: $n"
  [ "$n" = "KSLIST_END 23242 axioms=3" ] || { say "STOP: the session does not keep 23242 theorems with 3 axioms"; exit 2; }
  send $O/ks_step3.ml 300 | strip | grep -a "KS_STEP3_LOADED\|ERROR\|EXCEPTION" >> $L
  say "sending mk_all_ineq_ks.hl"
  send $O/mk_all_ineq_ks.hl 36000 > $O/step3.out 2>&1 &
  spid=$!
  shed=0
  while kill -0 $spid 2>/dev/null; do
    if [ "$(avail)" -lt "$guard" ]; then
      kill $spid 2>/dev/null; bin/live.sh stop $S > /dev/null 2>&1; sleep 3; [ -d live/$S ] && mv live/$S live/old/$S.$(date +%s)
      say "available $(avail)G < $guard: session stopped, the action starts again later"; shed=1; break
    fi
    alive || { say "the session is gone during the action"; shed=1; kill $spid 2>/dev/null; break; }
    sleep 10
  done
  [ $shed = 1 ] && { sleep 60; continue; }
  wait $spid
  line=$(strip < $O/step3.out | grep -a -o "KSSTEP3 .*" | tail -n 1)
  say "$line"
  say "KSPREP lines $(grep -a -c 'KSPREP ' $O/step3.out), KSPREP FAIL $(grep -a -c 'KSPREP FAIL' $O/step3.out), ERROR/EXCEPTION lines $(grep -a -c 'ERROR\|EXCEPTION' $O/step3.out), still running $(grep -a -c 'STILL RUNNING' $O/step3.out)"
  case "$line" in
    "KSSTEP3 leaves_kept=23242 leaves_imported=0 legacy_import_attempts=0 "*" axioms=3 axioms_before=3 deserialization_axiom=no rehearsal=no") ;;
    *) say "STOP: the KSSTEP3 line is not the expected one"; exit 2;;
  esac
  [ "$(grep -a -c 'KSPREP FAIL\|STILL RUNNING' $O/step3.out)" = 0 ] || { say "STOP: failures in the output"; exit 2; }
  cat > $O/step3_q2.ml <<'EOF'
print_endline ("KSNL hyps=" ^ string_of_int (length (hyp Mk_all_ineq.the_nonlinear_inequalities)) ^
  " axioms=" ^ string_of_int (length (axioms ())) ^
  " deserialization_axiom=" ^ (if Serialization.has_deserialization_axiom () then "YES" else "no") ^
  " |- " ^ string_of_term (concl Mk_all_ineq.the_nonlinear_inequalities));;
EOF
  fin=$(send $O/step3_q2.ml 300 | strip | grep -a -o "KSNL .*" | tail -n 1)
  say "$fin"
  [ "$fin" = "KSNL hyps=0 axioms=3 deserialization_axiom=no |- the_nonlinear_inequalities" ] || { say "STOP: not the expected theorem"; exit 2; }
  [ -e ckpt/ks_nl ] && { mkdir -p ckpt/old; mv ckpt/ks_nl ckpt/old/ks_nl.$(date +%s); say "an older directory ckpt/ks_nl was set aside"; }
  bin/live.sh ckpt $S ks_nl >> $L 2>&1
  sleep 5
  [ -n "$(find ckpt/ks_nl/checkpoint -maxdepth 1 -name 'ckpt_*.dmtcp' -size +0 2>/dev/null | head -n 1)" ] || {
    say "STOP: the checkpoint ks_nl has no image (the session is left running; nothing recorded)"; exit 2; }
  alive || { say "the session did not survive the checkpoint ks_nl (the image is complete: the next stage restores it)"; }
  python3 -I - <<PY
import json, os
p = '$O/state.json'; st = json.load(open(p)); st['ckpts'].append('ks_nl'); st['last_ckpt'] = 'ks_nl'
json.dump(st, open(p + '.tmp', 'w'), indent=1); os.replace(p + '.tmp', p)
PY
  say "step 3 done: checkpoint ks_nl"
  exit 0
done
