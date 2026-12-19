import sys, time
t0 = time.time()
for line in sys.stdin.buffer:
    sys.stdout.buffer.write(b"%9.3f " % (time.time() - t0) + line)
    sys.stdout.buffer.flush()
