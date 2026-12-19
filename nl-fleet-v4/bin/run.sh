#!/usr/bin/env bash
# usage: run.sh CKPTNAME OUTDIR TIMEOUT_S INPUT.ml...   restore checkpoint, feed inputs, wait for "MARK run-done", kill
set -euo pipefail
N=/project/flyspeck-candle-nlwork
ROOT=${ROOT:-$N/root0}
base=$N/ckpt/$1; out=$2; tmo=$3; shift 3
[[ ! -e $out ]] || { echo "exists: $out" >&2; exit 2; }
mkdir -p $out/dmtcp-tmp
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
ck=$(ls $base/checkpoint/ckpt_*.dmtcp)
mkfifo $out/in.fifo
tail -f /dev/null > $out/in.fifo & keeper=$!
cleanup() { kill $keeper 2>/dev/null || true; [[ -z ${rp:-} ]] || kill $rp 2>/dev/null || true; pkill -P $$ 2>/dev/null || true; }
trap cleanup EXIT
cd $ROOT
env -i PATH=$PATH LC_ALL=C DMTCP_TMPDIR=$out/dmtcp-tmp timeout $tmo dmtcp_restart --new-coordinator --coord-port 0 \
    --port-file $out/coord.port $ck < $out/in.fifo 2>&1 | python3 -I $N/bin/ts.py > $out/log &
rp=$!
tag=$(basename $out)-$$
for i in $(seq 1 600); do
  grep -a -q "MARK restore-ready-$tag" $out/log 2>/dev/null && break
  printf 'print_endline "MARK restore-ready-%s";;\n' "$tag" > $out/in.fifo
  sleep 0.5
done
cat "$@" > $out/in.fifo
printf '\nprint_endline "MARK run-done";;\n' > $out/in.fifo
for i in $(seq 1 $tmo); do
  grep -a -q "MARK run-done$" $out/log && break
  kill -0 $rp 2>/dev/null || break
  sleep 1
done
dmtcp_command --port $(cat $out/coord.port) -k 2>/dev/null || true
grep -a -q "MARK run-done$" $out/log && echo "run ok" || { echo "run FAILED/timeout" >&2; exit 1; }
