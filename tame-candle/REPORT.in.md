# The tame-graph classification in Candle: what is proved and how

Written by `bin/tame_report.py` at {{now}} from the text in `REPORT.in.md`. The measured figures, the times and
the tables are filled in by that script from the run records, the reference outputs and the notes. The working
notes in time order are in `NOTES.md`.

## 1. Result

Flyspeck's final theorem is

    |- the_nonlinear_inequalities /\ import_tame_classification ==> the_kepler_conjecture

The second hypothesis says that every tame plane graph is isomorphic to one of the {{arch_total}} graphs of the
archive. Flyspeck does not prove it in HOL Light. It is proved in Isabelle/HOL (AFP entry Flyspeck-Tame, with the
enumeration executed as generated ML code) and taken over as an assumption.

This work proves the four cases of the classification in Candle, the verified HOL Light on CakeML. The enumeration
is run by the kernel itself (`Kernel.compute`), and the completeness argument is new and much shorter than the
Isabelle one. There is one case for each p = 0, 1, 2, 3: the graphs grown from a triangle, a quadrilateral, a
pentagon and a hexagon. For p >= 4 there is no tame graph, by a short lemma.

{{table_status}}

How to read the table:

- **Machine steps** are graphs taken off the worklist by the enumeration that the kernel ran (`pops` in the logs).
  **Final graphs checked** are the final graphs the enumeration reached; each was matched to an archive graph by an
  isomorphism that the kernel checked. In every finished run both numbers are exactly the numbers a separate C
  program predicted.
- **p = 0, p = 1 and p = 3 are one kernel theorem each**, without hypotheses and with the three axioms of HOL
  Light. For p = 1 and p = 3 the sessions printed

      {{p1_tame_line}}
      {{p3_tame_line}}

  (the two sessions print the quantifiers differently; `forall g` is `!g`).
- **p = 2 is proved by parts, and so was p = 3 before its one-session run ended.** The run was cut at one of its
  checkpoints and the pieces ran side by side in copies of the session. The result is a set of kernel theorems in
  separate sessions: a "link" `part_1 ==> ... ==> part_K ==> result` and one theorem per part. They give the result
  by modus ponens across sessions, which is the kind of evidence the nonlinear part has (theorems in separate
  sessions).
- **The one-session run for p = 3 ended on {{p3_result_time}}** with one kernel theorem. **The one for p = 2 still
  runs**: when this report was written it was at {{seq2_share}}% (expected end {{seq2_eta}}).
- **Time** is the one-session run for p = 0, p = 1 and p = 3 (clock time from the first start, with all stops and
  pauses). For p = 2, and for p = 3 by parts, it is the hours of the one-session run up to the cut, plus the hours
  until the last part had finished.

The two big cases were started on {{p3_start}} and both were proved by parts {{wall_all_cases_h}} hours later.
The route that gave the results of the table (p = 1, the two big runs up to their cuts, and the parts) used about
{{total_parts_route_h}} session-hours of kernel computation, one core per session.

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
- **The archive** is a list of {{arch_total}} graphs given as face lists, and `iso_fgraph` is isomorphism of face
  lists up to rotation of the faces.

The Isabelle proof (Bauer and Nipkow) enumerates with a pruned generator, `next_tame`, and proves that pruning
loses no tame graph. The AFP entry has {{afp_lines}} lines of theories. A port of its completeness argument would
need about {{afp_needed}} of them (invariants of the generation, properties of face division, of the score and of
the lower bound). The enumeration itself runs outside the Isabelle kernel as generated ML code.

An earlier attempt in this project planned to run `next_tame` inside `Kernel.compute` and to re-prove the Isabelle
completeness theory in HOL Light. It was parked: nothing of the general proof had been ported, and its reflected
enumerator stopped after {{prev_visits}} states where the Isabelle enumeration visits {{visited0}} for p = 0.

Size of the search, counted by the reference enumerator of this work (`ref/tame_enum.c`, a transcription of the AFP
definitions):

| p | states visited | final graphs visited | archive graphs | isomorphism classes of the finals |
|---|---|---|---|---|
| 0 | {{visited0}} | {{finals0}} | {{arch0}} | all {{arch0}}, none outside |
| 1 | {{visited1}} | {{finals1}} | {{arch1}} | all {{arch1}}, none outside |
| 2 | {{visited2}} | {{finals2}} | {{arch2}} | all {{arch2}}, none outside |
| 3 | {{visited3}} | {{finals3}} | {{arch3}} | all {{arch3}}, none outside |
| all | {{visited_total}} | {{finals_total}} | {{arch_total}} | |

