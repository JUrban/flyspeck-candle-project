#!/usr/bin/env python3
"""Per-record census of the archived native HOL Light NL verifier outputs -> TSV."""
import re, sys, pathlib
VERIFY_RE = re.compile(r"^Verifying: ([0-9]+):\s+(?:[0-9]+,)?\((.*),([0-9]+)\)$")
PASS_RE = re.compile(r"^pass = ([0-9]+) \(pass_raw = ([0-9]+)\)$")
MONO_RE = re.compile(r"^mono = ([0-9]+)$")
GLUE_RE = re.compile(r"^glue = ([0-9]+) \(glue_convex = ([0-9]+)\)$")
PASS_MONO_RE = re.compile(r"^pass_mono = ([0-9]+)$")
TIME_RE = re.compile(r"^Time\s+(?:[0-9]+,)?\((.*),([0-9]+)\): ([0-9]+(?:\.[0-9]+)?)$")
HASH_RE = re.compile(r"^Hash\s+(?:[0-9]+,)?\((.*),([0-9]+)\): ([0-9a-f]+)$")
root = pathlib.Path(sys.argv[1])
rows = {}
for path in sorted(root.rglob("*")):
    if not path.is_file() or path.name.startswith("."):
        continue
    cur = None
    for line in path.read_text(errors="replace").splitlines():
        m = VERIFY_RE.match(line)
        if m:
            cur = dict(g=int(m.group(1)), s=m.group(2), i=int(m.group(3)), file=path.name)
            continue
        if cur is None:
            continue
        for rx, keys in ((PASS_RE, ("pass", "pass_raw")), (MONO_RE, ("mono",)), (GLUE_RE, ("glue", "glue_convex")), (PASS_MONO_RE, ("pass_mono",))):
            m = rx.match(line)
            if m:
                for k, v in zip(keys, m.groups()):
                    cur[k] = int(v)
        m = TIME_RE.match(line)
        if m:
            cur["time"] = float(m.group(3))
        m = HASH_RE.match(line)
        if m:
            cur["hash"] = m.group(3)
            if "time" in cur and "pass" in cur:
                rows[cur["g"]] = cur
            cur = None
print("global\tsource\tindex\tpass\tpass_raw\tmono\tglue\tglue_convex\tpass_mono\ttime\thash")
for g in sorted(rows):
    r = rows[g]
    print("\t".join(str(r.get(k, "")) for k in ("g", "s", "i", "pass", "pass_raw", "mono", "glue", "glue_convex", "pass_mono", "time", "hash")))
