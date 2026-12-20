/* CERTIFYING VARIANT (tame_enum2.c, generated from tame_enum.c by a script in NOTES): every pruning decision is
   accompanied by the run-time checks of the light proof design (NOTES.md, 'Certifying enumeration').
   Reference enumerator for the tame plane graphs (AFP Flyspeck-Tame 2014-08-28 definitions), C port of
   ref/tame_enum.py.  Faces are kept in the order of the Isabelle face list (replace keeps the position, new faces are
   appended), so a face's position is a stable identifier; the per-vertex face lists hold positions.  This relies on
   the faces of a graph being pairwise different (an invariant of the generation); the counts are compared with the
   Python transcription, which uses structural equality.

     tame_enum P [finals-file] [depth-limit-nodes]

   prints: visited states, final visits, next_tame0 children, retained children, maximum frontier, maximum number of
   vertices / faces / face length / degree seen in generated graphs.                                                */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

#define MAXV 24
#define MAXF 72
#define MAXLEN 24
#define MAXDEG 20
#define TARGET 15410
#define EXCESS_T 6295

typedef struct { uint8_t len, fin; uint8_t v[MAXLEN]; } Face;
typedef struct {
  int nf, n;
  Face f[MAXF];
  uint8_t deg[MAXV];
  uint8_t fl[MAXV][MAXDEG];   /* faceListAt: positions of faces */
  uint8_t h[MAXV];
  uint8_t dead;   /* 0 live, 1 pruned at its pop by the old machine, 2 more than 15 vertices (never pushed by x_step4) */
} Graph;

static int stat_maxv, stat_maxf, stat_maxlen, stat_maxdeg;
static void die(const char *m) { fprintf(stderr, "FATAL %s\n", m); exit(2); }

static int squander_vertex(int p, int q) {
  static const int t[8][5] = {
    {-1, -1, -1, 6177, 9696}, {-1, -1, 6557, 6176, -1}, {-1, 7967, 4116, 12846, -1}, {-1, 3106, 8165, -1, -1},
    {3466, 3655, -1, -1, -1}, {395, 11354, -1, -1, -1}, {6854, -1, -1, -1, -1}, {14493, -1, -1, -1, -1}};
  if (p < 8 && q < 5 && t[p][q] >= 0) return t[p][q];
  return TARGET;
}
static int squander_face(int n) { return n == 3 ? 0 : n == 4 ? 2058 : n == 5 ? 4819 : n == 6 ? 7120 : TARGET; }

static int pos_in(const Face *f, int v) { for (int i = 0; i < f->len; i++) if (f->v[i] == v) return i; return -1; }
static int next_vertex(const Face *f, int v) {
  int i = pos_in(f, v);
  if (i < 0 || i + 1 >= f->len) return f->v[0];
  return f->v[i + 1];
}
/* between vs r1 r2 (general definition) */
static int between(const uint8_t *vs, int len, int r1, int r2, uint8_t *out) {
  int i1 = -1, k = 0;
  for (int i = 0; i < len; i++) if (vs[i] == r1) { i1 = i; break; }
  int pre1 = (i1 < 0) ? len : i1;              /* pre1 = vs[0..pre1), post1 = vs[i1+1..len) */
  int post1s = (i1 < 0) ? len : i1 + 1;
  int j = -1;
  for (int i = post1s; i < len; i++) if (vs[i] == r2) { j = i; break; }
  if (j >= 0) { for (int i = post1s; i < j; i++) out[k++] = vs[i]; return k; }
  for (int i = post1s; i < len; i++) out[k++] = vs[i];
  for (int i = 0; i < pre1; i++) { if (vs[i] == r2) break; out[k++] = vs[i]; }
  return k;
}
static int directed_length(const Face *f, int a, int b) {
  uint8_t tmp[MAXLEN];
  if (a == b) return 0;
  return between(f->v, f->len, a, b, tmp) + 1;
}
static int is_neighbor(const Graph *g, int a, int b) {
  for (int i = 0; i < g->deg[a]; i++) if (next_vertex(&g->f[g->fl[a][i]], a) == b) return 1;
  return 0;
}
static int duplicate_edge(const Graph *g, const Face *f, int a, int b) {
  return directed_length(f, a, b) >= 2 && directed_length(f, b, a) >= 2 && is_neighbor(g, a, b);
}

