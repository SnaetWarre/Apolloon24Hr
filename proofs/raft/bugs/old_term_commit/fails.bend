# Bug demo (b): a leader commits an entry of an earlier term once a majority
# holds it.
#
# ./model.bend is the real model with that old bug put back (see "OLD BUG"
# in it; fixed in the Rust by commit b07be7c). ./spec.bend is the same file
# as ../../spec.bend, so the laws below mean what they mean in LAWS.bend.
#
# This file runs one trace in the buggy model (the shape of Figure 8 in the
# Raft paper), proves the end state is reachable, and proves that law 5 (a
# leader commits only an entry of its own term) and law 8 (no committed
# entry is ever lost) are false there. Every disk write in the trace works;
# the only lost messages are the ones dropped to keep laptops apart.

import Base
import ./model.bend as M
import ./spec.bend as S

def T() -> Bool:
  True{}

def A() -> M.Host:
  M.HA{}

def B() -> M.Host:
  M.HB{}

def C() -> M.Host:
  M.HC{}

def act(+n: M.Host, +i: M.Inp) -> M.Ev:
  M.Act{n, i}

def dlv(+i: Nat) -> M.Ev:
  M.Deliver{i, T(), T()}

def drp(+i: Nat) -> M.Ev:
  M.Drop{i}

def evs_app(xs: List<&2, M.Ev>, ys: List<&2, M.Ev>) -> List<&2, M.Ev>:
  match xs:
    case Nil{}:
      ys
    case x <> t:
      x <> evs_app(t, ys)

# The network is a list; a laptop's new messages go to its front. The
# numbers below are positions in it.
def before() -> List<&2, M.Ev>:
  [
    # 1. A wins term 1 with B's vote and keeps a lap (request 7) at once
    # (the confirm_kept path). No other laptop gets the lap.
    act(A(), M.Timeout{}), dlv(0n), drp(1n), dlv(0n),
    act(A(), M.Campaign{T(), T()}), dlv(0n), drp(1n), dlv(0n),
    act(A(), M.EndVote{T()}),
    act(A(), M.ClientWrite{7n}), act(A(), M.ConfirmOk{}),
    # A's empty heartbeat makes C a follower of A in term 1. Then C stops
    # hearing from A.
    act(A(), M.Send{C(), 5n}), dlv(0n), drp(0n), act(C(), M.Expire{}),
    # 2. C wins term 2 with B's vote. Its log: its own empty entry, term 2.
    act(C(), M.Timeout{}), dlv(1n), dlv(0n), drp(0n),
    act(C(), M.Campaign{T(), T()}), dlv(1n), dlv(0n), drp(0n),
    act(C(), M.EndVote{T()}),
    # C's heartbeat makes A a follower in term 2. Then A stops hearing C.
    act(C(), M.Send{A(), 5n}), dlv(0n), drp(0n), act(A(), M.Expire{}),
    # 3. A wins term 3 with B's vote (A's log ends in term 1, B's is empty).
    act(A(), M.Timeout{}), dlv(0n), dlv(0n), drp(0n),
    act(A(), M.Campaign{T(), T()}), dlv(0n), dlv(0n), drp(0n),
    act(A(), M.EndVote{T()}),
    # 4. A finds B's log empty, then sends B its two term-1 entries (the
    # message has room for 2): the empty entry and the lap.
    act(A(), M.Send{B(), 5n}), dlv(0n), dlv(0n),
    act(A(), M.Send{B(), 2n}), dlv(0n)
  ]

def after() -> List<&2, M.Ev>:
  [
    # B's answer reaches A. A and B hold seq 2, a majority, so the old rule
    # commits seq 2 although its entry is of term 1, not term 3.
    dlv(0n),
    # 5. A's heartbeat makes C a follower in term 3. Then B and C stop
    # hearing from A.
    act(A(), M.Send{C(), 5n}), dlv(0n), drp(0n), act(B(), M.Expire{}), act(C(), M.Expire{}),
    # 6. C wins term 4 with B's vote: C's log ends in term 2, B's in term 1.
    act(C(), M.Timeout{}), dlv(1n), dlv(0n), drp(0n),
    act(C(), M.Campaign{T(), T()}), dlv(1n), dlv(0n), drp(0n),
    act(C(), M.EndVote{T()}),
    # 7. C's first append to B finds B's log differs at seq 2, so C marks B
    # for a full resync from C's copy, which has no lap.
    act(C(), M.Send{B(), 5n}), dlv(0n), dlv(0n)
  ]

def trace() -> List<&2, M.Ev>:
  evs_app(before(), after())

def run_all(evs: List<&2, M.Ev>, +s: M.St) -> M.St:
  match evs:
    case Nil{}:
      s
    case e <> t:
      run_all(t, M.step(s, e))

# every event of the trace is a step, so its end state is reachable
def reach_run(evs: List<&2, M.Ev>, +s: M.St, r: M.Reach<s>) -> M.Reach<run_all(evs, s)>:
  match evs:
    case Nil{}:
      r
    case +e <> t:
      reach_run(t, M.step(s, e), M.RStep{s, r, e, {==}})

