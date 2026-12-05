# A race in maintenance.rs: a laptop that checked is_leader() and then lost
# the leadership still writes a log entry, in the new leader's term.
# This file models the code before the fix (FINDINGS.md, finding 1); the
# fixed code checks the role under the raft lock as it writes (lead_db).
#
# The model in ../model.bend leaves maintenance writes out. This file adds
# them, exactly as maintain() does them:
# - MaintCheck: maintain() starts; it goes on only if is_leader() holds;
# - MaintWrite: refresh_addresses() (add_member, no check) or
#   log_reachability() (checks leader_alive() only) runs log::record, which
#   seals an entry with epoch = the term on disk and seq = head + 1;
# - MaintDone: maintain() ends.
# Nothing re-checks the role under the raft lock between the check and the
# write, so any other event may happen in between.
#
# Then it runs one trace, and proves that after it law 7 (log matching) and
# law 8 (every later leader holds every committed entry) are false. The
# trace uses no failed disk write and no lost message beyond those dropped
# to model a laptop being cut off.

import Base
import ../model.bend as M
import ../spec.bend as S

type XEv is Data:
  Plain{ev: M.Ev}
  MaintCheck{n: M.Host}
  MaintWrite{n: M.Host, alive_check: Bool}
  MaintDone{n: M.Host}

# the cluster, and the laptops whose maintain() passed is_leader()
type XSt is Data:
  XSt{s: M.St, armed: List<&2, M.Host>}

def is_in(+h: M.Host, xs: List<&2, M.Host>) -> Bool:
  match xs:
    case Nil{}:
      False{}
    case x <> r:
      M.Host.eq(x, h) || is_in(h, r)

def drop_h(+h: M.Host, xs: List<&2, M.Host>) -> List<&2, M.Host>:
  match xs:
    case Nil{}:
      []
    case +x <> +r:
      Bool.pick(List<&2, M.Host>, M.Host.eq(x, h), drop_h(h, r), x <> drop_h(h, r))

# log::record: the new entry gets the term on disk and seq head + 1.
# Its request is None, so it carries no request id; NewLeader is the model's
# only entry kind without one.
def maint_write(+s: M.St, +n: M.Host) -> M.St:
  +nd = M.get(s, n)
  +gh = M.gh_of(s)
  +e = {M.Entry{M.term_of(nd), M.fresh_id(gh), M.NewLeader{}} : M.Entry}
  M.run(s, n, M.Out{M.set_log(nd, e <> M.log_of(nd)), [], M.add_entry(gh, e <> M.log_of(nd))}, M.net_of(s))

def write_if(+s: M.St, +n: M.Host, go: Bool) -> M.St:
  match go:
    case True{}:
      maint_write(s, n)
    case False{}:
      s

def xstep(x: XSt, e: XEv) -> XSt:
  XSt{+s, +armed} = x
  match e:
    case Plain{ev}:
      XSt{M.step(s, ev), armed}
    case MaintCheck{+n}:
      XSt{s, Bool.pick(List<&2, M.Host>, M.is_leader(M.role_of(M.get(s, n))), n <> armed, armed)}
    case MaintWrite{+n, chk}:
      XSt{write_if(s, n, is_in(n, armed) && (Bool.not(chk) || M.alive(M.mem_of(M.get(s, n))))), armed}
    case MaintDone{+n}:
      XSt{s, drop_h(n, armed)}

def xrun(evs: List<&2, XEv>, x: XSt) -> XSt:
  match evs:
    case Nil{}:
      x
    case e <> t:
      xrun(t, xstep(x, e))

def T() -> Bool:
  True{}

def A() -> M.Host:
  M.HA{}

def B() -> M.Host:
  M.HB{}

def C() -> M.Host:
  M.HC{}

def act(+n: M.Host, +i: M.Inp) -> XEv:
  Plain{M.Act{n, i}}

def dlv(+i: Nat) -> XEv:
  Plain{M.Deliver{i, T(), T()}}

def drp(+i: Nat) -> XEv:
  Plain{M.Drop{i}}