/* ---- enumerator tables ---- */
#define MAXENUM 20000
static int enum_n[7][MAXLEN + 1];
static uint8_t (*enum_tab[7][MAXLEN + 1])[6];
static void build_enum(int inner, int outer) {
  int nmax = outer - 2, k = inner - 3, cnt = 0;
  uint8_t (*tab)[6] = malloc(sizeof(uint8_t[6]) * MAXENUM);
  int idx[8];
  /* sequences is[0..k] nondecreasing in [0..nmax], in the order of enumAppend */
  for (int i = 0; i <= k; i++) idx[i] = 0;
  if (nmax < 0) { enum_n[inner][outer] = 0; enum_tab[inner][outer] = tab; return; }
  while (1) {
    if (cnt >= MAXENUM) die("enum table");
    tab[cnt][0] = 0;
    for (int i = 0; i <= k; i++) tab[cnt][1 + i] = idx[i];
    tab[cnt][k + 2] = outer - 1;
    cnt++;
    int i = k;
    while (i >= 0 && idx[i] == nmax) i--;
    if (i < 0) break;
    idx[i]++;
    for (int j = i + 1; j <= k; j++) idx[j] = idx[i];
  }
  enum_n[inner][outer] = cnt; enum_tab[inner][outer] = tab;
}

/* ---- graph operations ---- */
static void list_replace1(uint8_t *l, uint8_t *len, int old, int a) {
  for (int i = 0; i < *len; i++) if (l[i] == old) { l[i] = a; return; }
}
static void list_replace2(uint8_t *l, uint8_t *len, int old, int a, int b) {
  for (int i = 0; i < *len; i++) if (l[i] == old) {
    if (*len + 1 > MAXDEG) die("degree");
    memmove(l + i + 2, l + i + 1, *len - i - 1);
    l[i] = a; l[i + 1] = b; (*len)++; return;
  }
}
/* splitFace g ram1 ram2 oldF newVs; oldF at position fo; returns position of f2 (= fo), f1 appended */
static void split_face(Graph *g, int ram1, int ram2, int fo, int nnew) {
  Face old = g->f[fo];
  uint8_t vs1[MAXLEN], vs2[MAXLEN];
  int k1 = between(old.v, old.len, ram1, ram2, vs1);
  int k2 = between(old.v, old.len, ram2, ram1, vs2);
  int n = g->n;
  Face f1, f2;
  int k = 0;
  if (nnew + k1 + 2 > MAXLEN || k2 + 2 + nnew > MAXLEN) die("face length");
  for (int i = nnew - 1; i >= 0; i--) f1.v[k++] = n + i;
  f1.v[k++] = ram1; for (int i = 0; i < k1; i++) f1.v[k++] = vs1[i]; f1.v[k++] = ram2;
  f1.len = k; f1.fin = 0;
  k = 0;
  f2.v[k++] = ram2; for (int i = 0; i < k2; i++) f2.v[k++] = vs2[i]; f2.v[k++] = ram1;
  for (int i = 0; i < nnew; i++) f2.v[k++] = n + i;
  f2.len = k; f2.fin = 0;
  if (g->nf + 1 > MAXF) die("faces");
  int p1 = g->nf, p2 = fo;
  /* the four replacefacesAt steps, in order (a vertex list is changed only where oldF is still present) */
  for (int i = 0; i < k1; i++) if (vs1[i] < n) list_replace1(g->fl[vs1[i]], &g->deg[vs1[i]], fo, 255);
  /* 255 marks f1 so that later steps looking for oldF (= position fo) do not see it */
  for (int i = 0; i < k2; i++) if (vs2[i] < n) { /* replace oldF by f2: same position, nothing to do unless marked */ }
  if (ram1 < n) {
    int found = 0;
    for (int i = 0; i < g->deg[ram1]; i++) if (g->fl[ram1][i] == fo) { found = 1; break; }
    if (found) list_replace2(g->fl[ram1], &g->deg[ram1], fo, p2, 254);   /* [f2, f1] */
  }
  if (ram2 < n) {
    int found = 0;
    for (int i = 0; i < g->deg[ram2]; i++) if (g->fl[ram2][i] == fo) { found = 1; break; }
    if (found) list_replace2(g->fl[ram2], &g->deg[ram2], fo, 254, p2);   /* [f1, f2] */
  }
  for (int v = 0; v < n; v++) for (int i = 0; i < g->deg[v]; i++) if (g->fl[v][i] >= 254) g->fl[v][i] = p1;
  if (n + nnew > MAXV) die("vertices");
  for (int i = 0; i < nnew; i++) { g->deg[n + i] = 2; g->fl[n + i][0] = p1; g->fl[n + i][1] = p2; }
  int h1 = g->h[ram1], h2 = g->h[ram2];
  for (int i = 0; i < nnew; i++) { int a = h1 + i + 1, b = h2 + nnew - i; g->h[n + i] = a < b ? a : b; }
  g->f[p2] = f2; g->f[p1] = f1; g->nf++; g->n = n + nnew;
}
/* subdivFace g f vos, vos given as vertices with -1 for None */
static void subdiv_face(Graph *g, int fpos, const int *vos, int nvos) {
  int u = vos[0], n = 0;
  for (int i = 1; i < nvos; i++) {
    int vo = vos[i];
    if (vo < 0) { n++; continue; }
    if (next_vertex(&g->f[fpos], u) == vo && n == 0) { u = vo; continue; }
    split_face(g, u, vo, fpos, n);      /* f2 stays at fpos */
    u = vo; n = 0;
  }
  g->f[fpos].fin = 1;
}

