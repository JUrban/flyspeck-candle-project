/* nlsearch4.c -- nlsearch3 with the version-4 unary operations (src/v4a.ml:
 * derivative bounds of inv/sqrt/atn from reciprocals and an exact square).
 * nlsearch3: nlsearch2 plus instruction U (matan, src/v3a.ml).
 * exact mirror of the version-2/3 cval NL checker (src/v2*.ml, src/v3*.ml:
 * registers are Taylor jets, cell bounds are computed where an operation
 * needs them, instructions K and W) in C, with
 * certificate search.  All quantities are natural numbers held in unsigned
 * 128-bit integers with checked arithmetic; an overflow makes the evaluation
 * count as "not passed" (never as passed), so a certificate found here is
 * always accepted by the verified checker.
 *
 * Input (text):
 *   CELL p1 n1 r1 ... p6 n6 r6        (one or more; search uses the first)
 *   PROGS k
 *   PROG n                            (k times)
 *     C p n r | V k | A i j | S i j | M i j | N i | I i | Q i | T i
 *     K p n r i   (constant ball times register i)
 *     W k i       (variable k times register i)
 *     U i         (matan of register i, positive argument)
 *     (register numbers absolute, 0-based; variable k = 1..6)
 * Usage:
 *   nlsearch [-r width|hess|best] [-d maxdepth] [-l maxleaves] [-e] < input
 *   -e : evaluate every program on every CELL and print the value ball
 * Output:
 *   TOKENS t1 t2 ...   prefix order: leaf j -> j ; split on axis k -> -k
 *   STATS rule=.. leaves=.. evals=.. maxdepth=.. used=a,b,..
 * Exit: 0 ok, 3 search failed (depth/leaves/cannot split), 2 bad input.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned __int128 u128;
typedef struct { u128 p, n, r; } ball;

#define NV 6
#define NH 21
#define SCBITS 40
static const u128 SC = ((u128)1) << SCBITS;
static const u128 SC2 = ((u128)1) << (2 * SCBITS);

static int ovf = 0;     /* arithmetic overflow happened */
static int failf = 0;   /* a flagged operation returned flag 0 */

static inline u128 addc(u128 a, u128 b) {
  u128 r;
  if (__builtin_add_overflow(a, b, &r)) { ovf = 1; return 0; }
  return r;
}
static inline u128 mulc(u128 a, u128 b) {
  u128 r;
  if (__builtin_mul_overflow(a, b, &r)) { ovf = 1; return 0; }
  return r;
}
static inline u128 tsub(u128 a, u128 b) { return a > b ? a - b : 0; }
static inline u128 cdiv(u128 a, u128 b) { return b ? a / b : 0; }

static const ball ZERO = {0, 0, 0};
static inline ball mk(u128 p, u128 n, u128 r) { ball b; b.p = p; b.n = n; b.r = r; return b; }
static inline ball one(void) { return mk(SC, 0, 0); }

/* ---- balls ------------------------------------------------------------ */
static inline ball bmulraw(ball a, ball b) {
  u128 pp = addc(mulc(a.p, b.p), mulc(a.n, b.n));
  u128 nn = addc(mulc(a.p, b.n), mulc(a.n, b.p));
  u128 big = mulc(addc(addc(a.p, a.n), a.r), addc(addc(b.p, b.n), b.r));
  return mk(pp, nn, tsub(big, addc(pp, nn)));
}
static inline ball badd(ball a, ball b) { return mk(addc(a.p, b.p), addc(a.n, b.n), addc(a.r, b.r)); }
static inline ball bneg(ball a) { return mk(a.n, a.p, a.r); }
static inline ball bsub(ball a, ball b) { return mk(addc(a.p, b.n), addc(a.n, b.p), addc(a.r, b.r)); }
static inline ball bround(ball a) {
  return mk(tsub(a.p, a.n) >> SCBITS, tsub(a.n, a.p) >> SCBITS, addc(a.r >> SCBITS, 2));
}
static inline ball bmul(ball a, ball b) { return bround(bmulraw(a, b)); }
static inline ball bnorm(ball a) { return mk(tsub(a.p, a.n), tsub(a.n, a.p), a.r); }
static inline ball baddn(ball a, ball b) { return bnorm(badd(a, b)); }
static inline ball bsubn(ball a, ball b) { return bnorm(bsub(a, b)); }
static inline u128 up(ball a) { return addc(addc(a.p, a.n), a.r); }
static inline ball bdouble(ball a) { return mk(addc(a.p, a.p), addc(a.n, a.n), addc(a.r, a.r)); }

