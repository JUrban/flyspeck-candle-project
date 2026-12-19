#!/usr/bin/env bash
# swap.sh W [BASE] [SEARCHBIN] [EXTRA...] : when worker W's driver has exited (touch STOP-W first),
# stop its session and restart W from checkpoint BASE (default nlbase5) with the given search binary.
N=/project/flyspeck-candle-nlwork
w=$1; base=${2:-nlbase5}; sbin=${3:-nlsearch4}; shift; shift || true; shift || true
cd $N
while ps -eo args | awk -v w="$w" '$1=="python3" && $3=="bin/nlfleet.py" && $4==w {f=1} END{exit !f}'; do sleep 5; done
bin/live.sh stop $w
sleep 3
mkdir -p live/old
mv live/$w live/old/$w.$(date +%s)
rm -f STOP-$w
nohup python3 -I bin/nlfleet.py $w $base data/queue1.jsonl --threads 3 --search-bin $sbin --chunk-tokens 2000 "$@" > runs/fleet-$w.out 2>&1 &