static void vertex_counts(const Graph *g, int v, int *t, int *q, int *e) {
  *t = *q = *e = 0;
  for (int i = 0; i < g->deg[v]; i++) {
    const Face *f = &g->f[g->fl[v][i]];
    if (f->fin) { if (f->len == 3) (*t)++; else if (f->len == 4) (*q)++; else if (f->len >= 5) (*e)++; }
  }
}
static int notame(const Graph *g) {
  if (g->n > 15) return 1;
  for (int v = 0; v < g->n; v++) {
    int t, q, e; vertex_counts(g, v, &t, &q, &e);
    if (g->deg[v] > (e == 0 ? 7 : 6)) return 1;
  }
  return 0;
}
static int bad12(const Graph *g) {
  for (int v = 0; v < g->n; v++) {
    int fin = 1;
    for (int i = 0; i < g->deg[v]; i++) if (!g->f[g->fl[v][i]].fin) { fin = 0; break; }
    if (!fin || g->deg[v] != 6) continue;
    int t, q, e; vertex_counts(g, v, &t, &q, &e);
    if (e != 0 && !(t == 5 && q == 0 && e == 1)) return 1;
  }
  return 0;
}
static int excess_at_type(int t, int q, int e) {
  if (e == 0) {
    if (7 < t + q) return TARGET;
    int x = squander_vertex(t, q) - t * squander_face(3) - q * squander_face(4);
    return x < 0 ? 0 : x;
  }
  if (t + q + e != 6) return 0;
  return t == 5 ? EXCESS_T : TARGET;
}
static int ex_y[MAXV]; static uint32_t ex_adj[MAXV];
static int excess_rec(uint32_t mask, uint32_t *chosen) {
  if (!mask) { *chosen = 0; return 0; }
  int i = __builtin_ctz(mask);
  uint32_t rest = mask & (mask - 1), ca, cb;
  int a = excess_rec(rest, &ca);
  int b = ex_y[i] + excess_rec(rest & ~ex_adj[i], &cb);
  if (a >= b) { *chosen = ca; return a; }      /* max x y with ties to the first argument does not matter for the value */
  *chosen = cb | (1u << i); return b;
}
/* certificate data of the last squander_lower_bound call */
static int lb_nt, lb_key[MAXV]; static uint32_t lb_chosen;
static long long finals_g;
static long long k_big, k_deg, k_lb, k_exp, k_newv[8], k_big_only, k_pat, k_old, k_new, k_new6, k_mark = 1 << 12, k_mark6 = 1 << 12;
static long long c_cert, c_cert_direct, c_cert_faces, c_cert_fail, c_lbv_diff, c_distinct_fail, c_size_fail, c_face_fail,
  c_nodes_cert, c_skipped_patterns, c_gen_patterns, c_final_lbfail, c_final_other, c_maxA, c_children_all;
/* check of the lower-bound certificate (V = chosen vertices): the relevant face lists R_v (all faces at v when
   except = 0, the triangles at v for type (5,0,1)) must be pairwise disjoint and without repetition; then
   LBV = sum of d over the final faces outside the R_v + sum of the vertex bounds.  Returns LBV, or TARGET when a
   chosen vertex violates tame11b / tame12o directly, or -1 when the certificate fails. */
