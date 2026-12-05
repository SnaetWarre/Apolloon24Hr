# Findings

Bugs in the Rust cluster code that the Bend model turned up. Finding 1 has a
Bend file that the checker accepts, so anyone can re-run the proof. Finding 2
comes from reading the code and has no Bend file yet. Both are fixed; each
ends with how.

Line numbers in the "Where in the code" tables are for `main` at commit
`a005233`, before the fixes.

## 1. A laptop that stopped leading can still add an entry to its log

Status: fixed. Found on 2026-12-05.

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

`confirm`, the normal write path, does not have this bug. It takes the raft
lock and refuses when the laptop is no longer leader or the term changed
(`native/src/cluster/raft_replication.rs:229` to `:236`), and it stores its
own copy in a loop that checks the role again under the raft lock (`:245` to
`:267`). `confirm_kept` makes the same first check (`:299` to `:306`) but
stores its own copy later without it. That is finding 2.

### The trace

Three laptops: A, B and C. Each step is something the real code can do.

1. A wins term 1 with B's vote. A's first entry (NewLeader, term 1) reaches B
   and C.
2. A is cut off from the network. B and C stop hearing from A, and B wins term 2
   with C's vote.
3. A's `maintain()` starts. A still thinks it leads term 1, so `is_leader()` is
   true. Then the network comes back for a moment: B's heartbeat reaches A, and
   A becomes a follower of B in term 2. A's answer to B is lost. `maintain()`
   goes on: A's own address changed, so `add_member()` writes an entry. On a
   follower, `log_reachability()` reads the leader's view, and in B's view C
   is reachable again, so it writes one too. A's log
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

`continue_alone` (`membership.rs:268`) has the same shape with a smaller
window. `take_over_alone` makes the laptop leader of a new term under the raft
lock (`native/src/cluster/raft.rs:521`), lets go of it, and the write then
waits for `writing`. Going on alone is outside the model, but the fix below
covers it too.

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

### The fix

Each write above now gets the database through `lead_db`
(`native/src/cluster/raft.rs`). It takes the raft lock, checks that the laptop
leads, and only then takes the db lock. The caller keeps both until the write
is done. A heartbeat from a new leader needs the raft lock, so it cannot make
the laptop a follower between the check and the write, and the entry gets the
term the laptop leads. A laptop that does not lead gets nothing and writes
nothing. `lead_db` never waits for the db lock while it holds the raft lock:
if the database is busy, it lets go, waits, and checks again. Otherwise a slow
disk would hold up every raft round.

- `add_member`, which covers `refresh_addresses`, `welcome_back` and the join
  route.
- `log_reachability`.
- `merge_split`.
- The oversize write in `commit_local`. It lets go of the database, takes it
  again through `lead_db`, and stores the write only while the laptop leads.
  Otherwise `write` tries again and finds the new leader.
- `continue_alone`.

When the join route finds that its laptop stopped leading, it now answers
"not leader", so the joining laptop asks the new leader.

This is suggested fix 2. It matches the fixed model above, in which
`MaintWrite` needs the laptop to lead at the moment it writes.

The test `a_laptop_that_does_not_lead_adds_nothing_to_its_log` in
`native/src/cluster/tests/safety.rs` calls `add_member` on a follower. Before
the fix it added an entry; now it fails and the log stays as it was.

## 2. A Timing press can count as stored on a laptop that already voted for another

Status: fixed. Found on 2026-12-05 in a code review of the proof branch. Read
from the code; no Bend file yet.

### What goes wrong

`confirm_kept` stores a Timing press. Under the raft lock it checks that the
laptop leads the press's term, sends the press to the laptops that hold
everything before it, and lets go of the raft lock. A separate thread then
takes the db lock and stores the laptop's own copy with `log::apply_own`,
which only checks that the seq follows the head. Nothing checks the role or
the term again. The thread reports its copy as stored, and `confirm_kept`
counts it toward the majority.

If the laptop steps down and votes for another laptop before that thread gets
the db lock, it voted while its log still ended before the press. That
laptop can win without the press, while `confirm_kept` counted this laptop as
one of the majority that holds it.

The window is the time the own-copy thread waits for the db lock, which is
usually short. Nothing in the code closes it.

### Where in the code

