#!/usr/bin/env python3
"""progress.py: where the one-session NL replay stands.  Reads onesess/ksreplay.log (records proved, their
seconds), the fleet's results (prove_seconds of the same records and of the records still to do) and
onesess/ks_supervise.log.  The estimate: remaining fleet proving seconds times the ratio (seconds here /
fleet seconds) over the records done so far, plus the source and checkpoint overhead seen so far per record."""
import re, json, os, time, calendar
N = '/project/flyspeck-candle-nlwork'; O = N + '/onesess'
fleet = {}
for line in open(N + '/reports/final.tsv'):
    f = line.rstrip('\n').split('\t')
    if f[0].isdigit():
        fleet[f[0]] = f
def fsec(g):
    p = '%s/results/%s.json' % (N, g)
    try:
        return float(json.load(open(p)).get('prove_seconds') or 0)
    except Exception:
        return 0.0
done = {}; first = last = None; ckpt = []; starts = 0
# the supervised run starts at the first line of ks_supervise.log; the trial before it is counted as done but its
# time is not used for the estimate
sup0 = None
if os.path.exists(O + '/ks_supervise.log'):
    l0 = open(O + '/ks_supervise.log').readline()
    sup0 = calendar.timegm(time.strptime(l0[:20], '%Y-%m-%dT%H:%M:%SZ'))
run = {}
for line in open(O + '/ksreplay.log'):
    m = re.match(r'(\S+) K (\d+) .* proved route (\S+) leaves (\S+) seconds (\S+) kept (\d+)', line)
    t = calendar.timegm(time.strptime(line[:20], '%Y-%m-%dT%H:%M:%SZ')) if re.match(r'\d{4}-', line) else None
    if m:
        done[m.group(2)] = float(m.group(5)); last = t; kept = int(m.group(6))
        if sup0 is not None and t >= sup0:
            run[m.group(2)] = float(m.group(5))
            if first is None: first = sup0
    m = re.search(r'checkpoint (\S+): (\d+) kept, (\d+) s', line)
    if m: ckpt.append((m.group(1), int(m.group(2)), int(m.group(3))))
    if 'driver start' in line: starts += 1
here = sum(done.values()); fl_done = sum(fsec(g) for g in done)
left = [g for g in fleet if g not in done]
fl_left = sum(fsec(g) for g in left)
total_fleet = fl_done + fl_left
print('records proved in K: %d of %d (kept %d); driver starts %d; checkpoints %d (%d s in all)' % (
    len(done), len(fleet), kept, starts, len(ckpt), sum(c[2] for c in ckpt)))
print('seconds here %.0f for records whose fleet prove_seconds sum to %.0f: ratio %.2f' % (here, fl_done, here / max(fl_done, 1)))
print('fleet prove_seconds: done %.2f h, left %.2f h (total %.2f h)' % (fl_done / 3600, fl_left / 3600, total_fleet / 3600))
if last and first and last > first:
    wall = last - first
    fl_run = sum(fsec(g) for g in run)
    print('supervised run: %d records, seconds here %.0f, fleet prove_seconds %.0f (ratio %.2f)' % (
        len(run), sum(run.values()), fl_run, sum(run.values()) / max(fl_run, 1)))
    fl_done = fl_run
    eta = fl_left * (wall / max(fl_done, 1))
    print('wall time of the supervised run: %.2f h; estimate for the rest (wall per fleet second %.2f): %.1f h -> about %s UTC' % (
        wall / 3600, wall / max(fl_done, 1), eta / 3600, time.strftime('%Y-%m-%d %H:%M', time.gmtime(last + eta))))
if ckpt: print('last checkpoint: %s' % ckpt[-1][0])