static int cert_check(const Graph *g) {
  uint8_t mark[MAXF]; memset(mark, 0, sizeof mark);
  int sum = 0, nA = 0;
  c_cert++;
  for (int a = 0; a < lb_nt; a++) if (lb_chosen >> a & 1) {
    int v = lb_key[a], t, q, e; vertex_counts(g, v, &t, &q, &e);
    for (int i = 0; i < g->deg[v]; i++) if (!g->f[g->fl[v][i]].fin) return -1;      /* v must be a final vertex */
    if (e == 0) {
      if (7 < t + q) { c_cert_direct++; return TARGET; }                 /* degree > 7: tame11b */
      for (int i = 0; i < g->deg[v]; i++) { int pos = g->fl[v][i]; if (mark[pos]++) return -1; nA++; }
      sum += squander_vertex(t, q);
    } else {
      if (t + q + e != 6) return -1;                                      /* excess would be 0: not in the table */
      if (t != 5) { c_cert_direct++; return TARGET; }                     /* degree 6, exceptional, not (5,0,1): tame12o */
      if (g->deg[v] != 6) return -1;
      for (int i = 0; i < g->deg[v]; i++) { int pos = g->fl[v][i]; if (g->f[pos].len == 3) { if (mark[pos]++) return -1; nA++; } }
      sum += EXCESS_T;
    }
  }
  for (int i = 0; i < g->nf; i++) if (g->f[i].fin && !mark[i]) sum += squander_face(g->f[i].len);
  c_cert_faces += nA; if (nA > c_maxA) c_maxA = nA;
  return sum;
}
/* the C model identifies a face with its position: check that the faces are pairwise different as values, that the
   per-vertex lists hold faces containing the vertex, and that every face has distinct vertices below n */
static int model_ok(const Graph *g) {
  for (int i = 0; i < g->nf; i++) {
    const Face *a = &g->f[i];
    if (a->len < 3) return 0;
    for (int k = 0; k < a->len; k++) { if (a->v[k] >= g->n) return 0; for (int m = k + 1; m < a->len; m++) if (a->v[k] == a->v[m]) return 0; }
    for (int j = i + 1; j < g->nf; j++) {
      const Face *b = &g->f[j];
      if (a->len == b->len && a->fin == b->fin && !memcmp(a->v, b->v, a->len)) return 0;
    }
  }
  for (int v = 0; v < g->n; v++) for (int i = 0; i < g->deg[v]; i++) {
    if (pos_in(&g->f[g->fl[v][i]], v) < 0) return 0;
    for (int j = i + 1; j < g->deg[v]; j++) if (g->fl[v][i] == g->fl[v][j]) return 0;
  }
  return 1;
}
static int squander_lower_bound(const Graph *g) {
  int face = 0, nt = 0, key[MAXV];
  for (int i = 0; i < g->nf; i++) if (g->f[i].fin) face += squander_face(g->f[i].len);
  for (int v = 0; v < g->n; v++) {
    int fin = 1;
    for (int i = 0; i < g->deg[v]; i++) if (!g->f[g->fl[v][i]].fin) { fin = 0; break; }
    if (!fin) continue;
    int t, q, e; vertex_counts(g, v, &t, &q, &e);
    int x = excess_at_type(t, q, e);
    if (x > 0) { key[nt] = v; ex_y[nt] = x; nt++; }
  }
  for (int a = 0; a < nt; a++) {
    uint32_t w = 0; int v = key[a];
    for (int i = 0; i < g->deg[v]; i++) {
      const Face *f = &g->f[g->fl[v][i]];
      int x = next_vertex(f, v);
      w |= 1u << x;
      if (f->len == 4) w |= 1u << next_vertex(f, x);
    }
    uint32_t m = 0;
    for (int b = 0; b < nt; b++) if (w >> key[b] & 1) m |= 1u << b;
    ex_adj[a] = m;
  }
  lb_nt = nt; for (int a = 0; a < nt; a++) lb_key[a] = key[a];
  return face + excess_rec(nt ? ((nt == 32) ? 0xffffffffu : ((1u << nt) - 1)) : 0, &lb_chosen);
}
static int is_tame(const Graph *g) {
  if (g->n < 13 || g->n > 15) return 0;
  for (int v = 0; v < g->n; v++) {
    int t, q, e; vertex_counts(g, v, &t, &q, &e);
    int d = g->deg[v];
    if (d < 3) return 0;
    if (e != 0 && d == 6 && !(t == 5 && q == 0 && e == 1)) return 0;
  }
  int lb = squander_lower_bound(g);
  if (lb < TARGET) return 1;
  c_final_lbfail++;
  int lbv = cert_check(g);
  if (lbv < 0) c_cert_fail++; else if (lbv < TARGET) c_lbv_diff++;
  return 0;
}
static int is_final(const Graph *g) { for (int i = 0; i < g->nf; i++) if (!g->f[i].fin) return 0; return 1; }

