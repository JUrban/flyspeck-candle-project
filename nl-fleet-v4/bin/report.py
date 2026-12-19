#!/usr/bin/env python3
"""report.py: writes reports/REPORT.md and reports/final.tsv from the rows (data/all_parameters.tsv, results/*.json,
data/census.tsv, runs/fleet-*.log, results-replay/*.json, certs/).  Every figure in the report is computed here."""
import csv, glob, hashlib, json, os, re, sys, collections, time

N = '/project/flyspeck-candle-nlwork'


def load(p):
    try:
        return json.load(open(p))
    except Exception:
        return None


rows = []
for line in open(N + '/data/all_parameters.tsv'):
    f = line.rstrip('\n').split('\t')
    if f[0].isdigit():
        rows.append((f[0], f[1], f[2]))
cen = {}
for r in csv.DictReader(open(N + '/data/census.tsv'), delimiter='\t'):
    cen[r['global']] = (int(r['pass']), float(r['time']))


def route_of(r):
    mk = r.get('marker') or ''
    return r.get('route') or ('v4' if 'route=v4' in mk else 'v3' if 'route=v3' in mk else 'v2' if 'route=v2' in mk else 'v1')


def good(r):
    mk = r.get('marker') or ''
    return r.get('status') == 'proved' and 'hyps=0' in mk and 'target=yes' in mk and bool(r.get('digest'))


def leaves_of(r):
    lv = r.get('leaves')
    if lv is None and r.get('pieces'):
        lv = sum(p['leaves'] for p in r['pieces'])
    return int(lv or 0)


out = []; missing = []; bad = []
by_route = collections.Counter(); leaves = collections.Counter()
prove_s = 0.0; search_s = 0.0; arch_s_done = 0.0; arch_t_done = 0; own_leaves_cmp = 0; arch_t_cmp = 0
first_utc = None; last_utc = None; no_census = 0
fam = collections.defaultdict(lambda: [0, 0, 0.0, 0.0])      # source family -> records, leaves, kernel s, archive s
for g, source, idx in rows:
    r = load('%s/results/%s.json' % (N, g))
    if r is None:
        missing.append(g); out.append((g, source, idx, 'missing', '', '', '')); continue
    if not good(r):
        bad.append((g, r.get('status'))); out.append((g, source, idx, str(r.get('status')), route_of(r), '', '')); continue
    rt = route_of(r); lv = leaves_of(r)
    by_route[rt] += 1; leaves[rt] += lv
    ps = float(r.get('prove_seconds') or 0); ss = float(r.get('search_seconds') or 0)
    prove_s += ps; search_s += ss
    if g in cen:
        arch_s_done += cen[g][1]; arch_t_done += cen[g][0]
        if rt in ('v1', 'v2', 'v3', 'v4') and lv:
            own_leaves_cmp += lv; arch_t_cmp += cen[g][0]
    else:
        no_census += 1
    u = r.get('utc')
    if u:
        first_utc = u if first_utc is None or u < first_utc else first_utc
        last_utc = u if last_utc is None or u > last_utc else last_utc
    fm = fam[source.split(' ')[0]]
    fm[0] += 1; fm[1] += lv; fm[2] += ps + ss; fm[3] += cen[g][1] if g in cen else 0.0
    out.append((g, source, idx, 'proved', rt, str(lv), r['digest']))
proved = sum(by_route.values())

# worker time from the fleet logs: seconds of all jobs
job_s = 0.0; jobs = 0
for p in glob.glob(N + '/runs/fleet-*.log'):
    for line in open(p, errors='replace'):
        m = re.search(r'job end .* seconds ([0-9.]+) complete', line)
        if m:
            job_s += float(m.group(1)); jobs += 1

# second run of a sample
rep_n = rep_same = 0; rep_diff = []; rep_bad = []
for p in glob.glob(N + '/results-replay/*.json'):
    g = os.path.basename(p)[:-5]
    r2 = load(p); r1 = load('%s/results/%s.json' % (N, g))
    if r2 is None or r1 is None:
        continue
    rep_n += 1
    if not good(r2):
        rep_bad.append(g)
    elif r2.get('digest') == r1.get('digest'):
        rep_same += 1
    else:
        rep_diff.append(g)

