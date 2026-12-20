#!/usr/bin/env bash
# rn7_supervise3.sh (rn7_supervise2.sh with the driver bin/rn7_run2.py, for part runs) RUN DRIVER_ARGS... : keeps the chunked run RUN (bin/rn7_run2.py RUN DRIVER_ARGS...) going under the
# memory rule without attention: starts the driver when MIN_START GB (default 30) have been available for two minutes,
# stops session $sess and the driver when less than GUARD GB (default 21) are available (the run then resumes from its
# last checkpoint), and ends when the run is finished (exit 0), when the driver reports a real failure (exit 2) or
# when runs/rn7/RUN/STOP exists.  Log: runs/rn7/RUN/supervise.log.
N=/project/flyspeck-candle-nlwork; T=/project/flyspeck-candle-tame
run=$1; shift
d=$T/runs/rn7/$run; mkdir -p $d; log=$d/supervise.log
min_start=${MIN_START:-30}; guard=${GUARD:-21}
sess=${SESSION:-TC}      # the live session of this run (must be the --session of the driver arguments)
avail() { awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo; }
say() { echo "$(date -u +%FT%TZ) $*" >> $log; }
while true; do
  if grep -q '"finished": true' $d/state.json 2>/dev/null; then say "run finished"; echo "RN7SUP finished"; exit 0; fi
  if [ -e $d/STOP ]; then say "STOP file"; echo "RN7SUP stop file"; exit 0; fi
  ok=0
  while [ $ok -lt 4 ]; do
    if [ "$(avail)" -ge "$min_start" ]; then ok=$((ok+1)); else ok=0; fi
    [ -e $d/STOP ] && break
    sleep 30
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
  sleep 20
done
