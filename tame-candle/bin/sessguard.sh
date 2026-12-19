#!/usr/bin/env bash
# sessguard.sh NAME MIN_GB [MAX_SECONDS]: stops the live session NAME when MemAvailable falls below MIN_GB (checked
# every 5 s), so that a research session is shed before any NL worker.  Logs to runs/sessguard.log.  Exits 3 after a
# stop, 0 when the session is gone or after MAX_SECONDS (default 86400).
N=/project/flyspeck-candle-nlwork
name=$1; lim=$2; max=${3:-86400}; t0=$(date +%s)
while true; do
  [ -d $N/live/$name ] || { echo "session $name is gone"; exit 0; }
  av=$(awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo)
  if [ "$av" -lt "$lim" ]; then
    $N/bin/live.sh stop $name > /dev/null 2>&1
    mkdir -p $N/live/old; mv $N/live/$name $N/live/old/$name.$(date +%s)
    echo "$(date -u +%FT%TZ) available ${av}G < $lim: stopped $name" >> /project/flyspeck-candle-tame/runs/sessguard.log
    echo "SESSGUARD stopped $name at available ${av}G"; exit 3
  fi
  [ $(( $(date +%s) - t0 )) -ge $max ] && { echo "sessguard: $name still running"; exit 0; }
  sleep 5
done
