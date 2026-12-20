#!/usr/bin/env python3
"""rn7_parts_cmds.py PLAN.json NAME SESSION_PREFIX [PART_ARGS...] : the part options of bin/rn7_run2.py for every part
of a plan (bin/rn7_parts_plan.py), one line per part:  <run name> <session> <options>
  run name = NAME<j>, session = SESSION_PREFIX<j>"""
import json, sys
plan = json.load(open(sys.argv[1])); name = sys.argv[2]; pre = sys.argv[3]
for p in plan['parts']:
    print('%s%d %s%d --part %s%d --part-j %d --part-pops %d --part-hpos %d --part-end-pops %d --part-end-hpos %d'
          % (name, p['j'], pre, p['j'], name, p['j'], p['j'], p['start_pops'], p['start_hints'], p['end_pops'], p['end_hints']))
