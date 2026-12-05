# Raft proof

This folder holds a model of Apolloon's Raft code written in Bend 2, nine
laws about it, and machine-checked proofs that the model keeps all nine.

The proof is about the Bend model in `model.bend`. It is not a proof about
the compiled Rust. The model follows the Rust function by function, and each
model function names the Rust it copies, but that match comes from reading
the code. No tool checks that the model and the Rust do the same thing.
The sections below list what the model covers and what it leaves out.

## Result

```
$ BEND_NO_TELEMETRY=1 bend proofs/raft/PROOF.bend --verdict
ALL PROOFS CHECK
```

`--verdict` checks the proofs twice: first with Bend's own checker, then
again with BendTT, a small kernel with a proof in Lean that no definition it
accepts has the type `Empty`. It prints ALL PROOFS CHECK only when no proof
relies on `@unsafe` or foreign code. The step that turns Bend files into the
kernel's input has no proof; `bend PROOF.bend -o PROOF.bendtt` writes that
input out for anyone who wants to read it.

| # | Law in `LAWS.bend` | What it says | For which states |
|---|---|---|---|
| 1 | `term_never_decreases` | A laptop's term never goes down. | any state, any event |
| 2 | `one_vote_per_term` | A laptop never votes for two candidates in one term. | every reachable state |
| 3 | `prevote_keeps_disks` | Answering a pre-vote changes nothing on any disk. | any state |
| 4 | `vote_needs_up_to_date` | A vote or pre-vote is granted only to a candidate whose log is at least as up to date. | any laptop state |
| 4 | `votes_went_up_to_date` | Every vote ever given went to such a candidate. | every reachable state |
| 5 | `commit_only_own_term` | A leader moves its commit index only to an entry of its own term. | any state, any event |
| 6 | `one_leader_per_term` | At most one laptop wins each term. | every reachable state |
| 7 | `log_matching` | Two logs whose entries at one seq have the same term are the same up to that seq. | every reachable state |
| 8 | `leaders_hold_commits` | Every leader of a later term won holding every committed entry. | every reachable state |
| 9 | `no_lap_counted_twice` | No log holds two writes with the same request id. | every reachable state |

A reachable state is one that some sequence of events reaches from the start
(three empty laptops, no messages). Laws 1, 3 and 5, and the first form of
law 4, are stronger: they hold for every state the types allow, reachable or
not.

## Running the checks

Install Bend 2 with its install script from bend-lang.com. Read the script
before you run it. These results are from Bend 2.0.40. Then, from the
repository root:

```
export BEND_NO_TELEMETRY=1
bend proofs/raft/PROOF.bend --check-only                    # about 3 s
bend proofs/raft/PROOF.bend --verdict                       # about 5 s
bend proofs/raft/bugs/vote_not_stored/fails.bend --verdict
bend proofs/raft/bugs/old_term_commit/fails.bend --verdict
bend proofs/raft/bugs/maintenance_race.bend --verdict
```

Each prints `ALL PROOFS CHECK`. Any other output means a proof failed.

## Files

| File | What is in it |
|---|---|
| `model.bend` | The model: laptops, disks, messages, and one step function. |
| `spec.bend` | Small helpers the laws are written with (for example "the i-th vote in the history"). |
| `LAWS.bend` | The nine laws. This file and `spec.bend` say what is proven; read them to check that the laws mean what they should. |
| `PROOF.bend` | One line per law, naming the lemma that proves it. |
| `lemmas.bend` | The proofs. About 11,000 lines; nobody needs to read them to trust the result, since the checker does. |
| `bugs/` | Copies of the model with old bugs put back, and the traces that break laws in them. See below. |
| `FINDINGS.md` | Two bugs the model turned up in the Rust, both now fixed: the maintenance race, proven in Bend, and the own copy in `confirm_kept`, read from the code. |

## How the model works

- Three laptops, A, B and C. Each has a disk (term, vote slot, log) that
  survives a restart, and memory (role, known leader, commit index, election
  progress, what the leader knows about each follower) that a restart
  clears.
- The network is a bag of messages. Any message can be delivered, dropped,
  duplicated, or left waiting, in any order. Old messages from earlier terms
  can arrive at any time.
- One step is one event: a laptop acts on its own (a timer fires, a write
  comes in, it crashes), or the network delivers, drops or duplicates a
  message.
- Every disk write the Rust code can fail at has a flag in the event. The
  proofs cover both outcomes of every such write.
- Timers are events that can fire at any moment. The model never asks how
  much time passed, so it allows more orderings than real clocks do.
- Ghost history that the code never reads: every vote given, every election
  win, every commit, every entry ever made. The laws are stated over it.

## What is modeled

