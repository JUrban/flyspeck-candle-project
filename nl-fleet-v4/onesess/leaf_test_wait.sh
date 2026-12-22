#!/usr/bin/env bash
# leaf_test_wait.sh MIN_KEPT NAME GUARD_GB : waits until onesess/state.json names a replay checkpoint with at least
# MIN_KEPT kept theorems (ksnl_N with N >= MIN_KEPT, or ksnl_all), then runs onesess/leaf_test.sh NAME CKPT GUARD_GB
# (spare session; never K) and prints the tallies.  Ends without a test when the state already names ks_nl.
set -u
N=/project/flyspeck-candle-nlwork; O=$N/onesess; min=$1; S=$2; guard=$3
cd $N
while true; do
  ck=$(python3 -I -c "
import json
st=json.load(open('$O/state.json')); c=st['last_ckpt']
if c in ('ksnl_all','ks_nl'): print(c)
elif c.startswith('ksnl_') and int(c[5:]) >= $min: print(c)
else: print('')")
  [ -n "$ck" ] && break
  sleep 300
done
[ "$ck" = ks_nl ] && { echo "state names ks_nl: no test"; exit 0; }
echo "$(date -u +%FT%TZ) leaf test on $ck"
$O/leaf_test.sh $S $ck $guard
python3 -I - "$O/leaf_test.$ck.out" <<'PY'
import re, sys
t=re.sub(r'\x1b\[[0-9;]*m','',open(sys.argv[1], errors='replace').read())
L=[l for l in t.splitlines() if 'KSLT' in l]
ok=[l for l in L if 'KSLT ok' in l]; fail=[l for l in L if 'KSLT fail' in l]
other=[l for l in fail if 'ks_leaf: no theorem for' not in l]
print('ok', len(ok), 'fail', len(fail), 'not yet kept', len(fail)-len(other), 'OTHER FAILURES', len(other),
      'ok with hypotheses', sum(1 for l in ok if 'hyps=0' not in l))
for l in other[:20]: print('OTHER:', l[:300])
PY