# The steps match the trace in ../FINDINGS.md.
def race() -> List<&2, XEv>:
  [
    # 1. A wins term 1 (B votes) and stores its first entry on B and C.
    act(A(), M.Timeout{}), dlv(0n), drp(1n), dlv(0n),
    act(A(), M.Campaign{T(), T()}), dlv(0n), drp(1n), dlv(0n),
    act(A(), M.EndVote{T()}),
    act(A(), M.Send{B(), 5n}), dlv(0n), dlv(0n), act(A(), M.Send{B(), 5n}), dlv(0n), dlv(0n),
    act(A(), M.Send{C(), 5n}), dlv(0n), dlv(0n), act(A(), M.Send{C(), 5n}), dlv(0n), dlv(0n),
    # 2. A is cut off. B and C stop hearing it, and B wins term 2 (C votes).
    act(B(), M.Expire{}), act(C(), M.Expire{}),
    act(B(), M.Timeout{}), drp(0n), dlv(0n), dlv(0n),
    act(B(), M.Campaign{T(), T()}), drp(0n), dlv(0n), dlv(0n),
    act(B(), M.EndVote{T()}),
    # 3. A's maintain() starts while A still leads term 1 ...
    MaintCheck{A()},
    # ... B's heartbeat reaches A, so A follows B in term 2 ...
    act(B(), M.Send{A(), 5n}), dlv(0n), drp(0n),
    # ... and maintain() goes on: add_member (A's address changed after
    # the network came back) and log_reachability (B and C are reachable
    # again) each seal an entry of term 2.
    MaintWrite{A(), False{}}, MaintWrite{A(), True{}}, MaintDone{A()},
    # 4. B stores its own term-2 entry on C, then a lap (request 7), and
    # commits both.
    act(B(), M.Send{C(), 5n}), dlv(0n), dlv(0n), act(B(), M.Send{C(), 5n}), dlv(0n), dlv(0n),
    act(B(), M.ClientWrite{7n}), act(B(), M.Send{C(), 5n}), dlv(0n), dlv(0n),
    act(B(), M.ConfirmOk{}),
    # 5. B crashes. A and C stop hearing it; A wins term 3 with C's vote,
    # because A's log (3 entries, last of term 2) looks as up to date as C's.
    act(B(), M.Crash{}), act(A(), M.Expire{}), act(C(), M.Expire{}),
    act(A(), M.Timeout{}), drp(0n), dlv(0n), dlv(0n),
    act(A(), M.Campaign{T(), T()}), drp(0n), dlv(0n), dlv(0n),
    act(A(), M.EndVote{T()}),
    # 6. A's first append to C finds that C's log differs at seq 3, so A
    # marks C for a full resync from A's copy, which drops the lap.
    act(A(), M.Send{C(), 5n}), dlv(0n), dlv(0n)
  ]

def xs_of(x: XSt) -> M.St:
  XSt{s, armed} = x
  s

def final() -> M.St:
  xs_of(xrun(race(), XSt{M.init(), []}))

# The same events without the maintenance writes, for contrast.
def plain(evs: List<&2, XEv>) -> List<&2, XEv>:
  match evs:
    case Nil{}:
      []
    case MaintWrite{n, c} <> t:
      plain(t)
    case e <> t:
      e <> plain(t)

def final_plain() -> M.St:
  xs_of(xrun(plain(race()), XSt{M.init(), []}))

# some commit record has this term and seq
def has_commit(cs: List<&2, M.Commit>, +t: Nat, +q: Nat) -> Bool:
  match cs:
    case Nil{}:
      False{}
    case M.Commit{ct, cq, p, q1, q2} <> r:
      (Nat.is_eq(ct, t) && Nat.is_eq(cq, q)) || has_commit(r, t, q)

# What happened: B committed seq 3 (the lap) in term 2 ...
law b_committed_the_lap:
  S.T(has_commit(S.commits(final()), 2n, 3n))
def b_committed_the_lap():
  Unit{}

# ... A leads term 3 ...
law a_leads_term_3:
  S.T(M.is_leader(M.role_of(M.get(final(), A()))) && Nat.is_eq(M.term_of(M.get(final(), A())), 3n))
def a_leads_term_3():
  Unit{}

# ... and A will now resync C from its own copy.
law a_resyncs_c:
  S.T(M.peer_resync(M.peer_of(M.mem_of(M.get(final(), A())), C())))
def a_resyncs_c():
  Unit{}

# LAW 7 fails: A and C both hold an entry with seq 3 and epoch 2, and they
# are different entries.
law race_breaks_log_matching:
  S.T(Bool.not(S.logs_match(M.log_of(M.get(final(), A())), M.log_of(M.get(final(), C())))))
def race_breaks_log_matching():
  Unit{}

# LAW 8 fails: A won term 3 without the lap B committed in term 2.
law race_loses_a_commit:
  S.T(Bool.not(S.leaders_hold_commits(S.commits(final()), S.leaders(final()))))
def race_loses_a_commit():
  Unit{}

# Without the two maintenance writes, both laws hold after the same events:
# C refuses A's election, because A's log is behind.
law plain_keeps_log_matching:
  S.T(S.logs_match(M.log_of(M.get(final_plain(), A())), M.log_of(M.get(final_plain(), C()))))
def plain_keeps_log_matching():
  Unit{}

law plain_keeps_commits:
  S.T(S.leaders_hold_commits(S.commits(final_plain()), S.leaders(final_plain())))
def plain_keeps_commits():
  Unit{}
