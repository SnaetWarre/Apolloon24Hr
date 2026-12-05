# Findings

Bugs in the Rust cluster code that the Bend model turned up. Each one has a
Bend file that the checker accepts, so anyone can re-run the proof.

## 1. A laptop that stopped leading can still add an entry to its log

Status: open. Found on 2026-12-05 against commit `db2cb9b`.

Proof: [bugs/maintenance_race.bend](bugs/maintenance_race.bend).

### What goes wrong

`maintain()` asks `is_leader()` and then, if the answer was yes, writes to the
log. The raft lock is released as soon as `is_leader()` returns. If a heartbeat
from a new leader arrives in between, the laptop is a follower in the new term
by the time it writes. The write still goes through. `log::seal` gives the new
entry the term on disk, which is now the new leader's term, and the next free
seq.

The log now holds an entry with the new leader's term that the new leader
never made. Raft assumes that two entries with the same seq and the same term
are the same entry, and that assumption is now false. In the trace below this
ends with a lap that the cluster had confirmed disappearing from every laptop.

### Where in the code

| What | Where |
|---|---|
| The role check, with the lock released when it returns | `native/src/cluster/maintenance.rs:65`, `native/src/cluster/raft.rs:178` |
| Write 1: `refresh_addresses()` calls `add_member()` | `native/src/cluster/maintenance.rs:92`, `:99`, `:118` |
| `add_member()` writes with no role check | `native/src/cluster/membership.rs:53`, `:58` |
| Write 2: `log_reachability()` checks only `leader_alive()`, which is also true on a follower that just heard its leader | `native/src/cluster/maintenance.rs:132`, `:133`, `:189` |
| `log::record` keeps the write at once (`keep = true`) | `native/src/cluster/log.rs:340` |
| `log::seal` takes `seq = head + 1` and `epoch = term(db)` | `native/src/cluster/log.rs:247` to `:251` |

The normal write path does not have this bug. `confirm` takes the raft lock and
refuses when the laptop is no longer leader or the term changed
(`native/src/cluster/raft_replication.rs:229` to `:236`). `confirm_kept` does
the same (`:299` to `:306`).

### The trace

Three laptops: A, B and C. Each step is something the real code can do.

1. A wins term 1 with B's vote. A's first entry (NewLeader, term 1) reaches B
   and C.
2. A is cut off from the network. B and C stop hearing from A, and B wins term 2
   with C's vote.
3. A's `maintain()` starts. A still thinks it leads term 1, so `is_leader()` is
   true. Then the network comes back for a moment: B's heartbeat reaches A, and
   A becomes a follower of B in term 2. A's answer to B is lost. `maintain()`
   goes on: A's own address changed, so `add_member()` writes an entry, and B
   and C are reachable again, so `log_reachability()` writes one too. A's log
   is now: NewLeader term 1, then two entries of term 2 at seq 2 and 3.
4. B stores its own NewLeader entry (term 2, seq 2) on C, then a lap (term 2,
   seq 3), and commits both. The lap is now confirmed to the operator.
5. B crashes. A and C stop hearing from B. A asks for votes in term 3. C
   compares logs: both have 3 entries and both end in term 2, so C finds A up
   to date and votes for A. A wins term 3.
6. A sends its log to C. At seq 3 the two logs hold different entries, so A
   marks C for a full copy of A's data. The copy does not contain the lap.

Without step 3's two writes, the same events go differently: A's log has 1
entry, C refuses A in step 5, and the lap stays.

One write in step 3 is already enough to break log matching. It takes two to
lose the lap, because C only votes for A when A's log is as long as C's.

### What the Bend file proves

`bugs/maintenance_race.bend` adds the maintenance round to the model in
`model.bend`, with three new events that follow `maintain()`:

- `MaintCheck{n}`: `maintain()` starts and goes on only if `n` leads.
- `MaintWrite{n, alive_check}`: one `log::record`. With `alive_check` it first
  needs `leader_alive()`, like `log_reachability()`. The entry gets the term on
  disk and the next seq, like `log::seal`.
- `MaintDone{n}`: `maintain()` ends.