static void binvpos(u128 l, u128 h, u128 *m, u128 *rad) {
  u128 a = cdiv(SC2, h);
  u128 b = addc(cdiv(SC2, l), 1);
  *m = addc(a, b) / 2;
  *rad = tsub(b, *m);
}
static ball brecip(ball b) {
  u128 m, rad;
  if (addc(b.n, b.r) < b.p) {
    binvpos(b.p - addc(b.n, b.r), tsub(addc(b.p, b.r), b.n), &m, &rad);
    return mk(m, 0, rad);
  }
  if (addc(b.p, b.r) < b.n) {
    binvpos(b.n - addc(b.p, b.r), tsub(addc(b.n, b.r), b.p), &m, &rad);
    return mk(0, m, rad);
  }
  failf = 1;
  return ZERO;
}
static inline u128 isqrt_step(u128 n, u128 x) { return addc(x, cdiv(n, x)) / 2; }
static u128 isqrt(u128 n) {
  u128 x = isqrt_step(n, SC * 1024);
  u128 y = isqrt_step(n, x);
  int fuel = 80;
  while (fuel > 0) {
    if (y < x) { x = y; y = isqrt_step(n, y); fuel--; }
    else return x;
  }
  return x;
}
static ball bsqrt(ball b) {
  u128 l = mulc(tsub(b.p, addc(b.n, b.r)), SC);
  u128 h = mulc(tsub(addc(b.p, b.r), b.n), SC);
  u128 s = isqrt(l);
  u128 t = addc(isqrt(h), 1);
  u128 m = addc(s, t) / 2;
  if (!(addc(b.n, b.r) < addc(b.p, 1) && mulc(s, s) < addc(l, 1) && h < addc(mulc(t, t), 1))) {
    failf = 1;
    return ZERO;
  }
  return mk(m, 0, tsub(t, m));
}
static inline int bpos(ball b) { return addc(b.n, b.r) < b.p; }
static ball bhalf(ball b) {
  ball s = bsqrt(badd(one(), bmul(b, b)));
  ball r = brecip(badd(s, one()));
  return bmul(b, r);
}
static inline ball invk(unsigned k) { return mk(SC / k, 0, 1); }
static ball atn_poly(ball q) {
  static const unsigned ks[6] = {11, 9, 7, 5, 3, 1};
  ball inner = invk(13);
  for (int i = 0; i < 6; i++)
    inner = bsubn(ks[i] == 1 ? one() : invk(ks[i]), bmul(q, inner));
  return inner;
}
static ball batn(ball b) {
  ball u = bhalf(bhalf(bhalf(bhalf(b))));
  ball s = bmul(u, atn_poly(bmul(u, u)));
  s.r = addc(s.r, 1);
  return bdouble(bdouble(bdouble(bdouble(s))));
}

/* ---- Taylor parts and bodies ------------------------------------------------ */
typedef struct { ball v, g[NV], h[NH]; } tay;
typedef struct { tay t; ball V, G[NV]; } body;

static inline int hpos(int i, int j) { return i >= j ? i * (i + 1) / 2 + j : j * (j + 1) / 2 + i; }

static void jcomplete(const ball *cell, body *b) {
  const tay *t = &b->t;
  u128 W[NV], p[NV];
  for (int j = 0; j < NV; j++) W[j] = cell[j].r;
  for (int i = 0; i < NV; i++) {
    u128 acc = 0;
    for (int j = 0; j < NV; j++) acc = addc(acc, mulc(W[j], up(t->h[hpos(i, j)])));
    p[i] = addc(acc >> SCBITS, 1);
  }
  u128 e1 = 0, e2 = 0;
  for (int k = 0; k < NV; k++) {
    e1 = addc(e1, mulc(W[k], up(t->g[k])));
    e2 = addc(e2, mulc(W[k], p[k]));
  }
  u128 e = addc(addc(e1, addc(e2, 1) / 2) >> SCBITS, 1);
  b->V = mk(t->v.p, t->v.n, addc(t->v.r, e));
  for (int k = 0; k < NV; k++) b->G[k] = mk(t->g[k].p, t->g[k].n, addc(t->g[k].r, p[k]));
}

