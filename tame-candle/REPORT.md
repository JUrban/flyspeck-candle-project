# The tame-graph classification in Candle: what is proved and how

Written by `bin/tame_report.py` at 2026-12-21 11:33 UTC from the text in `REPORT.in.md`. The measured figures, the times and
the tables are filled in by that script from the run records, the reference outputs and the notes. The working
notes in time order are in `NOTES.md`.

## 1. Result

Flyspeck's final theorem is

    |- the_nonlinear_inequalities /\ import_tame_classification ==> the_kepler_conjecture

The second hypothesis says that every tame plane graph is isomorphic to one of the 19,715 graphs of the
archive. Flyspeck does not prove it in HOL Light. It is proved in Isabelle/HOL (AFP entry Flyspeck-Tame, with the
enumeration executed as generated ML code) and taken over as an assumption.

This work proves the four cases of the classification in Candle, the verified HOL Light on CakeML. The enumeration
is run by the kernel itself (`Kernel.compute`), and the completeness argument is new and much shorter than the
Isabelle one. There is one case for each p = 0, 1, 2, 3: the graphs grown from a triangle, a quadrilateral, a
pentagon and a hexagon. For p >= 4 there is no tame graph, by a short lemma.

| p | seed face | archive graphs | machine steps | final graphs checked | status | kernel theorems | time |
|---|---|---|---|---|---|---|---|
| 0 | triangle | 9 | 322,945 | 501 | proved | 1 | 67.7 s |
| 1 | quadrilateral | 1,253 | 135,774,924 | 29,318 | proved | 1 | 9.0 h |
| 2 | pentagon | 16,080 | 1,349,200,701 | 302,410 | proved by parts; one-session run at 45% | 16, in 16 sessions | 8.9 h + 9.5 h |
| 3 | hexagon | 2,373 | 563,760,178 | 29,740 | proved | 1 (earlier also by parts: 6 in 6 sessions) | 34.3 h (by parts: 9.1 h + 5.8 h) |
| all | | 19,715 | 2,049,058,748 | 361,969 | | | |

How to read the table:

- **Machine steps** are graphs taken off the worklist by the enumeration that the kernel ran (`pops` in the logs).
  **Final graphs checked** are the final graphs the enumeration reached; each was matched to an archive graph by an
  isomorphism that the kernel checked. In every finished run both numbers are exactly the numbers a separate C
  program predicted.
- **p = 0, p = 1 and p = 3 are one kernel theorem each**, without hypotheses and with the three axioms of HOL
  Light. For p = 1 and p = 3 the sessions printed

      RN7TAME hyps=0 axioms=3 |- !g. g IN planeGraphsP 1 /\ tame g ==> (?y. MEM y quad_archive /\ iso_fgraph (fgraph g) y)
      RN7TAME hyps=0 axioms=3 |- forall g. g IN planeGraphsP 3 /\ tame g ==> (exists y. MEM y hex_archive /\ iso_fgraph (fgraph g) y)

  (the two sessions print the quantifiers differently; `forall g` is `!g`).
- **p = 2 is proved by parts, and so was p = 3 before its one-session run ended.** The run was cut at one of its
  checkpoints and the pieces ran side by side in copies of the session. The result is a set of kernel theorems in
  separate sessions: a "link" `part_1 ==> ... ==> part_K ==> result` and one theorem per part. They give the result
  by modus ponens across sessions, which is the kind of evidence the nonlinear part has (theorems in separate
  sessions).
- **The one-session run for p = 3 ended on 21 Dec 11:16 UTC** with one kernel theorem. **The one for p = 2 still
  runs**: when this report was written it was at 45% (expected end 23 Dec 02:25 UTC).
- **Time** is the one-session run for p = 0, p = 1 and p = 3 (clock time from the first start, with all stops and
  pauses). For p = 2, and for p = 3 by parts, it is the hours of the one-session run up to the cut, plus the hours
  until the last part had finished.

The two big cases were started on 20 Dec 00:57 UTC and both were proved by parts 20.2 hours later.
The route that gave the results of the table (p = 1, the two big runs up to their cuts, and the parts) used about
106 session-hours of kernel computation, one core per session.

Three things are not done (section 10): the four results are not yet one theorem in one session; the results are
about copies of Flyspeck's definitions in a small session (the replay on Flyspeck's own constants, in a session that
holds the whole Flyspeck build, has been rehearsed and is being prepared for the final session); and nobody except
the author of this report has read the statements.

## 2. The statement and what existed before

Flyspeck (`tame_defs.hl`, `tame_defs2.hl`, `import_tame_classification.hl`) defines the objects as follows.

