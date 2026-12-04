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
