#!/usr/bin/env bash
# leaf_test.sh NAME CKPT GUARD_GB : spare session NAME restored from the replay checkpoint CKPT; sends
# onesess/ks_step3.ml and onesess/leaf_test.ml; output onesess/leaf_test.CKPT.out; the session is stopped at the end.
set -u
N=/project/flyspeck-candle-nlwork; O=$N/onesess; S=$1; ck=$2; guard=$3
export PATH=/project/bin:/usr/local/bin:/usr/bin:/bin
[ "$S" = K ] && { echo "not for K" >&2; exit 2; }
cd $N
[ -e live/$S ] && { echo "live/$S exists" >&2; exit 2; }
$O/spare.sh $S $guard $ck &
wpid=$!
for i in $(seq 1 60); do [ -e live/$S/coord.port ] && break; sleep 5; done
sleep 20
LINES_MAX=100000000 COLS=600 timeout 420 bin/live.sh send $S $O/ks_step3.ml 300 | sed 's/\x1b\[[0-9;]*m//g' | grep -a "KS_STEP3_LOADED\|ERROR\|EXCEPTION"
LINES_MAX=100000000 COLS=600 timeout 7320 bin/live.sh send $S $O/leaf_test.ml 7200 > $O/leaf_test.$ck.out 2>&1
echo "send exit $?"
touch $O/STOP-$S; wait $wpid
sed 's/\x1b\[[0-9;]*m//g' $O/leaf_test.$ck.out | grep -a "KSLT begin\|KSLT end" | cut -c1-300