static void tconst(tay *t, ball c) {
  memset(t, 0, sizeof(*t));
  t->v = c;
}
static void tvar(tay *t, const ball *cell, int k) {
  memset(t, 0, sizeof(*t));
  t->v = mk(cell[k].p, cell[k].n, 0);
  t->g[k] = one();
}
static void tadd(tay *t, const tay *a, const tay *b) {
  t->v = baddn(a->v, b->v);
  for (int k = 0; k < NV; k++) t->g[k] = baddn(a->g[k], b->g[k]);
  for (int k = 0; k < NH; k++) t->h[k] = baddn(a->h[k], b->h[k]);
}
static void tsubt(tay *t, const tay *a, const tay *b) {
  t->v = bsubn(a->v, b->v);
  for (int k = 0; k < NV; k++) t->g[k] = bsubn(a->g[k], b->g[k]);
  for (int k = 0; k < NH; k++) t->h[k] = bsubn(a->h[k], b->h[k]);
}
static void tneg(tay *t, const tay *a) {
  t->v = bneg(a->v);
  for (int k = 0; k < NV; k++) t->g[k] = bneg(a->g[k]);
  for (int k = 0; k < NH; k++) t->h[k] = bneg(a->h[k]);
}
static void tmul(tay *t, const body *A, const body *B) {
  const tay *a = &A->t, *b = &B->t;
  t->v = bmul(a->v, b->v);
  for (int k = 0; k < NV; k++)
    t->g[k] = bround(badd(bmulraw(a->g[k], b->v), bmulraw(a->v, b->g[k])));
  for (int i = 0; i < NV; i++)
    for (int j = 0; j <= i; j++) {
      int k = hpos(i, j);
      t->h[k] = bround(badd(badd(bmulraw(a->h[k], B->V), bmulraw(A->G[i], B->G[j])),
                            badd(bmulraw(A->G[j], B->G[i]), bmulraw(A->V, b->h[k]))));
    }
}
static void tcomp(tay *t, ball uc, ball d1c, ball dd1, ball dd2, const body *A) {
  const tay *a = &A->t;
  t->v = uc;
  for (int k = 0; k < NV; k++) t->g[k] = bmul(d1c, a->g[k]);
  for (int i = 0; i < NV; i++)
    for (int j = 0; j <= i; j++) {
      int k = hpos(i, j);
      t->h[k] = bround(badd(bmulraw(bmul(dd2, A->G[j]), A->G[i]), bmulraw(dd1, a->h[k])));
    }
}
static void tscale(tay *t, ball c, const tay *a) {
  t->v = bmul(c, a->v);
  for (int k = 0; k < NV; k++) t->g[k] = bmul(c, a->g[k]);
  for (int k = 0; k < NH; k++) t->h[k] = bmul(c, a->h[k]);
}
static void tmulv(tay *t, const ball *cell, int k, const body *A) {
  const tay *a = &A->t;
  ball xc = mk(cell[k].p, cell[k].n, 0), xk = cell[k];
  t->v = bmul(xc, a->v);
  for (int i = 0; i < NV; i++) {
    ball gi = bmul(xc, a->g[i]);
    t->g[i] = i == k ? baddn(a->v, gi) : gi;
  }
  for (int i = 0; i < NV; i++)
    for (int j = 0; j <= i; j++) {
      ball base = bmul(xk, a->h[hpos(i, j)]);
      ball h;
      if (i == k && j == k) h = baddn(A->G[k], baddn(A->G[k], base));
      else if (i == k) h = baddn(A->G[j], base);
      else if (j == k) h = baddn(A->G[i], base);
      else h = base;
      t->h[hpos(i, j)] = h;
    }
}
/* exact hull of the square of a ball, rounded (nl_bsq) */
static ball bsq(ball b) {
  u128 hi = up(b);
  u128 lo = addc(tsub(b.p, addc(b.n, b.r)), tsub(b.n, addc(b.p, b.r)));
  u128 h2 = mulc(hi, hi), l2 = mulc(lo, lo);
  return bround(mk(addc(l2, h2) / 2, 0, addc(tsub(h2, l2) / 2, 2)));
}
static void tinvop(tay *t, const body *A) {
  ball va = A->t.v, dv = A->V;
  ball r1 = brecip(va);
  ball r2 = brecip(bmul(va, va));
  ball r5 = brecip(dv);
  ball q2 = bmul(r5, r5);
  tcomp(t, r1, bneg(r2), bneg(q2), bdouble(bmul(r5, q2)), A);
}
static void tsqrtop(tay *t, const body *A) {
  ball va = A->t.v, dv = A->V;
  ball s1 = bsqrt(va);
  ball r1 = brecip(bdouble(s1));
  ball s2 = bsqrt(dv);
  ball r2 = brecip(bdouble(s2));
  ball r6 = brecip(bdouble(dv));
  if (!bpos(dv)) failf = 1;
  tcomp(t, s1, r1, r2, bneg(bmul(r2, r6)), A);
}
/* matan and dmatan on a positive ball (nl_bmat); *ok = flag */
static void bmat(ball b, ball *m, ball *d, int *ok) {
  int f0 = failf;
  failf = 0;
  ball s = bsqrt(b);
  ball at = batn(s);
  ball q = brecip(s);
  ball e = brecip(bdouble(bmul(b, badd(b, one()))));
  ball h = brecip(bdouble(bmul(b, s)));
  *ok = !failf && bpos(b);
  failf = f0;
  *m = bmul(at, q);
  *d = bsubn(e, bmul(at, h));
}
static inline ball ratk(unsigned a, unsigned k) { return mk(mulc(SC, a) / k, 0, 1); }
static inline int bsmall(ball b) { return up(b) < SC / 8; }
/* matan and dmatan by their series on a ball inside (-1/8, 1/8) (nl_bmat0) */
static void bmat0(ball b, ball *m, ball *d) {
  ball h = invk(25);
  for (unsigned k = 23; k >= 3; k -= 2) h = bsubn(invk(k), bmul(b, h));
  h = bsubn(one(), bmul(b, h));
  *m = mk(h.p, h.n, addc(h.r, 1));
  ball g = ratk(14, 29);
  for (int i = 12; i >= 0; i--) g = bsubn(ratk((unsigned)(i + 1), (unsigned)(2 * i + 3)), bmul(b, g));
  g = bneg(g);
  *d = mk(g.p, g.n, addc(g.r, 1));
}
/* nl_bmatx: series when small, positive formulas otherwise */
static void bmatx(ball b, ball *m, ball *d, int *ok) {
  if (bsmall(b)) { bmat0(b, m, d); *ok = 1; }
  else bmat(b, m, d, ok);
}
static void tmatanop(tay *t, const body *A) {
  ball va = A->t.v, dv = A->V;
  ball m1, d1, m2, d2;
  int ok1, ok2;
  bmatx(va, &m1, &d1, &ok1);
  bmatx(dv, &m2, &d2, &ok2);
  int gtm1 = addc(dv.n, dv.r) < addc(dv.p, SC);
  if (!(gtm1 && ok1 && ok2)) failf = 1;
  tcomp(t, m1, d1, d2, mk(0, 0, (u128)714682558055ULL), A);
}
static void tatnop(tay *t, const body *A) {
  ball va = A->t.v, dv = A->V;
  ball a1 = batn(va);
  ball r1 = brecip(badd(one(), bmul(va, va)));
  ball r2 = brecip(badd(one(), bsq(dv)));
  tcomp(t, a1, r1, r2, bmul(bneg(bdouble(dv)), bmul(r2, r2)), A);
}

