#!/usr/bin/env bash
# rn7_supervise3.sh RUN DRIVER_ARGS... : rn7_supervise2.sh for a run in the ONE SESSION of the Kepler proof
# (driver bin/rn7_run2.py).  Keeps the chunked run RUN going: starts the driver when MIN_START GB (default 25) have
# been available for one minute, stops session $SESSION and the driver when less than GUARD GB (default 8) are
# available (the run then resumes from its last checkpoint), and ends
#   exit 0  when the run is finished or runs/rn7/RUN/STOP exists,
#   exit 2  when the driver reports a real failure,
#   exit 6  when the session died three times with the same last checkpoint.
# Log: runs/rn7/RUN/supervise.log.  Never two supervisors for one session.
N=/project/flyspeck-candle-nlwork; T=/project/flyspeck-candle-tame
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
run=$1; shift
d=$T/runs/rn7/$run; mkdir -p $d; log=$d/supervise.log
min_start=${MIN_START:-25}; guard=${GUARD:-8}
sess=${SESSION:?the live session of this run (the --session of the driver arguments)}
avail() { awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo; }
say() { echo "$(date -u +%FT%TZ) $*" >> $log; }
lastck() { python3 -I -c "import json; c=json.load(open('$d/state.json')).get('ckpts'); print(c[-1] if c else '')" 2>/dev/null; }
deaths=0; dead_ck="-"
while true; do
  if grep -q '"finished": true' $d/state.json 2>/dev/null; then say "run finished"; echo "RN7SUP finished"; exit 0; fi
  if [ -e $d/STOP ]; then say "STOP file"; echo "RN7SUP stop file"; exit 0; fi
  ok=0
  while [ $ok -lt 2 ]; do
    if [ "$(avail)" -ge "$min_start" ]; then ok=$((ok+1)); else ok=0; fi
    [ -e $d/STOP ] && break
    [ $ok -lt 2 ] && sleep 30
  done
  [ -e $d/STOP ] && continue
  say "starting the driver (available $(avail)G)"
  cd $T
  python3 -I bin/rn7_run2.py $run "$@" >> $d/nohup.out 2>&1 &
  dpid=$!
  shed=0
  while kill -0 $dpid 2>/dev/null; do
    av=$(avail)
    if [ "$av" -lt "$guard" ]; then
      $N/bin/live.sh stop $sess > /dev/null 2>&1
      pkill -P $dpid 2>/dev/null; kill $dpid 2>/dev/null
      sleep 3
      mkdir -p $N/live/old; [ -d $N/live/$sess ] && mv $N/live/$sess $N/live/old/$sess.$(date +%s)
      say "available ${av}G < $guard: session $sess and the driver stopped"
      shed=1; break
    fi
    sleep 5
  done
  wait $dpid 2>/dev/null; rc=$?
  say "driver exit $rc (shed=$shed)"
  if [ $shed = 0 ] && [ $rc = 2 ]; then say "real failure: not restarting"; echo "RN7SUP driver failure, see $d/nohup.out"; exit 2; fi
  if [ $shed = 0 ] && [ $rc = 3 ]; then
    ck=$(lastck)
    if [ "$ck" = "$dead_ck" ]; then deaths=$((deaths+1)); else deaths=1; dead_ck=$ck; fi
    say "the session died ($deaths time(s) with last checkpoint '$ck')"
    if [ $deaths -ge 3 ]; then say "three deaths at the same checkpoint: giving up"; echo "RN7SUP session keeps dying"; exit 6; fi
    [ -d $N/live/$sess ] && { $N/bin/live.sh stop $sess > /dev/null 2>&1; mv $N/live/$sess $N/live/old/$sess.$(date +%s); }
  fi
  sleep 20
done
