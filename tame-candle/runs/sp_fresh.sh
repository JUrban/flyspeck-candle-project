#!/usr/bin/env bash
# fresh-session validation: restore tproof6, load the speed-work files in order, run the complete p = 0 run of c_run7,
# print the theorems, checkpoint as $1.  Output: runs/sp_fresh.log
set -u
N=/project/flyspeck-candle-nlwork; T=/project/flyspeck-candle-tame; L=$T/runs/sp_fresh.log
cd $N
: > $L
ROOT=$N/root1 bin/live.sh start TA tproof6 >> $L 2>&1
for f in proof/tame2d_gen.ml proof/layb13.ml proof/sp_drv.ml proof/sp_tame4_gen.ml proof/sp_layb14.ml proof/sp_layb15.ml \
         proof/sp_final.ml proof/sp_tame5_gen.ml proof/sp_layb16.ml proof/sp_tame6_gen.ml proof/sp_layb17.ml proof/sp_final6.ml \
         proof/sp_tame7_gen.ml proof/sp_layb18.ml proof/sp_final7.ml proof/sp_tame8_gen.ml proof/sp_layb19.ml proof/sp_final8.ml; do
  echo "=== $f" >> $L
  LINES_MAX=100000 COLS=300 bin/live.sh send TA $T/$f 300 | grep -a -E "xception|EXCEPTION|ERROR|rror|Failure|STILL|_LOADED" >> $L 2>&1
done
echo "=== final run" >> $L
LINES_MAX=100000 COLS=2000 bin/live.sh send TA $T/runs/sp_final_run.ml 400 | grep -a -E "xception|EXCEPTION|rror|TGRUN|STILL|SPMARK|SPCOVER" >> $L 2>&1
echo "=== theorems" >> $L
LINES_MAX=100000 COLS=3000 bin/live.sh send TA $T/runs/sp_thms.ml 200 | grep -a -E "xception|EXCEPTION|rror|SPTHM|^ *[0-9.]+ +[^#]" > $T/runs/sp_thms.out 2>&1
grep -a -c SPTHM $T/runs/sp_thms.out >> $L
echo "=== p1 hints" >> $L
bin/live.sh send TA $T/runs/sp_hints1r.ml 200 | grep -a -E "xception|EXCEPTION|rror|STILL|SPHINTS" | cut -c1-20,220-400 >> $L 2>&1
echo "=== checkpoint $1" >> $L
ROOT=$N/root1 bin/live.sh ckpt TA $1 >> $L 2>&1
echo "=== done $(date -u +%T)" >> $L