/* ---- programs ------------------------------------------------------------------ */
typedef struct { char op; int a, b; ball c; } instr;
typedef struct { int n; instr *ins; } prog;

static body *regs = NULL;
static char *cdone = NULL;
static int regs_cap = 0;

/* cell bounds of register k, computed once per run */
static const body *comp(int k, const ball *cell) {
  if (!cdone[k]) { jcomplete(cell, &regs[k]); cdone[k] = 1; }
  return &regs[k];
}

/* returns 1 if evaluated without failure/overflow; the last register is
   completed (regs[n-1] holds the body) */
static int run(const prog *pr, const ball *cell) {
  ovf = 0; failf = 0;
  memset(cdone, 0, pr->n);
  for (int k = 0; k < pr->n; k++) {
    const instr *in = &pr->ins[k];
    tay *t = &regs[k].t;
    switch (in->op) {
      case 'C': tconst(t, in->c); break;
      case 'V': tvar(t, cell, in->a - 1); break;
      case 'A': tadd(t, &regs[in->a].t, &regs[in->b].t); break;
      case 'S': tsubt(t, &regs[in->a].t, &regs[in->b].t); break;
      case 'M': tmul(t, comp(in->a, cell), comp(in->b, cell)); break;
      case 'N': tneg(t, &regs[in->a].t); break;
      case 'I': tinvop(t, comp(in->a, cell)); break;
      case 'Q': tsqrtop(t, comp(in->a, cell)); break;
      case 'T': tatnop(t, comp(in->a, cell)); break;
      case 'U': tmatanop(t, comp(in->a, cell)); break;
      case 'K': tscale(t, in->c, &regs[in->a].t); break;
      case 'W': tmulv(t, cell, in->a - 1, comp(in->b, cell)); break;
      default: fprintf(stderr, "bad op %c\n", in->op); exit(2);
    }
    if (ovf || failf) return 0;
  }
  comp(pr->n - 1, cell);
  if (ovf) return 0;
  return 1;
}
static inline int jetok(const body *b) {
  u128 s = addc(b->V.p, b->V.r);
  if (ovf) return 0;
  return s < b->V.n;
}

static inline ball eleft(ball e) {
  u128 h = (e.r + 1) / 2;
  return mk(tsub(e.p + h, e.n + e.r), tsub(e.n + e.r, e.p + h), h);
}
static inline ball eright(ball e) {
  u128 h = (e.r + 1) / 2;
  return mk(tsub(e.p + e.r, e.n + h), tsub(e.n + h, e.p + e.r), h);
}