- **Plane graphs come from a generator.** `next_plane p g` lists the graphs obtained from `g` by cutting a new
  final face of 3 to p + 3 vertices out of the minimal nonfinal face, at its minimal vertex. `planeGraphsP p` is
  the set of final graphs reachable from `Seed p` (a polygon with p + 3 vertices) by `next_plane p`, and
  `PlaneGraphs` is the union over all p.
- **`tame g`** asks for faces of 3 to 6 vertices, 13 to 15 vertices in all, degrees from 3 to 6 or 7, a condition on
  the type of some vertices of degree 6, and a weight assignment on the faces that is admissible and has a total
  below a target (`squanderTarget`).
- **The archive** is a list of 19,715 graphs given as face lists, and `iso_fgraph` is isomorphism of face
  lists up to rotation of the faces.

The Isabelle proof (Bauer and Nipkow) enumerates with a pruned generator, `next_tame`, and proves that pruning
loses no tame graph. The AFP entry has 15,298 lines of theories. A port of its completeness argument would
need about 13,000 of them (invariants of the generation, properties of face division, of the score and of
the lower bound). The enumeration itself runs outside the Isabelle kernel as generated ML code.

An earlier attempt in this project planned to run `next_tame` inside `Kernel.compute` and to re-prove the Isabelle
completeness theory in HOL Light. It was parked: nothing of the general proof had been ported, and its reflected
enumerator stopped after 239 states where the Isabelle enumeration visits 312,763 for p = 0.

Size of the search, counted by the reference enumerator of this work (`ref/tame_enum.c`, a transcription of the AFP
definitions):

| p | states visited | final graphs visited | archive graphs | isomorphism classes of the finals |
|---|---|---|---|---|
| 0 | 312,763 | 501 | 9 | all 9, none outside |
| 1 | 134,699,467 | 29,318 | 1,253 | all 1,253, none outside |
| 2 | 1,401,467,106 | 302,410 | 16,080 | all 16,080, none outside |
| 3 | 585,521,903 | 29,740 | 2,373 | all 2,373, none outside |
| all | 2,122,001,239 | 361,969 | 19,715 | |

The last column is from `ref/iso_check.py` (canonical forms of plane graphs), run on the finals of every p. It was
the first evidence that the statement is true with Flyspeck's final constants, and it produced the isomorphism
hints used later.

## 3. The proof idea: check a certificate at every node

The question at the start was whether those 13,000 lines of Isabelle proof have to be ported. They do not.

Flyspeck defines `PlaneGraphs` by the canonical generator `next_plane` itself. So completeness of a pruned
enumeration is the statement "a pruned graph has no final tame descendant under `next_plane`". Every pruning test
can be justified by facts that are monotone along `next_plane` steps for purely syntactic reasons, with no
invariant of the graph:

- the final faces of a graph only gain elements (a split replaces a nonfinal face by nonfinal faces, and making a
  face final inserts one final face);
- the face list at a vertex whose faces are all final never changes again;
- the number of vertices, the length of every per-vertex face list and its final part only grow.

Facts about one node that the Isabelle proof derives from invariants (for example, that the faces at separated
vertices are different faces of the graph) are instead **checked on that node by the computation**. The node comes
with a certificate (a set of vertices) and the kernel computation checks that the certificate is valid before it
uses the lower bound that the certificate gives.