static void seed(Graph *g, int p) {
  int n = p + 3;
  memset(g, 0, sizeof *g);
  g->n = n; g->nf = 2;
  g->f[0].len = n; g->f[0].fin = 1; g->f[1].len = n; g->f[1].fin = 0;
  for (int i = 0; i < n; i++) { g->f[0].v[i] = i; g->f[1].v[i] = n - 1 - i; g->deg[i] = 2; g->fl[i][0] = 0; g->fl[i][1] = 1; }
}


/* ---- sp_sim7.c: simulation of the chunk protocol of bin/rn7_run.py on the pops of machine 7 (20 Dec) ----
   A machine-7 pop removes the top entry of the TOP SEGMENT and pushes its machine-7 children.  A chunk ends when the
   top segment is empty, at a block boundary (2^b pops of the chunk) with more than mlim entries, or after 2^(b+d)
   pops; then: empty top -> the frame below becomes the top; a top of more than limit entries is cut: its top m
   entries stay, the rest becomes a frame.  mlim = 0: no early return for size (the plain run function). */
typedef struct {
  int b, d, mlim, limit, m, halve;
  long long splits, split_work, pop_work, empties_small;
  long long chunks, full, over, empty, steps, sum_in, sum_out, pops;
  int top, nsegs, max_out, max_segs; int *segs; int cap;
} Sim;
static Sim sims[64]; static int nsims = 0;
static void sim_add6(int b, int d, int mlim, int limit, int m, int halve) {
  Sim *s = &sims[nsims++]; memset(s, 0, sizeof(Sim));
  s->b = b; s->d = d; s->mlim = mlim; s->limit = limit; s->m = m; s->halve = halve; s->top = 1; s->sum_in = 1;
  s->cap = 1024; s->segs = malloc(sizeof(int) * s->cap);
}
static void sim_add(int b, int d, int mlim, int limit, int m) { sim_add6(b, d, mlim, limit, m, 0); }
static int pow2_le(int n) { int r = 1; while (2 * r <= n) r *= 2; return r; }
static void sim_end(Sim *s, int kind) {
  s->chunks++; if (kind == 0) s->full++; else if (kind == 1) s->over++; else s->empty++;
  s->sum_out += s->top; if (s->top > s->max_out) s->max_out = s->top;
  if (s->top == 0 && s->nsegs > 0) { s->top = s->segs[--s->nsegs]; s->pop_work += s->top; }
  /* the cut: fixed (top m entries stay) or halving (the top keeps the largest power of two <= half, repeated) */
  while (s->limit > 0 && s->top > s->limit) {
    int m = s->halve ? pow2_le(s->top / 2) : s->m;
    if (s->nsegs >= s->cap) { s->cap *= 2; s->segs = realloc(s->segs, sizeof(int) * s->cap); }
    s->splits++; s->split_work += s->top;
    s->segs[s->nsegs++] = s->top - m; s->top = m;
    if (s->nsegs > s->max_segs) s->max_segs = s->nsegs;
    if (!s->halve) break;
  }
  s->sum_in += s->top; s->steps = 0;
}
static void sim_pop(int c7) {
  for (int j = 0; j < nsims; j++) {
    Sim *s = &sims[j];
    s->top += c7 - 1; s->steps++; s->pops++;
    if (s->top == 0) sim_end(s, 2);
    else if (s->steps == (1LL << (s->b + s->d))) sim_end(s, 0);
    else if (s->mlim > 0 && (s->steps & ((1LL << s->b) - 1)) == 0 && s->top > s->mlim) sim_end(s, 1);
  }
}
static void sim_report(const char *tag) {
  for (int j = 0; j < nsims; j++) {
    Sim *s = &sims[j];
    printf("SIM %s b=%d d=%d mlim=%d limit=%d m=%d halve=%d pops=%lld chunks=%lld full=%lld over=%lld empty=%lld sum_in=%lld sum_out=%lld max_out=%d max_segs=%d splits=%lld split_work=%lld pop_work=%lld\n",
           tag, s->b, s->d, s->mlim, s->limit, s->m, s->halve, s->pops, s->chunks, s->full, s->over, s->empty, s->sum_in, s->sum_out, s->max_out, s->max_segs, s->splits, s->split_work, s->pop_work);
  }
  fflush(stdout);
}
/* ---- frontier listings with SUB-FRONTIERS of the heavy entries (sp_front7b.c) ----
   FRONT=N  FSUB=S (default 16384)  FTHRESH=pops (default 20000000)
   Root:  FQ 0 N m h0        the machine-7 stack after N pops has m entries, h0 hints consumed
          FR 0 j T H         after T pops (H hints consumed) the stack first has j entries (j = m-1 .. 0): the entry
                             with j entries below it is finished; the next one (height j) starts at T
   For every entry (of the root or of a sub-frontier) whose subtree has at least FTHRESH pops, the frontier S pops
   after its start (a part session that starts on this entry alone and runs one chunk of exactly S steps holds it):
          GQ id parent height start N m floor h0
                             entry at height `height` (entries below it + 1) of frontier `parent`, started at pop
                             count `start`; N = start + S; the stack then has m entries, of which the top m - floor
                             are the entry's descendants (floor = height - 1); h0 hints consumed
          GR id j T H        as FR, j = m-1 .. floor                                                        ---- */
