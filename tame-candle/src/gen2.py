#!/usr/bin/env python3
"""Typed generator: a first-order functional language -> for every function NAME
     x_NAME   a typed HOL Light definition (over num, bool, lists, pairs, options),
     c_NAME   the same function over cval (for Kernel.compute), with its code equation c_NAME_eq,
     r_NAME   the refinement theorem  |- c_NAME (enc x1) .. (enc xn) = enc (x_NAME x1 .. xn),
              proved by a uniform tactic (proof/enc.ml: encoders are pushed to the leaves of the HOL side).

   gen2.py SOURCE.sx OUT.ml TAG

Source forms:
   (type NAME T)                                  abbreviation
   (extern NAME (T1 ...) RT)                      function of an earlier file
   (poly VAR ((TYPE SUFFIX) ...) FORM ...)        the forms once per type: VAR -> TYPE, % in names -> SUFFIX
   (use FILE.sx)                                  types and signatures of an earlier source file (nothing emitted)
   (def NAME ((x T) ...) RT BODY)
   (rec NAME ((l (L T)) (y U) ...) RT BASE (h t) STEP)     x_NAME [] y.. = BASE, x_NAME (h::t) y.. = STEP;
                                                           STEP may call NAME on t (any other arguments)
   (orec NAME ((o (O T)) (y U) ...) RT NONE-BRANCH (x) SOME-BRANCH)
Types: N  B  (L T)  (P T U)  (O T)  or an abbreviation.
Expressions: numerals, true, false, variables, (+ a b) (- a b) (* a b) (div a b) (mod a b) (< a b) (<= a b) (= a b)
   (if c a b) (and a b) (or a b) (not a) (cons a l) (nil T) (pair a b) (fst a) (snd a) (none T) (some a)
   (let ((x e) ...) body)  [sequential]  and calls (NAME args...).
Variables are emitted with the prefix v_ (HOL constants cannot be shadowed)."""
import sys, re


def tokenize(s):
    s = re.sub(r';[^\n]*', '', s)
    return re.findall(r'\(|\)|[^\s()]+', s)


def parse(tokens):
    def rd(i):
        if tokens[i] == '(':
            out = []
            i += 1
            while tokens[i] != ')':
                x, i = rd(i)
                out.append(x)
            return out, i + 1
        return tokens[i], i + 1
    forms = []
    i = 0
    while i < len(tokens):
        x, i = rd(i)
        forms.append(x)
    return forms


ARITH = {'+': ('+', 'Cexp_add'), '-': ('-', 'Cexp_sub'), '*': ('*', 'Cexp_mul'), 'div': ('DIV', 'Cexp_div'),
         'mod': ('MOD', 'Cexp_mod')}


