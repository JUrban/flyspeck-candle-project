#!/usr/bin/env python3
"""Generator: a small first-order language over cval -> HOL Light definitions with their Kernel.compute equations.

   gen.py SOURCE.sx OUT.ml [PREFIX]

Source forms (s-expressions):
   (def NAME (ARGS...) BODY)     plain definition; its defining theorem is the code equation
   (rec NAME (L ARGS...) (if (ispair L) STEP BASE))
                                 primitive recursion over the pair structure of the first argument: STEP may call NAME
                                 on (fst L) and (snd L) only.  Defined with `define` by the two constructor clauses;
                                 the code equation  NAME L ARGS = Cexp_if (Cexp_ispair L) STEP BASE  is proved from it.
Expressions: numerals, variables, (pair a b) (fst a) (snd a) (ispair a) (if c a b) (= a b) (< a b) (+ a b) (- a b)
   (* a b) (div a b) (mod a b) (and a b) (or a b) (not a) (let ((x e) ...) body)  [sequential], (list a b ...),
   (NAME args...) calls.  Everything has type cval; lists are 0-terminated pairs; booleans are 0 / 1.
The generated file defines PREFIX_eqs : thm list (the code equations)."""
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


PRIM2 = {'pair': 'Cexp_pair', '=': 'Cexp_eq', '<': 'Cexp_less', '+': 'Cexp_add', '-': 'Cexp_sub', '*': 'Cexp_mul',
         'div': 'Cexp_div', 'mod': 'Cexp_mod'}
PRIM1 = {'fst': 'Cexp_fst', 'snd': 'Cexp_snd', 'ispair': 'Cexp_ispair'}


class Gen:
    def __init__(self, prefix):
        self.prefix = prefix
        self.funs = {}

    def name(self, f):
        return '%s_%s' % (self.prefix, f)

    def emit(self, e):
        if isinstance(e, str):
            if re.fullmatch(r'\d+', e):
                return '(Cexp_num %s)' % e
            return e
        op = e[0]
        if op == 'num':                       # internal: Cexp_num of a HOL variable
            return '(Cexp_num %s)' % e[1]
        if op in PRIM2:
            assert len(e) == 3, e
            return '(%s %s %s)' % (PRIM2[op], self.emit(e[1]), self.emit(e[2]))
        if op in PRIM1:
            assert len(e) == 2, e
            return '(%s %s)' % (PRIM1[op], self.emit(e[1]))
        if op == 'if':
            assert len(e) == 4, e
            return '(Cexp_if %s %s %s)' % tuple(self.emit(x) for x in e[1:])
        if op == 'and':
            return '(Cexp_if %s %s (Cexp_num 0))' % (self.emit(e[1]), self.emit(e[2]))
        if op == 'or':
            return '(Cexp_if %s (Cexp_num 1) %s)' % (self.emit(e[1]), self.emit(e[2]))
        if op == 'not':
            return '(Cexp_if %s (Cexp_num 0) (Cexp_num 1))' % self.emit(e[1])
        if op == 'list':
            out = '(Cexp_num 0)'
            for x in reversed(e[1:]):
                out = '(Cexp_pair %s %s)' % (self.emit(x), out)
            return out
        if op == 'let':
            body = self.emit(e[2])
            for x, v in reversed(e[1]):
                body = '(let %s = %s in %s)' % (x, self.emit(v), body)
            return body
        assert op in self.funs, 'unknown function %s' % op
        assert len(e) - 1 == self.funs[op], 'arity of %s' % op
        return '(%s %s)' % (self.name(op), ' '.join(self.emit(x) for x in e[1:]))

    def subst(self, e, L, mode):
        """mode 'step': (fst L) -> tgh, (snd L) -> tgt, (ispair L) -> 1, L -> (pair tgh tgt);
           mode 'base': L -> (num tgk), (ispair L) -> 0"""
        if isinstance(e, str):
            if e == L:
                return ['pair', 'tgh', 'tgt'] if mode == 'step' else ['num', 'tgk']
            return e
        if mode == 'step':
            if e == ['fst', L]:
                return 'tgh'
            if e == ['snd', L]:
                return 'tgt'
            if e == ['ispair', L]:
                return '1'
        elif e == ['ispair', L]:
            return '0'
        if e[0] == 'let':
            return ['let', [[x, self.subst(v, L, mode)] for x, v in e[1]], self.subst(e[2], L, mode)]
        return [e[0]] + [self.subst(x, L, mode) for x in e[1:]]

    def form(self, f):
        kind, name, args, body = f
        self.funs[name] = len(args)
        hn = self.name(name)
        typed = ' '.join('(%s:cval)' % a for a in args)
        out = []
        if kind == 'def':
            out.append('let %s = new_definition\n `%s %s = %s`;;' % (hn, hn, typed, self.emit(body)))
            out.append('let %s_eq = %s;;' % (hn, hn))
        else:
            L = args[0]
            assert body[0] == 'if' and body[1] == ['ispair', L], 'rec %s: body must be (if (ispair %s) ..)' % (name, L)
            step, base = body[2], body[3]
            rest = ' '.join('(%s:cval)' % a for a in args[1:])
            out.append('let %s = define\n `(%s (Cexp_num tgk) %s = %s) /\\\n  (%s (Cexp_pair tgh tgt) %s = %s)`;;' %
                       (hn, hn, rest, self.emit(self.subst(base, L, 'base')),
                        hn, rest, self.emit(self.subst(step, L, 'step'))))
            out.append('let %s_eq = prove\n (`!%s. %s %s = %s`,\n  REPEAT GEN_TAC THEN TG_CASES_TAC `%s:cval` THEN\n'
                       '  REWRITE_TAC[%s; cexp_if_def; cexp_ispair_def; cexp_fst_def; cexp_snd_def]);;' %
                       (hn, ' '.join(args), hn, ' '.join(args), self.emit(body), L, hn))
        return '\n'.join(out)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    prefix = sys.argv[3] if len(sys.argv) > 3 else 'tg'
    g = Gen(prefix)
    forms = parse(tokenize(open(src).read()))
    parts = ['(* generated by gen.py from %s -- do not edit *)' % src.split('/')[-1],
             'let TG_CASES_TAC tm =\n  STRUCT_CASES_TAC (ISPEC tm (cases "cval"));;'] if len(sys.argv) <= 4 else ['(* generated by gen.py *)']
    names = []
    for f in forms:
        if f[0] == 'extern':                  # (extern NAME ARITY): defined by an earlier file
            g.funs[f[1]] = int(f[2])
            continue
        parts.append(g.form(f))
        names.append(g.name(f[1]) + '_eq')
        parts.append('print_endline "TGDEF %s";;' % f[1])
    parts.append('let %s_eqs = map SPEC_ALL\n  [%s];;' % (sys.argv[4] if len(sys.argv) > 4 else prefix, ';\n   '.join(names)))
    parts.append('print_endline "%s_LOADED";;' % prefix.upper())
    open(dst, 'w').write('\n\n'.join(parts) + '\n')
    print('functions', len(names))


main()
