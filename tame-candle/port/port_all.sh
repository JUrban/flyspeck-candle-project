#!/usr/bin/env bash
# port_all.sh SESSION : the whole tame port into a full-build session that has none of it yet (a spare session
# for the rehearsal; later the main session after the last NL build action):
#   1. port/kssig.ml, port/fsbridge.ml          (the definition names bound to Flyspeck's own constants)
#   2. port/defs_sigs.ml                         (87 signatures equal to port/defs_sigs.ref.out, else stop)
#   3. port/load_port.sh SESSION                 (the 60 proof files in order, stop at the first error)
#   4. port/arch_bridge.ml                       (the four archives are parts of tame_archive_lists)
#   5. port/ks_cov.ml                            (keeping the run results; the final theorems)
# Log: port/port_all.log (appended); outputs in port/out/.  Exit 0 only if every step passed.
set -u
N=/project/flyspeck-candle-nlwork; T=/project/flyspeck-candle-tame; S=$1; L=$T/port/port_all.log
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
say() { echo "$(date -u +%FT%TZ) $S $*" >> $L; }
alive() { timeout 20 dmtcp_command --port "$(cat $N/live/$S/coord.port 2>/dev/null)" -s 2>/dev/null | grep -q "RUNNING=yes"; }
send() { alive || { say "session not running"; exit 3; }
         LINES_MAX=1000000 COLS=400 timeout $(( $2 + 120 )) $N/bin/live.sh send $S $1 $2 > $3 2>&1; }
errs() { grep -a -c "ERROR\|EXCEPTION\|Exception\|STILL RUNNING\|Parsing failed" $1; }
AX=${AXIOMS:-3}     # 3 in the main session; a spare session that rehearsed the last NL action with imports has 4
say "begin"
mkdir -p $T/port/out
send $T/port/kssig.ml 120 $T/port/out/kssig.out; [ "$(errs $T/port/out/kssig.out)" = 0 ] || { say "STOP kssig"; exit 1; }
send $T/port/fsbridge.ml 600 $T/port/out/fsbridge.out
[ "$(errs $T/port/out/fsbridge.out)" = 0 ] || { say "STOP fsbridge: $(errs $T/port/out/fsbridge.out) error lines"; exit 1; }
send $T/port/defs_sigs.ml 300 $T/port/out/defs_sigs.out
cmp=$(python3 -I - $T/port/defs_sigs.ref.out $T/port/out/defs_sigs.out <<'PY'
import re, sys
def rd(f):
    d = {}
    for l in open(f, errors='replace'):
        m = re.search(r'KSSIG (\S+) hyps=(\d+) ([0-9a-f]+)', l)
        if m: d[m.group(1)] = (m.group(2), m.group(3))
    return d
a = rd(sys.argv[1]); b = rd(sys.argv[2])
print('%d names, same %d, different %d' % (len(a), sum(1 for n in a if b.get(n) == a[n]), sum(1 for n in a if b.get(n) != a[n])))
PY
)
say "definition signatures: $cmp"
case "$cmp" in "87 names, same 87, different 0") ;; *) say "STOP signatures"; exit 1;; esac
$T/port/load_port.sh $S || { say "STOP load_port (see port/load_port.log)"; exit 1; }
say "60 proof files loaded"
t0=$(date +%s)
send $T/port/arch_bridge.ml 3000 $T/port/out/arch_bridge.out
say "arch_bridge: $(( $(date +%s) - t0 )) s, error lines $(errs $T/port/out/arch_bridge.out); $(sed 's/\x1b\[[0-9;]*m//g' $T/port/out/arch_bridge.out | grep -a -o 'KSARCH[^|]*' | tr '\n' ';' | cut -c1-200)"
[ "$(errs $T/port/out/arch_bridge.out)" = 0 ] || { say "STOP arch_bridge"; exit 1; }
grep -a -q "KSARCH_LOADED axioms=$AX" $T/port/out/arch_bridge.out || { say "STOP arch_bridge: no KSARCH_LOADED axioms=$AX"; exit 1; }
send $T/port/ks_cov.ml 300 $T/port/out/ks_cov.out
grep -a -q "KS_COV_LOADED axioms=$AX" $T/port/out/ks_cov.out || { say "STOP ks_cov"; exit 1; }
[ "$(errs $T/port/out/ks_cov.out)" = 0 ] || { say "STOP ks_cov: error lines"; exit 1; }
say "port complete (axioms=$AX)"
