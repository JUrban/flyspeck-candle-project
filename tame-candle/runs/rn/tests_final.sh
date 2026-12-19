#!/bin/bash
# tests_final.sh: after the p = 1 run has stopped its session: (1) a windowed time slice of p = 0 with the final
# files (start stack above LIMIT: cut at init), (2) p = 3, first chunks with real hints and the Hex archive loaded
# as strings (proof/rn_arch3s.ml), (3) checkpoint trun_base3.
T=/project/flyspeck-candle-tame; N=/project/flyspeck-candle-nlwork; cd $T
sleep 1
[ "$(date -u +%H%M)" -ge 1626 ] && { echo "too late for the tests"; exit 3; }
[ "$(awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo)" -ge 29 ] || { echo "$(date -u +%FT%TZ) memory below 29 GB: no tests"; exit 3; }
bin/rn_drive.py run p0sl1 && bin/rn_drive.py frontier p0sl1 && bin/rn_drive.py final p0sl1
[ "$(date -u +%H%M)" -ge 1630 ] || { bin/rn_drive.py run p3h --reload --max-chunks 10 && bin/rn_drive.py frontier p3h; }
(cd $N && bin/live.sh ckpt TB trun_base3) | tail -1
echo "$(date -u +%FT%TZ) checkpoint trun_base3"
(cd $N && bin/live.sh stop TB)
echo "$(date -u +%FT%TZ) session stopped (tests)"
