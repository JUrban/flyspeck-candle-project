#!/usr/bin/env bash
# one-session Kepler, steps C and D: the hminus interval (the last inherited setup file my NL sources need), then
# my NL sources in their load order, the sharp files and onesess/ks_keep.ml.  Stops at the first failure.
# usage: cd_run.sh SESSION ; log onesess/steps/cd_run.log
set -u
N=/project/flyspeck-candle-nlwork; S=$1; L=$N/onesess/steps/cd_run.log; T=/project/flyspeck-candle-project/tools
say() { echo "$(date -u +%FT%TZ) $*" >> $L; }
one() {   # one FILE MARKER TIMEOUT
  local f=$1 marker=$2 tmo=$3 out=$N/onesess/steps/cd_$(basename $1).out
  LINES_MAX=1000000 COLS=600 $N/bin/live.sh send $S $f $tmo > $out 2>&1
  local ne ok still
  ne=$(grep -a -c "ERROR\|EXCEPTION\|Parsing failed" $out); ok=$(grep -a -c "$marker" $out); still=$(grep -a -c "STILL RUNNING" $out)
  say "$(basename $f): marker_seen=$ok errors=$ne still_running=$still"
  [ "$ok" != 0 ] && [ "$ne" = 0 ] && [ "$still" = 0 ]
}
say "C begin"
one $T/nl_stock_projection_hminus_setup.ml "hminus_interval" 3600 || { say "STOP"; exit 1; }
one $T/nl_stock_projection_hminus_setup_marker.ml "CANDLE_NL_STOCK_PROJECTION_HMINUS_SETUP_OK" 1800 || { say "STOP"; exit 1; }
say "D begin"
while read -r f; do
  [ -z "$f" ] && continue
  LINES_MAX=1000000 COLS=3000 $N/bin/live.sh send $S $N/$f 1800 > $N/onesess/steps/d_$(basename $f).out 2>&1
  n=$(grep -a -c "ERROR\|EXCEPTION\|Parsing failed\|STILL RUNNING" $N/onesess/steps/d_$(basename $f).out)
  say "$f errors=$n"
  [ "$n" = 0 ] || { say "STOP at $f"; exit 1; }
done < $N/src/LOAD_ORDER
for k in 1 2 3 4; do one $N/src/nlsharp$k.ml "NLSHARP${k}_LOADED" 1800 || { say "STOP"; exit 1; }; done
one $N/onesess/ks_keep.ml "KS_KEEP_LOADED axioms=3" 600 || { say "STOP"; exit 1; }
say "steps C and D complete"
