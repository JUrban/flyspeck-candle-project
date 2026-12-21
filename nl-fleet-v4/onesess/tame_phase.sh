#!/usr/bin/env bash
# tame_phase.sh NAME GUARD_GB MIN_START_GB : THE TAME PART IN THE MAIN SESSION, after the last NL build action
# (onesess/state.json: last_ckpt = ks_nl).  Stages, each recorded in onesess/tame_phase.state when done
# (a stage that is recorded is skipped, so the same command continues after any interruption):
#   port   the whole port (tame/port/port_all.sh NAME); checkpoint kst_port
#   k0 k1 k3 k2   the four seed runs, in this order, each under tame/bin/rn7_supervise3.sh with
#          --session NAME --root <full-build ROOT> --keep-result --base <the checkpoint before it>
#          (run directories tame/runs/rn7/k0 .. k2; the driver's last checkpoint is the next base)
#   final  tame/port/final_kepler.ml: must print "KSFINAL end hyps=0 axioms=3 deserialization_axiom=no";
#          checkpoint kst_kepler
# The memory rule: below GUARD_GB the session is stopped (by this script in the stages port and final, by the run
# supervisor in the runs) and the stage starts again from its checkpoint when MIN_START_GB are available.
# Exit 0: all stages done.  Exit 2: a stage failed for a real reason (see onesess/tame_phase.log).
# For REHEARSALS in a spare session (never for the main session): KS_TAG=x gives separate names (stage file
# onesess/tame_phase.x.state, log .x.log, runs xk0 .., checkpoints kstx_port, kstx_kepler); KS_BASE=<checkpoint> is
# the starting checkpoint in place of ks_nl of onesess/state.json; KS_EXTRA_ARGS are added to the driver's
# arguments (e.g. "--max-chunks 3"); AXIOMS=4 for a session that holds the import axiom (port_all.sh, the kept results
# and the final lines then expect 4 axioms and deserialization_axiom=YES); KS_RUNS="k0 k1" runs only these seeds;
# KS_FINAL_HYPS=2 makes the final step ASSUME the results that are missing and expect that number of hypotheses.
set -u
N=/project/flyspeck-candle-nlwork; O=$N/onesess; T=/project/flyspeck-candle-tame; S=$1; guard=$2; minstart=$3
RT=/project/flyspeck-candle-runs/nonpromotable-dev-link-cc36ecadd-1109fdf-attempt-001
TAG=${KS_TAG:-}; AX=${AXIOMS:-3}; RUNS=${KS_RUNS:-k0 k1 k3 k2}; FHYPS=${KS_FINAL_HYPS:-0}
[ "$S" = K ] && [ -n "$TAG${KS_BASE:-}${KS_EXTRA_ARGS:-}${KS_RUNS:-}${KS_FINAL_HYPS:-}${AXIOMS:-}" ] && { echo "no rehearsal options for K" >&2; exit 2; }
if [ "$AX" = 3 ]; then DES=no; else DES=YES; fi
L=$O/tame_phase${TAG:+.$TAG}.log; ST=$O/tame_phase${TAG:+.$TAG}.state
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
say() { echo "$(date -u +%FT%TZ) $S $*" >> $L; }
avail() { awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo; }
alive() { timeout 20 dmtcp_command --port "$(cat $N/live/$S/coord.port 2>/dev/null)" -s 2>/dev/null | grep -q "NUM_PEERS=1"; }
done_stage() { grep -q "^$1 " $ST 2>/dev/null; }
ckpt_of() { grep "^$1 " $ST | tail -n 1 | cut -d' ' -f2; }
strip() { sed 's/\x1b\[[0-9;]*m//g'; }
has_image() { [ -n "$(find $N/ckpt/$1/checkpoint -maxdepth 1 -name 'ckpt_*.dmtcp' -size +0 2>/dev/null | head -n 1)" ]; }
restore() {   # restore CKPT (waits for memory); a live session is stopped only when the image is there
  has_image $1 || { say "STOP: checkpoint $1 has no image; the live session (if any) is left alone"; exit 2; }
  while [ "$(avail)" -lt "$minstart" ]; do sleep 30; done
  [ -d $N/live/$S ] && { $N/bin/live.sh stop $S > /dev/null 2>&1; mv $N/live/$S $N/live/old/$S.$(date +%s); }
  say "restoring $1 (available $(avail)G)"
  ( cd $N && ROOT=$RT bin/live.sh start $S $1 >> $L 2>&1 )
}
guarded() {   # guarded COMMAND... : runs the command; below the guard the session is stopped and 99 is returned
  "$@" &
  local pid=$!
  while kill -0 $pid 2>/dev/null; do
    if [ "$(avail)" -lt "$guard" ]; then
      kill $pid 2>/dev/null; $N/bin/live.sh stop $S > /dev/null 2>&1; sleep 3
      [ -d $N/live/$S ] && mv $N/live/$S $N/live/old/$S.$(date +%s)
      say "available $(avail)G < $guard: session stopped"; return 99
    fi
    sleep 10
  done
  wait $pid
}
checkpoint() {  # checkpoint NAME : the session must still run afterwards
  [ -e $N/ckpt/$1 ] && { mkdir -p $N/ckpt/old; mv $N/ckpt/$1 $N/ckpt/old/$1.$(date +%s); say "an older directory ckpt/$1 was set aside"; }
  ( cd $N && bin/live.sh ckpt $S $1 >> $L 2>&1 ); sleep 5
  has_image $1 || { say "checkpoint $1 FAILED"; return 1; }
  alive || say "the session did not survive checkpoint $1 (it will be restored from it)"
  return 0
}
cd $N
if [ -n "${KS_BASE:-}" ]; then base=$KS_BASE; say "REHEARSAL: base $base, tag '$TAG', extra driver arguments '${KS_EXTRA_ARGS:-}'"
else
  base=$(python3 -I -c "import json; print(json.load(open('$O/state.json'))['last_ckpt'])")
  [ "$base" = ks_nl ] || { say "onesess/state.json: last_ckpt is $base, not ks_nl (step 3 first)"; exit 2; }
