#!/usr/bin/env python3
"""mkfiles.py: the tame proof files as they are sent to a full-build session: port/files/<name>.ml.
Source: runs/rebuild/<name>.ml if it exists (final0, final2 without their old run lines; rn_arch2f), else
proof/<name>.ml.  One change: the pattern variables tgt / tgh / tgk of the generated files are renamed to
tgxt / tgxh / tgxk (tgt is a constant of Flyspeck, see NOTES.md, big-session test of 19 Dec).  proof/defs.ml is NOT
in the list: port/fsbridge.ml takes its place.  Prints the list and which files were changed."""
import re, os, hashlib
T = '/project/flyspeck-candle-tame/'
ORDER = '''mono1 mono2 mono3 mono4 enc tame2a_gen tame2b_gen hints0 drv layb1 layb2 layb3 layb3b layb4 layb5 layb6
final0 layb7 layb8 layb9 tame2c_gen layb10 tab2 layb11 layb12 final2
rn_lemmas rn_driver rn_frontier rn_sub rn_setup_p0 rn_arch1s rn_arch3s
tame2d_gen layb13 sp_drv sp_tame4_gen sp_layb14 sp_layb15 sp_final sp_tame5_gen sp_layb16 sp_tame6_gen
sp_layb17 sp_final6 sp_tame7_gen sp_layb18 sp_final7 rn7_lemmas rn7_driver rn7_fast
sp_tame11_gen sp_layb22 rn7_bounded rn7_hstr rn7_arch rn7_opt sp_layb23 rn7_lemmas_s rn_arch2f'''.split()
changed = []
with open(T + 'port/ORDER', 'w') as o:
    for f in ORDER:
        src = T + 'runs/rebuild/%s.ml' % f
        if not os.path.exists(src): src = T + 'proof/%s.ml' % f
        s = open(src).read()
        s2 = re.sub(r'\btgt\b', 'tgxt', s); s2 = re.sub(r'\btgh\b', 'tgxh', s2); s2 = re.sub(r'\btgk\b', 'tgxk', s2)
        if s2 != s: changed.append(f)
        open(T + 'port/files/%s.ml' % f, 'w').write(s2)
        o.write('%s\t%s\t%s\n' % (f, src[len(T):], hashlib.md5(s.encode()).hexdigest()))
print(len(ORDER), 'files; renamed variables in:', ' '.join(changed))
