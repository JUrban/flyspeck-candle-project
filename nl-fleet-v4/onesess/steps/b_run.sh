#!/usr/bin/env bash
# one-session Kepler, step B: Solovyev's formal_ineqs library + compute.ml, replayed from the previous worker's
# fragment setups (the chain that my NL base nlbase5 descends from), in their order.  Stops at the first failure.
# usage: b_run.sh SESSION ; log onesess/steps/b_run.log ; outputs onesess/steps/b_<step>.out
set -u
N=/project/flyspeck-candle-nlwork; R=/project/flyspeck-candle-runs; S=$1; L=$N/onesess/steps/b_run.log
for d in v422-direct-taylor-missing-prerequisites-checkpoint-dev-001:CANDLE_CV_V422_DIRECT_TAYLOR_MISSING_PREREQUISITES_READY \
         v423-direct-taylor-interval-checkpoint-dev-001:READY \
         v424-direct-multivariate-taylor-checkpoint-dev-001:READY \
         v425-direct-atn-checkpoint-dev-001:READY \
         v431-direct-reflected-compute-core-checkpoint-dev-001:READY \
         v444-direct-verifier-arith-float-checkpoint-dev-001:READY \
         v449-direct-verifier-informal-search-checkpoint-dev-001:READY \
         v482-direct-verifier-complete-checkpoint-dev-004:CANDLE_CV_V482_DIRECT_VERIFIER_READY; do
  dir=${d%%:*}; step=${dir%%-*}
  marker=$(tail -n 1 $R/$dir/setup.ml | grep -o 'CANDLE_[A-Z0-9_]*READY' | head -n 1)
  [ -z "$marker" ] && { echo "$(date -u +%FT%TZ) $step: no READY marker in the last line of setup.ml: STOP" >> $L; exit 2; }
  echo "$(date -u +%FT%TZ) $step begin ($(wc -l < $R/$dir/setup.ml) lines, marker $marker)" >> $L
  LINES_MAX=1000000 COLS=600 $N/bin/live.sh send $S $R/$dir/setup.ml 5400 > $N/onesess/steps/b_$step.out 2>&1
  ne=$(grep -a -c "ERROR\|EXCEPTION\|Parsing failed" $N/onesess/steps/b_$step.out)
  ne0=$(grep -a -c "ERROR\|EXCEPTION\|Parsing failed" $R/$dir/base.log)
  ok=$(grep -a -c "# *$marker\|^ *[0-9.]* *#* *$marker" $N/onesess/steps/b_$step.out)
  still=$(grep -a -c "STILL RUNNING" $N/onesess/steps/b_$step.out)
  echo "$(date -u +%FT%TZ) $step end: marker_seen=$ok errors=$ne (previous worker's log: $ne0) still_running=$still" >> $L
  if [ "$ok" = 0 ] || [ "$still" != 0 ] || [ "$ne" != "$ne0" ]; then echo "$(date -u +%FT%TZ) $step: STOP" >> $L; exit 1; fi
done
echo "$(date -u +%FT%TZ) step B complete" >> $L