Then it runs the trace above and proves these facts about the end state:

| Law | What it says |
|---|---|
| `b_committed_the_lap` | B committed seq 3 in term 2. |
| `a_leads_term_3` | A leads term 3. |
| `a_resyncs_c` | A will now copy its data over C's. |
| `race_breaks_log_matching` | Law 7 is false: A and C hold different entries at the same seq with the same term. |
| `race_loses_a_commit` | Law 8 is false: A leads term 3 without the entry B committed in term 2. |
| `plain_keeps_log_matching` | Without the two maintenance writes, law 7 holds after the same events. |
| `plain_keeps_commits` | Without the two maintenance writes, law 8 holds after the same events. |

Checker output:

```
$ BEND_NO_TELEMETRY=1 bend bugs/maintenance_race.bend --check-only
ALL PROOFS CHECK
Use --verdict for mathematical validity.

$ BEND_NO_TELEMETRY=1 bend bugs/maintenance_race.bend --verdict
ALL PROOFS CHECK
```

Two checks that the laws are not true by accident:

- Flipping `race_breaks_log_matching` to claim that log matching holds makes
  the checker fail (`expected : Empty`, `observed : Unit`).
- Adding the fix to the model (`MaintWrite` also needs the laptop to lead at
  the moment it writes) makes the checker fail at `a_leads_term_3`. C no longer
  votes for A, so the trace no longer loses anything.

What is proven and what is read from the code:

- Proven by Bend: in the model plus these three events, this exact sequence of
  events ends with laws 7 and 8 false.
- Read from the code, not proven: that the three events match what
  `maintain()`, `add_member()`, `log_reachability()` and `log::seal` do, and
  that nothing else stops the trace (line references above). The proof is
  about the Bend model, not about the compiled Rust.
- Assumed: A's own address changed and the reachability list changed in the
  same round. Both are likely right after a network cut heals.

### Other places with the same shape

Each of these checks `is_leader()`, lets go of the lock, and later writes the
log with `log::record` or `record_or_prepare(keep = true)`. In the model each
one is the same `MaintWrite` step, so the same trace applies. These come from
reading the code. The Bend file only runs the maintenance path.

| Check | Write |
|---|---|
| `welcome_back`, `native/src/cluster/membership.rs:125` | `add_member`, `membership.rs:137` |
| Join route, `native/src/cluster/routes.rs:287` | `add_member`, `routes.rs:290` |
| Split merge route, `native/src/cluster/routes.rs:404` | `merge_split` writes with `log::record`, `native/src/cluster/split.rs:237` |
| `write_target`, `native/src/cluster/write.rs:68`, and the forwarded write route, `routes.rs:341` | A write too big for one message is kept at once with `keep = true` and never goes through `confirm`, `write.rs:193` |

`continue_alone` (`membership.rs:268`) is not on this list. `take_over_alone`
makes the laptop leader of a new term under the raft lock just before it
writes (`native/src/cluster/raft.rs:521`).

### Suggested fix

Only a laptop that leads the current term may add an entry, and it has to
check that at the moment it writes, under the raft lock. Two ways:

1. Send these writes through the guarded path: prepare the write with
   `keep = false`, then `confirm` it. `confirm` already re-checks role and term
   under the raft lock (`raft_replication.rs:229`).
2. Give `log::record` one leader-only caller: take the raft lock, check
   `role == Leader` and that the term on disk is still the term the caller saw,
   then take the db lock and record. This keeps the lock order the code uses
   (raft, then db; see `write.rs:144`). Once the db lock is held, a new term
   cannot reach the disk until the write is done, so the entry gets the term
   this laptop led.

For the oversize write in `write.rs:193`, the same check belongs just before
the `keep = true` run.

A fixed version can be checked two ways. In this file, `MaintWrite` then needs
the laptop to lead at the moment it writes, and the trace stops at
`a_leads_term_3`. In general, laws 7 and 8 (Phase 3 of `PROOF.bend`) are proven
for a model in which only the leader of the current term adds entries. Those
proofs cover the fixed code once every write above goes through such a check.
