#!/usr/bin/env python3
"""rn_estimate.py [MS_PER_POP ...] : wall-clock estimates for the kernel runs from the machine's pop counts (the END
lines of the reference tables runs/rn/p<p>_d17_nolimit.tab; p = 0 from ref/rn_machine 0 chunks 17 0 0) and a cost per
pop.  Arithmetic only; the pop counts are MEASURED by ref/rn_machine, the ms per pop come from bin/rn_report.py."""
import sys, re, subprocess

T = '/project/flyspeck-candle-tame'
pops = {}
out = subprocess.run([T + '/ref/rn_machine', '0', 'chunks', '17', '0', '0'], stdout=subprocess.PIPE, check=True).stdout.decode()
pops[0] = int(re.search(r'END chunks=\d+ pops=(\d+)', out).group(1))
stack = {0: int(re.search(r'max_stack=(\d+)', out).group(1))}
hints = {0: int(re.search(r'hints=(\d+)', out.split('END')[1]).group(1))}
for p in (1, 2, 3):
    end = [l for l in open('%s/runs/rn/p%d_d17_nolimit.tab' % (T, p)) if l.startswith('END')][0]
    pops[p] = int(re.search(r'pops=(\d+)', end).group(1))
    hints[p] = int(re.search(r'hints=(\d+)', end).group(1))
    stack[p] = int(re.search(r'max_stack=(\d+)', end).group(1))
rates = [float(x) for x in sys.argv[1:]] or [0.55, 0.75, 0.90]
print('| p | pops of the machine | hints (final tame graphs) | max stack entries | ' +
      ' | '.join('one session at %.2f ms/pop' % r for r in rates) + ' |')
print('|---|---|---|---|' + '---|' * len(rates))
for p in (0, 1, 2, 3):
    print('| %d | %d | %d | %d | ' % (p, pops[p], hints[p], stack[p]) +
          ' | '.join('%.1f h (%.1f d)' % (pops[p] * r / 3.6e6, pops[p] * r / 8.64e7) for r in rates) + ' |')
tot = sum(pops.values())
print('| all | %d | %d | | ' % (tot, sum(hints.values())) +
      ' | '.join('%.0f h (%.1f d)' % (tot * r / 3.6e6, tot * r / 8.64e7) for r in rates) + ' |')
print()
r = rates[len(rates) // 2]
print('| K sessions (time slices, %.2f ms/pop) | p = 1 | p = 3 | p = 2 | all p, K sessions busy throughout | memory (5.2 GB RSS each) |' % r)
print('|---|---|---|---|---|---|')
for k in (1, 2, 4, 8, 16, 32):
    print('| %d | %s | %.0f h |  %.1f GB |' % (k, ' | '.join('%.1f h' % (pops[p] * r / 3.6e6 / k) for p in (1, 3, 2)),
                                               tot * r / 3.6e6 / k, 5.2 * k))
