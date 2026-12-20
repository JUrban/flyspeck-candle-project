#!/usr/bin/env python3
"""rn7_exact.py SESSION NAME J POPS HPOS LOGB HINTS_FILE GIVE ARCH_ENC OUTDIR
In a live clone of a LINK checkpoint (proof/rn7_slice.ml): makes part J (a single heavy entry) the stack of the session
(rn7_part_start NAME J POPS HPOS) and runs ONE chunk of exactly 2^LOGB steps on it (rn7_bounded_s LOGB 2048, one
block, so no early return), with GIVE hints from position HPOS; then prints the state and the frames.  The session
then holds the sub-frontier that ref/sp_front7b lists for the entry (FSUB = 2^LOGB): plan it with
bin/rn7_parts_plan.py, send the rn7_make_link line and checkpoint the session as the sub-link."""
import os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rn7_run2 as R

sess, name, j, pops, hpos, logb, hfile, give, arch, outdir = sys.argv[1:11]
j = int(j); pops = int(pops); hpos = int(hpos); logb = int(logb); give = int(give)
os.makedirs(outdir, exist_ok=True)


def send(text, timeout, tag):
    f = '%s/exact_%s.ml' % (outdir, tag)
    open(f, 'w').write(text + '\n')
    env = dict(os.environ, LINES_MAX='400', COLS='4000')
    r = subprocess.run([R.N + '/bin/live.sh', 'send', sess, f, str(timeout)], capture_output=True, text=True, env=env)
    return r.stdout


def want(pat, out, what):
    m = re.search(pat, out)
    if not m:
        sys.exit('%s failed: %r' % (what, out[-600:]))
    print(m.group(0)); return m


hints = R.read_hints(hfile)
want(r'RN7PARTSTART name=%s j=%d entries=1 hash=\d+' % (re.escape(name), j),
     send('rn7_part_start "%s" %d %d %d;;' % (name, j, pops, hpos), 900, 'partstart'), 'rn7_part_start')
want(r'RN7BOUNDED b=%d lim=2048 p=\d+ hyps=0 okany=1' % logb, send('rn7_bounded_s %d 2048 (%s);;' % (logb, arch), 900, 'bounded'),
     'rn7_bounded_s')
hs = hints[hpos:hpos + give]
out = send('rn7_step_s 0 "%s";;' % ''.join(R.hint_string(h) for h in hs), 3600, 'chunk')
m = want(r'RN7STATE p=(\d+) k=(\d+) hpos=(\d+) pops=(\d+) stack=(\d+) segs=(\d+)', out, 'the chunk')
if int(m.group(4)) != pops + (1 << logb):
    sys.exit('the chunk made %d pops, not %d (hints used up?)' % (int(m.group(4)) - pops, 1 << logb))
want(r'RN7FRAMES pops=\d+ hpos=\d+ sizes=[0-9,]+', send('rn7_frames ();;', 300, 'frames'), 'rn7_frames')