/* ---- input --------------------------------------------------------------------- */
static u128 parse_u128(const char *s) {
  u128 v = 0;
  if (!*s) { fprintf(stderr, "empty number\n"); exit(2); }
  for (; *s; s++) {
    if (*s < '0' || *s > '9') { fprintf(stderr, "bad number\n"); exit(2); }
    v = v * 10 + (u128)(*s - '0');
  }
  return v;
}
static void print_u128(u128 v) {
  char buf[48];
  int i = 47;
  buf[i] = 0;
  if (v == 0) buf[--i] = '0';
  while (v) { buf[--i] = (char)('0' + (int)(v % 10)); v /= 10; }
  fputs(buf + i, stdout);
}

#define MAXCELLS 100000
static ball (*cells)[NV] = NULL;
static int ncells = 0;
static prog *progs = NULL;
static int nprogs = 0;

static void read_input(FILE *f) {
  static char line[1 << 16];
  int cur = -1, fill = 0;
  cells = malloc(sizeof(ball[NV]) * 16);
  int cells_cap = 16;
  while (fgets(line, sizeof line, f)) {
    char *tok[64];
    int nt = 0;
    for (char *p = strtok(line, " \t\r\n"); p && nt < 64; p = strtok(NULL, " \t\r\n")) tok[nt++] = p;
    if (nt == 0) continue;
    if (!strcmp(tok[0], "CELL")) {
      if (nt != 19) { fprintf(stderr, "bad CELL\n"); exit(2); }
      if (ncells == cells_cap) { cells_cap *= 2; cells = realloc(cells, sizeof(ball[NV]) * cells_cap); }
      for (int i = 0; i < NV; i++)
        cells[ncells][i] = mk(parse_u128(tok[1 + 3 * i]), parse_u128(tok[2 + 3 * i]), parse_u128(tok[3 + 3 * i]));
      ncells++;
    } else if (!strcmp(tok[0], "PROGS")) {
      nprogs = atoi(tok[1]);
      progs = calloc(nprogs, sizeof(prog));
    } else if (!strcmp(tok[0], "PROG")) {
      cur++;
      if (cur >= nprogs) { fprintf(stderr, "too many PROG\n"); exit(2); }
      progs[cur].n = atoi(tok[1]);
      progs[cur].ins = calloc(progs[cur].n, sizeof(instr));
      fill = 0;
    } else {
      if (cur < 0 || fill >= progs[cur].n) { fprintf(stderr, "stray instruction\n"); exit(2); }
      instr *in = &progs[cur].ins[fill];
      in->op = tok[0][0];
      switch (in->op) {
        case 'C':
          if (nt != 4) { fprintf(stderr, "bad C\n"); exit(2); }
          in->c = mk(parse_u128(tok[1]), parse_u128(tok[2]), parse_u128(tok[3]));
          break;
        case 'V':
          in->a = atoi(tok[1]);
          if (in->a < 1 || in->a > NV) { fprintf(stderr, "bad V\n"); exit(2); }
          break;
        case 'A': case 'S': case 'M':
          in->a = atoi(tok[1]); in->b = atoi(tok[2]);
          if (in->a < 0 || in->a >= fill || in->b < 0 || in->b >= fill) { fprintf(stderr, "bad reg\n"); exit(2); }
          break;
        case 'K':
          if (nt != 5) { fprintf(stderr, "bad K\n"); exit(2); }
          in->c = mk(parse_u128(tok[1]), parse_u128(tok[2]), parse_u128(tok[3]));
          in->a = atoi(tok[4]);
          if (in->a < 0 || in->a >= fill) { fprintf(stderr, "bad reg\n"); exit(2); }
          break;
        case 'W':
          in->a = atoi(tok[1]); in->b = atoi(tok[2]);
          if (in->a < 1 || in->a > NV || in->b < 0 || in->b >= fill) { fprintf(stderr, "bad W\n"); exit(2); }
          break;
        case 'N': case 'I': case 'Q': case 'T': case 'U':
          in->a = atoi(tok[1]);
          if (in->a < 0 || in->a >= fill) { fprintf(stderr, "bad reg\n"); exit(2); }
          break;
        default: fprintf(stderr, "bad op\n"); exit(2);
      }
      fill++;
    }
  }
  int mx = 0;
  for (int k = 0; k < nprogs; k++) if (progs[k].n > mx) mx = progs[k].n;
  regs_cap = mx + 1;
  regs = malloc(sizeof(body) * regs_cap);
  cdone = malloc(regs_cap);
  if (ncells < 1 || nprogs < 1) { fprintf(stderr, "no cell or no program\n"); exit(2); }
}

/* ---- search ---------------------------------------------------------------------- */
typedef struct { ball c[NV]; int depth, hint; } frame;
typedef struct { int *tok; long ntok, cap; long leaves, evals; int maxdepth; long *used; int ok; } result;

static void push_tok(result *r, int t) {
  if (r->ntok == r->cap) { r->cap = r->cap ? r->cap * 2 : 4096; r->tok = realloc(r->tok, sizeof(int) * r->cap); }
  r->tok[r->ntok++] = t;
}