class Gen:
    def __init__(self, tag):
        self.tag = tag
        self.abbr = {}
        self.sig = {}            # name -> ([types], rt)
        self.prods = []          # product types needing projection rules
        self.eqs = []            # types needing an equality rule
        self.known_prods = set()
        self.known_eqs = set()

    # ---- types ----
    def T(self, t):
        if isinstance(t, str):
            if t in ('N', 'B'):
                return t
            assert t in self.abbr, 'unknown type %s' % t
            return self.abbr[t]
        if t[0] in ('L', 'O'):
            return (t[0], self.T(t[1]))
        assert t[0] == 'P', t
        return ('P', self.T(t[1]), self.T(t[2]))

    def hol(self, t):
        if t == 'N':
            return 'num'
        if t == 'B':
            return 'bool'
        if t[0] == 'L':
            return '(%s)list' % self.hol(t[1])
        if t[0] == 'O':
            return '(%s)option' % self.hol(t[1])
        return '(%s#%s)' % (self.hol(t[1]), self.hol(t[2]))

    def enc(self, t):
        if t == 'N':
            return 'Cexp_num'
        if t == 'B':
            return 'en_bool'
        if t[0] == 'L':
            return '(en_list %s)' % self.enc(t[1])
        if t[0] == 'O':
            return '(en_opt %s)' % self.enc(t[1])
        return '(en_prod %s %s)' % (self.enc(t[1]), self.enc(t[2]))

    def inj(self, t):
        if t == 'N':
            return 'EN_NUM_INJ'
        if t == 'B':
            return 'EN_BOOL_INJ'
        if t[0] == 'L':
            return '(MATCH_MP EN_LIST_INJ %s)' % self.inj(t[1])
        if t[0] == 'O':
            return '(MATCH_MP EN_OPT_INJ %s)' % self.inj(t[1])
        return '(MATCH_MP EN_PROD_INJ (CONJ %s %s))' % (self.inj(t[1]), self.inj(t[2]))

    # ---- typing ----
    def ty(self, e, env):
        if isinstance(e, str):
            if re.fullmatch(r'\d+', e):
                return 'N'
            if e in ('true', 'false'):
                return 'B'
            assert e in env, 'unbound variable %s' % e
            return env[e]
        op = e[0]
        if op in ARITH:
            assert self.ty(e[1], env) == 'N' and self.ty(e[2], env) == 'N', e
            return 'N'
        if op in ('<', '<='):
            assert self.ty(e[1], env) == 'N' and self.ty(e[2], env) == 'N', e
            return 'B'
        if op == '=':
            t = self.ty(e[1], env)
            assert t == self.ty(e[2], env), ('=', e)
            assert t != 'B', 'equality of booleans is not supported'
            if t != 'N' and t not in self.known_eqs:
                self.known_eqs.add(t)
                self.eqs.append(t)
            return 'B'
        if op == 'if':
            assert self.ty(e[1], env) == 'B', ('if condition', e)
            t = self.ty(e[2], env)
            assert t == self.ty(e[3], env), ('if branches', e, t, self.ty(e[3], env))
            return t
        if op in ('and', 'or'):
            assert self.ty(e[1], env) == 'B' and self.ty(e[2], env) == 'B', e
            return 'B'
        if op == 'not':
            assert self.ty(e[1], env) == 'B', e
            return 'B'
        if op == 'nil':
            return ('L', self.T(e[1]))
        if op == 'none':
            return ('O', self.T(e[1]))
        if op == 'cons':
            t = self.ty(e[2], env)
            assert t[0] == 'L' and t[1] == self.ty(e[1], env), ('cons', e)
            return t
        if op == 'some':
            return ('O', self.ty(e[1], env))
        if op == 'pair':
            return ('P', self.ty(e[1], env), self.ty(e[2], env))
        if op in ('fst', 'snd'):
            t = self.ty(e[1], env)
            assert t[0] == 'P', (op, e, t)
            if t not in self.known_prods:
                self.known_prods.add(t)
                self.prods.append(t)
            return t[1] if op == 'fst' else t[2]
        if op == 'let':
            env = dict(env)
            for x, v in e[1]:
                env[x] = self.ty(v, env)
            return self.ty(e[2], env)
        assert op in self.sig, 'unknown function %s' % op
        ats, rt = self.sig[op]
        assert len(ats) == len(e) - 1, 'arity of %s' % op
        for a, x in zip(ats, e[1:]):
            got = self.ty(x, env)
            assert a == got, ('argument of %s' % op, x, 'expected', a, 'got', got)
        return rt

    # ---- emitters: sub maps a variable to the text that replaces it ----
    def H(self, e, sub, env):
        if isinstance(e, str):
            if re.fullmatch(r'\d+', e):
                return e
            if e == 'true':
                return 'T'
            if e == 'false':
                return 'F'
            return sub.get(e, 'v_' + e)
        op = e[0]
        r = lambda x: self.H(x, sub, env)
        if op in ARITH:
            return '(%s %s %s)' % (r(e[1]), ARITH[op][0], r(e[2]))
        if op in ('<', '<=', '='):
            return '(%s %s %s)' % (r(e[1]), op, r(e[2]))
        if op == 'if':
            return '(if %s then %s else %s)' % (r(e[1]), r(e[2]), r(e[3]))
        if op == 'and':
            return '(%s /\\ %s)' % (r(e[1]), r(e[2]))
        if op == 'or':
            return '(%s \\/ %s)' % (r(e[1]), r(e[2]))
        if op == 'not':
            return '(~%s)' % r(e[1])
        if op == 'nil':
            return '([]:%s)' % self.hol(('L', self.T(e[1])))
        if op == 'none':
            return '(NONE:%s)' % self.hol(('O', self.T(e[1])))
        if op == 'cons':
            return '(CONS %s %s)' % (r(e[1]), r(e[2]))
        if op == 'some':
            return '(SOME %s)' % r(e[1])
        if op == 'pair':
            return '(%s,%s)' % (r(e[1]), r(e[2]))
        if op == 'fst':
            return '(FST %s)' % r(e[1])
        if op == 'snd':
            return '(SND %s)' % r(e[1])
        if op == 'let':
            sub = dict(sub)
            env = dict(env)
            binds = []
            for x, v in e[1]:
                t = self.ty(v, env)
                binds.append((x, self.H(v, sub, env), t))
                env[x] = t
                sub.pop(x, None)
            body = self.H(e[2], sub, env)
            for x, v, t in reversed(binds):
                body = '(let (v_%s:%s) = %s in %s)' % (x, self.hol(t), v, body)
            return body
        args = ' '.join(r(x) for x in e[1:])
        return '(x_%s %s)' % (op, args) if args else 'x_%s' % op

    def C(self, e, sub):
        if isinstance(e, str):
            if re.fullmatch(r'\d+', e):
                return '(Cexp_num %s)' % e
            if e == 'true':
                return '(Cexp_num 1)'
            if e == 'false':
                return '(Cexp_num 0)'
            return sub.get(e, 'v_' + e)
        op = e[0]
        r = lambda x: self.C(x, sub)
        if op in ARITH:
            return '(%s %s %s)' % (ARITH[op][1], r(e[1]), r(e[2]))
        if op == '<':
            return '(Cexp_less %s %s)' % (r(e[1]), r(e[2]))
        if op == '<=':
            return '(Cexp_if (Cexp_less %s %s) (Cexp_num 0) (Cexp_num 1))' % (r(e[2]), r(e[1]))
        if op == '=':
            return '(Cexp_eq %s %s)' % (r(e[1]), r(e[2]))
        if op == 'if':
            return '(Cexp_if %s %s %s)' % (r(e[1]), r(e[2]), r(e[3]))
        if op == 'and':
            return '(Cexp_if %s %s (Cexp_num 0))' % (r(e[1]), r(e[2]))
        if op == 'or':
            return '(Cexp_if %s (Cexp_num 1) %s)' % (r(e[1]), r(e[2]))
        if op == 'not':
            return '(Cexp_if %s (Cexp_num 0) (Cexp_num 1))' % r(e[1])
        if op in ('nil', 'none'):
            return '(Cexp_num 0)'
        if op in ('cons', 'pair'):
            return '(Cexp_pair %s %s)' % (r(e[1]), r(e[2]))
        if op == 'some':
            return '(Cexp_pair %s (Cexp_num 0))' % r(e[1])
        if op == 'fst':
            return '(Cexp_fst %s)' % r(e[1])
        if op == 'snd':
            return '(Cexp_snd %s)' % r(e[1])
        if op == 'let':
            sub = dict(sub)
            binds = []
            for x, v in e[1]:
                binds.append((x, self.C(v, sub)))
                sub.pop(x, None)
            body = self.C(e[2], sub)
            for x, v in reversed(binds):
                body = '(let (v_%s:cval) = %s in %s)' % (x, v, body)
            return body
        args = ' '.join(r(x) for x in e[1:])
        return '(c_%s %s)' % (op, args) if args else 'c_%s' % op

    # ---- forms ----
    def form(self, f):
        kind, name = f[0], f[1]
        params = [(x, self.T(t)) for x, t in f[2]]
        rt = self.T(f[3])
        self.sig[name] = ([t for _, t in params], rt)
        env = dict(params)
        hargs = ' '.join('(v_%s:%s)' % (x, self.hol(t)) for x, t in params)
        cargs = ' '.join('(v_%s:cval)' % x for x, _ in params)
        call_h = ('x_%s %s' % (name, ' '.join('v_' + x for x, _ in params))).strip()
        call_c = ('c_%s %s' % (name, ' '.join('(%s v_%s)' % (self.enc(t), x) for x, t in params))).strip()
        quant = ('!' + hargs + '. ') if params else ''
        goal = '%s%s = %s (%s)' % (quant, call_c, self.enc(rt), call_h)
        out = []
        if kind == 'def':
            body = f[4]
            got = self.ty(body, env)
            assert got == rt, ('result type of %s' % name, got, rt)
            out.append('let x_%s = new_definition\n `(x_%s %s):%s = %s`;;' % (name, name, hargs, self.hol(rt), self.H(body, {}, env)))
            out.append('let c_%s = new_definition\n `(c_%s %s):cval = %s`;;' % (name, name, cargs, self.C(body, {})))
            out.append('let c_%s_eq = c_%s;;' % (name, name))
            out.append('let r_%s = prove\n (`%s`,\n  REFINE_DEF_TAC [c_%s; x_%s] (!tg_rules));;' % (name, goal, name, name))
        else:
            (l, lt), rest = params[0], params[1:]
            hrest = ' '.join('(v_%s:%s)' % (x, self.hol(t)) for x, t in rest)
            crest = ' '.join('(v_%s:cval)' % x for x, _ in rest)
            base, pat, step = f[4], f[5], f[6]
            if kind == 'rec':
                assert lt[0] == 'L', 'rec %s: first parameter must be a list' % name
                h, t = pat
                env1 = dict(env)
                env1[h] = lt[1]
                env1[t] = lt
                hsub_b = {l: '([]:%s)' % self.hol(lt)}
                hsub_s = {l: '(CONS v_%s v_%s)' % (h, t)}
                hpat_b = '([]:%s)' % self.hol(lt)
                hpat_s = '(CONS (v_%s:%s) (v_%s:%s))' % (h, self.hol(lt[1]), t, self.hol(lt))
                csub_s = {l: '(Cexp_pair tgh tgt)', h: 'tgh', t: 'tgt'}
                esub = {h: '(Cexp_fst v_%s)' % l, t: '(Cexp_snd v_%s)' % l}
                rec_thm, tac = 'list_RECURSION', 'REFINE_REC_TAC'
            else:
                assert kind == 'orec' and lt[0] == 'O', 'orec %s: first parameter must be an option' % name
                (h,) = pat
                env1 = dict(env)
                env1[h] = lt[1]
                hsub_b = {l: '(NONE:%s)' % self.hol(lt)}
                hsub_s = {l: '(SOME v_%s)' % h}
                hpat_b = '(NONE:%s)' % self.hol(lt)
                hpat_s = '(SOME (v_%s:%s))' % (h, self.hol(lt[1]))
                csub_s = {l: '(Cexp_pair tgh tgt)', h: 'tgh'}
                esub = {h: '(Cexp_fst v_%s)' % l}
                rec_thm, tac = 'option_RECURSION', 'REFINE_OPT_TAC'
            got = self.ty(base, env)
            assert got == rt, ('base type of %s' % name, got, rt)
            got = self.ty(step, env1)
            assert got == rt, ('step type of %s' % name, got, rt)
            out.append('let x_%s = new_recursive_definition %s\n `((x_%s %s %s):%s = %s) /\\\n  (x_%s %s %s = %s)`;;' %
                       (name, rec_thm, name, hpat_b, hrest, self.hol(rt), self.H(base, hsub_b, env),
                        name, hpat_s, hrest, self.H(step, hsub_s, env1)))
            out.append('let c_%s = define\n `((c_%s (Cexp_num tgk) %s):cval = %s) /\\\n  (c_%s (Cexp_pair tgh tgt) %s = %s)`;;' %
                       (name, name, crest, self.C(base, {l: '(Cexp_num tgk)'}), name, crest, self.C(step, csub_s)))
            out.append('let c_%s_eq = prove\n (`!%s. c_%s %s = Cexp_if (Cexp_ispair v_%s) %s %s`,\n'
                       '  REPEAT GEN_TAC THEN TG_CASES_TAC `v_%s:cval` THEN\n'
                       '  REWRITE_TAC[c_%s; cexp_if_def; cexp_ispair_def; cexp_fst_def; cexp_snd_def]);;' %
                       (name, cargs, name, ' '.join('v_' + x for x, _ in params), l, self.C(step, esub), self.C(base, {}), l, name))
            out.append('let r_%s = prove\n (`%s`,\n  %s [c_%s; x_%s] (!tg_rules));;' % (name, goal, tac, name, name))
        out.append('tg_rules := GSYM r_%s :: !tg_rules;;' % name)
        out.append('tg_eqs := SPEC_ALL c_%s_eq :: !tg_eqs;;' % name)
        out.append('print_endline "TGDEF %s";;' % name)
        return '\n'.join(out)


