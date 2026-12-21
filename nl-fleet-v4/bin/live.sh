#!/usr/bin/env bash
# live.sh start NAME CKPT      : restore CKPT into a long-lived session $N/live/NAME (background)
# live.sh send NAME FILE [TMO] : feed FILE, wait for completion marker, print the new log part (ANSI stripped)
# live.sh stop NAME            : kill the session
# live.sh ckpt NAME NEWCKPT    : checkpoint the live session into $N/ckpt/NEWCKPT (session keeps running)
# DMTCP_CHECKPOINT_DIR: after a checkpoint the coordinator writes dmtcp_restart_script*.sh into this directory;
#   without it the script goes to the coordinator's working directory (ROOT), and when ROOT is not writable the
#   coordinator fails an assertion and the session dies with it (session K, 21 Dec 2026, see onesess/NOTES.md).
set -euo pipefail
N=/project/flyspeck-candle-nlwork
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
cmd=$1; name=$2; d=$N/live/$name
case $cmd in
start)
  ck=$(ls $N/ckpt/$3/checkpoint/ckpt_*.dmtcp)
  [[ ! -e $d ]] || { echo "exists: $d" >&2; exit 2; }
  mkdir -p $d/dmtcp-tmp $d/checkpoint
  mkfifo $d/in.fifo
  ( cd ${ROOT:-$N/root0}
    setsid nohup bash -c "tail -f /dev/null > $d/in.fifo & echo \$! > $d/keeper.pid
      env -i PATH=$PATH LC_ALL=C DMTCP_TMPDIR=$d/dmtcp-tmp DMTCP_CHECKPOINT_DIR=$d/checkpoint dmtcp_restart --new-coordinator --coord-port 0 \
        --port-file $d/coord.port --ckptdir $d/checkpoint $ck < $d/in.fifo 2>&1 | python3 -I $N/bin/ts.py > $d/log" > /dev/null 2>&1 & )
  for i in $(seq 1 900); do
    grep -a -q "MARK live-ready-$name" $d/log 2>/dev/null && break
    [[ -p $d/in.fifo ]] && printf 'print_endline "MARK live-ready-%s";;\n' "$name" > $d/in.fifo
    sleep 1
  done
  grep -a -q "MARK live-ready-$name" $d/log && echo "live $name ready" || { echo "live $name FAILED" >&2; exit 1; }
  ;;
send)
  f=$3; tmo=${4:-100}
  tag=$(date +%s%N)
  off=$(stat -c %s $d/log)
  { sed '/^needs /d' "$f"; printf '\nprint_endline "MARK sent-%s";;\n' "$tag"; } > $d/in.fifo
  ok=0
  for i in $(seq 1 $((tmo*5))); do
    tail -c +$((off+1)) $d/log | grep -a -q "MARK sent-$tag\$" && { ok=1; break; }
    sleep 0.2
  done
  tail -c +$((off+1)) $d/log | sed 's/\x1b\[[0-9;]*m//g' | grep -a -v "MARK sent-$tag" | cut -c1-${COLS:-400} | tail -n ${LINES_MAX:-60}
  [[ $ok = 1 ]] || echo "### STILL RUNNING after ${tmo}s (tag $tag)"
  ;;
stop)
  dmtcp_command --port $(cat $d/coord.port) -k 2>/dev/null || true
  kill $(cat $d/keeper.pid) 2>/dev/null || true
  echo stopped
  ;;
ckpt)
  out=$N/ckpt/$3; [[ ! -e $out ]] || { echo "exists: $out" >&2; exit 2; }
  mkdir -p $out
  rm -f $d/checkpoint/ckpt_*.dmtcp
  dmtcp_command --port $(cat $d/coord.port) -bc
  for i in $(seq 1 3600); do
    n=$(ls $d/checkpoint/ | grep -c 'dmtcp$' || true); t=$(ls $d/checkpoint/ | grep -c 'temp$' || true)
    [[ $n -ge 1 && $t -eq 0 ]] && break; sleep 1
  done
  mkdir -p $out/checkpoint; cp --reflink=auto $d/checkpoint/ckpt_*.dmtcp $out/checkpoint/
  ls -la $out/checkpoint/
  ;;
esac
