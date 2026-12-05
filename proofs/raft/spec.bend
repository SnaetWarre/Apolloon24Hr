# Helpers the laws are stated with. Keep this file fixed with LAWS.bend:
# a law must not lean on an editable helper to say what it means.

import Base
import ./model.bend as M

# T(b): the truth of a Bool as a type (Unit when it holds, Empty when not)
def T(b: Bool) -> Data:
  match b:
    case True{}:
      Unit
    case False{}:
      Empty

# a implies b
def imp(a: Bool, b: Bool) -> Bool:
  Bool.not(a) || b

def grants(s: M.St) -> List<&2, M.Grant>:
  M.St{a, b, c, net, M.Ghost{gs, ls, cs, tb}} = s
  gs

# the i-th vote in the history (None past its end)
def nth_grant(xs: List<&2, M.Grant>, i: Nat) -> Maybe<&2, M.Grant>:
  match xs i:
    case Nil{} j:
      None{}
    case g <> t 0n:
      Some{g}
    case g <> t 1n+j:
      nth_grant(t, j)

# two votes by the same laptop in the same term went to the same candidate
def same_vote(x: Maybe<&2, M.Grant>, y: Maybe<&2, M.Grant>) -> Bool:
  match x y:
    case Some{M.Grant{v1, t1, c1, l1, k1}} Some{M.Grant{v2, t2, c2, l2, k2}}:
      imp(M.Host.eq(v1, v2) && Nat.is_eq(t1, t2), M.Host.eq(c1, c2))
    case x y:
      True{}

def is_prevote(m: Maybe<&2, M.Msg>) -> Bool:
  match m:
    case Some{M.VoteReq{from, to, pre, t, clog}}:
      pre
    case m:
      False{}

def out_msgs(o: M.Out) -> List<&2, M.Msg>:
  M.Out{nd, msgs, gh} = o
  msgs

# some message in the list is a vote answer that grants
def granted_in(xs: List<&2, M.Msg>) -> Bool:
  match xs:
    case Nil{}:
      False{}
    case M.VoteRep{from, to, pre, asked, t, granted, ldr} <> r:
      granted || granted_in(r)
    case m <> r:
      granted_in(r)

# every vote in the list went to a candidate whose log (as sent) was at least
# as up to date as the voter's log when it voted
def all_up_to_date(xs: List<&2, M.Grant>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case M.Grant{v, t, c, vlog, +clog} <> r:
      M.up_to_date(M.head_epoch(clog), M.len(clog), vlog) && all_up_to_date(r)

def leaders(s: M.St) -> List<&2, M.LeaderRec>:
  M.St{a, b, c, net, M.Ghost{gs, ls, cs, tb}} = s
  ls

# the i-th election win in the history (None past its end)
def nth_leader(xs: List<&2, M.LeaderRec>, i: Nat) -> Maybe<&2, M.LeaderRec>:
  match xs i:
    case Nil{} j:
      None{}
    case l <> t 0n:
      Some{l}
    case l <> t 1n+j:
      nth_leader(t, j)

# two wins in the same term were won by the same laptop
def same_leader(x: Maybe<&2, M.LeaderRec>, y: Maybe<&2, M.LeaderRec>) -> Bool:
  match x y:
    case Some{M.LeaderRec{h1, t1, w1}} Some{M.LeaderRec{h2, t2, w2}}:
      imp(Nat.is_eq(t1, t2), M.Host.eq(h1, h2))
    case x y:
      True{}

# Logs (phase 3)
# --------------

# two entries are the same entry (an id names one entry)
def same_entry(x: M.Entry, y: M.Entry) -> Bool:
  match x y:
    case M.Entry{e1, i1, k1} M.Entry{e2, i2, k2}:
      Nat.is_eq(e1, e2) && Nat.is_eq(i1, i2)

def same_log(xs: List<&2, M.Entry>, ys: List<&2, M.Entry>) -> Bool:
  match xs ys:
    case Nil{} Nil{}:
      True{}
    case x <> r1 y <> r2:
      same_entry(x, y) && same_log(r1, r2)
    case xs ys:
      False{}

# p is the oldest len(p) entries of l
def is_prefix(+p: List<&2, M.Entry>, +l: List<&2, M.Entry>) -> Bool:
  Nat.is_le(M.len(p), M.len(l)) && same_log(p, M.upto(l, M.len(p)))

# two logs of one length: from the newest place where the epochs agree down,
# the logs are the same
def lm_eq(xs: List<&2, M.Entry>, ys: List<&2, M.Entry>) -> Bool:
  match xs ys:
    case M.Entry{+e1, +i1, +k1} <> +r1 M.Entry{+e2, +i2, +k2} <> +r2:
      Bool.pick(Bool, Nat.is_eq(e1, e2),
        same_log(M.Entry{e1, i1, k1} <> r1, M.Entry{e2, i2, k2} <> r2), lm_eq(r1, r2))
    case xs ys:
      True{}

# log matching for two logs: an entry with the same seq and epoch in both
# means the logs are the same up to that seq
def logs_match(+l1: List<&2, M.Entry>, +l2: List<&2, M.Entry>) -> Bool:
  lm_eq(M.upto(l1, Nat.min(M.len(l1), M.len(l2))), M.upto(l2, Nat.min(M.len(l1), M.len(l2))))

def commits(s: M.St) -> List<&2, M.Commit>:
  M.St{a, b, c, net, M.Ghost{gs, ls, cs, tb}} = s
  cs

# a leader of a later term won holding the committed prefix
def holds_commit(c: M.Commit, l: M.LeaderRec) -> Bool:
  match c l:
    case M.Commit{ct, cs, +p, q1, q2} M.LeaderRec{h, lt, +w}:
      imp(Nat.is_lt(ct, lt), is_prefix(p, w))

def holds_all(+c: M.Commit, ls: List<&2, M.LeaderRec>) -> Bool:
  match ls:
    case Nil{}:
      True{}
    case l <> r:
      holds_commit(c, l) && holds_all(c, r)

# every leader holds every entry committed in an earlier term
def leaders_hold_commits(cs: List<&2, M.Commit>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match cs:
    case Nil{}:
      True{}
    case c <> r:
      holds_all(c, ls) && leaders_hold_commits(r, ls)

# a write's request id is in no entry below it (a new leader's empty entry
# carries no request id)
def req_fresh(k: M.EKind, +t: List<&2, M.Entry>) -> Bool:
  match k:
    case M.NewLeader{}:
      True{}
    case M.Write{q}:
      Bool.not(M.has_req(t, q))

# no two writes in the log carry the same request id
def reqs_unique(xs: List<&2, M.Entry>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case M.Entry{e, i, k} <> +t:
      req_fresh(k, t) && reqs_unique(t)