def main():
    src, dst, tag = sys.argv[1], sys.argv[2], sys.argv[3]
    g = Gen(tag)
    def inst(x, var, ty, suf):
        if isinstance(x, str):
            return ty if x == var else x.replace('%', suf)
        return [inst(y, var, ty, suf) for y in x]

    def expand(forms0):
        out = []
        for f in forms0:
            if f[0] == 'poly':                # (poly VAR ((TYPE SUFFIX) ...) FORM ...): one copy of the forms per type
                for ty, suf in f[2]:
                    out.extend(inst(x, f[1], ty, suf) for x in f[3:])
            else:
                out.append(f)
        return out
    forms = expand(parse(tokenize(open(src).read())))
    body = []
    for f in forms:
        if f[0] == 'use':                     # (use FILE.sx): types and signatures of an earlier file, nothing emitted
            import os
            sub = Gen(tag)
            sub.abbr, sub.sig = g.abbr, g.sig
            for x in expand(parse(tokenize(open(os.path.join(os.path.dirname(src), f[1])).read()))):
                if x[0] == 'use':             # the outer file names the earlier files itself, in order
                    continue
                if x[0] == 'type':
                    sub.abbr[x[1]] = sub.T(x[2])
                else:
                    sub.form(x)
            g.known_prods |= sub.known_prods
            g.known_eqs |= sub.known_eqs
            continue
        if f[0] == 'type':
            g.abbr[f[1]] = g.T(f[2])
        elif f[0] == 'extern':
            g.sig[f[1]] = ([g.T(t) for t in f[2]], g.T(f[3]))
        else:
            np, ne = len(g.prods), len(g.eqs)
            text = g.form(f)
            pre = []
            for t in g.prods[np:]:
                pre.append('tg_rules := ISPECL [`%s`; `%s`] P_FST_GEN :: ISPECL [`%s`; `%s`] P_SND_GEN :: !tg_rules;;' %
                           (g.enc(t[1]), g.enc(t[2]), g.enc(t[1]), g.enc(t[2])))
            for t in g.eqs[ne:]:
                pre.append('tg_rules := CONV_RULE (DEPTH_CONV ETA_CONV) (MATCH_MP P_EQ_GEN %s) :: !tg_rules;;' % g.inj(t))
            body.append('\n'.join(pre + [text]))
    parts = ['(* generated by gen2.py from %s -- do not edit *)' % src.split('/')[-1]] + body
    parts.append('print_endline "%s_LOADED";;' % tag.upper())
    open(dst, 'w').write('\n\n'.join(parts) + '\n')
    print('functions', len(body), 'product types', len(g.prods), 'equality types', len(g.eqs))


main()