static inline double d128(u128 v) { return (double)v; }

static int choose_axis(const ball *cell, const body *b, int rule) {
  double W[NV], wmax = 0;
  for (int i = 0; i < NV; i++) { W[i] = d128(cell[i].r); if (W[i] > wmax) wmax = W[i]; }
  int best = -1;
  if (rule == 0 || b == NULL) {
    for (int i = 0; i < NV; i++)
      if (cell[i].r > 1 && (best < 0 || W[i] > W[best])) best = i;
    return best;
  }
  double bs = -1;
  for (int i = 0; i < NV; i++) {
    if (!(8 * W[i] >= wmax && cell[i].r > 1)) continue;
    double s = 0;
    for (int j = 0; j < NV; j++) {
      ball h = b->t.h[hpos(i, j)];
      s += W[j] * (d128(h.p) + d128(h.n) + d128(h.r));
    }
    s *= W[i];
    if (s > bs) { bs = s; best = i; }
  }
  if (best >= 0 && bs == 0) {
    best = -1;
    for (int i = 0; i < NV; i++)
      if (8 * W[i] >= wmax && cell[i].r > 1 && (best < 0 || W[i] > W[best])) best = i;
  }
  return best;
}

/* upper bound of the best function on a cell (scaled, as a double);
   *pass is set when some function passes */
static double cell_ub(const ball *cell, int hint, long *evals, int *pass) {
  double best = 1e300;
  *pass = 0;
  for (int q = 0; q < nprogs; q++) {
    int k = q == 0 ? hint : (q <= hint ? q - 1 : q);
    (*evals)++;
    if (!run(&progs[k], cell)) continue;
    const body *b = &regs[progs[k].n - 1];
    double ub = d128(b->V.p) + d128(b->V.r) - d128(b->V.n);
    if (jetok(b)) { *pass = 1; return ub < 0 ? ub : -1.0; }
    if (ub < best) best = ub;
  }
  return best;
}

/* one-step look-ahead: the axis whose two halves leave the least excess */
static int choose_look(const ball *cell, int hint, long *evals) {
  double W[NV], wmax = 0;
  for (int i = 0; i < NV; i++) { W[i] = d128(cell[i].r); if (W[i] > wmax) wmax = W[i]; }
  int best = -1;
  double bs = 1e301;
  for (int i = 0; i < NV; i++) {
    if (!(8 * W[i] >= wmax && cell[i].r > 1)) continue;
    ball l[NV], r[NV];
    memcpy(l, cell, sizeof(ball) * NV);
    memcpy(r, cell, sizeof(ball) * NV);
    l[i] = eleft(cell[i]);
    r[i] = eright(cell[i]);
    int pl, pr;
    double ul = cell_ub(l, hint, evals, &pl);
    double ur = cell_ub(r, hint, evals, &pr);
    double s = (pl ? 0 : ul) + (pr ? 0 : ur);
    if (s < bs) { bs = s; best = i; }
  }
  if (bs >= 1e299) {            /* some half could not be evaluated: widest axis */
    best = -1;
    for (int i = 0; i < NV; i++)
      if (cell[i].r > 1 && (best < 0 || W[i] > W[best])) best = i;
  }
  return best;
}

/* does some function pass on the cell?  returns its index or -1 */
static int cell_pass(const ball *cell, int hint, long *evals) {
  for (int q = 0; q < nprogs; q++) {
    int k = q == 0 ? hint : (q <= hint ? q - 1 : q);
    (*evals)++;
    if (!run(&progs[k], cell)) continue;
    if (jetok(&regs[progs[k].n - 1])) return k;
  }
  return -1;
}

typedef struct { int *t; int n, cap; } tokbuf;
static void tb_push(tokbuf *b, int v) {
  if (b->n == b->cap) { b->cap = b->cap ? b->cap * 2 : 64; b->t = realloc(b->t, sizeof(int) * b->cap); }
  b->t[b->n++] = v;
}

/* smallest subtree of depth <= D that proves the cell (which is known not to
   pass by itself): returns its number of leaves (0 if none) and its tokens.
   limit: only subtrees with fewer leaves than this are of interest. */
