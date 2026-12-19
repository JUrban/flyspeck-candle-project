#!/usr/bin/env bash
# memguard.sh WORKER MIN_AVAILABLE_GB [MAX_SECONDS]: watches MemAvailable every 5 s; below the limit it kills WORKER's
# driver and stops its session at once (frees 18 GB), removes the stale locks, logs to runs/memguard.log and exits 3.
# Exits 0 after MAX_SECONDS (default 3000) or when the worker is no longer running.
N=/project/flyspeck-candle-nlwork
w=$1; lim=$2; max=${3:-3000}
cd $N
t0=$(date +%s)
while true; do
  av=$(awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo)
  pid=$(ps -eo pid=,args= | awk -v w="$w" '$2=="python3" && $4=="bin/nlfleet.py" && $5==w {print $1}')
  if [ -z "$pid" ]; then echo "$(date -u +%FT%TZ) $w is not running (available $av GB)" >> runs/memguard.log; echo "worker $w not running"; exit 0; fi
  if [ "$av" -lt "$lim" ]; then
    kill $pid 2>/dev/null
    bin/live.sh stop $w > /dev/null 2>&1
    sleep 3
    mkdir -p live/old; [ -d live/$w ] && mv live/$w live/old/$w.$(date +%s)
    python3 -I bin/unlock.py > /dev/null 2>&1
    echo "$(date -u +%FT%TZ) available $av GB < $lim: stopped $w" >> runs/memguard.log
    echo "MEMGUARD stopped $w at available $av GB"; exit 3
  fi
  [ $(( $(date +%s) - t0 )) -ge $max ] && { echo "memguard: $w still running, available $av GB"; exit 0; }
  sleep 5
done
