#!/usr/bin/env bash
# watch.sh EXPECTED_WORKERS MAX_SECONDS : returns when something needs attention or after MAX_SECONDS
N=/project/flyspeck-candle-nlwork
exp=$1; max=$2; t0=$(date +%s)
bad0=$(python3 -I $N/bin/status.py | head -1 | python3 -I -c "
import sys,re,ast
s=sys.stdin.read(); d=ast.literal_eval(s[s.index('{'):]); print(sum(v for k,v in d.items() if k!='proved'))")
while true; do
  sleep 60
  now=$(date +%s)
  n=$(ps -eo args | awk '$1=="python3" && $3=="bin/nlfleet.py"' | wc -l)
  avail=$(awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo)
  newest=$(ls -t $N/results | head -1); age=$(( now - $(stat -c %Y $N/results/$newest) ))
  bad=$(python3 -I $N/bin/status.py | head -1 | python3 -I -c "
import sys,re,ast
s=sys.stdin.read(); d=ast.literal_eval(s[s.index('{'):]); print(sum(v for k,v in d.items() if k!='proved'))")
  if [ "$n" -lt "$exp" ]; then echo "WATCH workers $n < $exp"; break; fi
  if [ "$avail" -lt 5 ]; then echo "WATCH memory available ${avail}G"; break; fi
  if [ "$age" -gt 1500 ]; then echo "WATCH no result for ${age}s"; break; fi
  if [ "$bad" -gt "$bad0" ]; then echo "WATCH non-proved results $bad0 -> $bad"; break; fi
  if [ $(( now - t0 )) -ge "$max" ]; then echo "WATCH time"; break; fi
done
python3 -I $N/bin/status.py | head -12
python3 -I $N/bin/rate.py 15
free -g | sed -n 2p