| What | Where |
|---|---|
| The role and term check, under the raft lock | `native/src/cluster/raft_replication.rs:304` |
| The press goes to the laptops that hold everything before it | `:312` to `:328` |
| The raft lock is released | `:331` |
| The own-copy thread takes the db lock and stores, with no role or term check | `:337` to `:344` |
| `apply_own` checks only that the seq follows the head | `native/src/cluster/log.rs:350`, `:384` to `:390` |
| The own answer counts toward the majority, and the press is confirmed | `raft_replication.rs:360`, `:373`, `:379` |
| `handle_vote` reads the head, then writes the term and the vote, each under its own short db lock | `native/src/cluster/raft.rs:494`, `:507`, `:513` |

### The trace

Three laptops: A, B and C.

1. A leads term 1. Its log ends at seq s-1, and B and C hold everything up to
   s-1. The network has been down and is just coming back.
2. A Timing press reaches `confirm_kept` on A. The check passes. A sends the
   press (term 1, seq s) to C and lets go of the raft lock. A's own-copy
   thread waits for the db lock.
3. A has heard from no other laptop for an election timeout, so its tick
   makes it a follower in term 1 with no leader.
4. B asks for a pre-vote and then a vote in term 2. A's log still ends at seq
   s-1, the same as B's, so A grants both and stores its vote for B.
5. C stores the press and answers yes. A's own-copy thread gets the db lock
   and stores the press at seq s with term 1, then answers yes too.
   `confirm_kept` counts A and C, a majority, and the press is confirmed.
6. B wins term 2 with its own vote and A's. Its first entry (NewLeader, term
   2) goes at seq s. When B sends it to A and C, both logs differ from B's at
   seq s, so B marks them for a full copy of its data. The copy does not
   contain the press.

### What the model says about it

In `model.bend` the leader stores its write in `on_confirm_ok`, which needs the
laptop to lead at that moment. Before the fix the model was stricter than the
Rust here, so the proof did not cover this path. Law 8 is about entries that
`advance_commit` commits. In step 5, `advance_commit` on A commits nothing,
because A's term on disk is already 2 and the press has term 1. The press
counts as confirmed only through `confirm_kept`'s own count of holders, and
the model does not record those answers.

A Bend demo needs two additions: a store of the own copy that skips the role
check, and a record of each press that `confirm_kept` reports as confirmed,
with law 8 also stated over those records.

### Suggested fix

The own copy has to be stored only while the laptop still leads the press's
term, and no vote may fall between that check and the store. Two ways:

1. The own-copy thread takes the raft lock, checks the role and the term,
   then takes the db lock and stores. This keeps the lock order (raft, then
   db), but a slow disk then holds the raft lock, which `confirm_kept` was
   written to avoid.
2. Under the db lock, store only if the term on disk is still the press's
   term. Also make `handle_vote` read the head and write the term and the vote
   under one db lock. A vote for another laptop always writes a higher term
   first, so either the press is stored first and the vote is refused, or the
   term changes first and the press is not stored here.

`confirm` stores its own copy in its loop under the raft lock after checking
the role again (`raft_replication.rs:245` to `:267`), so it does not need this
change.

### The fix

The own copy is still stored by its own thread without the raft lock, so a
slow disk on the Timing laptop does not hold up the press. What changed is when
it counts. Once the copy is on disk, the thread takes the raft lock and checks
that the laptop still leads with this press pending. Only then does it answer
that it holds the press. A laptop gives a vote to another only after it became
a follower, and becoming a follower clears `pending`. So a laptop that voted
before its copy was stored no longer counts toward the majority, and one that
votes after the copy is stored compares the candidate with a log that has the
press. In the trace above, A answers no in step 5, `confirm_kept` returns
false, and `write` tries again through the new leader. If the press was stored
there, the retry finds its saved answer (`forwarded_result`) and does not run
it twice. A Timing laptop that is cut off goes on alone as before.

Suggested fix 1, holding the raft lock through the store, was tried first. CI
showed the cost: with a 3 s disk stall the press took 3 s, because the rounds
that carry the press to the others wait for the raft lock
(`a_slow_disk_on_the_timing_laptop_does_not_hold_up_its_press` in
`native/src/cluster/tests/timing.rs`).

How this relates to the model: a copy that counts was stored while the laptop
led with the press pending, as `on_confirm_ok` requires. A laptop that lost the
lead may still end up with the press in its log without counting it. The model
has no step for that, so no proof covers it. The extra entry is one the laptop
itself made as leader of that term, and it can only make the laptop refuse
votes it could otherwise have given.