fi

# ---- port
if ! done_stage port; then
  while true; do
    restore $base || { sleep 120; continue; }     # always from the checkpoint: a half-ported session is not continued
    AXIOMS=$AX guarded $T/port/port_all.sh $S; rc=$?
    [ $rc = 99 ] && { sleep 60; continue; }
    [ $rc = 0 ] || { say "STOP: port_all.sh exit $rc (see $T/port/port_all.log)"; exit 2; }
    checkpoint kst${TAG}_port || { sleep 60; continue; }
    echo "port kst${TAG}_port $(date -u +%FT%TZ)" >> $ST; say "stage port done: checkpoint kst${TAG}_port"; break
  done
fi
prev=$(ckpt_of port)

# ---- the four runs
run_args() {
  case $1 in
    k0) echo "--p 0 --hints proof/hints0.ml --arch-enc rn_arch_enc_p0 --d 14";;
    k1) echo "--p 1 --hints proof/hints1.ml --arch-enc !rn_arch_enc_p1 --d 18 --limit 1024 --m 512 --give 384 --chunk-timeout 3600";;
    k3) echo "--p 3 --hints proof/rn_hints3.ml --arch-enc !rn_arch_enc_p3 --blk 7 --d 15 --mlim 2048 --limit 256 --m 128 --halve --okany --give 512 --hint-strings --chunk-timeout 14400";;
    k2) echo "--p 2 --hints proof/rn_hints2.ml --arch-enc !rn_arch_enc_p2 --blk 7 --d 15 --mlim 2048 --limit 1024 --m 512 --retune --okany --give 1024 --hint-strings --chunk-timeout 14400";;
  esac
}
have=""
for r in $RUNS; do
  run=$TAG$r
  if ! done_stage $run; then
    say "run $run: base $prev, results the session must keep already: '$have'"
    SESSION=$S MIN_START=$minstart GUARD=$guard $T/bin/rn7_supervise3.sh $run $(run_args $r) \
        --session $S --base $prev --root $RT --keep-result --have "$have" --axioms $AX --ckpt-seconds 5400 --min-avail $guard ${KS_EXTRA_ARGS:-} >> $L 2>&1
    rc=$?
    grep -q '"finished": true' $T/runs/rn7/$run/state.json 2>/dev/null || { say "STOP: run $run not finished (supervisor exit $rc)"; exit 2; }
    grep -q '"kept": "KSCOV' $T/runs/rn7/$run/state.json || { say "STOP: run $run has no kept result"; exit 2; }
    last=$(python3 -I -c "import json; print(json.load(open('$T/runs/rn7/$run/state.json'))['final_ckpt'])")
    has_image "$last" || { say "STOP: run $run: no image of its final checkpoint '$last'"; exit 2; }
    echo "$run $last $(date -u +%FT%TZ)" >> $ST; say "stage $run done: checkpoint $last"
  fi
  prev=$(ckpt_of $run); have=$have${r#k}
done

# ---- the final theorems
if ! done_stage final; then
  while true; do
    alive || restore $prev || { sleep 120; continue; }
    out=$O/final_kepler${TAG:+.$TAG}.out; ff=$T/port/final_kepler.ml
    if [ "$FHYPS" != 0 ]; then   # rehearsal: the results of the runs that were left out are assumptions
      ff=$O/final_kepler.$TAG.ml; sed 's/^ks_cov_assume := false;;$/ks_cov_assume := true;;/' $T/port/final_kepler.ml > $ff
    fi
    guarded env LINES_MAX=1000000 COLS=2000 $N/bin/live.sh send $S $ff 1800 > $out 2>&1; rc=$?
    [ $rc = 99 ] && { sleep 60; continue; }
    strip < $out | grep -a "KSFINAL" >> $L
    strip < $out | grep -a -q "KSFINAL kepler hyps=$FHYPS axioms=$AX |- the_kepler_conjecture" || { say "STOP: no final theorem line"; exit 2; }
    strip < $out | grep -a -q "KSFINAL end hyps=$FHYPS axioms=$AX deserialization_axiom=$DES" || { say "STOP: the final check line is not the expected one"; exit 2; }
    checkpoint kst${TAG}_kepler || { sleep 60; continue; }
    echo "final kst${TAG}_kepler $(date -u +%FT%TZ)" >> $ST
    if [ "$FHYPS" = 0 ] && [ "$AX" = 3 ]; then say "ALL DONE: |- the_kepler_conjecture in session $S, checkpoint kst${TAG}_kepler"
    else say "REHEARSAL DONE (NOT the theorem: $FHYPS hypotheses, $AX axioms): checkpoint kst${TAG}_kepler"; fi
    break
  done
fi
exit 0