# certificates
cert_files = sorted(glob.glob(N + '/certs/*.tokens'))
h = hashlib.sha256(); cert_bytes = 0
for p in cert_files:
    b = open(p, 'rb').read(); cert_bytes += len(b)
    h.update(('%s %s\n' % (os.path.basename(p), hashlib.sha256(b).hexdigest())).encode())

os.makedirs(N + '/reports', exist_ok=True)
with open(N + '/reports/final.tsv', 'w') as f:
    f.write('global\tsource\tindex\tstatus\troute\tleaves\tdigest\n')
    for o in out:
        f.write('\t'.join(o) + '\n')
dig = hashlib.sha256(open(N + '/reports/final.tsv', 'rb').read()).hexdigest()

L = []
L.append('# Nonlinear inequalities in Candle: result of the reflected-checker fleet')
L.append('')
L.append('Written by `bin/report.py` at %s; every figure below is computed from the rows.' % time.strftime('%Y-%m-%d %H:%M UTC', time.gmtime()))
L.append('')
L.append('## Records')
L.append('')
L.append('| | records |')
L.append('|---|---|')
L.append('| in `data/all_parameters.tsv` | %d |' % len(rows))
L.append('| proved (theorem with 0 hypotheses, alpha-equivalent to the record\'s target) | %d |' % proved)
L.append('| without a result yet | %d |' % len(missing))
L.append('| with a result that is not a proof | %d |' % len(bad))
L.append('')
if missing and len(missing) <= 60:
    L.append('Without a result: ' + ' '.join(missing)); L.append('')
if bad:
    L.append('Not proved: ' + ' '.join('%s (%s)' % b for b in bad[:60])); L.append('')
L.append('First result %s, last result %s.' % (first_utc, last_utc))
L.append('')
L.append('## Routes')
L.append('')
L.append('| route | records | certificate leaves |')
L.append('|---|---|---|')
for rt, n in sorted(by_route.items()):
    L.append('| %s | %d | %d |' % (rt, n, leaves[rt]))
L.append('')
L.append('v1..v4 = versions of the reflected checker (same theorems; v4 is the current one), legacy = Solovyev\'s verifier '
         'run in Candle, v4arc = asn/acs records rewritten to atn forms, v4sharp = the five sharp records '
         '(monotonicity + point values), spec = records without variables.  See NOTES.md.')
L.append('')
L.append('## Cost')
L.append('')
L.append('| | hours |')
L.append('|---|---|')
L.append('| kernel proving (sum of prove_seconds of the proved records) | %.1f |' % (prove_s / 3600))
L.append('| certificate search outside the kernel (sum of search_seconds) | %.1f |' % (search_s / 3600))
L.append('| worker time of all jobs in the fleet logs (%d jobs; includes setup, dumps, repeated jobs) | %.1f |' % (jobs, job_s / 3600))
L.append('| native HOL Light time of the same records in the archive census (`data/census.tsv`, column time) | %.1f |' % (arch_s_done / 3600))
L.append('')
if prove_s + search_s > 0:
    L.append('Archive time / (kernel proving + search) = %.0f.  (The search runs in threads beside the proving, and the '
             'fleet logs do not cover the first hours, so the worker-time row is a lower figure, not a total.)' % (
        arch_s_done / (prove_s + search_s)))
    L.append('')
if arch_t_cmp:
    L.append('Leaves of the checker routes against the archive\'s terminals on the same records: %d / %d = %.2f.' % (
        own_leaves_cmp, arch_t_cmp, own_leaves_cmp / arch_t_cmp))
    L.append('')
if no_census:
    L.append('%d proved records have no row in the archive census (they are not in the native archive).' % no_census)
    L.append('')
L.append('### Largest source families by kernel + search time')
L.append('')
L.append('| family | records | leaves | kernel + search hours | archive hours |')
L.append('|---|---|---|---|---|')
for k, v in sorted(fam.items(), key=lambda kv: -kv[1][2])[:12]:
    L.append('| %s | %d | %d | %.1f | %.1f |' % (k, v[0], v[1], v[2] / 3600, v[3] / 3600))