typedef struct { int id, parent, active, height, m, w, floor, nrec; long long start, n, h0; long long *rT, *rH; } FQry;
static FQry fq[64]; static int nfq, fq_ids; static long long f_pops, f_root = -1, f_sub = 16384, f_thresh = 20000000; static int f_d7 = 1;
static void fq_push_pending(int k, long long T) {
  /* the entry at height fq[k].w of query k starts at T: a pending sub-frontier S pops later */
  if (k + 1 >= 64) return;
  FQry *c = &fq[k + 1];
  c->id = ++fq_ids; c->parent = fq[k].id; c->active = 0; c->height = fq[k].w; c->floor = fq[k].w - 1;
  c->start = T; c->n = T + f_sub; c->nrec = 0; c->rT = c->rH = NULL;
  nfq = k + 2;
}
static void fq_finish_entry(int k) {
  if (nfq > k + 1) {
    FQry *c = &fq[k + 1];
    if (c->active) {
      if (f_pops - c->start >= f_thresh) {
        printf("GQ %d %d %d %lld %lld %d %d %lld\n", c->id, c->parent, c->height, c->start, c->n, c->m, c->floor, c->h0);
        for (int i = 0; i < c->nrec; i++) printf("GR %d %d %lld %lld\n", c->id, c->m - 1 - i, c->rT[i], c->rH[i]);
        fflush(stdout);
      }
      free(c->rT); free(c->rH);
    }
    nfq = k + 1;
  }
  FQry *q = &fq[k];
  if (k == 0) { printf("FR 0 %d %lld %lld\n", f_d7, f_pops, finals_g); fflush(stdout); }
  else { q->rT[q->nrec] = f_pops; q->rH[q->nrec] = finals_g; q->nrec++; }
  q->w--;
  if (q->w > q->floor) fq_push_pending(k, f_pops);
}
static void front_pop(int c7) {
  f_pops++; f_d7 += c7 - 1;
  for (int k = nfq - 1; k >= 0; k--) if (fq[k].active && f_d7 == fq[k].w - 1) fq_finish_entry(k);
  if (f_pops == f_root) {
    FQry *q = &fq[0]; q->id = 0; q->parent = -1; q->active = 1; q->m = q->w = f_d7; q->floor = 0; q->n = f_pops; q->h0 = finals_g;
    nfq = 1;
    printf("FQ 0 %lld %d %lld\n", f_pops, f_d7, finals_g); fflush(stdout);
    if (q->w > 0) fq_push_pending(0, f_pops);
  } else if (nfq > 1 && !fq[nfq - 1].active && f_pops == fq[nfq - 1].n) {
    FQry *c = &fq[nfq - 1];
    c->active = 1; c->m = c->w = f_d7; c->h0 = finals_g;
    c->rT = malloc(sizeof(long long) * (c->m - c->floor + 1)); c->rH = malloc(sizeof(long long) * (c->m - c->floor + 1));
    if (c->w > c->floor) fq_push_pending(nfq - 1, f_pops);
  }
}
int main(int argc, char **argv) {
  int p = atoi(argv[1]);
  if (getenv("FRONT")) f_root = atoll(getenv("FRONT"));
  if (getenv("FSUB")) f_sub = atoll(getenv("FSUB"));
  if (getenv("FTHRESH")) f_thresh = atoll(getenv("FTHRESH"));
  {
    /* SIMCFG="b,d,mlim,limit,m;..." : these configurations first */
    const char *cfg = getenv("SIMCFG");
    while (cfg && *cfg) {
      int x[6]; x[5] = 0;
      if (sscanf(cfg, "%d,%d,%d,%d,%d,%d", &x[0], &x[1], &x[2], &x[3], &x[4], &x[5]) >= 5) sim_add6(x[0], x[1], x[2], x[3], x[4], x[5]);
      cfg = strchr(cfg, ';'); if (cfg) cfg++;
    }
    if (!getenv("SIMCFG")) {
    /* plain run function, as the p = 1 run and the earlier p = 3 test */
    sim_add(0, 18, 0, 1024, 512); sim_add(0, 17, 0, 256, 128);
    static const int ml[] = {768, 1024, 1536, 2048};
    for (int i = 0; i < 4; i++) {
      int L = ml[i];
      sim_add(7, 11, L, L, L / 2); sim_add(7, 11, L, L, L / 4); sim_add(7, 11, L, L, 3 * L / 4);
      sim_add(7, 12, L, L, L / 2); sim_add(7, 13, L, L, L / 2);
      sim_add(5, 13, L, L, L / 2); sim_add(9, 9, L, L, L / 2);
    }
    }
  }
  int prev_is7 = 0, prev_c7 = 0; long long sim_mark = 1LL << 24;
  FILE *out = (argc > 2 && strcmp(argv[2], "-")) ? fopen(argv[2], "w") : NULL;
  long long limit = argc > 3 ? atoll(argv[3]) : 0;
  for (int inner = 3; inner <= 6; inner++) for (int outer = 3; outer <= MAXLEN; outer++) build_enum(inner, outer);
  int cap = 1 << 16, sp = 0;
  Graph *stack = malloc(sizeof(Graph) * cap);
  Graph *succ = malloc(sizeof(Graph) * 4096);
  seed(&stack[sp++], p);
  long long visited = 0, finals = 0, tame0 = 0, retained = 0; int maxfront = 0;
  while (sp > 0) {
    if (sp > maxfront) maxfront = sp;
    if (prev_is7) front_pop(prev_c7);
    if (prev_is7) { sim_pop(prev_c7); if (sims[0].pops == sim_mark) { sim_report("prefix"); sim_mark *= 2; } }
    prev_is7 = 0; prev_c7 = 0;
    Graph g = stack[--sp];
    k_old++; if (g.dead != 2) k_new++;
    prev_is7 = (g.dead == 0 || g.dead == 3);
    if (g.dead == 0 || g.dead == 3) { k_new6++; if (k_new6 == k_mark6) { printf("prefix6: step6_pops=%lld step4_pops=%lld old_pops=%lld hints_consumed_before=%lld\n", k_new6, k_new, k_old, finals_g); fflush(stdout); k_mark6 *= 2; } }
    if (g.dead != 2 && k_new == k_mark) { printf("prefix: new_pops=%lld old_pops=%lld\n", k_new, k_old); fflush(stdout); k_mark *= 2; }
    if (g.dead) continue;
    visited++;
    if (is_final(&g)) {
      finals++; finals_g = finals;
      if (out) {
        fputc('[', out);
        for (int i = 0; i < g.nf; i++) {
          fputs(i ? ",[" : "[", out);
          for (int k = 0; k < g.f[i].len; k++) fprintf(out, k ? ",%d" : "%d", g.f[i].v[k]);
          fputc(']', out);
        }
        fputs("]\n", out);
      }
      continue;
    }
    /* minimal face: leftmost nonfinal face of minimal length; minimal vertex: leftmost of minimal height */
    int fpos = -1;
    for (int i = 0; i < g.nf; i++) if (!g.f[i].fin && (fpos < 0 || g.f[i].len < g.f[fpos].len)) fpos = i;
    Face f = g.f[fpos];
    int v = f.v[0];
    for (int i = 1; i < f.len; i++) if (g.h[f.v[i]] < g.h[v]) v = f.v[i];
    int pv = pos_in(&f, v);
    int lb = squander_lower_bound(&g);
    if (lb >= TARGET) k_lb++; else k_exp++;
    int ns = 0, certified = 0, lbv = 0;
    for (int inner = 3; inner <= p + 3; inner++) {
      if (!(lb + squander_face(inner) < TARGET)) {
        if (!certified) {
          certified = 1; c_nodes_cert++;
          lbv = cert_check(&g);
          if (lbv < 0) c_cert_fail++;
          else if (lbv != TARGET && lbv != lb) c_lbv_diff++;
        }
        if (lbv >= 0 && lbv != TARGET && !(lbv + squander_face(inner) >= TARGET)) c_lbv_diff++;
        c_skipped_patterns += enum_n[inner][f.len];
        continue;
      }
      c_gen_patterns += enum_n[inner][f.len];
      int cnt = enum_n[inner][f.len];
      for (int e = 0; e < cnt; e++) {
        const uint8_t *is = enum_tab[inner][f.len][e];
        /* containsDuplicateEdge */
        int bad = 0;
        {
          int a = is[0], b = is[1];
          if (a < b && duplicate_edge(&g, &f, f.v[(pv + a) % f.len], f.v[(pv + b) % f.len])) bad = 1;
          for (int k = 1; !bad && k + 1 < inner; k++) {
            int x = is[k - 1], y = is[k], z = is[k + 1];
            if (x < y && y < z && duplicate_edge(&g, &f, f.v[(pv + y) % f.len], f.v[(pv + z) % f.len])) bad = 1;
          }
        }
        if (bad) continue;
        int vos[8];
        for (int k = 0; k < inner; k++) vos[k] = (k > 0 && is[k] == is[k - 1]) ? -1 : f.v[(pv + is[k]) % f.len];
        if (ns >= 4096) die("successors");
        Graph *h = &succ[ns];
        *h = g;
        subdiv_face(h, fpos, vos, inner);
        c_children_all++;
        if (h->f[fpos].len != inner) c_size_fail++;
        if (h->n > stat_maxv) stat_maxv = h->n;
        if (h->nf > stat_maxf) stat_maxf = h->nf;
        for (int i = 0; i < h->nf; i++) if (h->f[i].len > stat_maxlen) stat_maxlen = h->f[i].len;
        for (int i = 0; i < h->n; i++) if (h->deg[i] > stat_maxdeg) stat_maxdeg = h->deg[i];
        { int nn = h->n - g.n; k_newv[nn < 7 ? nn : 7]++; if (h->n > 15) k_big++; else if (notame(h)) k_deg++; }
        h->dead = (h->n > 15) ? 2 : ((notame(h) || bad12(h)) ? 1 : 0);
        if (!h->dead && !model_ok(h)) c_distinct_fail++;
        ns++;
      }
    }
    tame0 += ns;
    /* push in reverse so that the first successor is visited first (depth first, as the AFP worklist) */
    for (int i = ns - 1; i >= 0; i--) {
      if (!succ[i].dead && is_final(&succ[i]) && !is_tame(&succ[i])) succ[i].dead = 3;
      if (!succ[i].dead) retained++;
      if (succ[i].dead == 0 || succ[i].dead == 3) prev_c7++;
      if (sp >= cap) { cap *= 2; stack = realloc(stack, sizeof(Graph) * cap); }
      stack[sp++] = succ[i];
    }
    if (limit && visited >= limit) break;
    if ((visited & ((1 << 26) - 1)) == 0) { fprintf(stderr, "p=%d visited=%lld finals=%lld frontier=%d\n", p, visited, finals, sp); }
  }
  if (prev_is7) { front_pop(prev_c7); sim_pop(prev_c7); }
  printf("FEND pops=%lld hints=%lld depth=%d\n", f_pops, finals_g, f_d7);
  sim_report("final");
  printf("certifying: nodes_with_certificate=%lld certificate_checks=%lld direct=%lld faces_in_certificates=%lld max_faces_in_certificate=%lld "
         "final_bound_failures=%lld skipped_patterns=%lld generated_patterns=%lld | FAILURES certificate=%lld bound_mismatch=%lld "
         "model=%lld final_face_size=%lld\n", c_nodes_cert, c_cert, c_cert_direct, c_cert_faces, c_maxA, c_final_lbfail,
         c_skipped_patterns, c_gen_patterns, c_cert_fail, c_lbv_diff, c_distinct_fail, c_size_fail);
  printf("pops_of_the_worklist_machine=%lld\n", 1 + c_children_all);
  printf("pops: old_machine=%lld x_step4/5=%lld x_step6=%lld\n", k_old, k_new, k_new6);
  printf("kinds: children_over_15_vertices=%lld children_degree_pruned=%lld visited_nonfinal_lb_pruned=%lld visited_nonfinal_expanded=%lld newv0=%lld newv1=%lld newv2=%lld newv3=%lld newv4plus=%lld\n", k_big, k_deg, k_lb, k_exp, k_newv[0], k_newv[1], k_newv[2], k_newv[3], k_newv[4]+k_newv[5]+k_newv[6]+k_newv[7]);
  printf("p=%d visited=%lld final_visits=%lld next_tame0_children=%lld retained_children=%lld max_frontier=%d "
         "max_vertices=%d max_faces=%d max_face_length=%d max_degree=%d\n",
         p, visited, finals, tame0, retained, maxfront, stat_maxv, stat_maxf, stat_maxlen, stat_maxdeg);
  return 0;
}
