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
