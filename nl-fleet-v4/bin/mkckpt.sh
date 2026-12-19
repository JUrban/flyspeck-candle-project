#!/usr/bin/env bash
# usage: mkckpt.sh NAME HEAP_MB TIMEOUT_S INPUT.ml...   (cold start in root0, feed inputs, checkpoint when "MARK ckpt-ready" is printed)
# or:    BASE=<ckptdir> mkckpt.sh NAME 0 TIMEOUT_S INPUT.ml...  (restore BASE, feed inputs, checkpoint)
set -euo pipefail
N=/project/flyspeck-candle-nlwork
RT=${RT:-/project/flyspeck-candle-runs/nonpromotable-dev-link-direct-fast-nl-b3fb54e-0f9690d-bc47e65-attempt-005}
ROOT=${ROOT:-$N/root0}
name=$1; heap=$2; tmo=$3; shift 3
out=$N/ckpt/$name
[[ ! -e $out ]] || { echo "exists: $out" >&2; exit 2; }
mkdir -p $out/checkpoint $out/dmtcp-tmp
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
mkfifo $out/in.fifo
tail -f /dev/null > $out/in.fifo & keeper=$!
cleanup() { kill $keeper 2>/dev/null || true; [[ -z ${rp:-} ]] || kill $rp 2>/dev/null || true; }
trap cleanup EXIT
cd $ROOT
if [[ -n ${BASE:-} ]]; then
  ck=$(ls $BASE/checkpoint/ckpt_*.dmtcp)
  env -i PATH=$PATH LC_ALL=C DMTCP_TMPDIR=$out/dmtcp-tmp timeout $tmo dmtcp_restart --new-coordinator --coord-port 0 \
    --port-file $out/coord.port --ckptdir $out/checkpoint $ck < $out/in.fifo 2>&1 | python3 -I $N/bin/ts.py > $out/log &
else
  env -i PATH=$PATH LC_ALL=C CML_HEAP_SIZE=$heap DMTCP_TMPDIR=$out/dmtcp-tmp timeout $tmo dmtcp_launch --new-coordinator --coord-port 0 \
    --port-file $out/coord.port --ckptdir $out/checkpoint $RT/cake --candle < $out/in.fifo 2>&1 | python3 -I $N/bin/ts.py > $out/log &
fi
rp=$!
if [[ -n ${BASE:-} ]]; then
  for i in $(seq 1 600); do
    grep -a -q "MARK restore-ready-$name" $out/log 2>/dev/null && break
    printf 'print_endline "MARK restore-ready-%s";;\n' "$name" > $out/in.fifo
    sleep 1
  done
fi
cat "$@" > $out/in.fifo
printf '\nprint_endline "MARK ckpt-ready";;\n' > $out/in.fifo
for i in $(seq 1 $tmo); do
  grep -a -q "MARK ckpt-ready$" $out/log && break
  kill -0 $rp 2>/dev/null || { echo "runtime died" >&2; tail -5 $out/log >&2; exit 1; }
  sleep 1
done
grep -a -q "MARK ckpt-ready$" $out/log || { echo timeout >&2; exit 1; }
sleep 2
dmtcp_command --port $(cat $out/coord.port) -bc
for i in $(seq 1 3600); do
  n=$(ls $out/checkpoint/ | grep -c 'dmtcp$' || true)
  t=$(ls $out/checkpoint/ | grep -c 'temp$' || true)
  [[ $n -ge 1 && $t -eq 0 ]] && break
  sleep 1
done
sleep 1
ls -la $out/checkpoint/
dmtcp_command --port $(cat $out/coord.port) -k 2>/dev/null || true
grep -a -c "ERROR\|EXCEPTION" $out/log || true
echo "ckpt $name ok"
