#!/usr/bin/env bash
# kepler_all.sh [--wait-pid PID] : THE WHOLE REST of the one-session proof in the main session K, stage after stage,
# so that no time passes between the stages:
#   1. the replay: onesess/ks_supervise.sh K 8 25 --ckpt-seconds 5400 --wait-recert
#      (skipped when onesess/state.json already names ksnl_all or ks_nl; with --wait-pid PID the script waits for a
#      supervisor that already runs instead of starting one: never two supervisors for K)
#   2. the last NL build action with the kept theorems: onesess/step3_run.sh K 8 25   (skipped when state.json
#      names ks_nl)
#   3. the tame part and the final theorem: onesess/tame_phase.sh K 8 25   (its own stage file skips what is done)
# A stage that does not end with exit 0 stops the chain (the stage's own log says why; the session is left as the
# stage left it).  Log: onesess/kepler_all.log.
# AFTER A DEATH OF THE CLAUDE SESSION (all processes die with it): run "onesess/kepler_all.sh" once, without
# option; it continues from the checkpoints named in the state files.  Never two at a time (lock: onesess/kepler_all.lock).
set -u
N=/project/flyspeck-candle-nlwork; O=$N/onesess; L=$O/kepler_all.log
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
say() { echo "$(date -u +%FT%TZ) $*" >> $L; }
last() { python3 -I -c "import json; print(json.load(open('$O/state.json'))['last_ckpt'])"; }
waitpid=""
[ "${1:-}" = "--wait-pid" ] && waitpid=$2
cd $N
if ! mkdir $O/kepler_all.lock 2>/dev/null; then
  old=$(cat $O/kepler_all.lock/pid 2>/dev/null)
  if [ -n "$old" ] && kill -0 "$old" 2>/dev/null; then echo "kepler_all.sh already runs (pid $old)" >&2; exit 2; fi
  say "lock of a dead process ($old) taken over"
fi
echo $$ > $O/kepler_all.lock/pid
trap 'rm -f /project/flyspeck-candle-nlwork/onesess/kepler_all.lock/pid; rmdir /project/flyspeck-candle-nlwork/onesess/kepler_all.lock 2>/dev/null' EXIT

ck=$(last)
say "start (pid $$): last checkpoint $ck${waitpid:+, waiting for the supervisor pid $waitpid}"
case $ck in
  ksnl_all|ks_nl) ;;
  *) if [ -n "$waitpid" ]; then
       tail --pid=$waitpid -f /dev/null
       say "the supervisor (pid $waitpid) has ended"
     else
       if pgrep -f "^bash [^ ]*ks_supervise.sh K " > /dev/null; then say "STOP: a supervisor for K already runs"; exit 2; fi
       $O/ks_supervise.sh K 8 25 --ckpt-seconds 5400 --wait-recert; rc=$?
       say "ks_supervise.sh exit $rc"
       [ $rc = 0 ] || exit 2
     fi
     ck=$(last)
     [ "$ck" = ksnl_all ] || { say "STOP: the replay ended, but the last checkpoint is $ck, not ksnl_all (see onesess/ksreplay.log)"; exit 2; };;
esac
if [ "$ck" = ksnl_all ]; then
  say "step 3 starts"
  $O/step3_run.sh K 8 25; rc=$?
  say "step3_run.sh exit $rc"
  [ $rc = 0 ] || exit 2
  ck=$(last)
fi
[ "$ck" = ks_nl ] || { say "STOP: last checkpoint is $ck, not ks_nl"; exit 2; }
say "tame phase starts"
$O/tame_phase.sh K 8 25; rc=$?
say "tame_phase.sh exit $rc"
[ $rc = 0 ] || exit 2
say "ALL DONE: see onesess/tame_phase.log and onesess/final_kepler.out"
exit 0
