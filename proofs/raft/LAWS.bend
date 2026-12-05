# The laws of Apolloon's Raft model. The human states them; PROOF.bend
# proves them. model.bend is the model; spec.bend has the helpers the laws
# are stated with. A law over `Reach<s>` holds in every state that some
# sequence of events reaches from the initial state; a law over any `s`
# holds even in states no trace reaches. A `+` or `-` on a variable only
# says whether a proof may read it at run time; it never changes what a law
# says.

import Base
import ./model.bend as M
import ./spec.bend as S

# Phase 1: one laptop at a time
# =============================

# LAW 1: a laptop's term never decreases. For any state and any event,
# every laptop's term after the step is at least its term before.
law term_never_decreases:
  for +s: M.St
  for ev: M.Ev
  for +h: M.Host
  S.T(Nat.is_le(M.term_of(M.get(s, h)), M.term_of(M.get(M.step(s, ev), h))))

# LAW 2: a laptop never votes for two candidates in one term. In every
# reachable state, any two votes in the history given by the same laptop in
# the same term went to the same candidate. This covers crashes (the vote
# slot is on disk), failed vote writes, and a candidate's vote for itself.
law one_vote_per_term:
  for +s: M.St
  for r: M.Reach<s>
  for i: Nat
  for j: Nat
  S.T(S.same_vote(S.nth_grant(S.grants(s), i), S.nth_grant(S.grants(s), j)))

# LAW 3: a pre-vote changes no persistent state. Delivering a pre-vote
# request leaves every laptop's disk (term, vote slot, log) as it was.
law prevote_keeps_disks:
  for +s: M.St
  for +i: Nat
  for ok1: Bool
  for ok2: Bool
  for h: M.Host
  for w: S.T(S.is_prevote(M.nth(M.net_of(s), i)))
  {M.disk_of(M.get(M.step(s, M.Deliver{i, ok1, ok2}), h)) == M.disk_of(M.get(s, h)) : M.Disk}

# LAW 4: a vote is only granted to an up-to-date candidate. Whatever a
# laptop's state, an answer to a vote or pre-vote request grants only when
# the candidate's last term and seq are at least as up to date as this log.
law vote_needs_up_to_date:
  for self: M.Host
  for nd: M.Node
  for gh: M.Ghost
  for from: M.Host
  for pre: Bool
  for asked: Nat
  for clog: List<&2, M.Entry>
  for ok1: Bool
  for ok2: Bool
  S.T(S.imp(S.granted_in(S.out_msgs(M.handle_vote(self, nd, gh, from, pre, asked, clog, ok1, ok2))),
            M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd))))

# LAW 4 (history): every vote ever given in a reachable state went to a
# candidate at least as up to date as the voter was when it voted.
law votes_went_up_to_date:
  for +s: M.St
  for r: M.Reach<s>
  S.T(S.all_up_to_date(S.grants(s)))

# LAW 5: a leader only advances its commit index to an entry of its own
# term. For any state and event, when a laptop's commit index goes up, that
# laptop leads after the step, and its log's entry at the new index was
# made in its current term (the Figure 8 rule).
law commit_only_own_term:
  for +s: M.St
  for ev: M.Ev
  for +h: M.Host
  S.T(S.imp(Nat.is_lt(M.committed_of(M.get(s, h)), M.committed_of(M.get(M.step(s, ev), h))),
            M.is_leader(M.role_of(M.get(M.step(s, ev), h)))
              && M.opt_eq(M.entry_term(M.log_of(M.get(M.step(s, ev), h)),
                                       M.committed_of(M.get(M.step(s, ev), h))),
                          Some{M.term_of(M.get(M.step(s, ev), h))})))

# Phase 2: elections
# ==================

# LAW 6: at most one leader per term. In every reachable state, any two
# election wins in the history in the same term were won by the same laptop.
# (A laptop records a win exactly when it becomes Leader, and a Leader's term
# cannot change while it leads, so this covers every moment of leadership.)
law one_leader_per_term:
  for +s: M.St
  for r: M.Reach<s>
  for i: Nat
  for j: Nat
  S.T(S.same_leader(S.nth_leader(S.leaders(s), i), S.nth_leader(S.leaders(s), j)))

# Phase 3: logs and commits
# =========================

# LAW 7: log matching. In every reachable state, take any two laptops' logs
# and any seq both logs reach: if the entries at that seq have the same term,
# the two logs are the same entries all the way up to that seq.
law log_matching:
  for +s: M.St
  for r: M.Reach<s>
  for +h1: M.Host
  for +h2: M.Host
  S.T(S.logs_match(M.log_of(M.get(s, h1)), M.log_of(M.get(s, h2))))

# LAW 8: no committed entry is ever lost. In every reachable state, take any
# commit in the history (the leader's log up to the committed seq, in the
# leader's term) and any election win of a later term: the committed entries
# are the oldest entries of the log the winner won with.
law leaders_hold_commits:
  for +s: M.St
  for r: M.Reach<s>
  S.T(S.leaders_hold_commits(S.commits(s), S.leaders(s)))

# LAW 9: no lap is counted twice. In every reachable state, no laptop's log
# holds two writes with the same request id, so running a log applies each
# client write (a lap) at most once.
law no_lap_counted_twice:
  for +s: M.St
  for r: M.Reach<s>
  for +h: M.Host
  S.T(S.reqs_unique(M.log_of(M.get(s, h))))