| Rust | Model |
|---|---|
| `raft.rs`: `tick` (election timer, stepping down without a majority) | `on_timeout`, `StepDown`, `Expire` |
| `raft.rs`: `run_election` with pre-votes, then term + 1 and a vote for itself, then counting | `on_timeout`, `on_campaign`, `on_endvote` |
| `raft.rs`: `ask_for_votes`, reading each answer | `on_vote_rep` |
| `raft.rs`: `handle_vote` (pre-votes and votes, the live-leader check, the up-to-date check) | `handle_vote` |
| `raft.rs`: `set_term`, `record_vote`, `voted_for`, and their failures | `set_term`, `record_vote`, `voted_for` |
| `raft.rs`: `change_role`, `become_follower`, `State::alive`, `State::new` after a restart | `to_follower`, `to_candidate`, `to_leader`, `become_follower`, `alive`, `Crash` |
| `log.rs`: `append_empty` (a new leader's first entry) | `to_leader` |
| `raft_replication.rs`: `replicate_to`, one append round, with `entries_after` limited to k entries; a request with no answer | `mk_append`, `on_send`, `NoAnswer` |
| `raft_replication.rs`: reading an append's answer, `can_continue_from`, the resync flag | `on_app_rep` |
| `raft_replication.rs`: `advance_commit` | `advance_commit` |
| `raft_replication.rs`: `confirm` and `confirm_kept` (the leader stores its write), the commit timeout | `on_write`, `on_confirm_ok`, `on_confirm_fail` |
| `raft_replication.rs`: `handle_append`; `log.rs`: `append_from_leader` | `on_append` and the `afl_*` functions |
| `log.rs`: `seal` (seq = head + 1, epoch = term on disk), `head`, `entry_term` | `Entry`, `len`, `head_epoch`, `entry_term` |
| `write.rs`: the `forwarded_result` check before a write runs | `on_write` |

## What is assumed and left out

Left out of the model, so the proof says nothing about them:

- `take_over_alone` and `continue_alone`: one laptop going on alone without
  a majority.
- Split, join, merge and every membership change. The model has a fixed
  group of three laptops, so groups of other sizes are not covered.
- The full copy of a leader's data to a follower (`start_resync`,
  `copy_from`). In the model a follower told to resync answers "resyncing"
  and keeps its log, as `handle_append` does before the copy starts. What
  happens when the copy lands is not modeled. Log entries are never deleted
  in the model.
- Timers, HTTP and clock sync. Timers are events at any moment. A lost or
  failed HTTP request is a dropped message.
- What a write does to the database. An entry is its term, its id and its
  request id, nothing more.

In the model only the leader adds entries to its log, and it checks that it
leads in the same step as the write. Two places in the Rust did not: the log
writes in `maintain()`, `add_member`, `welcome_back`, the join and split merge
routes and the oversize-write path, and the own copy that `confirm_kept`
stores in a separate thread. `FINDINGS.md` shows how each can lose a
confirmed lap. The log writes now take the raft lock, check that the laptop
leads, and keep the lock until the write is done (`lead_db` in `raft.rs`), as
the model does. The own copy counts toward the majority only if the laptop
still leads with the press pending once the copy is on disk. A laptop that
lost the lead can still store that copy without counting it; the model has no
step for that, and `FINDINGS.md` explains why it is safe.

Assumed, without proof:

- Each event runs as one step with nothing in between. Where the Rust
  releases the raft lock in the middle of a handler, the model splits the
  handler into separate events (for example `run_election` is three
  events). A place where the Rust releases the lock and the model does not
  split would be a gap. The two findings in `FINDINGS.md` were such places.
  Both were real bugs, and both are fixed.
- Law 8 is about entries that `advance_commit` commits. `confirm` and
  `confirm_kept` tell the operator a write is confirmed from their own count
  of the laptops that hold it. The model does not record those answers, so
  no law speaks about them directly.
- A disk write either happens in full or not at all, and a failed write
  leaves the disk as it was.
- `forwarded_writes` keeps a request id for 10 minutes (`FORWARDED_KEEP_MS`
  in `log.rs`). The model keeps every request id forever. Law 9 therefore
  covers retries that arrive within those 10 minutes. A retry with the same
  request id that comes later is not caught by this check.
- The model asks the leader's log whether a request id ran. The Rust asks
  the leader's `forwarded_writes` table, which `seal` fills in the same
  transaction that adds the entry.

The model also allows more than the Rust in places, which only makes the
proof stronger: a leader may store its write at once (as `confirm_kept`
does) even where `confirm` would wait for a majority, a request and its
answer are separate messages that can be reordered or duplicated, and a
timer can fire at any time.

## Bug demos

Each folder in `bugs/` holds a copy of `model.bend` with one old bug put
back, an unchanged copy of `spec.bend` (so every law means what it means in
`LAWS.bend`), and `fails.bend`. Search a model copy for `OLD BUG` to find the
one change; `diff model.bend bugs/<name>/model.bend` shows only that change
and a comment at the top.

`fails.bend` runs one sequence of events in the buggy model, proves that the
end state is reachable, and proves a law false there. A law is proven false
by a function that takes the law as input and returns `Empty`, the type with
no values: if the law held, it would hold for this state, and that gives
`Empty`. If the law were true, handing its proof to that function would give
a proof of `Empty`, which the kernel rules out. So the function checks only
when the law really is false for that model.

### (a) A vote counts even when writing it to disk failed

