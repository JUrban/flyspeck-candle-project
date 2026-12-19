#!/usr/bin/env python3
"""Run the prototype checker on every record of a dump file, in parallel."""
import sys, time, multiprocessing as mp, signal
sys.path.insert(0, '/project/flyspeck-candle-nlwork/proto')
import nlcheck

def work(args):
    label, lo, hi, progs, S, rule, tmo = args
    def handler(signum, frame):
        raise TimeoutError()
    signal.signal(signal.SIGALRM, handler)
    signal.alarm(tmo)
    t0 = time.time()
    try:
        st = nlcheck.check_record(lo, hi, progs, S=S, rule=rule)
        res = ('OK', st['leaves'], st['evals'], st['maxdepth'], st['nmul'], ','.join(map(str, st['used'])))
    except TimeoutError:
        res = ('TIMEOUT', 0, 0, 0, 0, '')
    except Exception as e:
        res = ('FAIL:' + repr(e)[:80], 0, 0, 0, 0, '')
    signal.alarm(0)
    return (label, len(progs), sum(len(p.instrs) for p in progs)) + res + (round(time.time() - t0, 2),)

if __name__ == '__main__':
    path, out = sys.argv[1], sys.argv[2]
    S = int(sys.argv[3]); rule = sys.argv[4]; nproc = int(sys.argv[5]); tmo = int(sys.argv[6])
    recs = nlcheck.parse(path)
    jobs = [(label, lo, hi, progs, S, rule, tmo) for label, (lo, hi, progs) in recs.items() if progs and len(lo) == 6]
    skipped = [label for label, (lo, hi, progs) in recs.items() if not progs or len(lo) != 6]
    with open(out, 'w') as f:
        f.write('label\tnfun\tninstr\tstatus\tleaves\tevals\tmaxdepth\tnmul\tused\tseconds\n')
        for label in skipped:
            f.write('%s\t0\t0\tSKIP\t0\t0\t0\t0\t\t0\n' % label)
        with mp.Pool(nproc) as pool:
            for r in pool.imap_unordered(work, jobs, chunksize=1):
                f.write('\t'.join(map(str, r)) + '\n'); f.flush()
