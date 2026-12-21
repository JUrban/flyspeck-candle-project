#!/usr/bin/env bash
# ks_supervise.sh NAME GUARD_GB MIN_START_GB [options of ksreplay.py]
# Keeps the ONE-SESSION replay going: if session NAME is not running it restores the last checkpoint named in
# onesess/state.json (when MIN_START_GB are available), then runs onesess/ksreplay.py on it.  Below GUARD_GB of
# available memory it stops the driver and the session (the work since the last checkpoint is repeated later).
# Ends: exit 0 when the driver says all is done or a stop file exists; other driver exits (4: nothing more can be
# done now, 5: a source differs from the last build action) end the supervisor with that code and leave the
# session running; exit 6: the session died three times after the same checkpoint.
# Log: onesess/ks_supervise.log.  Never run two supervisors for one session.
set -u
N=/project/flyspeck-candle-nlwork; O=$N/onesess; name=$1; guard=$2; minstart=$3; shift 3
RT=/project/flyspeck-candle-runs/nonpromotable-dev-link-cc36ecadd-1109fdf-attempt-001
L=$O/ks_supervise.log
deaths=0; dead_ck=""
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
avail() { awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo; }
alive() { local port; port=$(cat $N/live/$name/coord.port 2>/dev/null) || return 1
          dmtcp_command --port $port -s 2>/dev/null | grep -q 'NUM_PEERS=1'; }
say() { echo "$(date -u +%FT%TZ) $name $*" >> $L; }
cd $N
while true; do
  if [ -e $O/STOP ] || [ -e $O/STOP-$name ]; then say "stop file"; exit 0; fi
  if ! alive; then
    while [ "$(avail)" -lt "$minstart" ]; do sleep 30; done
    ck=$(python3 -I -c "import json; print(json.load(open('$O/state.json'))['last_ckpt'])" 2>/dev/null)
    if [ -z "$ck" ] || [ ! -d $N/ckpt/$ck/checkpoint ]; then say "no checkpoint to restore ($ck)"; exit 2; fi
    [ -d $N/live/$name ] && mv $N/live/$name $N/live/old/$name.$(date +%s)
    say "restoring $ck (available $(avail)G)"
    if ! ROOT=$RT $N/bin/live.sh start $name $ck >> $L 2>&1; then say "restore of $ck failed"; sleep 120; continue; fi
  fi
  say "starting the driver (available $(avail)G)"
  python3 -I $O/ksreplay.py $name "$@" >> $O/ksreplay.out 2>&1 &
  pid=$!
  shed=0
  while kill -0 $pid 2>/dev/null; do
    if [ "$(avail)" -lt "$guard" ]; then
      kill $pid 2>/dev/null; $N/bin/live.sh stop $name > /dev/null 2>&1; sleep 3
      [ -d $N/live/$name ] && mv $N/live/$name $N/live/old/$name.$(date +%s)
      say "available $(avail)G < $guard: driver and session stopped"; shed=1
      break
    fi
    sleep 5
  done
  if [ $shed = 1 ]; then sleep 60; continue; fi
  wait $pid; rc=$?
  say "driver exit $rc"
  case $rc in
    0) exit 0;;
    3) # the session died: restore and go on, but not for ever at the same place (3 deaths with the same last
       # checkpoint end the supervisor with exit 6)
       ck_now=$(python3 -I -c "import json; print(json.load(open('$O/state.json'))['last_ckpt'])" 2>/dev/null)
       if [ "$ck_now" = "$dead_ck" ]; then deaths=$((deaths + 1)); else deaths=1; dead_ck=$ck_now; fi
       say "the session died ($deaths time(s) since checkpoint $ck_now)"
       if [ $deaths -ge 3 ]; then say "three deaths at the same checkpoint: giving up"; exit 6; fi
       sleep 20;;
    *) exit $rc;;
  esac
done
