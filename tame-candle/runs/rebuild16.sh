#!/usr/bin/env bash
# rebuild16.sh: FROM-SCRATCH build of the whole tame development in a small-lineage session with a 16 GB heap
# (the 4 GB sessions die when a chunk returns a stack of several thousand graphs: p = 3, p = 2).
# Cold core tcore16g, then every file in order, stop at the first error; checkpoint trun7_base16.
# START_AT=<file> continues in the live session TF at that file.  runs/rebuild/final0.ml and final2.ml are the
# proof/ files without their last lines, which need the result of an earlier long run of the old machine.
# Log: runs/rebuild16.log.  This is also the first replay of the complete development in one go.
set -u
N=/project/flyspeck-candle-nlwork; T=/project/flyspeck-candle-tame; L=$T/runs/rebuild16.log
[ -z "${START_AT:-}" ] && : > $L
cd $N
if [ ! -d ckpt/tcore16g ]; then
  echo "=== core $(date -u +%T)" >> $L
  RT=/project/flyspeck-candle-runs/nonpromotable-dev-link-cc36ecadd-1109fdf-attempt-001 ROOT=$N/root1 \
    bin/mkckpt.sh tcore16g 16384 900 $N/src/core.ml >> $L 2>&1 || { echo "STOP core build failed" >> $L; exit 1; }
fi
if [ -z "${START_AT:-}" ]; then
  ROOT=$N/root1 bin/live.sh start TF tcore16g >> $L 2>&1 || { echo "STOP session start failed" >> $L; exit 1; }
fi
for f in defs mono1 mono2 mono3 mono4 enc tame2a_gen tame2b_gen hints0 drv layb1 layb2 layb3 layb3b layb4 layb5 layb6 \
         final0 layb7 layb8 layb9 tame2c_gen layb10 tab2 layb11 layb12 final2 \
         rn_lemmas rn_driver rn_frontier rn_sub rn_setup_p0 rn_arch1s rn_arch3s \
         tame2d_gen layb13 sp_drv sp_tame4_gen sp_layb14 sp_layb15 sp_final sp_tame5_gen sp_layb16 sp_tame6_gen \
         sp_layb17 sp_final6 sp_tame7_gen sp_layb18 sp_final7 rn7_lemmas rn7_driver rn7_fast; do
  echo "=== $f $(date -u +%T)" >> $L
  [ -n "${START_AT:-}" ] && [ "$f" != "$START_AT" ] && continue
  START_AT=
  src=$T/proof/$f.ml; [ -f $T/runs/rebuild/$f.ml ] && src=$T/runs/rebuild/$f.ml   # final0, final2 without their run lines
  out=$(LINES_MAX=100000 COLS=300 bin/live.sh send TF $src 2400)
  echo "$out" | grep -a -E "EXCEPTION|ERROR|Failure|STILL RUNNING|_LOADED|ENC_REFS|HINTS|FINAL0|TABPROP|TGCOVER|RN7FAST|axioms" | tail -5 | cut -c1-240 >> $L
  if echo "$out" | grep -a -q -E "EXCEPTION|ERROR:|STILL RUNNING"; then echo "STOP at $f" >> $L; exit 2; fi
done
echo "=== axioms $(date -u +%T)" >> $L
printf 'print_endline ("REBUILD16 axioms=" ^ string_of_int (length (axioms())));;\n' > $T/runs/rebuild16_ax.ml
bin/live.sh send TF $T/runs/rebuild16_ax.ml 100 | grep -a "REBUILD16" >> $L
echo "=== checkpoint $(date -u +%T)" >> $L
ROOT=$N/root1 bin/live.sh ckpt TF trun7_base16 >> $L 2>&1
echo "DONE $(date -u +%T)" >> $L
