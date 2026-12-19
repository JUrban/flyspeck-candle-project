#!/bin/bash
# p = 2 hints (ref/mkhints.py, the user's tool) with a memory watchdog: killed when MemAvailable < 25 GB
cd /project/flyspeck-candle-tame
python3 -I ref/mkhints.py ref/finals2.txt /project/repos/flyspeck/formal_graph/archive/Pent.ML proof/rn_hints2.ml p2 > runs/rn/mkhints2.out 2>&1 &
pid=$!
while kill -0 $pid 2>/dev/null; do
  av=$(awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo)
  if [ "$av" -lt 25 ]; then kill $pid; echo "$(date -u +%FT%TZ) killed: available $av GB" >> runs/rn/mkhints2.out; break; fi
  sleep 5
done