The theorems, all proved in Candle (`proof/mono1.ml` to `mono4.ml`, 3,757 lines of hand-written proof in
the whole development):

    covered G p g <=> !h. RTC (\x y. MEM y (next_plane p x)) g h /\ finalGraph h /\ tame h ==> G h

    PRUNE_THM       a graph with a tame descendant has at most 15 vertices, degrees within the bound, the right
                    type at final exceptional vertices of degree 6, and lbv g vs < squanderTarget for every valid
                    certificate vs
    COV_FINAL       |- finalGraph g /\ (tame g ==> G g) ==> covered G p g
    COV_STEP        |- ~finalGraph g /\ (!g'. MEM g' (next_plane p g) ==> covered G p g') ==> covered G p g
    COV_PRUNE       |- (one of the four pruning conditions holds) ==> covered G p g
    POLY_SKIP       a child whose new face would already push the bound to the target is covered
    MAIN_REDUCTION  |- (!p. p <= 3 ==> covered G p (Seed p)) ==> (!g. g IN PlaneGraphs /\ tame g ==> G g)

`MAIN_REDUCTION` includes the case p >= 4: the seed's final face has 7 or more vertices and stays in every
descendant, so no descendant is tame.

Two more ingredients complete the argument.

- **The size test.** The enumeration skips a polygon size when the bound plus the weight of a face of that size
  reaches the target. That needs "the new final face has exactly i vertices" without run-time work, because for
  p = 2 the test skips 28.4e9 index patterns. It is proved by a naturality lemma for the face
  subdivision under an injective renaming of vertices, plus a table for the canonical faces of 3 to 18 vertices
  that `Kernel.compute` checks in 14 seconds (`SDF_LENGTH`, `tabprop18`).
- **Final graphs.** A final graph is matched to the archive by a hint: an archive index and a vertex map. The
  kernel computation checks the map (`ISOTEST_SOUND |- x_isotest f1 f2 ph ==> iso_fgraph f1 f2`). Hints are
  untrusted data made by the C enumerator and `ref/iso_check.py`. A wrong hint makes a run stop; it cannot make a
  wrong theorem.

With `G h := ?y. MEM y arch /\ iso_fgraph (fgraph h) y` (written `garch arch`) the reduction reads

    CLASSIFICATION |- (!p. p <= 3 ==> covered (garch arch) p (Seed p))
                      ==> !g. g IN PlaneGraphs /\ tame g ==> ?y. MEM y arch /\ iso_fgraph (fgraph g) y

So the classification is reduced to four computations, one per p, each of which must end with
`covered (garch arch) p (Seed p)`.

## 4. From the rules to a computation the kernel runs

`Kernel.compute` evaluates terms of a small first-order language over the type `cval` (numbers and pairs) with
user-defined functions. The enumeration has to be written in that language and connected to Flyspeck's definitions.
This was done in three layers.

1. **A typed program with generated refinement theorems.** `src/gen2.py` (406 lines) reads a small
   typed first-order language and emits, for every function, a typed HOL definition `x_f`, a `cval` definition
   `c_f` with its code equation, and the theorem `c_f (enc x) = enc (x_f x)`, proved by one uniform tactic. The
   programs are 9 files with 802 lines; all refinement theorems went through without a manual
   proof.
2. **Hand proofs that the typed functions are Flyspeck's functions** (`proof/layb*.ml`): `splitFace`,
   `subdivFace`, `generatePolygon`, the enumeration of index patterns, the minimal face and vertex, and finally
   that the children computed for a graph are `next_plane p g`. Where Flyspeck's functions use `EL` or `HD`, the
   program checks at run time that they are meaningful on this node (`x_shapeok`).
3. **A worklist machine with an invariant.** The machine state is a stack of graphs, the remaining hints, an `ok`
   flag and a step counter. One step takes the top graph. If it is final, the step consumes a hint and checks the
   isomorphism. If a pruning test applies, the step drops the graph. Otherwise it pushes the children. The
   invariant says that coverage of the new stack implies coverage of the old one, so a run that empties the stack
   proves coverage of the start graph:

       COVER_FROM_RUN2 |- p <= 3 /\ x_run2 fuel ([g0],hs,T,0) (upt 3 (SUC (maxGon p))) arch = ([],hs',T,c)
                          ==> covered (garch arch) p g0

   A run cut at any moment gives the same with the hypothesis that the remaining stack is covered
   (`COVER_PARTIAL`). That second form is what makes checkpointed and parallel runs possible.

The first complete case was p = 0 at 19 Dec 12:10 UTC: a `Kernel.compute` run of 238 seconds and
488,424 steps, bound to the theorem `tame_p0`. The proof side for all p was complete at
19 Dec 12:29 UTC; what remained was to run p = 1, 2 and 3.

## 5. A faster machine

At the speed of the first machine the three remaining cases would have cost several hundred CPU-hours. A helper
agent session worked only on speed and produced machine 7 (`src/sp_tame7.sx`, `proof/sp_layb14.ml` to
`sp_layb18.ml`; details in `SPEED.md`).

- Every change is justified by a theorem about the typed program: one face split per split, children with more than
  15 vertices never generated, the degree tests made on the changed vertices when a child is generated, the
  certificate and the bound computed once, the certificate computed only where it decides something.
- Some data travels with each graph as **advice**: a table for the search of the certificate and a running sum of
  face weights. Nothing is proved about the advice and nothing needs to be. The certificate check is sound for any
  vertex set, so wrong advice could only make a run stop or work more.
- On the complete p = 0 case machine 7 takes 67.7 s against 371.4 s for the first proved machine, a factor of
  5.5, and it takes 322,945 steps instead of 488,424. For the other cases the step counts are
  135,774,924, 1,349,200,701 and 563,760,178 instead of 238,745,781, 2,612,584,165 and 1,061,388,896.
- In the long runs a step costs 0.16 to 0.20 ms, checkpoints and all overheads included. A
  graph on the stack is a term of about 5,400 nodes.

A C program (`ref/sp_enum7.c`) models machine 7 and checks the unproved advice claims at every node of all four
trees: no mismatch. The same family of C programs predicts, for every run, how many steps and hints it must have
used at any point.

## 6. Running hundreds of millions of steps

One `Kernel.compute` call cannot run a whole case, and a session can die. The runs are therefore made of chunks
(`proof/rn7_driver.ml`, `bin/rn7_run.py`; the design is from a second helper agent session, `RUNS.md`).

- **A chunk** is one `Kernel.compute` call on the top segment of the stack with a batch of hints. The chunk theorem
  says that coverage of the returned segment implies coverage of the given one. The session keeps the stack as a
  list of frames (segment, well-formedness theorem, "up" theorem), so every kernel inference touches only the top
  segment and there are no growing hypotheses.
- **Block-wise run function.** For p = 2 and p = 3 one machine step can push about 2,000 graphs, and a
  4 GB session died when a chunk returned about 6,000 entries. A proved variant of the run function
  (`c_run7w`) works in blocks of 2^7 steps and returns early when the segment has more than 2,048 entries.
  The runs use sessions with an 8 GB heap (9.2 GB resident each).
- **Stop-tolerant invariant.** A second proved invariant (`inv7s`) makes a chunk valid even when it stops because
  its hints are used up. The driver then continues with more hints and no chunk is thrown away.
- **Checkpoints.** A theorem cannot leave its session, so progress is a DMTCP checkpoint of the whole session,
  taken every 45 minutes. After a stop the same command restores the last checkpoint and goes on.
- **Supervisor.** The machine is shared. A supervisor script starts a run only when enough memory is free, stops
  the session when available memory falls below a guard value, and restarts it from the last checkpoint.
- **Simulation first.** `ref/sp_sim7h.c` simulates the chunk protocol on the C enumerator. It predicted the number
  of chunks of the test runs exactly and was used to choose the parameters of the long runs before starting them.

The whole development (54 files at that time) was replayed from a cold start in one go in
4.5 minutes before the long runs (`runs/rebuild8.sh`, `runs/rebuild8.log`: 3 axioms at the end).

## 7. Parallel parts

The project owner asked whether p = 2 could be parallelised more when memory allowed. It can, without any new
lemma (`proof/rn7_slice.ml`). The machine works its stack from the top and never looks below the entry it works on,
so consecutive stack entries can be run on their own.

1. **Link.** A copy of a checkpoint of the run cuts the stack into K consecutive parts and proves, with
   `E s` for "every graph of the stack piece `s` is covered",

       |- E part_1 ==> E part_2 ==> ... ==> E part_K ==> covered (garch ARCH) p (Seed p)

   This session is checkpointed: the link checkpoint.
2. **Parts.** Each part runs in its own copy of the link checkpoint, with the same driver, run function and chunk
   rule as the one-session run. A finished part leaves `|- E part_j`. The session then checks that this statement
   is alpha-equivalent to antecedent j of the link it holds, and prints `RN7PART ... proved=1 hyps=0 axioms=3`.
3. **A heavy single entry is cut again.** Its session runs one chunk of exactly 16,384 steps and is cut the
   same way, which gives a sub-link `|- E sub_1 ==> ... ==> E sub_r ==> E <the heavy part>`.
4. **The result** follows from the link, the sub-link and the part theorems by modus ponens across sessions.

Where each part starts in the hint list and in the step count is data from the C program (`ref/sp_front7b.c`). A
part session counts in the numbers of the whole run, so its end is compared with the prediction. A wrong offset
would make a chunk fail; it could not make a wrong theorem. The method was first tested on p = 0, where
6 of 6 parts of a link and 6 of 6 parts of a sub-link were proved.

## 8. The runs and their records

### p = 0

Proved several times with different machines. With machine 7 and the chunked driver (`runs/rn7/p0test`):

    RN7RESULT hyps=0 axioms=3 hpos=501 pops=322945 |- covered (garch tri_archive) 0 (Seed 0)

The classification theorem `tame_p0` for this case is in checkpoint `tproof4`.

### p = 1

One session, 518 chunks, started 19 Dec 17:28 UTC, result 20 Dec 02:29 UTC: 9.0 hours
on the clock with 1 stop by the memory guard, 8.4 hours as the sum of the chunk times
(0.22 ms per step).

    RN7RESULT hyps=0 axioms=3 hpos=29318 pops=135774924 |- covered (garch quad_archive) 1 (Seed 1)
    RN7TAME hyps=0 axioms=3 |- !g. g IN planeGraphsP 1 /\ tame g ==> (?y. MEM y quad_archive /\ iso_fgraph (fgraph g) y)

The session after both theorems is checkpoint `trun7_p1_final`; a fresh session restored from it printed them
again.

### p = 3, by parts

The one-session run started 20 Dec 00:57 UTC. Its checkpoint after chunk 331 (20 Dec 10:05 UTC,
183,335,332 steps, 33% of the run, 489 stack entries) was cut into
5 parts:

    RN7LINK parts=5 entries=489 hyps=0 axioms=3 pops=183335332 hpos=17630 from=seed goal=covered (garch hex_archive) 3 (Seed 3)

| part | stack entries | steps | hints | step counter of the whole run | ran (UTC, 20 Dec) | hours | ms per step | last checkpoint (holds the theorem) |
|---|---|---|---|---|---|---|---|---|
| p3a1 | 131 | 371,633 | 67 | 183,335,332 to 183,706,965 | 11:13 to 11:15 | 0.03 | 0.328 | `trun7_p3a1_1` |
| p3a2 | 41 | 120,001,270 | 8,763 | 183,706,965 to 303,708,235 | 11:07 to 16:54 | 5.79 | 0.174 | `trun7_p3a2_127` |
| p3a3 | 197 | 112,755,012 | 1,127 | 303,708,235 to 416,463,247 | 11:09 to 16:31 | 5.38 | 0.172 | `trun7_p3a3_107` |
| p3a4 | 5 | 106,590,973 | 1,929 | 416,463,247 to 523,054,220 | 11:10 to 15:55 | 4.75 | 0.161 | `trun7_p3a4_64` |
| p3a5 | 115 | 40,705,958 | 224 | 523,054,220 to 563,760,178 | 11:12 to 13:05 | 1.88 | 0.167 | `trun7_p3a5_14` |

The parts ran from 20 Dec 11:07 UTC to 20 Dec 16:54 UTC: 5.8 hours on the clock,
17.8 session-hours, 380,424,846 steps. The result is 6 kernel theorems in
6 checkpoints.

### p = 2, by parts

The one-session run started 20 Dec 01:01 UTC. Its checkpoint after chunk 109 (20 Dec 09:56 UTC,
159,725,405 steps, 12% of the run, 973 stack entries) was cut into
11 parts. Part 9 is a single stack entry with 237,853,740 steps below it; after one chunk of
16,384 steps its session held 1,009 entries and was cut into 4 parts.

    RN7LINK parts=11 entries=973 hyps=0 axioms=3 pops=159725405 hpos=76179 from=seed goal=covered (garch pent_archive) 2 (Seed 2)
    RN7LINK parts=4 entries=1009 hyps=0 axioms=3 pops=943240649 hpos=265987 from=p2a9 goal=E <part p2a9>

| part | stack entries | steps | hints | step counter of the whole run | ran (UTC, 20 Dec) | hours | ms per step | last checkpoint (holds the theorem) |
|---|---|---|---|---|---|---|---|---|
| p2a1 | 816 | 36,450,735 | 5,376 | 159,725,405 to 196,176,140 | 18:22 to 20:17 | 1.91 | 0.189 | `trun7_p2a1_19` |
| p2a2 | 1 | 126,455,175 | 64,164 | 196,176,140 to 322,631,315 | 11:40 to 18:39 | 6.97 | 0.199 | `trun7_p2a2_37` |
| p2a3 | 41 | 126,493,104 | 23,361 | 322,631,315 to 449,124,419 | 11:39 to 18:18 | 6.66 | 0.190 | `trun7_p2a3_75` |
| p2a4 | 34 | 117,323,806 | 47,901 | 449,124,419 to 566,448,225 | 11:42 to 18:00 | 6.30 | 0.193 | `trun7_p2a4_33` |
| p2a5 | 5 | 126,818,377 | 14,864 | 566,448,225 to 693,266,602 | 11:37 to 18:11 | 6.56 | 0.186 | `trun7_p2a5_86` |
| p2a6 | 43 | 112,233,627 | 34,142 | 693,266,602 to 805,500,229 | 11:48 to 17:40 | 5.87 | 0.188 | `trun7_p2a6_41` |
| p2a7 | 2 | 71,362,448 | 0 | 805,500,229 to 876,862,677 | 16:35 to 20:14 | 3.65 | 0.184 | `trun7_p2a7_18` |
| p2a8 | 1 | 66,361,588 | 0 | 876,862,677 to 943,224,265 | 16:58 to 20:22 | 3.39 | 0.184 | `trun7_p2a8_16` |
| p2a9 | 1 | 237,853,740 | 22,539 | 943,224,265 to 1,181,078,005 | cut again after one chunk of 16,384 steps: parts p2b1 to p2b4 below | | | |
| p2a10 | 9 | 77,598,568 | 0 | 1,181,078,005 to 1,258,676,573 | 15:59 to 19:43 | 3.73 | 0.173 | `trun7_p2a10_20` |
| p2a11 | 20 | 90,524,128 | 13,884 | 1,258,676,573 to 1,349,200,701 | 13:12 to 17:57 | 4.76 | 0.189 | `trun7_p2a11_39` |
| p2b1 | 828 | 52,285,538 | 6,046 | 943,240,649 to 995,526,187 | 18:20 to 21:08 | 2.79 | 0.192 | `trun7_p2b1_44` |
| p2b2 | 11 | 60,775,023 | 7,483 | 995,526,187 to 1,056,301,210 | 18:01 to 21:06 | 3.08 | 0.182 | `trun7_p2b2_29` |
| p2b3 | 95 | 64,592,705 | 7,110 | 1,056,301,210 to 1,120,893,915 | 17:44 to 20:53 | 3.14 | 0.175 | `trun7_p2b3_19` |
| p2b4 | 75 | 60,184,090 | 1,900 | 1,120,893,915 to 1,181,078,005 | 18:04 to 20:56 | 2.87 | 0.171 | `trun7_p2b4_31` |

The 14 parts ran from 20 Dec 11:37 UTC to 20 Dec 21:08 UTC: 9.5 hours on the clock,
61.7 session-hours, 1,189,475,296 steps. The result is 16 kernel theorems in
16 checkpoints (link, sub-link and 14 parts). The scheduler's last line was
`pool end: finished 19, failed 0` at 20 Dec 21:10 UTC, and no part session was ever stopped and restored.

### Checks of the parts

- **Records against each other and against the prediction** (`bin/rn7_parts_verify.py`, exit 0 for both cases; the
  report script runs it and stops otherwise). For every link: no hypotheses, 3 axioms. For every part: its session
  was restored from the link checkpoint, it started as antecedent j with the same hash of the stack piece, its
  result line says proved with no hypotheses, it ended at the predicted step and hint counts, and the parts' ranges
  follow each other without a gap up to the end of the run. Last lines:

      ALL CHECKS HOLD: p = 3 is proved by the link and its parts (theorems in separate sessions)
      ALL CHECKS HOLD: p = 2 is proved by the link and its parts (theorems in separate sessions)

- **Restore check** (`bin/rn7_parts_recheck.py`): every link checkpoint and every last part checkpoint was restored
  once more in a spare session, which printed its theorems again and re-tested that the part theorem is
  alpha-equivalent to the antecedent of the link: 3 link checkpoints and 19 part checkpoints restored and checked; 0 not ok.

### The one-session runs for p = 3 and p = 2

They continued from where they were and were not affected by the parts.

**p = 3 ended on 21 Dec 11:16 UTC**, 34.3 hours after its first start (5 driver starts;
the progress table has 677 rows for 650 chunks, because chunks after a restore are repeated, and
its chunk times add up to 26.1 hours):

    RN7RESULT hyps=0 axioms=3 hpos=29740 pops=563760178 |- covered (garch hex_archive) 3 (Seed 3)
    RN7TAME hyps=0 axioms=3 |- forall g. g IN planeGraphsP 3 /\ tame g ==> (exists y. MEM y hex_archive /\ iso_fgraph (fgraph g) y)

It was closed like p = 1: the classification statement in the same session, checkpoint `trun7_p3_final`, and a
fresh session restored from it printed both theorems again (`runs/rn7/p3/final_check.out`).

State of the last rows of both runs when this report was written:

| run | last row | steps done | share | ms per step | expected end | stops by the memory guard |
|---|---|---|---|---|---|---|
| p = 3 | 21 Dec 11:16 UTC | 563,760,178 of 563,760,178 | 100% | 0.156 | finished | 3 |
| p = 2 | 21 Dec 11:24 UTC | 603,491,775 of 1,349,200,701 | 45% | 0.188 | 23 Dec 02:25 UTC | 4 |

Each stop was followed by a restart from the last checkpoint; the work since that checkpoint is repeated. The
p = 3 run was also paused on purpose for 6.6 hours while the parts needed the memory.

## 9. What the result rests on

**Checked by the Candle kernel.** Every theorem named in this report has no hypotheses and was derived in a session
whose list of axioms has length 3 (infinity, choice, eta); the scripts print that number after every file and with
every result line. The enumeration steps are `Kernel.compute` inferences, which are part of Candle's kernel.

**Not trusted.** The C and Python reference programs, the hints, the advice inside machine 7, the drivers, the
supervisors and the scheduler. Their errors can make a run fail or stop. They cannot produce a theorem.

**Trusted beyond the kernel.**

- A session restored from a DMTCP checkpoint is taken to be the session that was checkpointed.
- For p = 2 and p = 3 by parts, the last modus ponens steps are made outside any kernel. They rest on the
  in-session check of each part against the link, on the fact that every part session is a copy of the link
  session, and on the record checks of section 8.
- The four per-case results live in four (or more) sessions and have not been combined by a kernel.
- The definitions are copies (section 10). A script compares them with the Flyspeck sources:
  92 of 94 definitions are identical after removing the documented notational differences,
  0 differ, and 2 (`sumn`, `flatten`) are recursion equations where Flyspeck uses a fold
  (`audit/cmpdefs.py`, output in `audit/cmpdefs.out`).
- The four per-case archives together are Flyspeck's archive: `archive_all.ml` is literally the four lists one
  after the other (Tri 0-8, Quad 9-1261, Pent 1262-17341, Hex 17342-19714; `audit/cmparch.py`, output in `audit/cmparch.out`).

**Not reviewed.** The work was done by an AI agent (Claude) with two helper agent sessions, in the 37 hours
between the first note and the end of the last part. The kernel checked every proof, but no second person has read
the definitions and the final statements.

## 10. What is not done

1. **One kernel theorem for p = 2.** Running; expected end in section 8. It will be closed like p = 1 and p = 3:
   the classification theorem for that p, a final checkpoint, a restore check.
2. **One theorem for all p.** `CLASSIFICATION4` (`proof/rn7_arch.ml`) turns four `covered` theorems with their own
   archives into the classification for any archive that contains the four. It has not been applied, because the
   four theorems are in different sessions. Running all cases one after the other in a single session would take
   about 4.3 days at the measured rates.
3. **Flyspeck's own constants: rehearsed, not yet done in the final session.** The results above are about copies
   of Flyspeck's definitions in a small core session (`proof/defs.ml`). On 21 Dec 10:53 UTC the whole development was
   replayed in a spare copy of the session that holds the complete Flyspeck build (directory `port/`, notes in
   `NOTES.md`): `port/fsbridge.ml` binds the 87 definition names to theorems about Flyspeck's own
   constants (all 87 are the same terms as in the small session, compared by a printer-independent
   signature), the 60 proof files then load without error after three changes of names, and
   Flyspeck's `tame_archive_lists` is proved equal to the four archives appended (12 s). A complete
   p = 0 run there took the same 20 chunks as in the small session (118.0 s against 116.0 s),
   and short starts of p = 1, 3, 2 in the same session repeated the first chunks of the original runs. With p = 0
   proved there, the kernel of that session derived

       the_nonlinear_inequalities, covered (garch quad_archive) 1 (Seed 1), covered (garch pent_archive) 2 (Seed 2),
       covered (garch hex_archive) 3 (Seed 3) |- the_kepler_conjecture

   What is left is to repeat the runs for p = 1, 3, 2 in the session that will also hold the nonlinear theorem (a
   theorem cannot be moved between sessions). That session is being prepared; its notes are in the nonlinear
   work's directory, `onesess/NOTES.md`.
4. **`ITER` and `RTC`** are taken from the HOL Light library in Flyspeck and defined in `proof/defs.ml` here. The
   audit script does not compare them.
5. **Checkpoints are not in the repository.** They are large DMTCP images on the machine where the runs were made.
   The repository has the sources, the logs and the records, and the commands to rebuild everything.

## 11. How to check and how to rebuild

On the machine of the runs, from `/project/flyspeck-candle-tame`:

    python3 -I bin/tame_report.py                      # this report again, from the records
    python3 -I bin/rn7_parts_verify.py 3 563760178 29740 runs/rn7/p3L trun7_p3L_link p3a1 p3a2 p3a3 p3a4 p3a5
    python3 -I bin/rn7_parts_verify.py 2 1349200701 302410 runs/rn7/p2L trun7_p2L_link p2a1 p2a2 p2a3 p2a4 p2a5 p2a6 p2a7 p2a8 p2a9@p2a9L@trun7_p2a9_link@p2b1,p2b2,p2b3,p2b4 p2a10 p2a11
    python3 -I bin/rn7_parts_status.py runs/rn7/parts/jobs.txt    # state of every part

To see a theorem again, restore its checkpoint in a spare session and print it (up to 9.2 GB of memory
for a session of the big cases):

    cd /project/flyspeck-candle-nlwork
    ROOT=$PWD/root1 bin/live.sh start X trun7_p1_final
    bin/live.sh send X /project/flyspeck-candle-tame/runs/rn7/final_check.ml 300
    bin/live.sh stop X
    # parts: bin/rn7_parts_recheck.py OUTDIR CHECKPOINT... restores each one and sends runs/rn7/recheck/recheck.ml

To rebuild from nothing: `runs/rebuild8.sh` builds the base session from a cold Candle core (4.5
minutes of loading). The hints come from `ref/tame_enum.c`, `ref/iso_check.py` and `ref/mkhints.py`. Each run is
one supervisor command (`NOTES.md`, section "THE p = 3 AND p = 2 RUNS ARE STARTED"). The parts are planned by
`bin/rn7_parts_plan.py` from the listing of `ref/sp_front7b.c` and run by `bin/rn7_pool.py`.

## 12. How the work went

The work started on 19 Dec 07:53 UTC as a side track while the nonlinear fleet was running.

| when (UTC) | what |
|---|---|
| 19 Dec, morning | Reference enumerators in Python and C; the finals of all four cases match the archive exactly. A first, untyped enumeration of p = 0 inside `Kernel.compute` (129 s) shows the computation is feasible. |
| 19 Dec 12:10 UTC | The certifying design and its soundness proofs; p = 0 is a theorem. |
| 19 Dec 12:29 UTC | Size test and coverage for all p proved; the classification is reduced to four runs. |
| 19 Dec, afternoon | Two helper agent sessions, with the owner's permission: machine 7 (`SPEED.md`) and chunked, resumable runs (`RUNS.md`). Reports at 19 Dec 16:33 UTC. |
| 19 Dec 17:28 UTC | Supervised p = 1 run starts. |
| 20 Dec 00:57 UTC | After the owner's go-ahead: p = 3 and p = 2 start in 8 GB sessions with the block-wise run function. |
| 20 Dec 02:29 UTC | p = 1 proved. |
| 20 Dec 11:07 UTC | Parallel parts start, after the owner's question about using free memory. |
| 20 Dec 16:54 UTC | p = 3 proved by parts. |
| 20 Dec 21:10 UTC | p = 2 proved by parts; all part checkpoints restore-checked afterwards. |
| 21 Dec 11:16 UTC | The one-session run for p = 3 ends: p = 3 is one kernel theorem. |

Mistakes, listed because long kernel runs are expensive to repeat:

- **The first p = 1 attempt killed its session.** All hints and the whole archive went into one input term. This is
  what led to chunks with hints per chunk.
- **Two p = 1 attempts were stopped by the memory guard before their first checkpoint.** The machine is shared and
  other users' memory use came in bursts. The supervisor with earlier checkpoints was the answer.
- **A wrong claim: "a 16 GB heap is 45% slower".** It compared runs with different per-chunk costs.
  The same 14 chunks run both ways showed the big heap 9% faster. The claim was corrected
  in the notes before the long runs started.
- **p = 3 died in a 4 GB session** when one chunk returned thousands of graphs. The fix was the block-wise run
  function with early return and 8 GB sessions; both were tested on complete p = 0 runs first.
- **Quadratic list encoders.** The pentagon archive of 16,080 graphs was still being encoded after 50
  minutes; an encoder that halves the list does it in 21 seconds.
- **A scheduler bug at the first launch of the parts.** The scheduler did not pass the session name, so
  five drivers met one test session and stopped at once with an error. No result was affected; the records are kept in
  `runs/rn7/old_failed_1`.
- **Memory pressure.** The two one-session runs have been stopped by their memory guards 3 times
  (p = 3) and 4 times (p = 2) so far, and resumed from checkpoints each time. No part was ever stopped.

What made the long runs safe was that nothing was started blind. Every change of machine or protocol was first run
on the complete p = 0 case (67.7 seconds of computation), and the C simulation told in advance how many chunks, steps and hints
every run and every part had to show.

## 13. Files

| where | what |
|---|---|
| `NOTES.md` | working notes in time order, with every command and measurement |
| `SPEED.md`, `RUNS.md` | reports of the two helper sessions: the fast machine; chunked runs |
| `proof/` | HOL Light files. Loaded for the runs: 62 files, of which `defs.ml` (384 lines), 32 files of hand-written proofs (3,757 lines), 9 generated files (3,260 lines), 17 files of ML drivers (1,544 lines), and hint and archive data |
| `src/` | `gen2.py`, the generator, and the typed programs (`*.sx`) |
| `ref/` | reference programs: `tame_enum.py` (353 lines), `tame_enum.c` (325 lines), and 13 C files in all (5,864 lines) for counts, certificates, machine models, chunk simulation and frontier listings; their outputs `*.out` |
| `bin/` | drivers (`rn7_run.py`, `rn7_run2.py`), supervisors, the scheduler `rn7_pool.py`, planning and checking of the parts, this report's script |
| `runs/rn7/<run>/` | records of every run: `progress.tsv` (one row per chunk), `drive.log`, `supervise.log`, `state.json`, and for links `plan.json`, `link.out` |
| `runs/rn7/recheck/` | outputs of the restore checks |
| `audit/` | comparison of the copied definitions and of the archive with the Flyspeck sources |

Not in the repository: the checkpoints and the lists of final graphs. Four large generated inputs are included
compressed: the hints for p = 2 and p = 3 (`proof/rn_hints2.ml.xz`, `proof/rn_hints3.ml.xz`) and the pentagon
archive in its two formats (`proof/rn_arch2s.ml.xz`, `runs/rebuild/rn_arch2f.ml.xz`).
