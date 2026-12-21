#!/usr/bin/env bash
# recert_worker.sh NAME GUARD_GB MIN_START_GB : one supervised side worker that proves again, with the version 4
# checker and a fresh search (bin/nlreplay.py, base nlbase5), the records whose stored certificate was made for
# checker versions 1-3, so that the one-session replay has version 4 certificates for every record
# (results-recert/, certs-results-recert/, locks-recert/).  Stops the worker below GUARD_GB available memory and
# starts it again when MIN_START_GB are available.  Ends when the queue is done or onesess/STOP-RECERT exists.
set -u
N=/project/flyspeck-candle-nlwork; w=$1; guard=$2; minstart=$3; L=$N/onesess/recert_$w.log
cd $N
avail() { awk '/MemAvailable/ {print int($2/1048576)}' /proc/meminfo; }
unlock() { for o in locks-recert/*/owner; do [ -f "$o" ] || continue; d=$(dirname "$o"); [ -e "$d/done" ] && continue
             if [ "$(cut -d' ' -f1 "$o")" = "$w" ]; then rm "$o"; rmdir "$d"; fi; done; }
while true; do
  [ -e onesess/STOP-RECERT ] && { echo "$(date -u +%FT%TZ) stop file" >> $L; exit 0; }
  if [ "$(avail)" -lt "$minstart" ]; then sleep 30; continue; fi
  [ -d live/$w ] && { bin/live.sh stop $w > /dev/null 2>&1; mv live/$w live/old/$w.$(date +%s); }
  unlock
  echo "$(date -u +%FT%TZ) starting $w (available $(avail)G)" >> $L
  python3 -I bin/nlreplay.py $w nlbase5 data/queue_recert.jsonl --threads 3 --search-bin nlsearch4 --chunk-tokens 2000 \
      --results results-recert --locks locks-recert > runs/recert-$w.out 2>&1 &
  pid=$!
  shed=0
  while kill -0 $pid 2>/dev/null; do
    if [ "$(avail)" -lt "$guard" ] || [ -e onesess/STOP-RECERT ]; then
      kill $pid 2>/dev/null; bin/live.sh stop $w > /dev/null 2>&1; sleep 3
      [ -d live/$w ] && mv live/$w live/old/$w.$(date +%s)
      unlock; shed=1
      echo "$(date -u +%FT%TZ) available $(avail)G < $guard or stop file: $w stopped" >> $L
      break
    fi
    sleep 5
  done
  if [ $shed = 0 ]; then
    wait $pid; echo "$(date -u +%FT%TZ) driver of $w ended with exit $?" >> $L
    bin/live.sh stop $w > /dev/null 2>&1; [ -d live/$w ] && mv live/$w live/old/$w.$(date +%s)
    exit 0
  fi
  sleep 60
done