static int complete(const ball *cell, int hint, int D, int limit, tokbuf *out, long *evals) {
  if (D <= 0 || limit <= 2) return 0;
  int best = 0;
  tokbuf bt = {0, 0, 0};
  for (int i = 0; i < NV; i++) {
    if (cell[i].r <= 1) continue;
    ball l[NV], r[NV];
    memcpy(l, cell, sizeof(ball) * NV);
    memcpy(r, cell, sizeof(ball) * NV);
    l[i] = eleft(cell[i]);
    r[i] = eright(cell[i]);
    int lim = best ? best : limit;
    tokbuf cur = {0, 0, 0};
    tb_push(&cur, -(i + 1));
    int total = 0, ok = 1;
    const ball *halves[2] = {l, r};
    for (int h = 0; h < 2 && ok; h++) {
      int k = cell_pass(halves[h], hint, evals);
      if (k >= 0) { tb_push(&cur, k); total += 1; }
      else {
        int n = complete(halves[h], hint, D - 1, lim - total - (h == 0 ? 1 : 0), &cur, evals);
        if (n == 0) ok = 0; else total += n;
      }
      if (total >= lim) ok = 0;
    }
    if (ok && (best == 0 || total < best)) {
      best = total;
      free(bt.t);
      bt = cur;
    } else free(cur.t);
  }
  if (best) for (int j = 0; j < bt.n; j++) tb_push(out, bt.t[j]);
  free(bt.t);
  return best;
}

static int optdepth = 2;

static void search(result *res, const ball *root, int rule, int maxdepth, long maxleaves) {
  long cap = 1024, sp = 0;
  frame *stack = malloc(sizeof(frame) * cap);
  body *last = malloc(sizeof(body));
  memset(res, 0, sizeof(*res));
  res->used = calloc(nprogs, sizeof(long));
  memcpy(stack[0].c, root, sizeof(ball) * NV);
  stack[0].depth = 0; stack[0].hint = 0;
  sp = 1;
  res->ok = 1;
  while (sp > 0) {
    frame fr = stack[--sp];
    if (fr.depth > res->maxdepth) res->maxdepth = fr.depth;
    int found = -1, have_last = 0;
    for (int q = 0; q < nprogs; q++) {
      int k = q == 0 ? fr.hint : (q <= fr.hint ? q - 1 : q);
      res->evals++;
      if (!run(&progs[k], fr.c)) continue;
      const body *b = &regs[progs[k].n - 1];
      if (!have_last) { *last = *b; have_last = 1; }
      if (jetok(b)) { found = k; break; }
    }
    if (found >= 0) {
      push_tok(res, found);
      res->leaves++;
      res->used[found]++;
      if (maxleaves > 0 && res->leaves > maxleaves) { res->ok = 0; break; }
      continue;
    }
    if (fr.depth >= maxdepth) {
      res->ok = 0;
      if (getenv("NL_DEBUG")) {
        fprintf(stderr, "DEPTH cell");
        for (int i = 0; i < NV; i++)
          fprintf(stderr, " [%.6f +- %.3g]",
                  ((double)fr.c[i].p - (double)fr.c[i].n) / (double)SC, (double)fr.c[i].r / (double)SC);
        fprintf(stderr, "\n");
        for (int k = 0; k < nprogs; k++) {
          int okr = run(&progs[k], fr.c);
          if (!okr) {
            /* find the first failing instruction */
            fprintf(stderr, "  prog %d: evaluation fails (ovf=%d failf=%d)\n", k, ovf, failf);
          } else {
            const body *b = &regs[progs[k].n - 1];
            fprintf(stderr, "  prog %d: V = %.9g +- %.3g\n", k,
                    ((double)b->V.p - (double)b->V.n) / (double)SC, (double)b->V.r / (double)SC);
          }
        }
      }
      break;
    }
    if (rule == 3) {
      /* an optimal small subtree, if one exists */
      tokbuf tb = {0, 0, 0};
      int n = 0;
      for (int D = 1; D <= optdepth && n == 0; D++)
        n = complete(fr.c, fr.hint, D, 1 << 30, &tb, &res->evals);
      if (n > 0) {
        for (int j = 0; j < tb.n; j++) {
          push_tok(res, tb.t[j]);
          if (tb.t[j] >= 0) { res->leaves++; res->used[tb.t[j]]++; }
        }
        if (fr.depth + optdepth > res->maxdepth) res->maxdepth = fr.depth + optdepth;
        free(tb.t);
        if (maxleaves > 0 && res->leaves > maxleaves) { res->ok = 0; break; }
        continue;
      }
      free(tb.t);
    }
    int k = rule >= 2 ? choose_look(fr.c, fr.hint, &res->evals)
                      : choose_axis(fr.c, have_last ? last : NULL, rule);
    if (k < 0) { res->ok = 0; break; }
    push_tok(res, -(k + 1));
    if (sp + 2 > cap) { cap *= 2; stack = realloc(stack, sizeof(frame) * cap); }
    frame l = fr, r = fr;
    l.c[k] = eleft(fr.c[k]);
    r.c[k] = eright(fr.c[k]);
    l.depth = r.depth = fr.depth + 1;
    l.hint = r.hint = fr.hint;
    stack[sp++] = r;
    stack[sp++] = l;
  }
  free(stack);
  free(last);
}

