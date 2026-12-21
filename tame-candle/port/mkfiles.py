#!/usr/bin/env python3
"""mkfiles.py: the tame proof files as they are sent to a full-build session: port/files/<name>.ml.
Source: runs/rebuild/<name>.ml if it exists (final0, final2 without their old run lines; rn_arch2f), else
proof/<name>.ml.  One change: the pattern variables tgt / tgh / tgk of the generated files are renamed to
tgxt / tgxh / tgxk (tgt is a constant of Flyspeck, see NOTES.md, big-session test of 19 Dec).  proof/defs.ml is NOT
in the list: port/fsbridge.ml takes its place.  rn7_opt comes after sp_layb23 (it needs RUN7W_INVS; the small-session
build loaded it twice).  Prints the list and which files were changed."""
import re, os, hashlib
T = '/project/flyspeck-candle-tame/'
ORDER = '''mono1 mono2 mono3 mono4 enc tame2a_gen tame2b_gen hints0 drv layb1 layb2 layb3 layb3b layb4 layb5 layb6
final0 layb7 layb8 layb9 tame2c_gen layb10 tab2 layb11 layb12 final2
rn_lemmas rn_driver rn_frontier rn_sub rn_setup_p0 rn_arch1s rn_arch3s
tame2d_gen layb13 sp_drv sp_tame4_gen sp_layb14 sp_layb15 sp_final sp_tame5_gen sp_layb16 sp_tame6_gen
sp_layb17 sp_final6 sp_tame7_gen sp_layb18 sp_final7 rn7_lemmas rn7_driver rn7_fast
sp_tame11_gen sp_layb22 rn7_bounded rn7_hstr rn7_arch sp_layb23 rn7_lemmas_s rn7_opt rn_arch2f'''.split()
changed = []; patched = []
with open(T + 'port/ORDER', 'w') as o:
    for f in ORDER:
        src = T + 'runs/rebuild/%s.ml' % f
        if not os.path.exists(src): src = T + 'proof/%s.ml' % f
        s = open(src).read()
        s2 = re.sub(r'\btgt\b', 'tgxt', s); s2 = re.sub(r'\btgh\b', 'tgxh', s2); s2 = re.sub(r'\btgk\b', 'tgxk', s2)
        # variables of quotations whose name is a constant of Flyspeck (found by port/scan_clashes.py): renamed inside
        # the quotations only (lim is also an ML parameter and part of the driver's marker "lim=")
        def qren(m):
            return re.sub(r'\blim\b', 'tgxlim', m.group(0))
        s2 = re.sub(r'`[^`]*`', qren, s2)
        if s2 != s: changed.append(f)
        # port/patches/<name>.<k>.old / .new : a piece of the file that must be different in the full-build session
        # (a constant of the proof files whose name is already a constant of Flyspeck: the definition is replaced
        # by a proof of the same equations).  The old text must occur exactly once.
        k = 1
        while os.path.exists(T + 'port/patches/%s.%d.old' % (f, k)):
            a = open(T + 'port/patches/%s.%d.old' % (f, k)).read(); b = open(T + 'port/patches/%s.%d.new' % (f, k)).read()
            assert s2.count(a) == 1, (f, k, s2.count(a))
            s2 = s2.replace(a, b); patched.append('%s.%d' % (f, k)); k += 1
        open(T + 'port/files/%s.ml' % f, 'w').write(s2)
        o.write('%s\t%s\t%s\n' % (f, src[len(T):], hashlib.md5(s.encode()).hexdigest()))
print(len(ORDER), 'files; renamed variables in:', ' '.join(changed), '; patches applied:', ' '.join(patched))