L.append('')
L.append('## Second run of a random sample')
L.append('')
if rep_n:
    L.append('%d records were proved a second time in separate sessions (`results-replay/`): %d with the same theorem '
             'digest as the first run, %d with another digest, %d without a proof.' % (rep_n, rep_same, len(rep_diff), len(rep_bad)))
    if rep_diff:
        L.append('Different digest: ' + ' '.join(rep_diff[:40]))
    if rep_bad:
        L.append('No proof in the second run: ' + ' '.join(rep_bad[:40]))
else:
    L.append('Not run yet.')
L.append('')
L.append('## Mutation test')
L.append('')
mp = N + '/reports/mutation.tsv'
if os.path.exists(mp):
    mrows = list(csv.DictReader(open(mp), delimiter='\t'))
    mc = collections.Counter((r['variant'], r['outcome']) for r in mrows)
    L.append('`bin/mutate.py`: %d records, each dumped again in a live session and given three certificates.' % len(set(r['global'] for r in mrows)))
    L.append('')
    L.append('| certificate | outcome | calls |')
    L.append('|---|---|---|')
    for (var, oc), n in sorted(mc.items()):
        L.append('| %s | %s | %d |' % (var, oc, n))
    L.append('')
    L.append('Outcomes that differ from the expected one (A, B refused; C proved with the digest of the first run): %d.' % sum(1 for r in mrows if r['expected'] != 'yes'))
else:
    L.append('Not run yet.')
L.append('')
L.append('## Files')
L.append('')
L.append('- `reports/final.tsv`: one row per record (global, source, index, status, route, leaves, digest); sha256 %s.' % dig)
L.append('- `certs/`: %d certificate files, %.1f MB; sha256 over the sorted list of "name sha256" lines: %s.' % (
    len(cert_files), cert_bytes / 1e6, h.hexdigest()))
L.append('- `results/<global>.json`: the result of each record with the session\'s NLPROVED line (hyps, target, digest).')
for arc, what in (('results.jsonl.xz', 'all result records, one JSON object per line, in the order of data/all_parameters.tsv'),
                  ('certs.tar.xz', 'all certificate files'),
                  ('results-replay.jsonl', 'the result records of the second run')):
    ap_ = N + '/reports/' + arc
    if os.path.exists(ap_):
        L.append('- `reports/%s`: %s; %d bytes, sha256 %s.' % (arc, what, os.path.getsize(ap_),
                 hashlib.sha256(open(ap_, 'rb').read()).hexdigest()))
L.append('')
L.append('## What this is and what it is not')
L.append('')
L.append('- Proved: for every record of `data/all_parameters.tsv` a Candle session derived the record\'s inequality as a '
         'theorem without hypotheses and tested it alpha-equivalent to the target term that the Flyspeck source builds for '
         'that record (the NLPROVED line: hyps=0 target=yes).  The numerical part is one `Kernel.compute` run of the '
         'reflected checker on the certificate, joined to the statement by the soundness theorem NL_CERT_SOUND '
         '(src/nl0..nl8, v2..v4); the special routes are listed under Routes.')
L.append('- Not one session: the theorems were proved in separate worker sessions restored from the same checkpoint '
         '(nlbase5).  What is kept per record is the certificate, the digest and the log line.  The direct Flyspeck run '
         '(297 source actions) still imports the legacy archive in its last action; to have all inequalities as theorems '
         'of that one session the stored certificates have to be replayed there (kernel proving time as in the Cost '
         'table, one thread, no search).')
L.append('- Development evidence: nlbase5 sits on the inherited development checkpoint chain and runtime binary '
         '(NOTES.md, Work area).  No clean rebuild of the base and no second run of the whole corpus was made; the '
         'second run above is a sample of the ordinary checker routes, the records of the special routes (legacy, '
         'v4arc, v4sharp) were not run a second time.')
L.append('')
open(N + '/reports/REPORT.md', 'w').write('\n'.join(L) + '\n')
print('records %d proved %d missing %d not proved %d; report written' % (len(rows), proved, len(missing), len(bad)))