def final() -> M.St:
  run_all(trace(), M.init())

# The end state is reachable. The laws that use this proof write the end
# state out as run_all(trace(), M.init()) instead of final(): the strict
# kernel of --verdict then sees the same term on both sides and need not run
# the trace twice to compare them.
def reach_final() -> M.Reach<run_all(trace(), M.init())>:
  reach_run(trace(), M.init(), M.RInit{{==}})

# b and not b give Empty
def not_e(+a: Bool, wn: S.T(Bool.not(a)), wa: S.T(a)) -> Empty:
  match a:
    case True{}:
      wn
    case False{}:
      wa

# some commit record has this term and seq
def has_commit(cs: List<&2, M.Commit>, +t: Nat, +q: Nat) -> Bool:
  match cs:
    case Nil{}:
      False{}
    case M.Commit{ct, cq, p, q1, q2} <> r:
      (Nat.is_eq(ct, t) && Nat.is_eq(cq, q)) || has_commit(r, t, q)

# What happened: A committed seq 2, the lap, in term 3, though the lap's
# entry is of term 1 ...
law a_committed_the_lap:
  S.T(has_commit(S.commits(final()), 3n, 2n)
      && M.opt_eq(M.entry_term(M.log_of(M.get(final(), A())), 2n), Some{1n})
      && M.has_req(M.log_of(M.get(final(), A())), 7n))
def a_committed_the_lap():
  Unit{}

# ... C leads term 4 ...
law c_leads_term_4:
  S.T(M.is_leader(M.role_of(M.get(final(), C()))) && Nat.is_eq(M.term_of(M.get(final(), C())), 4n))
def c_leads_term_4():
  Unit{}

# ... C's log has no lap ...
law c_has_no_lap:
  S.T(Bool.not(M.has_req(M.log_of(M.get(final(), C())), 7n)))
def c_has_no_lap():
  Unit{}

# ... and C will now resync B from its own copy.
law c_resyncs_b:
  S.T(M.peer_resync(M.peer_of(M.mem_of(M.get(final(), C())), B())))
def c_resyncs_b():
  Unit{}

# Law 5's statement is false for the state before B's answer, that answer,
# and A: A's commit index goes up to seq 2, whose entry is of term 1 ...
law commit_of_term_1_in_term_3:
  S.T(Bool.not(S.imp(
    Nat.is_lt(M.committed_of(M.get(run_all(before(), M.init()), A())),
              M.committed_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A()))),
    M.is_leader(M.role_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A())))
      && M.opt_eq(M.entry_term(M.log_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A())),
                               M.committed_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A()))),
                  Some{M.term_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A()))}))))
def commit_of_term_1_in_term_3():
  Unit{}

# ... so LAW 5 FAILS: if it held for this model, it would hold for this
# state, event and laptop, and that gives a proof of Empty. (Law 5 is about
# any state; this one is also reachable, as the first part of the trace.)
law law5_commit_only_own_term_fails:
  for f: @s:M.St -> @ev:M.Ev -> @h:M.Host
           -> S.T(S.imp(Nat.is_lt(M.committed_of(M.get(s, h)), M.committed_of(M.get(M.step(s, ev), h))),
                        M.is_leader(M.role_of(M.get(M.step(s, ev), h)))
                          && M.opt_eq(M.entry_term(M.log_of(M.get(M.step(s, ev), h)),
                                                   M.committed_of(M.get(M.step(s, ev), h))),
                                      Some{M.term_of(M.get(M.step(s, ev), h))})))
  Empty
def law5_commit_only_own_term_fails(f):
  not_e(S.imp(
    Nat.is_lt(M.committed_of(M.get(run_all(before(), M.init()), A())),
              M.committed_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A()))),
    M.is_leader(M.role_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A())))
      && M.opt_eq(M.entry_term(M.log_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A())),
                               M.committed_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A()))),
                  Some{M.term_of(M.get(M.step(run_all(before(), M.init()), dlv(0n)), A()))})),
    commit_of_term_1_in_term_3(), f(run_all(before(), M.init()), dlv(0n), A()))

# Law 8's statement is false for the end state: the commit of seq 2 in term
# 3 is not in the log C won term 4 with ...
law commit_lost:
  S.T(Bool.not(S.leaders_hold_commits(S.commits(run_all(trace(), M.init())),
                                      S.leaders(run_all(trace(), M.init())))))
def commit_lost():
  Unit{}

# ... so LAW 8 FAILS: if it held for this model, it would hold for this
# reachable state, and that gives a proof of Empty.
law law8_leaders_hold_commits_fails:
  for f: @s:M.St -> @r:M.Reach<s> -> S.T(S.leaders_hold_commits(S.commits(s), S.leaders(s)))
  Empty
def law8_leaders_hold_commits_fails(f):
  not_e(S.leaders_hold_commits(S.commits(run_all(trace(), M.init())), S.leaders(run_all(trace(), M.init()))),
    commit_lost(), f(run_all(trace(), M.init()), reach_final()))
