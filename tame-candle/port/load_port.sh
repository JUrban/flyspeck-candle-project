#!/usr/bin/env bash
# load_port.sh SESSION [START_AT] : sends the files of port/ORDER (port/files/<name>.ml) to a full-build session
# that has port/kssig.ml and port/fsbridge.ml loaded, in order, and stops at the first error.
# KEEP_GOING=1: do not stop at an error (to collect all errors of a first pass).
# Output of each file: port/out/<name>.out ; log: port/load_port.log (appended).
set -u
N=/project/flyspeck-candle-nlwork; T=/project/flyspeck-candle-tame; S=$1; START=${2:-}; L=$T/port/load_port.log
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
say() { echo "$(date -u +%FT%TZ) $S $*" >> $L; }
alive() { timeout 20 dmtcp_command --port "$(cat $N/live/$S/coord.port 2>/dev/null)" -s 2>/dev/null | grep -q "RUNNING=yes"; }
say "begin (start at: ${START:-first})"
while IFS=$'\t' read -r f src md5; do
  [ -n "$START" ] && [ "$f" != "$START" ] && continue
  START=
  alive || { say "session not running"; exit 3; }
  t0=$(date +%s)
  LINES_MAX=1000000 COLS=400 timeout 3000 $N/bin/live.sh send $S $T/port/files/$f.ml 2700 > $T/port/out/$f.out 2>&1
  ne=$(grep -a -c "ERROR\|EXCEPTION\|Exception\|STILL RUNNING\|Parsing failed" $T/port/out/$f.out)
  say "$f: $(( $(date +%s) - t0 )) s, error lines $ne, last marker: $(grep -a -o '[A-Z0-9_]*_LOADED[^\"]*\|RN_ARCH_LOADED.*\|axioms=[0-9]*' $T/port/out/$f.out | tail -n 1 | cut -c1-80)"
  if [ "$ne" != 0 ]; then
    if [ -n "${KEEP_GOING:-}" ]; then say "errors in $f (going on: KEEP_GOING)"; else say "STOP at $f"; exit 1; fi
  fi
done < $T/port/ORDER
say "all files loaded"
