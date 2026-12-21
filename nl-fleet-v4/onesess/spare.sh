#!/usr/bin/env bash
# spare.sh NAME GUARD_GB [CKPT] : a SPARE session for development (never the main session K): restored from
# CKPT (default ksnl_0) with the full-build ROOT, then watched: below GUARD_GB of available memory, or when
# onesess/STOP-NAME exists, it is stopped and moved to live/old.  Ends when the session is gone.
# If live/NAME already runs, the script only attaches its watch to it.
set -u
N=/project/flyspeck-candle-nlwork; O=$N/onesess; S=$1; guard=$2; ck=${3:-ksnl_0}; L=$O/spare.log
RT=/project/flyspeck-candle-runs/nonpromotable-dev-link-cc36ecadd-1109fdf-attempt-001
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
[ "$S" = K ] && { echo "not for K" >&2; exit 2; }
say() { echo "$(date -u +%FT%TZ) $S $*" >> $L; }
avail() { awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo; }
# "the coordinator has its one process" (during a checkpoint the status is not RUNNING=yes: that is not a death)
alive() { timeout 20 dmtcp_command --port "$(cat $N/live/$S/coord.port 2>/dev/null)" -s 2>/dev/null | grep -q "NUM_PEERS=1"; }
cd $N
if [ -e live/$S ]; then
  if alive; then say "attached to the running session (available $(avail)G)"; else say "live/$S exists and does not run"; exit 2; fi
else
  ROOT=$RT bin/live.sh start $S $ck >> $L 2>&1 || { say "start failed"; exit 2; }
  say "started from $ck (available $(avail)G)"
fi
gone=0
while true; do
  if [ "$(avail)" -lt "$guard" ] || [ -e $O/STOP-$S ]; then
    bin/live.sh stop $S > /dev/null 2>&1; sleep 3; [ -d live/$S ] && mv live/$S live/old/$S.$(date +%s)
    say "available $(avail)G < $guard or stop file: stopped"; rm -f $O/STOP-$S; exit 0
  fi
  if alive; then gone=0; else gone=$((gone+1)); fi
  [ $gone -ge 6 ] && { say "the session is gone"; exit 1; }
  sleep 10
done
