# The proofs of LAWS.bend. Each law is filled by a def of the same name;
# the shared lemmas live in lemmas.bend.

import Base
import ./model.bend as M
import ./spec.bend as S
import ./LAWS.bend as Laws
import ./lemmas.bend as L

# LAW 1: each handler keeps a lower bound of the term (lemmas.bend, "Law 1"),
# and a step changes only the laptop that acted or received the message.
def Laws.term_never_decreases(s, ev, h):
  match ev:
    case M.Act{+n, +inp}:
      L.run_le(s, n, M.handle(n, M.get(s, n), M.gh_of(s), inp), M.net_of(s), h,
        L.term_handle(n, M.get(s, n), M.gh_of(s), inp))
    case M.Deliver{+i, +ok1, +ok2}:
      L.deliver_le(s, i, ok1, ok2, M.nth(M.net_of(s), i), h)
    case M.Drop{i}:
      L.setnet_le(s, M.remove(M.net_of(s), i), h)
    case M.Dup{i}:
      L.setnet_le(s, M.dup(M.net_of(s), i), h)

# LAW 2: the invariant (lemmas.bend, "Law 2") holds in every reachable state;
# its pairwise part says any two votes agree.
def Laws.one_vote_per_term(s, r, i, j):
  L.pw_nth(S.grants(s), i, j, L.inv_pw(s, L.inv_reach(s, r)))

# LAW 3: the pre-vote request's handler answers and changes nothing; the
# other laptops are untouched.
def Laws.prevote_keeps_disks(s, i, ok1, ok2, h, w):
  L.pv_deliver(s, i, ok1, ok2, M.nth(M.net_of(s), i), h, w)

# LAW 4: each refusal grants nothing; a pre-vote and a stored vote grant only
# with the up-to-date test passed.
def Laws.vote_needs_up_to_date(self, nd, gh, from, pre, asked, clog, ok1, ok2):
  match nd:
    case M.Node{+d, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      L.u_alive(self, M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, from, pre, asked, clog, ok1, ok2,
        M.alive(M.Mem{r, ld, f, c, p, e, pa, pb, pc}), ld)

# LAW 4 (history): part of the law 2 invariant.
def Laws.votes_went_up_to_date(s, r):
  L.inv_utd(s, L.inv_reach(s, r))

# LAW 5: through any handler the commit index stays put, except in
# advance_commit, which only a leader reaches and which commits only an
# entry of the leader's term; a step changes only the laptop that acted.
def Laws.commit_only_own_term(s, ev, h):
  match ev:
    case M.Act{+n, +inp}:
      L.k_run(s, n, M.handle(n, M.get(s, n), M.gh_of(s), inp), M.net_of(s), h,
        L.k_handle(n, M.get(s, n), M.gh_of(s), inp, M.committed_of(M.get(s, n)),
          L.le_refl(M.committed_of(M.get(s, n)))))
    case M.Deliver{+i, +ok1, +ok2}:
      L.k_deliver(s, i, ok1, ok2, M.nth(M.net_of(s), i), h)
    case M.Drop{i}:
      L.k_setnet(s, M.remove(M.net_of(s), i), h)
    case M.Dup{i}:
      L.k_setnet(s, M.dup(M.net_of(s), i), h)

# LAW 6: every win in the history has the winner's own vote and one more
# laptop's vote in its term (lemmas.bend, "Law 6"). Two wins in one term
# therefore share a voter, and by law 2 that voter named one candidate.
def Laws.one_leader_per_term(s, r, i, j):
  L.l6_final(s, i, j, L.inv26_reach(s, r))

# LAW 7: every log, the leader's log with its pending write, and every
# append request's entries on its base are chains of the ghost table's
# records, and two records with the same length and term are one list
# (lemmas.bend, "Law 7"). Two entries at one seq with one term are then the
# same record, so the logs below them are the same.
def Laws.log_matching(s, r, h1, h2):
  L.l7_final(s, h1, h2, L.inv267_reach(s, r))

# LAW 8: a commit's prefix lies below the logs of the two laptops the leader
# counted, and every vote they give in a later term lies above it; a winner
# of a later term has one of them as a voter, and its own log is at least as
# up to date as that voter's, so it holds the prefix too (lemmas.bend,
# "Law 8"). Leaders keep their progress records, and append answers on the
# network, true of the followers' logs, so a commit only counts laptops that
# really hold the prefix.
def Laws.leaders_hold_commits(s, r):
  L.l8_final(s, L.inv2678_reach(s, r))

# LAW 9: every record in the ghost table has a top write whose request id is
# in no entry below it, since a leader checks its log for the id before it
# writes (lemmas.bend, "Law 9"). Every log is a chain of records (law 7), so
# no log holds one request id twice.
def Laws.no_lap_counted_twice(s, r, h):
  L.l9_final(s, h, L.inv2678_reach(s, r))