The last column is from `ref/iso_check.py` (canonical forms of plane graphs), run on the finals of every p. It was
the first evidence that the statement is true with Flyspeck's final constants, and it produced the isomorphism
hints used later.

## 3. The proof idea: check a certificate at every node

The question at the start was whether those {{afp_needed}} lines of Isabelle proof have to be ported. They do not.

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

The theorems, all proved in Candle (`proof/mono1.ml` to `mono4.ml`, {{lines_proof}} lines of hand-written proof in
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
  p = 2 the test skips {{cert_p2_skipped}} index patterns. It is proved by a naturality lemma for the face
  subdivision under an injective renaming of vertices, plus a table for the canonical faces of 3 to 18 vertices
  that `Kernel.compute` checks in {{tab_s}} seconds (`SDF_LENGTH`, `tabprop18`).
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

1. **A typed program with generated refinement theorems.** `src/gen2.py` ({{lines_gen2}} lines) reads a small
   typed first-order language and emits, for every function, a typed HOL definition `x_f`, a `cval` definition
   `c_f` with its code equation, and the theorem `c_f (enc x) = enc (x_f x)`, proved by one uniform tactic. The
   programs are {{files_sx}} files with {{lines_sx}} lines; all refinement theorems went through without a manual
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

The first complete case was p = 0 at {{p0_thm_note}}: a `Kernel.compute` run of {{p0_typed_s}} seconds and
{{p0_typed_pops}} steps, bound to the theorem `tame_p0`. The proof side for all p was complete at
{{allp_note}}; what remained was to run p = 1, 2 and 3.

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
- On the complete p = 0 case machine 7 takes {{m7_s}} s against {{m2_s}} s for the first proved machine, a factor of
  {{m7_factor}}, and it takes {{pops0}} steps instead of {{oldpops0}}. For the other cases the step counts are
  {{pops1}}, {{pops2}} and {{pops3}} instead of {{oldpops1}}, {{oldpops2}} and {{oldpops3}}.
- In the long runs a step costs {{parts_ms_lo}} to {{parts_ms_hi}} ms, checkpoints and all overheads included. A
  graph on the stack is a term of about {{entry_nodes}} nodes.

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
- **Block-wise run function.** For p = 2 and p = 3 one machine step can push about {{step_push}} graphs, and a
  4 GB session died when a chunk returned about {{heap4_dies}} entries. A proved variant of the run function
  (`c_run7w`) works in blocks of 2^{{blk}} steps and returns early when the segment has more than {{mlim}} entries.
  The runs use sessions with an 8 GB heap ({{clone_gb}} GB resident each).
- **Stop-tolerant invariant.** A second proved invariant (`inv7s`) makes a chunk valid even when it stops because
  its hints are used up. The driver then continues with more hints and no chunk is thrown away.
- **Checkpoints.** A theorem cannot leave its session, so progress is a DMTCP checkpoint of the whole session,
  taken every {{ckpt_min}} minutes. After a stop the same command restores the last checkpoint and goes on.
- **Supervisor.** The machine is shared. A supervisor script starts a run only when enough memory is free, stops
  the session when available memory falls below a guard value, and restarts it from the last checkpoint.
- **Simulation first.** `ref/sp_sim7h.c` simulates the chunk protocol on the C enumerator. It predicted the number
  of chunks of the test runs exactly and was used to choose the parameters of the long runs before starting them.

The whole development ({{rebuild_files}} files at that time) was replayed from a cold start in one go in
{{rebuild_min}} minutes before the long runs (`runs/rebuild8.sh`, `runs/rebuild8.log`: 3 axioms at the end).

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
3. **A heavy single entry is cut again.** Its session runs one chunk of exactly {{exact_steps}} steps and is cut the
   same way, which gives a sub-link `|- E sub_1 ==> ... ==> E sub_r ==> E <the heavy part>`.
4. **The result** follows from the link, the sub-link and the part theorems by modus ponens across sessions.

Where each part starts in the hint list and in the step count is data from the C program (`ref/sp_front7b.c`). A
part session counts in the numbers of the whole run, so its end is compared with the prediction. A wrong offset
would make a chunk fail; it could not make a wrong theorem. The method was first tested on p = 0, where
{{p0_test_parts}} parts of a link and {{p0_test_subparts}} parts of a sub-link were proved.

## 8. The runs and their records

### p = 0

Proved several times with different machines. With machine 7 and the chunked driver (`runs/rn7/p0test`):

    {{p0_line}}

The classification theorem `tame_p0` for this case is in checkpoint `tproof4`.

### p = 1

One session, {{p1_chunks}} chunks, started {{p1_start_time}}, result {{p1_result_time}}: {{p1_wall_h}} hours
on the clock with {{p1_stops}} stop by the memory guard, {{p1_chunk_h}} hours as the sum of the chunk times
({{p1_ms}} ms per step).

    {{p1_line}}
    {{p1_tame_line}}

The session after both theorems is checkpoint `trun7_p1_final`; a fresh session restored from it printed them
again.

### p = 3, by parts

The one-session run started {{p3_start}}. Its checkpoint after chunk {{p3_cut_chunk}} ({{p3_cut_time}},
{{p3_cut_pops}} steps, {{p3_cut_share}}% of the run, {{p3_cut_entries}} stack entries) was cut into
{{p3_nparts}} parts:

    {{link3_line}}

{{table_parts_p3}}

The parts ran from {{p3_parts_first}} to {{p3_parts_end}}: {{p3_parts_wall_h}} hours on the clock,
{{p3_parts_sess_h}} session-hours, {{p3_parts_pops}} steps. The result is {{p3_nthm}} kernel theorems in
{{p3_nthm}} checkpoints.

### p = 2, by parts

The one-session run started {{p2_start}}. Its checkpoint after chunk {{p2_cut_chunk}} ({{p2_cut_time}},
{{p2_cut_pops}} steps, {{p2_cut_share}}% of the run, {{p2_cut_entries}} stack entries) was cut into
{{p2_link_parts}} parts. Part 9 is a single stack entry with {{heavy_pops}} steps below it; after one chunk of
{{exact_steps}} steps its session held {{sub_entries}} entries and was cut into {{p2_sub_parts}} parts.

    {{link2_line}}
    {{link2b_line}}

{{table_parts_p2}}

The {{p2_nparts}} parts ran from {{p2_parts_first}} to {{p2_parts_end}}: {{p2_parts_wall_h}} hours on the clock,
{{p2_parts_sess_h}} session-hours, {{p2_parts_pops}} steps. The result is {{p2_nthm}} kernel theorems in
{{p2_nthm}} checkpoints (link, sub-link and {{p2_nparts}} parts). The scheduler's last line was
`{{pool_line}}` at {{pool_end}}, and {{parts_restores}}.

### Checks of the parts

- **Records against each other and against the prediction** (`bin/rn7_parts_verify.py`, exit 0 for both cases; the
  report script runs it and stops otherwise). For every link: no hypotheses, 3 axioms. For every part: its session
  was restored from the link checkpoint, it started as antecedent j with the same hash of the stack piece, its
  result line says proved with no hypotheses, it ended at the predicted step and hint counts, and the parts' ranges
  follow each other without a gap up to the end of the run. Last lines:

      {{verify3}}
      {{verify2}}

- **Restore check** (`bin/rn7_parts_recheck.py`): every link checkpoint and every last part checkpoint was restored
  once more in a spare session, which printed its theorems again and re-tested that the part theorem is
  alpha-equivalent to the antecedent of the link: {{recheck_line}}.

### The one-session runs for p = 3 and p = 2

They continued from where they were and were not affected by the parts.

**p = 3 ended on {{p3_result_time}}**, {{p3_wall_h}} hours after its first start ({{p3_starts}} driver starts;
the progress table has {{p3_rows}} rows for {{p3_chunks}} chunks, because chunks after a restore are repeated, and
its chunk times add up to {{p3_chunk_h}} hours):

    {{p3_line}}
    {{p3_tame_line}}

It was closed like p = 1: the classification statement in the same session, checkpoint `trun7_p3_final`, and a
fresh session restored from it printed both theorems again (`runs/rn7/p3/final_check.out`).

State of the last rows of both runs when this report was written:

| run | last row | steps done | share | ms per step | expected end | stops by the memory guard |
|---|---|---|---|---|---|---|
| p = 3 | {{seq3_row}} | {{seq3_pops}} of {{pops3}} | {{seq3_share}}% | {{seq3_ms}} | {{seq3_eta}} | {{seq3_stops}} |
| p = 2 | {{seq2_row}} | {{seq2_pops}} of {{pops2}} | {{seq2_share}}% | {{seq2_ms}} | {{seq2_eta}} | {{seq2_stops}} |

Each stop was followed by a restart from the last checkpoint; the work since that checkpoint is repeated. The
p = 3 run was also paused on purpose for {{p3_pause_h}} hours while the parts needed the memory.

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
  {{defs_same}} of {{defs_all}} definitions are identical after removing the documented notational differences,
  {{defs_diff}} differ, and {{defs_nosrc}} (`sumn`, `flatten`) are recursion equations where Flyspeck uses a fold
  (`audit/cmpdefs.py`, output in `audit/cmpdefs.out`).
- The four per-case archives together are Flyspeck's archive: `archive_all.ml` is literally the four lists one
  after the other ({{arch_ranges}}; `audit/cmparch.py`, output in `audit/cmparch.out`).

**Not reviewed.** The work was done by an AI agent (Claude) with two helper agent sessions, in the {{work_h}} hours
between the first note and the end of the last part. The kernel checked every proof, but no second person has read
the definitions and the final statements.

## 10. What is not done

1. **One kernel theorem for p = 2.** Running; expected end in section 8. It will be closed like p = 1 and p = 3:
   the classification theorem for that p, a final checkpoint, a restore check.
2. **One theorem for all p.** `CLASSIFICATION4` (`proof/rn7_arch.ml`) turns four `covered` theorems with their own
   archives into the classification for any archive that contains the four. It has not been applied, because the
   four theorems are in different sessions. Running all cases one after the other in a single session would take
   about {{one_session_days}} days at the measured rates.
3. **Flyspeck's own constants: rehearsed, not yet done in the final session.** The results above are about copies
   of Flyspeck's definitions in a small core session (`proof/defs.ml`). On {{port_day}} the whole development was
   replayed in a spare copy of the session that holds the complete Flyspeck build (directory `port/`, notes in
   `NOTES.md`): `port/fsbridge.ml` binds the {{port_names}} definition names to theorems about Flyspeck's own
   constants (all {{port_names}} are the same terms as in the small session, compared by a printer-independent
   signature), the {{port_files}} proof files then load without error after three changes of names, and
   Flyspeck's `tame_archive_lists` is proved equal to the four archives appended ({{port_arch_s}} s). A complete
   p = 0 run there took the same {{kp0_chunks}} chunks as in the small session ({{kp0_s}} s against {{p0test_s}} s),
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
    {{verify3_cmd}}
    {{verify2_cmd}}
    python3 -I bin/rn7_parts_status.py runs/rn7/parts/jobs.txt    # state of every part

To see a theorem again, restore its checkpoint in a spare session and print it (up to {{clone_gb}} GB of memory
for a session of the big cases):

    cd /project/flyspeck-candle-nlwork
    ROOT=$PWD/root1 bin/live.sh start X trun7_p1_final
    bin/live.sh send X /project/flyspeck-candle-tame/runs/rn7/final_check.ml 300
    bin/live.sh stop X
    # parts: bin/rn7_parts_recheck.py OUTDIR CHECKPOINT... restores each one and sends runs/rn7/recheck/recheck.ml

To rebuild from nothing: `runs/rebuild8.sh` builds the base session from a cold Candle core ({{rebuild_min}}
minutes of loading). The hints come from `ref/tame_enum.c`, `ref/iso_check.py` and `ref/mkhints.py`. Each run is
one supervisor command (`NOTES.md`, section "THE p = 3 AND p = 2 RUNS ARE STARTED"). The parts are planned by
`bin/rn7_parts_plan.py` from the listing of `ref/sp_front7b.c` and run by `bin/rn7_pool.py`.

## 12. How the work went

The work started on {{start_note}} as a side track while the nonlinear fleet was running.

| when (UTC) | what |
|---|---|
| 19 Dec, morning | Reference enumerators in Python and C; the finals of all four cases match the archive exactly. A first, untyped enumeration of p = 0 inside `Kernel.compute` ({{p0_untyped_s}} s) shows the computation is feasible. |
| {{p0_thm_note}} | The certifying design and its soundness proofs; p = 0 is a theorem. |
| {{allp_note}} | Size test and coverage for all p proved; the classification is reduced to four runs. |
| 19 Dec, afternoon | Two helper agent sessions, with the owner's permission: machine 7 (`SPEED.md`) and chunked, resumable runs (`RUNS.md`). Reports at {{agents_note}}. |
| {{p1_start_time}} | Supervised p = 1 run starts. |
| {{p3_start}} | After the owner's go-ahead: p = 3 and p = 2 start in 8 GB sessions with the block-wise run function. |
| {{p1_result_time}} | p = 1 proved. |
| {{p3_parts_first}} | Parallel parts start, after the owner's question about using free memory. |
| {{p3_parts_end}} | p = 3 proved by parts. |
| {{pool_end}} | p = 2 proved by parts; all part checkpoints restore-checked afterwards. |
| {{p3_result_time}} | The one-session run for p = 3 ends: p = 3 is one kernel theorem. |

Mistakes, listed because long kernel runs are expensive to repeat:

- **The first p = 1 attempt killed its session.** All hints and the whole archive went into one input term. This is
  what led to chunks with hints per chunk.
- **Two p = 1 attempts were stopped by the memory guard before their first checkpoint.** The machine is shared and
  other users' memory use came in bursts. The supervisor with earlier checkpoints was the answer.
- **A wrong claim: "a 16 GB heap is {{heap_claim}}% slower".** It compared runs with different per-chunk costs.
  The same {{heap_chunks}} chunks run both ways showed the big heap {{heap_faster}}% faster. The claim was corrected
  in the notes before the long runs started.
- **p = 3 died in a 4 GB session** when one chunk returned thousands of graphs. The fix was the block-wise run
  function with early return and 8 GB sessions; both were tested on complete p = 0 runs first.
- **Quadratic list encoders.** The pentagon archive of {{arch2}} graphs was still being encoded after {{enc_min}}
  minutes; an encoder that halves the list does it in {{enc_s}} seconds.
- **A scheduler bug at the first launch of the parts.** The scheduler did not pass the session name, so
  {{bug_drivers}} drivers met one test session and stopped at once with an error. No result was affected; the records are kept in
  `runs/rn7/old_failed_1`.
- **Memory pressure.** The two one-session runs have been stopped by their memory guards {{seq3_stops}} times
  (p = 3) and {{seq2_stops}} times (p = 2) so far, and resumed from checkpoints each time. No part was ever stopped.

What made the long runs safe was that nothing was started blind. Every change of machine or protocol was first run
on the complete p = 0 case ({{m7_s}} seconds of computation), and the C simulation told in advance how many chunks, steps and hints
every run and every part had to show.

## 13. Files

| where | what |
|---|---|
| `NOTES.md` | working notes in time order, with every command and measurement |
| `SPEED.md`, `RUNS.md` | reports of the two helper sessions: the fast machine; chunked runs |
| `proof/` | HOL Light files. Loaded for the runs: {{files_loaded}} files, of which `defs.ml` ({{lines_defs}} lines), {{files_proof}} files of hand-written proofs ({{lines_proof}} lines), {{files_gen}} generated files ({{lines_gen}} lines), {{files_glue}} files of ML drivers ({{lines_glue}} lines), and hint and archive data |
| `src/` | `gen2.py`, the generator, and the typed programs (`*.sx`) |
| `ref/` | reference programs: `tame_enum.py` ({{lines_enum_py}} lines), `tame_enum.c` ({{lines_enum_c}} lines), and {{files_c}} C files in all ({{lines_c}} lines) for counts, certificates, machine models, chunk simulation and frontier listings; their outputs `*.out` |
| `bin/` | drivers (`rn7_run.py`, `rn7_run2.py`), supervisors, the scheduler `rn7_pool.py`, planning and checking of the parts, this report's script |
| `runs/rn7/<run>/` | records of every run: `progress.tsv` (one row per chunk), `drive.log`, `supervise.log`, `state.json`, and for links `plan.json`, `link.out` |
| `runs/rn7/recheck/` | outputs of the restore checks |
| `audit/` | comparison of the copied definitions and of the archive with the Flyspeck sources |

Not in the repository: the checkpoints and the lists of final graphs. Four large generated inputs are included
compressed: the hints for p = 2 and p = 3 (`proof/rn_hints2.ml.xz`, `proof/rn_hints3.ml.xz`) and the pentagon
archive in its two formats (`proof/rn_arch2s.ml.xz`, `runs/rebuild/rn_arch2f.ml.xz`).
