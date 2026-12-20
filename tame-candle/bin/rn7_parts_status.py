#!/usr/bin/env python3
"""rn7_parts_status.py JOBFILE... : state of the part runs of the job files (bin/rn7_pool.py): pops done of the
part's pops (from --part-pops / --part-end-pops and the last row of runs/rn7/RUN/progress.tsv), rate of the last
90 minutes, expected end."""
import datetime as D, json, os, shlex, sys

T = '/project/flyspeck-candle-tame'


def arg(args, name):
    return int(args[args.index(name) + 1])


def main():
    tot_left = 0; latest = None
    print('run          state     entries      pops_of_part     done    rate_ms  expected_end(UTC)')
    for jf in sys.argv[1:]:
        for line in open(jf):
            f = shlex.split(line, comments=True)
            if not f or f[0] == 'END':
                continue
            run, args = f[0], f[4:]
            p0, p1 = arg(args, '--part-pops'), arg(args, '--part-end-pops')
            d = '%s/runs/rn7/%s' % (T, run)
            st = {}
            if os.path.exists(d + '/state.json'):
                st = json.load(open(d + '/state.json'))
            rows = []
            if os.path.exists(d + '/progress.tsv'):
                rows = [l.split('\t') for l in open(d + '/progress.tsv').read().splitlines()[1:]]
            done = (int(rows[-1][3]) - p0) if rows else 0
            state = 'finished' if st.get('finished') else ('running' if rows else 'waiting')
            if st.get('finished') and not st.get('end_as_reference'):
                state = 'END?'
            rate = ''; eta = ''
            if rows and not st.get('finished'):
                t = lambda s: D.datetime.strptime(s, '%Y-%m-%dT%H:%M:%SZ')
                # points (time, pops): the start of the first chunk and the end of every chunk; rate over the last 90 minutes
                pts = [(t(rows[0][0]) - D.timedelta(seconds=float(rows[0][8])), p0)] + [(t(r[0]), int(r[3])) for r in rows]
                t1, c1 = pts[-1]
                old = [x for x in pts[:-1] if (t1 - x[0]).total_seconds() >= 5400]
                tb, cb = old[-1] if old else pts[0]
                if c1 > cb and t1 > tb:
                    r = (t1 - tb).total_seconds() / (c1 - cb)
                    rate = '%.3f' % (1000 * r)
                    e = t1 + D.timedelta(seconds=(p1 - c1) * r)
                    eta = e.strftime('%d %b %H:%M')
                    if latest is None or e > latest:
                        latest = e
            if not st.get('finished'):
                tot_left += (p1 - p0) - done
            print('%-12s %-9s %7s %17s %7.1f%% %9s  %s' % (run, state, st.get('part', '').split('entries=')[-1].split()[0] if st.get('part') else '',
                  '%d' % (p1 - p0), 100.0 * done / max(1, p1 - p0), rate, eta))
    print('pops left in unfinished parts: %d; latest expected end of the running parts: %s'
          % (tot_left, latest.strftime('%d %b %H:%M UTC') if latest else '-'))


if __name__ == '__main__':
    main()
