#!/usr/bin/env python3
"""rn7_parts_recheck.py OUTDIR CKPT...: restore check of link and part checkpoints.  One at a time: restores CKPT
into the spare session RC, sends runs/rn7/recheck/recheck.ml (prints the link the session holds - hashes of its
antecedents, its goal - and, in a finished part session, the part theorem again with the aconv test against its
antecedent), saves the output as OUTDIR/CKPT.out, stops the session.  Skips checkpoints that have an output with
an RN7RECHECKLINK line.  Waits for 25 GB of available memory before every restore."""
import os, subprocess, sys, time

N = '/project/flyspeck-candle-nlwork'
T = '/project/flyspeck-candle-tame'
SESS = 'RC'


def avail():
    for line in open('/proc/meminfo'):
        if line.startswith('MemAvailable'):
            return int(line.split()[1]) // 1048576
    return 0


def main():
    outdir = sys.argv[1]
    env = dict(os.environ, ROOT=N + '/root1')
    for ck in sys.argv[2:]:
        out = os.path.join(outdir, ck + '.out')
        if os.path.exists(out) and 'RN7RECHECKLINK' in open(out).read():
            print(ck, 'already checked', flush=True); continue
        while avail() < 25:
            time.sleep(30)
        if os.path.exists(N + '/live/' + SESS):
            sys.exit('live session dir %s exists: stop it first' % SESS)
        t0 = time.time()
        r = subprocess.run([N + '/bin/live.sh', 'start', SESS, ck], capture_output=True, text=True, env=env)
        if 'ready' not in r.stdout:
            print(ck, 'RESTORE FAILED', r.stdout[-200:], r.stderr[-200:], flush=True)
        else:
            s = subprocess.run([N + '/bin/live.sh', 'send', SESS, T + '/runs/rn7/recheck/recheck.ml', '600'],
                               capture_output=True, text=True, env=dict(env, COLS='4000', LINES_MAX='40'))
            open(out, 'w').write(s.stdout)
            lines = [l for l in s.stdout.splitlines() if 'RN7RECHECK' in l]
            print(ck, '%.0f s' % (time.time() - t0), ' | '.join(l[l.index('RN7RECHECK'):][:150] for l in lines), flush=True)
        subprocess.run([N + '/bin/live.sh', 'stop', SESS], capture_output=True, env=env)
        time.sleep(3)
        if os.path.isdir(N + '/live/' + SESS):
            os.makedirs(N + '/live/old', exist_ok=True)
            os.rename(N + '/live/' + SESS, N + '/live/old/%s.%d' % (SESS, int(time.time())))
    print('RECHECK DONE', flush=True)


if __name__ == '__main__':
    main()
