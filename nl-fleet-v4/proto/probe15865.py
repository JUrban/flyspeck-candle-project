import sys, math
sys.argv = ['x', 'dbg/g15865.in']
src = open('proto/float15865.py').read().split("progs = parse(sys.argv[1])")[0]
exec(src)
progs = parse('dbg/g15865.in')
def vals(x):
    r = run(progs[0], list(x) + [0, 0, 0]); r1 = run(progs[1], list(x) + [0, 0, 0])
    return r[181], r[186], r[-1], r1[-1]
import io, contextlib
hm2 = (2 * 1.2317544220903216) ** 2
for x4 in (7.03, 7.5, 7.9, 7.99, 8.0):
    for x5 in (4.0, 4.01, 4.5, 5.0, hm2):
        for x6 in (4.0, 4.01, 4.5, 5.0, hm2):
            with contextlib.redirect_stdout(io.StringIO()):
                a, b, f, g = vals((x4, x5, x6))
            print('%.3f %.3f %.3f  r181 %9.4f r186 %9.4f  a %9.5f  b %9.5f' % (x4, x5, x6, a, b, f, g))
