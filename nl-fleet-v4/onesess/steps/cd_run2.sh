#!/usr/bin/env bash
# one-session Kepler, steps C and D (second version of cd_run.sh): the hminus interval (the last inherited setup file
# my NL sources need), then my NL sources in their load order, the sharp files and onesess/ks_keep.ml.
# Differences from cd_run.sh: before every send the session's coordinator is asked whether the session runs (a send to
# a dead session blocks for ever on the fifo), and every send has a hard time limit.  Stops at the first failure.
# usage: cd_run2.sh SESSION ; log onesess/steps/cd_run.log (appended)
set -u
N=/project/flyspeck-candle-nlwork; S=$1; L=$N/onesess/steps/cd_run.log; T=/project/flyspeck-candle-project/tools
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
say() { echo "$(date -u +%FT%TZ) $*" >> $L; }
alive() { timeout 20 dmtcp_command --port "$(cat $N/live/$S/coord.port)" -s 2>/dev/null | grep -q "RUNNING=yes"; }
send() {  # send FILE TIMEOUT OUT COLS
  alive || { say "session $S is not running"; return 1; }
  LINES_MAX=1000000 COLS=$4 timeout $(( $2 + 120 )) $N/bin/live.sh send $S $1 $2 > $3 2>&1
}
one() {   # one FILE MARKER TIMEOUT
  local f=$1 marker=$2 tmo=$3 out=$N/onesess/steps/cd_$(basename $1).out
  send $f $tmo $out 600 || { say "$(basename $f): send failed"; return 1; }
  local ne ok still
  ne=$(grep -a -c "ERROR\|EXCEPTION\|Parsing failed" $out); ok=$(grep -a -c "$marker" $out); still=$(grep -a -c "STILL RUNNING" $out)
  say "$(basename $f): marker_seen=$ok errors=$ne still_running=$still"
  [ "$ok" != 0 ] && [ "$ne" = 0 ] && [ "$still" = 0 ]
}
say "C begin (cd_run2.sh)"
one $T/nl_stock_projection_hminus_setup.ml "hminus_interval" 3600 || { say "STOP"; exit 1; }
one $T/nl_stock_projection_hminus_setup_marker.ml "CANDLE_NL_STOCK_PROJECTION_HMINUS_SETUP_OK" 1800 || { say "STOP"; exit 1; }
say "D begin"
while read -r f; do
  [ -z "$f" ] && continue
  out=$N/onesess/steps/d_$(basename $f).out
  send $N/$f 1800 $out 3000 || { say "STOP at $f: send failed"; exit 1; }
  n=$(grep -a -c "ERROR\|EXCEPTION\|Parsing failed\|STILL RUNNING" $out)
  say "$f errors=$n"
  [ "$n" = 0 ] || { say "STOP at $f"; exit 1; }
done < $N/src/LOAD_ORDER
for k in 1 2 3 4; do one $N/src/nlsharp$k.ml "NLSHARP${k}_LOADED" 1800 || { say "STOP"; exit 1; }; done
one $N/onesess/ks_keep.ml "KS_KEEP_LOADED axioms=3" 600 || { say "STOP"; exit 1; }
say "steps C and D complete"
