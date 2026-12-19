#!/usr/bin/env bash
# agentguard.sh MAX_SECONDS : protects the NL fleet from the tame research sessions.  When MemAvailable falls below
# 22 GB the session TB is stopped, below 21 GB also TA (the NL guard for the fifth worker acts at 20 GB).  Logs to runs/agentguard.log.
N=/project/flyspeck-candle-nlwork; T=/project/flyspeck-candle-tame; max=$1; t0=$(date +%s)
mkdir -p $T/runs
while true; do
  sleep 15
  avail=$(awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo)
  if [ "$avail" -lt 22 ] && [ -e $N/live/TB/coord.port ]; then
    echo "$(date -u +%FT%TZ) available ${avail}G: stopping TB" >> $T/runs/agentguard.log
    (cd $N && bin/live.sh stop TB) >/dev/null 2>&1; mv $N/live/TB $N/live/old/TB.guard.$(date +%s) 2>/dev/null
  fi
  avail=$(awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo)
  if [ "$avail" -lt 21 ] && [ -e $N/live/TA/coord.port ]; then
    echo "$(date -u +%FT%TZ) available ${avail}G: stopping TA" >> $T/runs/agentguard.log
    (cd $N && bin/live.sh stop TA) >/dev/null 2>&1; mv $N/live/TA $N/live/old/TA.guard.$(date +%s) 2>/dev/null
  fi
  [ $(( $(date +%s) - t0 )) -ge "$max" ] && break
done
echo "agentguard ended"
