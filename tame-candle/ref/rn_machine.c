/* rn_machine.c: reference for the CHUNKED kernel runs (RUNS.md).  The part before main is ref/tame_enum3.c unchanged;
   main simulates the worklist machine x_step2 itself: the stack holds EVERY generated child (pruned ones are popped
   and dropped), so pops, consumed hints and stack sizes can be compared with the kernel after every chunk. */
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

/* One step of the machine on the stack top.  Returns 0 when the stack (above floor) is empty. */
static Graph *stack; static int cap, sp;
static Graph *succ;
static long long pops, hints, expanded; static int maxsp;
static int P;
static void step(void) {
  Graph g = stack[--sp];
  pops++;
  if (notame(&g)) return;                                   /* x_pruned, cheap part */
  if (is_final(&g)) { if (is_tame(&g)) hints++; return; }   /* tame final graph: one hint is consumed */
  expanded++;
  int fpos = -1;
  for (int i = 0; i < g.nf; i++) if (!g.f[i].fin && (fpos < 0 || g.f[i].len < g.f[fpos].len)) fpos = i;
  Face f = g.f[fpos];
  int v = f.v[0];
  for (int i = 1; i < f.len; i++) if (g.h[f.v[i]] < g.h[v]) v = f.v[i];
  int pv = pos_in(&f, v);
  int lb = squander_lower_bound(&g);
  int ns = 0;
  for (int inner = 3; inner <= P + 3; inner++) {
    if (!(lb + squander_face(inner) < TARGET)) continue;    /* size test (x_kept) */
    int cnt = enum_n[inner][f.len];
    for (int e = 0; e < cnt; e++) {
      const uint8_t *is = enum_tab[inner][f.len][e];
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
      if (ns >= 65536) die("successors");
      Graph *h = &succ[ns];
      *h = g;
      subdiv_face(h, fpos, vos, inner);
      ns++;
    }
  }
  if (sp + ns >= cap) { while (sp + ns >= cap) cap *= 2; stack = realloc(stack, sizeof(Graph) * cap); if (!stack) die("memory"); }
  for (int i = ns - 1; i >= 0; i--) stack[sp++] = succ[i];  /* first child on top */
  if (sp > maxsp) maxsp = sp;
}
static void print_graph(FILE *o, const Graph *g) {          /* faces only, as in finals<p>.txt, plus the final flags */
  fputc('[', o);
  for (int i = 0; i < g->nf; i++) {
    fputs(i ? ",[" : "[", o);
    for (int k = 0; k < g->f[i].len; k++) fprintf(o, k ? ",%d" : "%d", g->f[i].v[k]);
    fprintf(o, "]%s", g->f[i].fin ? "" : "*");
  }
  fputs("]\n", o);
}
/* a graph as the ML data of proof/rn_frontier.ml: (faces, countVertices, faceListAt, heights), the typed graph of the
   kernel program (faces in list order; the per-vertex lists hold copies of the faces) */
static void print_face_ml(FILE *o, const Face *f) {
  fputs("([", o);
  for (int k = 0; k < f->len; k++) fprintf(o, k ? ";%d" : "%d", f->v[k]);
  fprintf(o, "],%s)", f->fin ? "true" : "false");
}
static void print_graph_ml(FILE *o, const Graph *g) {
  fputs("([", o);
  for (int i = 0; i < g->nf; i++) { if (i) fputc(';', o); print_face_ml(o, &g->f[i]); }
  fprintf(o, "],%d,[", g->n);
  for (int v = 0; v < g->n; v++) {
    fputs(v ? ";[" : "[", o);
    for (int k = 0; k < g->deg[v]; k++) { if (k) fputc(';', o); print_face_ml(o, &g->f[g->fl[v][k]]); }
    fputc(']', o);
  }
  fputs("],[", o);
  for (int v = 0; v < g->n; v++) fprintf(o, v ? ";%d" : "%d", g->h[v]);
  fputs("])\n", o);
}
/* rn_machine P chunks D LIMIT M [MAXCHUNKS [N A B]]   chunk table of the windowed run (see RUNS.md):
       a chunk = at most 2^D steps on the top segment; it ends early when the segment is used up (the kernel idles);
       after a chunk a segment of more than LIMIT entries is cut: its top M entries become the new top segment.
       LIMIT = 0: no cutting (one segment = the whole stack).  MAXCHUNKS = 0: to the end.
       optional  N A B  after MAXCHUNKS: the run starts from the entries A..B (0 = top) of the stack after N pops
       (a part of a frontier, for a parallel session); pops and hints then count from 0 and the header line gives
       first_hint = the number of hints consumed before this part.
       line:  C k pops hints stack topseg nsegs     (all after chunk k; topseg = entries of the chunk's result stack)
   rn_machine P slices D LIMIT M K TOTAL PREFIX   K time slices of the run in one pass (start stacks + chunk tables)
   rn_machine P stack N                   the stack after N pops as ML data (one graph per line, top first): the start
                                          stack of a session that runs a later slice of the run
   rn_machine P frontier N [dump]         the stack after N pops, top first: F i pops_in_subtree hints_in_subtree   */
