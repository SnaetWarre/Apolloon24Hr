# Bug demo (a): a vote counts even when writing it to disk failed.
#
# ./model.bend is the real model with that old bug put back (see "OLD BUG"
# in it; fixed in the Rust by commit 27da871). ./spec.bend is the same file
# as ../../spec.bend, so the laws below mean what they mean in LAWS.bend.
#
# This file runs one trace in the buggy model, proves the end state is
# reachable, and proves that law 2 (one vote per term) and law 6 (one leader
# per term) are false there. The only failed disk write in the trace is B's
# vote for A.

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

# The network is a list; a laptop's new messages go to its front. The
# numbers below are positions in it.
def trace() -> List<&2, M.Ev>:
  [
    # A and C both time out and ask for pre-votes in term 1. B grants both.
    act(A(), M.Timeout{}), act(C(), M.Timeout{}),
    dlv(2n), dlv(0n), dlv(1n), dlv(0n), drp(0n), drp(0n),
    # A and C both run for term 1 and vote for themselves.
    act(A(), M.Campaign{T(), T()}), act(C(), M.Campaign{T(), T()}),
    # B gets A's vote request. Writing the vote to disk fails (ok2 False),
    # but B grants it anyway. B's vote slot on disk stays empty.
    M.Deliver{2n, T(), False{}},
    # B gets C's vote request. The slot is empty, so B grants again.
    dlv(2n),
    # Both answers arrive, and both A and C win term 1.
    dlv(0n), dlv(0n),
    act(A(), M.EndVote{T()}), act(C(), M.EndVote{T()})
  ]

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

# What happened: the two newest votes in the history are B's in term 1, one
# for C and one for A ...
law b_voted_for_c:
  {S.nth_grant(S.grants(final()), 0n) == Some{M.Grant{B(), 1n, C(), [], []}} : Maybe<&2, M.Grant>}
def b_voted_for_c():
  {==}

law b_voted_for_a:
  {S.nth_grant(S.grants(final()), 1n) == Some{M.Grant{B(), 1n, A(), [], []}} : Maybe<&2, M.Grant>}
def b_voted_for_a():
  {==}

# ... B's vote slot on disk names only C: the vote for A was never written ...
law b_slot_names_c:
  {M.vote_of(M.get(final(), B())) == M.Voted{1n, C()} : M.Vote}
def b_slot_names_c():
  {==}

# ... and A and C both lead term 1.
law a_and_c_lead_term_1:
  S.T(M.is_leader(M.role_of(M.get(final(), A()))) && Nat.is_eq(M.term_of(M.get(final(), A())), 1n)
      && (M.is_leader(M.role_of(M.get(final(), C()))) && Nat.is_eq(M.term_of(M.get(final(), C())), 1n)))
def a_and_c_lead_term_1():
  Unit{}

# Law 2's statement is false for this state and votes 0 and 1 ...
law votes_0_and_1_differ:
  S.T(Bool.not(S.same_vote(S.nth_grant(S.grants(run_all(trace(), M.init())), 0n),
                           S.nth_grant(S.grants(run_all(trace(), M.init())), 1n))))
def votes_0_and_1_differ():
  Unit{}

# ... so LAW 2 FAILS: if it held for this model, it would hold for this
# reachable state and votes 0 and 1, and that gives a proof of Empty.
law law2_one_vote_per_term_fails:
  for f: @s:M.St -> @r:M.Reach<s> -> @i:Nat -> @j:Nat
           -> S.T(S.same_vote(S.nth_grant(S.grants(s), i), S.nth_grant(S.grants(s), j)))
  Empty
def law2_one_vote_per_term_fails(f):
  not_e(S.same_vote(S.nth_grant(S.grants(run_all(trace(), M.init())), 0n),
                    S.nth_grant(S.grants(run_all(trace(), M.init())), 1n)),
    votes_0_and_1_differ(), f(run_all(trace(), M.init()), reach_final(), 0n, 1n))

# Law 6's statement is false for this state and wins 0 and 1 (C and A, both
# in term 1) ...
law wins_0_and_1_differ:
  S.T(Bool.not(S.same_leader(S.nth_leader(S.leaders(run_all(trace(), M.init())), 0n),
                             S.nth_leader(S.leaders(run_all(trace(), M.init())), 1n))))
def wins_0_and_1_differ():
  Unit{}

# ... so LAW 6 FAILS the same way.
law law6_one_leader_per_term_fails:
  for f: @s:M.St -> @r:M.Reach<s> -> @i:Nat -> @j:Nat
           -> S.T(S.same_leader(S.nth_leader(S.leaders(s), i), S.nth_leader(S.leaders(s), j)))
  Empty
def law6_one_leader_per_term_fails(f):
  not_e(S.same_leader(S.nth_leader(S.leaders(run_all(trace(), M.init())), 0n),
                      S.nth_leader(S.leaders(run_all(trace(), M.init())), 1n)),
    wins_0_and_1_differ(), f(run_all(trace(), M.init()), reach_final(), 0n, 1n))
