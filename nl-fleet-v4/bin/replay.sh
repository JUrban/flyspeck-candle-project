#!/usr/bin/env bash
# replay.sh LIVE [LISTFILE] : send every file of the load order to a live session, report errors per file
N=/project/flyspeck-candle-nlwork
live=$1; list=${2:-$N/src/LOAD_ORDER}
while read -r f; do
  [[ -z $f ]] && continue
  LINES_MAX=100000 COLS=3000 $N/bin/live.sh send $live $N/$f 900 > $N/live/replay.$$.out
  n=$(grep -a -c "ERROR\|EXCEPTION\|Parsing failed\|STILL RUNNING" $N/live/replay.$$.out)
  echo "$f errors=$n"
  if [[ $n != 0 ]]; then sed 's/^ *[0-9.]* //; s/  */ /g' $N/live/replay.$$.out | grep -a -A4 "ERROR\|EXCEPTION\|Parsing failed\|STILL" | cut -c1-300 | head -12; fi
done < $list
rm -f $N/live/replay.$$.out