Fixed in commit `27da871`. Before the fix, `handle_vote` called
`self.record_vote(asked, candidate)` and ignored whether the write worked.
`bugs/vote_not_stored/model.bend` grants the vote either way.

The trace:

1. A and C both time out and ask for pre-votes in term 1. B grants both.
2. A and C both run for term 1 and vote for themselves.
3. B gets A's vote request. Writing the vote to disk fails, but B grants it.
   B's vote slot stays empty.
4. B gets C's vote request. The slot is empty, so B grants again.
5. Both answers arrive. A and C both lead term 1.

Laws that fail: law 2 (`one_vote_per_term`) and law 6
(`one_leader_per_term`).

| Proven in `fails.bend` | What it says |
|---|---|
| `b_voted_for_c`, `b_voted_for_a` | The two newest votes in the history are B's, in term 1, for C and for A. |
| `b_slot_names_c` | B's vote slot on disk names only C. The vote for A was never written. |
| `a_and_c_lead_term_1` | A and C both lead term 1. |
| `law2_one_vote_per_term_fails` | Law 2 is false for this model. |
| `law6_one_leader_per_term_fails` | Law 6 is false for this model. |

```
$ BEND_NO_TELEMETRY=1 bend proofs/raft/bugs/vote_not_stored/fails.bend --check-only
ALL PROOFS CHECK
Use --verdict for mathematical validity.

$ BEND_NO_TELEMETRY=1 bend proofs/raft/bugs/vote_not_stored/fails.bend --verdict
ALL PROOFS CHECK
```

The same trace on the real model: put `fails.bend` next to `../../model.bend`
and `../../spec.bend` and run it. The checker then refuses, because B
refuses A's vote when the write fails:

```
SOME PROOFS FAIL
Error:
- expected : Some{M.Grant{M.HC{}, 1n, M.HC{}, [], []}}
- observed : Some{M.Grant{M.HB{}, 1n, M.HA{}, [], []}}
Location: b_voted_for_a
```

### (b) A leader commits an entry of an earlier term once a majority holds it

Fixed in commit `b07be7c`. Before the fix, `advance_commit` set
`st.committed = st.committed.max(committed)` whatever the term of the entry
at `committed`. `bugs/old_term_commit/model.bend` drops the term check. It
keeps the other half of that fix, the empty entry a new leader writes first.

The trace has the shape of Figure 8 in the Raft paper:

1. A wins term 1 with B's vote and keeps a lap (request 7) at once, as
   `confirm_kept` does. No other laptop gets the lap.
2. C wins term 2 with B's vote. C's log has only its own empty entry of
   term 2.
3. A wins term 3 with B's vote. A's log: the term-1 empty entry, the term-1
   lap, the term-3 empty entry.
4. A sends B its two term-1 entries. A and B now both hold seq 2, a
   majority, and the old rule commits seq 2 in term 3, although the entry
   there is of term 1.
5. B and C stop hearing from A. C wins term 4 with B's vote: C's log ends in
   term 2, B's in term 1, so C counts as up to date.
6. C's first append to B finds that B's log differs at seq 2, so C marks B
   for a full copy of C's data, which has no lap.

Laws that fail: law 5 (`commit_only_own_term`) at step 4, and law 8
(`leaders_hold_commits`) at the end.

| Proven in `fails.bend` | What it says |
|---|---|
| `a_committed_the_lap` | A committed seq 2 in term 3; the entry at seq 2 is of term 1; A's log holds the lap. |
| `c_leads_term_4` | C leads term 4. |
| `c_has_no_lap` | C's log has no lap. |
| `c_resyncs_b` | C will now copy its data over B's. |
| `law5_commit_only_own_term_fails` | Law 5 is false for this model, at the state just before step 4's answer reaches A. |
| `law8_leaders_hold_commits_fails` | Law 8 is false for this model. |

```
$ BEND_NO_TELEMETRY=1 bend proofs/raft/bugs/old_term_commit/fails.bend --check-only
ALL PROOFS CHECK
Use --verdict for mathematical validity.

$ BEND_NO_TELEMETRY=1 bend proofs/raft/bugs/old_term_commit/fails.bend --verdict
ALL PROOFS CHECK
```

The same trace on the real model runs the same way up to the end (C still
wins term 4 without the lap), but A never counts the lap as committed, so no
committed entry is lost. The checker refuses `a_committed_the_lap`:

```
SOME PROOFS FAIL
Error:
- expected : Empty
- observed : Unit
Location: a_committed_the_lap
```

### Bugs the model found

`bugs/maintenance_race.bend` is different: it is not an old bug but one that
was in the code when the model was written. It runs the code before the fix.
It is finding 1 in `FINDINGS.md`, with the trace and the fix. Finding 2, the
own copy in `confirm_kept`, comes from reading the code and has no Bend file.
Both are fixed.

## A note on `--verdict` and long traces

Inside a definition that takes parameters, the BendTT kernel evaluates
lazily and repeats work, so running a long trace there grows exponentially.
The two `fails.bend` files therefore run the trace only in definitions
without parameters, and write the end state out as
`run_all(trace(), M.init())` wherever a proof has to match it, so the
kernel sees the same term on both sides and compares without running
anything.