int main(int argc, char **argv) {
  if (argc < 4) { fprintf(stderr, "usage: rn_machine P chunks D LIMIT M [MAXCHUNKS] | rn_machine P frontier N [dump]\n"); return 2; }
  P = atoi(argv[1]);
  for (int inner = 3; inner <= 6; inner++) for (int outer = 3; outer <= MAXLEN; outer++) build_enum(inner, outer);
  cap = 1 << 12; sp = 0;
  stack = malloc(sizeof(Graph) * cap);
  succ = malloc(sizeof(Graph) * 65536);
  seed(&stack[sp++], P);
  if (!strcmp(argv[2], "chunks")) {
    int d = atoi(argv[3]); long long ch = 1LL << d;
    int limit = argc > 4 ? atoi(argv[4]) : 0, m = argc > 5 ? atoi(argv[5]) : 0;
    long long maxchunks = argc > 6 ? atoll(argv[6]) : 0;
    if (argc > 9) {       /* start from the entries A..B (0 = top) of the stack after N pops: a run on a frontier part */
      long long n = atoll(argv[7]); int a = atoi(argv[8]), b = atoi(argv[9]);
      while (sp > 0 && pops < n) step();
      int sp0 = sp;
      if (b >= sp0) b = sp0 - 1;
      while (sp > sp0 - a) step();                      /* the entries above A are finished first */
      printf("# start stack: entries %d..%d of the %d-entry stack after %lld pops; before it: first_pops=%lld first_hint=%lld\n",
             a, b, sp0, n, pops, hints);
      int cnt = b - a + 1;
      memmove(stack, stack + (sp - cnt), sizeof(Graph) * cnt);
      sp = cnt; pops = 0; hints = 0; expanded = 0; maxsp = sp;
    }
    int *floors = malloc(sizeof(int) * (1 << 20)); int nfl = 0;
    long long k = 0, idle = 0, early = 0; int maxtop = 0, maxsegs = 1;
    printf("# p=%d d=%d limit=%d m=%d : C k pops hints stack topseg nsegs\n", P, d, limit, m);
    if (limit && sp > limit) floors[nfl++] = sp - m;
    for (;;) {
      int floor = nfl ? floors[nfl - 1] : 0;
      long long steps = 0;
      while (steps < ch && sp > floor) {
        step(); steps++;
        if (sp - floor > maxtop) maxtop = sp - floor;
      }
      k++;
      if (steps < ch) { idle += ch - steps; early++; }
      printf("C %lld %lld %lld %d %d %d\n", k, pops, hints, sp, sp - floor, nfl + 1);
      if (sp == floor) { if (nfl > 0) nfl--; else break; }
      floor = nfl ? floors[nfl - 1] : 0;
      if (limit && sp - floor > limit) { floors[nfl++] = sp - m; if (nfl + 1 > maxsegs) maxsegs = nfl + 1; }
      if (maxchunks && k >= maxchunks) break;
    }
    printf("END chunks=%lld pops=%lld hints=%lld expanded=%lld stack=%d max_stack=%d max_topseg=%d max_segs=%d early_chunks=%lld idle_steps=%lld\n",
           k, pops, hints, expanded, sp, maxsp, maxtop, maxsegs, early, idle);
  } else if (!strcmp(argv[2], "slices")) {
    /* rn_machine P slices D LIMIT M K TOTAL PREFIX : the whole run cut into K time slices of about TOTAL/K pops, in
       one pass.  Slice j starts from the whole stack at its start (one segment, cut at once if above LIMIT) and
       ends at one of its own chunk boundaries; files PREFIX_s<j>_start.txt (stack as ML data, top first) and
       PREFIX_s<j>.tab (chunk table, pops and hints counted from the slice start). */
    if (argc < 9) die("usage: rn_machine P slices D LIMIT M K TOTAL PREFIX");
    int d = atoi(argv[3]); long long ch = 1LL << d;
    int limit = atoi(argv[4]), m = atoi(argv[5]), K = atoi(argv[6]);
    long long total = atoll(argv[7]); const char *pre = argv[8];
    int *floors = malloc(sizeof(int) * (1 << 20));
    long long n0 = 0, h0 = 0;
    char name[4096];
    for (int j = 0; j < K && sp > 0; j++) {
      snprintf(name, sizeof name, "%s_s%d_start.txt", pre, j);
      FILE *o = fopen(name, "w"); if (!o) die("cannot write");
      for (int i = sp - 1; i >= 0; i--) print_graph_ml(o, &stack[i]);
      fclose(o);
      snprintf(name, sizeof name, "%s_s%d.tab", pre, j);
      FILE *t = fopen(name, "w"); if (!t) die("cannot write");
      fprintf(t, "# start stack: entries 0..%d of the %d-entry stack after %lld pops; before it: first_pops=%lld first_hint=%lld\n",
              sp - 1, sp, n0, n0, h0);
      fprintf(t, "# p=%d d=%d limit=%d m=%d : C k pops hints stack topseg nsegs\n", P, d, limit, m);
      int nfl = 0, sp0 = sp; long long k = 0;
      long long target = (j == K - 1) ? -1 : (total - n0) / (K - j);
      if (limit && sp > limit) floors[nfl++] = sp - m;
      for (;;) {
        int floor = nfl ? floors[nfl - 1] : 0;
        long long steps = 0;
        while (steps < ch && sp > floor) { step(); steps++; }
        k++;
        fprintf(t, "C %lld %lld %lld %d %d %d\n", k, pops - n0, hints - h0, sp, sp - floor, nfl + 1);
        if (sp == floor) { if (nfl > 0) nfl--; else break; }
        floor = nfl ? floors[nfl - 1] : 0;
        if (limit && sp - floor > limit) floors[nfl++] = sp - m;
        if (target >= 0 && pops - n0 >= target) break;
      }
      fprintf(t, "END chunks=%lld pops=%lld hints=%lld stack=%d\n", k, pops - n0, hints - h0, sp);
      fclose(t);
      printf("slice %d: start after %lld pops (%lld hints, stack %d), %lld chunks, %lld pops, %lld hints, end stack %d\n",
             j, n0, h0, sp0, k, pops - n0, hints - h0, sp);
      n0 = pops; h0 = hints;
    }
    printf("END pops=%lld hints=%lld max_stack=%d\n", pops, hints, maxsp);
  } else if (!strcmp(argv[2], "stack")) {      /* rn_machine P stack N : the stack after N pops as ML data, top first */
    long long n = atoll(argv[3]);
    while (sp > 0 && pops < n) step();
    fprintf(stderr, "p=%d stack after %lld pops: %d entries, %lld hints consumed\n", P, pops, sp, hints);
    for (int i = sp - 1; i >= 0; i--) print_graph_ml(stdout, &stack[i]);
  } else if (!strcmp(argv[2], "frontier")) {
    long long n = atoll(argv[3]); int dump = argc > 4;
    while (sp > 0 && pops < n) step();
    int sp0 = sp; long long p0 = pops, h0 = hints;
    printf("# p=%d frontier after %lld pops: %d entries, %lld hints consumed : F i(top first) pops hints\n", P, p0, sp0, h0);
    Graph *keep = NULL;
    if (dump) { keep = malloc(sizeof(Graph) * (sp0 + 1)); memcpy(keep, stack, sizeof(Graph) * sp0); }
    int next = sp0 - 1; long long lp = pops, lh = hints;
    while (next >= 0) {
      step();
      while (next >= 0 && sp <= next) {
        printf("F %d %lld %lld\n", sp0 - 1 - next, pops - lp, hints - lh);
        if (dump) { printf("G %d ", sp0 - 1 - next); print_graph(stdout, &keep[next]); }
        lp = pops; lh = hints; next--;
      }
    }
    printf("END pops=%lld hints=%lld rest_pops=%lld rest_hints=%lld max_stack=%d\n", pops, hints, pops - p0, hints - h0, maxsp);
  }
  return 0;
}
