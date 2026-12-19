#!/bin/bash
# p1_finish.sh: ends the p = 1 run of 19 Dec by hand (after the driver was stopped while a chunk was in flight):
# wait for the session, record the chunk from the session log, partial theorem, stack comparison, checkpoint, stop.
T=/project/flyspeck-candle-tame; N=/project/flyspeck-candle-nlwork; cd $T
python3 -I - <<'PY' || exit 1
import sys, json
sys.path.insert(0, '/project/flyspeck-candle-tame/bin')
import rn_drive
r = rn_drive.Run('p1run')
k, pops, segs = r.session_state(900)          # answers when the chunk in flight is done
print('session at chunk', k, 'pops', pops, 'segments', segs)
PY
bin/rn_addrow.py p1run
python3 -I - <<'PY' || exit 1
import json
T = '/project/flyspeck-candle-tame/runs/rn/p1run/'
last = [l.rstrip('\n').split('\t') for l in open(T + 'progress.tsv')][-1]
s = json.load(open(T + 'state.json'))
s.update(chunk=int(last[0]), pops=int(last[1]), hints=int(last[2]))
json.dump(s, open(T + 'state.json.new', 'w'), indent=1)
import os
os.replace(T + 'state.json.new', T + 'state.json')
print('state', s['chunk'], s['pops'], s['hints'])
PY
bin/rn_drive.py final p1run && bin/rn_drive.py frontier p1run
k=$(python3 -I -c "import json;print(json.load(open('$T/runs/rn/p1run/state.json'))['chunk'])")
(cd $N && bin/live.sh ckpt TB trun_p1run_end$k) | tail -1
python3 -I - <<PY
import json, os
p = '$T/runs/rn/p1run/state.json'
s = json.load(open(p))
if os.path.isdir('$N/ckpt/trun_p1run_end$k/checkpoint'):
    s.update(ckpt='trun_p1run_end$k', ckpt_chunk=$k)
    s.setdefault('ckpts', []).append('trun_p1run_end$k')
    json.dump(s, open(p + '.new', 'w'), indent=1)
    os.replace(p + '.new', p)
    print('state.json: ckpt trun_p1run_end$k')
PY
echo "$(date -u +%FT%TZ) checkpoint trun_p1run_end$k (partial theorem after chunk $k bound to rn_thm_p1run)"
(cd $N && bin/live.sh stop TB)
echo "$(date -u +%FT%TZ) session stopped"
