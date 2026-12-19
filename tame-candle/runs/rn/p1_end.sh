#!/bin/bash
# p1_end.sh UNTIL(HH:MM): when memory allows: restore the p = 1 run, bind the partial theorem, checkpoint, go on with
# chunks until UNTIL, then partial theorem + stack comparison + final checkpoint + stop.  Written 19 Dec for the
# case that the memory guard has stopped TB.
T=/project/flyspeck-candle-tame; N=/project/flyspeck-candle-nlwork; cd $T
until [ "$(awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo)" -ge 29 ]; do
  [ "$(date -u +%H%M)" -ge 1622 ] && { echo "$(date -u +%FT%TZ) memory never reached 29 GB: no session"; exit 3; }
  sleep 5
done
echo "$(date -u +%FT%TZ) available $(awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo) GB: starting"
bin/rn_drive.py restore p1run || exit 1
bin/rn_drive.py final p1run || exit 1
k=$(python3 -I -c "import json;print(json.load(open('$T/runs/rn/p1run/state.json'))['chunk'])")
(cd $N && bin/live.sh ckpt TB trun_p1run_thm$k) | tail -1
echo "$(date -u +%FT%TZ) checkpoint trun_p1run_thm$k (partial theorem after chunk $k bound to rn_thm_p1run)"
bin/rn_drive.py run p1run --until $1 --ckpt-seconds 900 --ckpt-end
bin/rn_drive.py final p1run && bin/rn_drive.py frontier p1run
k=$(python3 -I -c "import json;print(json.load(open('$T/runs/rn/p1run/state.json'))['chunk'])")
(cd $N && bin/live.sh ckpt TB trun_p1run_end$k) | tail -1
echo "$(date -u +%FT%TZ) checkpoint trun_p1run_end$k"
(cd $N && bin/live.sh stop TB)
echo "$(date -u +%FT%TZ) session stopped"