static void report(const result *r, const char *rule) {
  printf("TOKENS");
  for (long i = 0; i < r->ntok; i++) printf(" %d", r->tok[i]);
  printf("\nSTATS rule=%s leaves=%ld evals=%ld maxdepth=%d used=", rule, r->leaves, r->evals, r->maxdepth);
  for (int k = 0; k < nprogs; k++) printf("%s%ld", k ? "," : "", r->used[k]);
  printf("\n");
}

int main(int argc, char **argv) {
  const char *rule = "best";
  int maxdepth = 80, evalmode = 0;
  long maxleaves = 0;
  for (int i = 1; i < argc; i++) {
    if (!strcmp(argv[i], "-r") && i + 1 < argc) rule = argv[++i];
    else if (!strcmp(argv[i], "-d") && i + 1 < argc) maxdepth = atoi(argv[++i]);
    else if (!strcmp(argv[i], "-l") && i + 1 < argc) maxleaves = atol(argv[++i]);
    else if (!strcmp(argv[i], "-e")) evalmode = 1;
    else if (!strcmp(argv[i], "-D") && i + 1 < argc) optdepth = atoi(argv[++i]);
    else { fprintf(stderr, "usage: nlsearch [-r width|hess|best] [-d N] [-l N] [-e]\n"); return 2; }
  }
  read_input(stdin);
  if (evalmode) {
    for (int c = 0; c < ncells; c++)
      for (int k = 0; k < nprogs; k++) {
        int ok = run(&progs[k], cells[c]);
        printf("EVAL %d %d ", c, k);
        if (!ok) { printf("fail\n"); continue; }
        const body *b = &regs[progs[k].n - 1];
        print_u128(b->V.p); putchar(' ');
        print_u128(b->V.n); putchar(' ');
        print_u128(b->V.r);
        printf(" %s\n", jetok(b) ? "pass" : "nopass");
      }
    return 0;
  }
  result rw, rh, rl;
  if (!strcmp(rule, "width")) {
    search(&rw, cells[0], 0, maxdepth, maxleaves);
    if (!rw.ok) { printf("FAILED rule=width leaves=%ld evals=%ld maxdepth=%d\n", rw.leaves, rw.evals, rw.maxdepth); return 3; }
    report(&rw, "width");
  } else if (!strcmp(rule, "hess")) {
    search(&rh, cells[0], 1, maxdepth, maxleaves);
    if (!rh.ok) { printf("FAILED rule=hess leaves=%ld evals=%ld maxdepth=%d\n", rh.leaves, rh.evals, rh.maxdepth); return 3; }
    report(&rh, "hess");
  } else if (!strcmp(rule, "opt")) {
    search(&rl, cells[0], 3, maxdepth, maxleaves);
    if (!rl.ok) { printf("FAILED rule=opt leaves=%ld evals=%ld maxdepth=%d\n", rl.leaves, rl.evals, rl.maxdepth); return 3; }
    report(&rl, "opt");
  } else if (!strcmp(rule, "look")) {
    search(&rl, cells[0], 2, maxdepth, maxleaves);
    if (!rl.ok) { printf("FAILED rule=look leaves=%ld evals=%ld maxdepth=%d\n", rl.leaves, rl.evals, rl.maxdepth); return 3; }
    report(&rl, "look");
  } else {
    /* best: widest axis first (robust), then the Hessian rule and the
       look-ahead rule, each stopped as soon as it cannot improve */
    search(&rw, cells[0], 0, maxdepth, maxleaves);
    const result *best = rw.ok ? &rw : NULL;
    const char *name = "width";
    long cap = rw.ok ? rw.leaves - 1 : maxleaves;
    int tryall = !(rw.ok && cap < 1);
    rh.ok = 0; rh.leaves = 0; rl.ok = 0; rl.leaves = 0;
    if (tryall) {
      search(&rh, cells[0], 1, maxdepth, cap);
      if (rh.ok && (!best || rh.leaves < best->leaves)) { best = &rh; name = "hess"; cap = rh.leaves - 1; }
      if (cap >= 1 || !best) {
        search(&rl, cells[0], 2, maxdepth, best ? cap : maxleaves);
        if (rl.ok && (!best || rl.leaves < best->leaves)) { best = &rl; name = "look"; }
      }
    }
    if (!best) { printf("FAILED rule=best leaves=%ld evals=%ld maxdepth=%d\n", rw.leaves, rw.evals, rw.maxdepth); return 3; }
    report(best, name);
    printf("BOTH width=%ld%s hess=%ld%s look=%ld%s\n", rw.leaves, rw.ok ? "" : "(failed)",
           rh.leaves, rh.ok ? "" : "(stopped)", rl.leaves, rl.ok ? "" : "(stopped)");
  }
  return 0;
}
