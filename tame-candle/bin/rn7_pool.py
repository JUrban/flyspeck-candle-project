#!/usr/bin/env python3
"""rn7_pool.py JOBFILE MAXPAR START_AVAIL_GB : runs the part runs of JOBFILE (bin/rn7_supervise3.sh, one live session
each), at most MAXPAR at a time, in the file's order; a new one is started only when START_AVAIL_GB are available
(and at most one per 90 s).  JOBFILE is read again in every cycle (jobs can be appended while the pool runs):
    RUN SESSION GUARD MIN_START DRIVER_ARGS...        ('#' lines are comments)
                                                      (the pool adds --session SESSION to the driver's arguments)
    END                                               (the pool ends when all jobs above are finished or failed)
A finished run's session is stopped (its last checkpoint holds the theorem).  A run that is already finished
(runs/rn7/RUN/state.json) is skipped, so the pool can be started again after a crash: every run resumes from its
last checkpoint.  Log: JOBFILE.log"""
import json, os, shlex, subprocess, sys, time

N = '/project/flyspeck-candle-nlwork'
T = '/project/flyspeck-candle-tame'


def avail_gb():
    for line in open('/proc/meminfo'):
        if line.startswith('MemAvailable'):
            return int(line.split()[1]) / 1048576.0
    return 0.0


def finished(run):
    p = '%s/runs/rn7/%s/state.json' % (T, run)
    try:
        return bool(json.load(open(p)).get('finished'))
    except Exception:
        return False


def main():
    jobfile = sys.argv[1]; maxpar = int(sys.argv[2]); start_avail = float(sys.argv[3])
    logf = open(jobfile + '.log', 'a')

    def log(msg):
        line = '%s %s' % (time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), msg)
        logf.write(line + '\n'); logf.flush(); print(line, flush=True)

    def stop_session(sess):
        subprocess.run([N + '/bin/live.sh', 'stop', sess], capture_output=True)
        d = '%s/live/%s' % (N, sess)
        if os.path.isdir(d):
            os.makedirs(N + '/live/old', exist_ok=True)
            os.rename(d, '%s/live/old/%s.%d' % (N, sess, int(time.time())))
    running = {}      # run -> (Popen, session)
    failed = set(); done = set()
    last_start = 0.0
    log('pool start: %s maxpar %d start_avail %.0f' % (jobfile, maxpar, start_avail))
    while True:
        jobs = []; end = False
        for line in open(jobfile):
            f = shlex.split(line, comments=True)
            if not f:
                continue
            if f[0] == 'END':
                end = True; continue
            jobs.append((f[0], f[1], f[2], f[3], f[4:]))
        for run, (pr, sess) in list(running.items()):
            rc = pr.poll()
            if rc is None:
                continue
            del running[run]
            if finished(run):
                done.add(run); stop_session(sess)
                log('finished %s (session %s stopped); running %d' % (run, sess, len(running)))
            else:
                failed.add(run)
                log('FAILED %s (supervisor exit %s), see runs/rn7/%s/nohup.out; its session %s is left as it is' % (run, rc, run, sess))
        for run, sess, guard, min_start, args in jobs:
            if run in running or run in failed or run in done:
                continue
            if finished(run):
                done.add(run); continue
            if os.path.exists('%s/runs/rn7/%s/STOP' % (T, run)):
                continue
            if len(running) >= maxpar or time.time() - last_start < 90 or avail_gb() < start_avail:
                break
            env = dict(os.environ, SESSION=sess, GUARD=guard, MIN_START=min_start)
            out = open('%s/runs/rn7/pool_%s.out' % (T, run), 'a')
            pr = subprocess.Popen([T + '/bin/rn7_supervise3.sh', run] + args + ['--session', sess], env=env, stdout=out,
                                  stderr=out, cwd=T)
            running[run] = (pr, sess); last_start = time.time()
            log('started %s in session %s (available %.0f GB); running %d' % (run, sess, avail_gb(), len(running)))
            break
        if end and not running and all(r in done or r in failed for r, _, _, _, _ in jobs):
            log('pool end: finished %d, failed %d %s' % (len(done), len(failed), sorted(failed)))
            return 1 if failed else 0
        time.sleep(10)


if __name__ == '__main__':
    sys.exit(main())
