# Lemmas for PROOF.bend: a small kit for Bool truth and Nat order, then
# facts about the model's pieces that several laws share.

import Base
import ./model.bend as M
import ./spec.bend as S

# Bool truth
# ==========

def and_l(+a: Bool, -b: Bool, w: S.T(a && b)) -> S.T(a):
  match a:
    case True{}:
      Unit{}
    case False{}:
      w

def and_r(+a: Bool, -b: Bool, w: S.T(a && b)) -> S.T(b):
  match a:
    case True{}:
      w
    case False{}:
      Empty.absurd(S.T(b), w)

def and_i(+a: Bool, -b: Bool, wa: S.T(a), wb: S.T(b)) -> S.T(a && b):
  match a:
    case True{}:
      wb
    case False{}:
      wa

def or_l(+a: Bool, -b: Bool, w: S.T(a)) -> S.T(a || b):
  match a:
    case True{}:
      Unit{}
    case False{}:
      Empty.absurd(S.T(b), w)

def or_r(+a: Bool, -b: Bool, w: S.T(b)) -> S.T(a || b):
  match a:
    case True{}:
      Unit{}
    case False{}:
      w

def or_e(+a: Bool, -b: Bool, w: S.T(a || b), -P: Type, f: S.T(a) -> P, g: S.T(b) -> P) -> P:
  match a:
    case True{}:
      f(Unit{})
    case False{}:
      g(w)

def not_i(+a: Bool, f: S.T(a) -> Empty) -> S.T(Bool.not(a)):
  match a:
    case True{}:
      f(Unit{})
    case False{}:
      Unit{}

def not_e(+a: Bool, wn: S.T(Bool.not(a)), wa: S.T(a)) -> Empty:
  match a:
    case True{}:
      wn
    case False{}:
      wa

def imp_e(+a: Bool, -b: Bool, wi: S.T(S.imp(a, b)), wa: S.T(a)) -> S.T(b):
  match a:
    case True{}:
      wi
    case False{}:
      Empty.absurd(S.T(b), wa)

def imp_no(+a: Bool, -b: Bool, wn: S.T(Bool.not(a))) -> S.T(S.imp(a, b)):
  match a:
    case True{}:
      Empty.absurd(S.T(S.imp(True{}, b)), wn)
    case False{}:
      Unit{}

def imp_yes(+a: Bool, -b: Bool, wb: S.T(b)) -> S.T(S.imp(a, b)):
  match a:
    case True{}:
      wb
    case False{}:
      Unit{}

# from {True == b} or {False == b}
def t_of(-b: Bool, e: {True{} == b : Bool}) -> S.T(b):
  %e : S.T(_)
  Unit{}

def f_of(-b: Bool, e: {False{} == b : Bool}) -> S.T(Bool.not(b)):
  %e : S.T(Bool.not(_))
  Unit{}

# split on a Bool, remembering which way it went
def bool_case(+b: Bool, -P: Bool -> Type, t: S.T(b) -> P(True{}),
  f: S.T(Bool.not(b)) -> P(False{})) -> P(b):
  match b:
    case True{}:
      t(Unit{})
    case False{}:
      f(Unit{})

def pick_case(-A: Type, -P: A -> Type, +c: Bool, -a: A, -b: A,
  t: S.T(c) -> P(a), f: S.T(Bool.not(c)) -> P(b)) -> P(Bool.pick(A, c, a, b)):
  match c:
    case True{}:
      t(Unit{})
    case False{}:
      f(Unit{})

# Nat order
# =========

def le_zero(n: Nat) -> S.T(Nat.is_le(0n, n)):
  match n:
    case 0n:
      Unit{}
    case 1n+p:
      Unit{}

def le_refl(n: Nat) -> S.T(Nat.is_le(n, n)):
  match n:
    case 0n:
      Unit{}
    case 1n+p:
      le_refl(p)

def le_trans(a: Nat, b: Nat, c: Nat, ab: S.T(Nat.is_le(a, b)), bc: S.T(Nat.is_le(b, c)))
  -> S.T(Nat.is_le(a, c)):
  match a b c:
    case 0n b0 c0:
      le_zero(c0)
    case 1n+ap 0n c0:
      Empty.absurd(S.T(Nat.is_le(1n+ap, c0)), ab)
    case 1n+ap 1n+bp 0n:
      Empty.absurd(S.T(Nat.is_le(1n+ap, 0n)), bc)
    case 1n+ap 1n+bp 1n+cp:
      le_trans(ap, bp, cp, ab, bc)

def le_succ(n: Nat) -> S.T(Nat.is_le(n, 1n+n)):
  match n:
    case 0n:
      Unit{}
    case 1n+p:
      le_succ(p)

def gt_le(a: Nat, b: Nat, w: S.T(Nat.is_gt(a, b))) -> S.T(Nat.is_le(b, a)):
  match a b:
    case 0n 0n:
      Unit{}
    case 0n 1n+bp:
      Empty.absurd(S.T(Nat.is_le(1n+bp, 0n)), w)
    case 1n+ap 0n:
      Unit{}
    case 1n+ap 1n+bp:
      gt_le(ap, bp, w)

def gt_lt(a: Nat, b: Nat, w: S.T(Nat.is_gt(a, b))) -> S.T(Nat.is_lt(b, a)):
  match a b:
    case 0n 0n:
      Empty.absurd(S.T(Nat.is_lt(0n, 0n)), w)
    case 0n 1n+bp:
      Empty.absurd(S.T(Nat.is_lt(1n+bp, 0n)), w)
    case 1n+ap 0n:
      Unit{}
    case 1n+ap 1n+bp:
      gt_lt(ap, bp, w)

def lt_le(a: Nat, b: Nat, w: S.T(Nat.is_lt(a, b))) -> S.T(Nat.is_le(a, b)):
  match a b:
    case 0n b0:
      le_zero(b0)
    case 1n+ap 0n:
      Empty.absurd(S.T(Nat.is_le(1n+ap, 0n)), w)
    case 1n+ap 1n+bp:
      lt_le(ap, bp, w)

# not a < b gives b <= a
def nlt_le(a: Nat, b: Nat, w: S.T(Bool.not(Nat.is_lt(a, b)))) -> S.T(Nat.is_le(b, a)):
  match a b:
    case 0n 0n:
      Unit{}
    case 0n 1n+bp:
      Empty.absurd(S.T(Nat.is_le(1n+bp, 0n)), w)
    case 1n+ap 0n:
      Unit{}
    case 1n+ap 1n+bp:
      nlt_le(ap, bp, w)

# not a > b gives a <= b
def ngt_le(a: Nat, b: Nat, w: S.T(Bool.not(Nat.is_gt(a, b)))) -> S.T(Nat.is_le(a, b)):
  match a b:
    case 0n b0:
      le_zero(b0)
    case 1n+ap 0n:
      Empty.absurd(S.T(Nat.is_le(1n+ap, 0n)), w)
    case 1n+ap 1n+bp:
      ngt_le(ap, bp, w)

def eq_refl(n: Nat) -> S.T(Nat.is_eq(n, n)):
  match n:
    case 0n:
      Unit{}
    case 1n+p:
      eq_refl(p)

def eq_sound(a: Nat, b: Nat, w: S.T(Nat.is_eq(a, b))) -> {a == b : Nat}:
  match a b:
    case 0n 0n:
      {==}
    case 0n 1n+bp:
      Empty.absurd({0n == 1n+bp : Nat}, w)
    case 1n+ap 0n:
      Empty.absurd({1n+ap == 0n : Nat}, w)
    case 1n+ap 1n+bp:
      %eq_sound(ap, bp, w) : {1n+ap == 1n+_ : Nat}
      {==}

def eq_le(a: Nat, b: Nat, w: S.T(Nat.is_eq(a, b))) -> S.T(Nat.is_le(a, b)):
  match a b:
    case 0n b0:
      le_zero(b0)
    case 1n+ap 0n:
      Empty.absurd(S.T(Nat.is_le(1n+ap, 0n)), w)
    case 1n+ap 1n+bp:
      eq_le(ap, bp, w)

def ge_refl(n: Nat) -> S.T(Nat.is_ge(n, n)):
  match n:
    case 0n:
      Unit{}
    case 1n+p:
      ge_refl(p)

def heq_refl(h: M.Host) -> S.T(M.Host.eq(h, h)):
  match h:
    case M.HA{}:
      Unit{}
    case M.HB{}:
      Unit{}
    case M.HC{}:
      Unit{}

def heq_sound(a: M.Host, b: M.Host, w: S.T(M.Host.eq(a, b))) -> {a == b : M.Host}:
  match a b:
    case M.HA{} M.HA{}:
      {==}
    case M.HA{} M.HB{}:
      Empty.absurd({M.HA{} == M.HB{} : M.Host}, w)
    case M.HA{} M.HC{}:
      Empty.absurd({M.HA{} == M.HC{} : M.Host}, w)
    case M.HB{} M.HA{}:
      Empty.absurd({M.HB{} == M.HA{} : M.Host}, w)
    case M.HB{} M.HB{}:
      {==}
    case M.HB{} M.HC{}:
      Empty.absurd({M.HB{} == M.HC{} : M.Host}, w)
    case M.HC{} M.HA{}:
      Empty.absurd({M.HC{} == M.HA{} : M.Host}, w)
    case M.HC{} M.HB{}:
      Empty.absurd({M.HC{} == M.HB{} : M.Host}, w)
    case M.HC{} M.HC{}:
      {==}

# Law 1: terms only go up
# =======================
# Each lemma follows one stage of a handler and carries a lower bound lo of
# the term through it: lo <= term before gives lo <= term after.

def onode(o: M.Out) -> M.Node:
  M.Out{nd, msgs, gh} = o
  nd

def TL(lo: Nat, nd: M.Node) -> Data:
  S.T(Nat.is_le(lo, M.term_of(nd)))

def tl_set_elect(-lo: Nat, nd: M.Node, -x: M.Elect, w: TL(lo, nd)) -> TL(lo, M.set_elect(nd, x)):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def tl_to_follower(-lo: Nat, nd: M.Node, -ld: Maybe<&2, M.Host>, w: TL(lo, nd)) -> TL(lo, M.to_follower(nd, ld)):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}}:
      w

# become_follower(t2): the term is t2 or stays
def tl_bf(-lo: Nat, nd: M.Node, -t2: Nat, -ld: Maybe<&2, M.Host>, ok: Bool,
  w1: TL(lo, nd), w2: S.T(Nat.is_le(lo, t2))) -> TL(lo, M.become_follower(nd, t2, ld, ok)):
  match nd ok:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} True{}:
      w2
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} False{}:
      w1

# become_follower to a term at least the current one keeps any bound
def tl_bf_up(+lo: Nat, +nd: M.Node, +t2: Nat, -ld: Maybe<&2, M.Host>, ok: Bool,
  +w1: TL(lo, nd), up: S.T(Nat.is_le(M.term_of(nd), t2))) -> TL(lo, M.become_follower(nd, t2, ld, ok)):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}}:
      tl_bf(lo, M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}}, t2, ld, ok,
        w1, le_trans(lo, t, t2, w1, up))

def tl_commit_go(-lo: Nat, -self: M.Host, nd: M.Node, -gh: M.Ghost, -c: Nat, -m1: Nat, good: Bool,
  w: TL(lo, nd)) -> TL(lo, onode(M.commit_go(self, nd, gh, c, m1, good))):
  match nd good:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c0, p, e, pa, pb, pc}} True{}:
      w
    case nd0 False{}:
      w

def tl_advance(-lo: Nat, +self: M.Host, +nd: M.Node, -gh: M.Ghost, w: TL(lo, nd))
  -> TL(lo, onode(M.advance_commit(self, nd, gh))):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      tl_commit_go(lo, self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh,
        M.mid(M.len(l), M.match_or0(M.peer_of(M.Mem{r, ld, f, c, p, e, pa, pb, pc}, M.other1(self))),
                         M.match_or0(M.peer_of(M.Mem{r, ld, f, c, p, e, pa, pb, pc}, M.other2(self)))),
        M.match_or0(M.peer_of(M.Mem{r, ld, f, c, p, e, pa, pb, pc}, M.other1(self))),
        M.opt_eq(M.entry_term(l, M.mid(M.len(l),
                   M.match_or0(M.peer_of(M.Mem{r, ld, f, c, p, e, pa, pb, pc}, M.other1(self))),
                   M.match_or0(M.peer_of(M.Mem{r, ld, f, c, p, e, pa, pb, pc}, M.other2(self))))), Some{t}),
        w)

def imp_refl(+a: Bool) -> S.T(S.imp(a, a)):
  match a:
    case True{}:
      Unit{}
    case False{}:
      Unit{}

def imp_and_r(+a: Bool, +b: Bool) -> S.T(S.imp(a && b, b)):
  match a b:
    case True{} True{}:
      Unit{}
    case True{} False{}:
      Unit{}
    case False{} b0:
      Unit{}

def ge_le(a: Nat, b: Nat, w: S.T(Nat.is_ge(a, b))) -> S.T(Nat.is_le(b, a)):
  match a b:
    case 0n 0n:
      Unit{}
    case 0n 1n+bp:
      Empty.absurd(S.T(Nat.is_le(1n+bp, 0n)), w)
    case 1n+ap 0n:
      Unit{}
    case 1n+ap 1n+bp:
      ge_le(ap, bp, w)

# not (their < t) means t <= their
def nlt_imp(+their: Nat, +t: Nat) -> S.T(S.imp(Bool.not(Nat.is_lt(their, t)), Nat.is_le(t, their))):
  bool_case(Nat.is_lt(their, t), b => S.T(S.imp(Bool.not(b), Nat.is_le(t, their))),
    y => Unit{},
    n => nlt_le(their, t, n))

def tl_set_contact(-lo: Nat, +nd: M.Node, -h: M.Host, w: TL(lo, nd)) -> TL(lo, M.set_contact(nd, h)):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def tl_set_peer_of(-lo: Nat, +nd: M.Node, -h: M.Host, -x: M.Peer, w: TL(lo, nd)) -> TL(lo, M.set_peer_of(nd, h, x)):
  match nd:
    case M.Node{M.Disk{t, v, l}, m}:
      w

def tl_set_pending(-lo: Nat, +nd: M.Node, -x: Maybe<&2, M.Entry>, w: TL(lo, nd)) -> TL(lo, M.set_pending(nd, x)):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def tl_set_log(-lo: Nat, +nd: M.Node, -x: List<&2, M.Entry>, w: TL(lo, nd)) -> TL(lo, M.set_log(nd, x)):
  match nd:
    case M.Node{M.Disk{t, v, l}, m}:
      w

# Timeout
def tl_timeout_go(-lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, busy: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.timeout_go(self, nd, gh, busy))):
  match busy:
    case True{}:
      w
    case False{}:
      tl_set_elect(lo, nd, M.PreVoting{1n+M.term_of(nd), 0n, False{}}, w)

def tl_timeout(-lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, +w: TL(lo, nd))
  -> TL(lo, onode(M.on_timeout(self, nd, gh))):
  tl_timeout_go(lo, self, nd, gh, M.is_leader(M.role_of(nd)) || Bool.not(M.is_idle(M.elect_of(nd))), w)

# Campaign
def tl_campaign_vote(-lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, ok_vote: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.campaign_vote(self, nd, gh, ok_vote))):
  match nd ok_vote:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} True{}:
      w
    case nd0 False{}:
      w

def tl_campaign_store(+lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, ok_term: Bool, ok_vote: Bool,
  +w: TL(lo, nd)) -> TL(lo, onode(M.campaign_store(self, nd, gh, ok_term, ok_vote))):
  match nd ok_term:
    case M.Node{M.Disk{+t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} True{}:
      tl_campaign_vote(lo, self, M.set_term(M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, 1n+t, True{}),
        gh, ok_vote, le_trans(lo, t, 1n+t, w, le_succ(t)))
    case nd0 False{}:
      w

def tl_campaign_run(+lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, ok_term: Bool, ok_vote: Bool, go: Bool,
  +w: TL(lo, nd)) -> TL(lo, onode(M.campaign_run(self, nd, gh, ok_term, ok_vote, go))):
  match go:
    case True{}:
      tl_campaign_store(lo, self, nd, gh, ok_term, ok_vote, w)
    case False{}:
      w

def tl_campaign_go(+lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, ok_term: Bool, ok_vote: Bool, e: M.Elect,
  +w: TL(lo, nd)) -> TL(lo, onode(M.campaign_go(self, nd, gh, ok_term, ok_vote, e))):
  match e:
    case M.PreVoting{t, +g, +leads}:
      tl_campaign_run(lo, self, M.set_elect(nd, M.Idle{}), gh, ok_term, ok_vote,
        (M.is_follower(M.role_of(nd)) && Bool.not(M.alive(M.mem_of(nd))))
          && (Bool.not(leads) && Nat.is_ge(1n+g, 2n)),
        tl_set_elect(lo, nd, M.Idle{}, w))
    case M.Idle{}:
      w
    case M.Voting{t, vs}:
      w

def tl_campaign(+lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, ok_term: Bool, ok_vote: Bool,
  +w: TL(lo, nd)) -> TL(lo, onode(M.on_campaign(self, nd, gh, ok_term, ok_vote))):
  tl_campaign_go(lo, self, nd, gh, ok_term, ok_vote, M.elect_of(nd), w)

# EndVote
def tl_endvote_won(-lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, ok: Bool, won: Bool, cand: Bool,
  +w: TL(lo, nd)) -> TL(lo, onode(M.endvote_won(self, nd, gh, ok, won, cand))):
  match nd ok won cand:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} True{} True{} c0:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} False{} True{} c0:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} o False{} True{}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} o False{} False{}:
      w

def tl_endvote_go(-lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, ok: Bool, e: M.Elect,
  +w: TL(lo, nd)) -> TL(lo, onode(M.endvote_go(self, nd, gh, ok, e))):
  match e:
    case M.Voting{+t, +vs}:
      tl_endvote_won(lo, self, M.set_elect(nd, M.Idle{}), gh, ok,
        (M.is_candidate(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), t)) && Nat.is_ge(1n+M.hlen(vs), 2n),
        M.is_candidate(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), t),
        tl_set_elect(lo, nd, M.Idle{}, w))
    case M.Idle{}:
      w
    case M.PreVoting{t, g, leads}:
      w

# Send, ClientWrite, the leader's own events, Expire, Crash
def tl_send_go(-lo: Nat, -self: M.Host, -nd: M.Node, -gh: M.Ghost, -to: M.Host, -k: Nat, go: Bool,
  w: TL(lo, nd)) -> TL(lo, onode(M.send_go(self, nd, gh, to, k, go))):
  match go:
    case True{}:
      w
    case False{}:
      w

def tl_write_go(-lo: Nat, +nd: M.Node, -gh: M.Ghost, -req: Nat, go: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.write_go(nd, gh, req, go))):
  match nd go:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} True{}:
      w
    case nd0 False{}:
      w

def tl_confirm_go(-lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, lead: Bool, p: Maybe<&2, M.Entry>,
  +w: TL(lo, nd)) -> TL(lo, onode(M.confirm_go(self, nd, gh, lead, p))):
  match nd lead p:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p0, +e, +pa, +pb, +pc}} True{} Some{+x}:
      tl_advance(lo, self,
        M.set_pending(M.set_log(M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p0, e, pa, pb, pc}}, x <> l), None{}),
        gh, w)
    case nd0 True{} None{}:
      w
    case nd0 False{} p1:
      w

def tl_fail_go(+lo: Nat, +nd: M.Node, -gh: M.Ghost, ok: Bool, go: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.fail_go(nd, gh, ok, go))):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      tl_bf_up(lo, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, 1n+t, None{}, ok, w, le_succ(t))
    case nd0 False{}:
      w

def tl_lead_go(-lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, go: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.lead_go(self, nd, gh, go))):
  match go:
    case True{}:
      tl_advance(lo, self, nd, gh, w)
    case False{}:
      w

def tl_stepdown_go(+lo: Nat, +nd: M.Node, -gh: M.Ghost, go: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.stepdown_go(nd, gh, go))):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      tl_bf_up(lo, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, t, None{}, True{}, w, le_refl(t))
    case nd0 False{}:
      w

def tl_noanswer_go(-lo: Nat, +nd: M.Node, -gh: M.Ghost, -to: M.Host, go: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.noanswer_go(nd, gh, to, go))):
  match nd go:
    case M.Node{M.Disk{t, v, l}, m} True{}:
      w
    case nd0 False{}:
      w

def tl_expire(nd: M.Node) -> TL(M.term_of(nd), M.set_quiet(nd)):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      le_refl(t)

def tl_crash(nd: M.Node) -> TL(M.term_of(nd), M.Node{M.disk_of(nd), M.fresh_mem()}):
  match nd:
    case M.Node{M.Disk{t, v, l}, m}:
      le_refl(t)

def term_handle(+self: M.Host, +nd: M.Node, +gh: M.Ghost, inp: M.Inp)
  -> TL(M.term_of(nd), onode(M.handle(self, nd, gh, inp))):
  match inp:
    case M.Timeout{}:
      tl_timeout(M.term_of(nd), self, nd, gh, le_refl(M.term_of(nd)))
    case M.Campaign{ok_term, ok_vote}:
      tl_campaign(M.term_of(nd), self, nd, gh, ok_term, ok_vote, le_refl(M.term_of(nd)))
    case M.EndVote{ok}:
      tl_endvote_go(M.term_of(nd), self, nd, gh, ok, M.elect_of(nd), le_refl(M.term_of(nd)))
    case M.Send{to, k}:
      tl_send_go(M.term_of(nd), self, nd, gh, to, k, M.is_leader(M.role_of(nd)) && Bool.not(M.Host.eq(to, self)),
        le_refl(M.term_of(nd)))
    case M.ClientWrite{req}:
      tl_write_go(M.term_of(nd), nd, gh, req,
        (M.is_leader(M.role_of(nd)) && M.is_none_entry(M.pending_of(nd))) && Bool.not(M.has_req(M.log_of(nd), req)),
        le_refl(M.term_of(nd)))
    case M.ConfirmOk{}:
      tl_confirm_go(M.term_of(nd), self, nd, gh, M.is_leader(M.role_of(nd)), M.pending_of(nd), le_refl(M.term_of(nd)))
    case M.ConfirmFail{ok}:
      tl_fail_go(M.term_of(nd), nd, gh, ok,
        M.is_leader(M.role_of(nd)) && Bool.not(M.is_none_entry(M.pending_of(nd))), le_refl(M.term_of(nd)))
    case M.Advance{}:
      tl_lead_go(M.term_of(nd), self, nd, gh, M.is_leader(M.role_of(nd)), le_refl(M.term_of(nd)))
    case M.StepDown{}:
      tl_stepdown_go(M.term_of(nd), nd, gh, M.is_leader(M.role_of(nd)), le_refl(M.term_of(nd)))
    case M.NoAnswer{to}:
      tl_noanswer_go(M.term_of(nd), nd, gh, to, M.is_leader(M.role_of(nd)), le_refl(M.term_of(nd)))
    case M.Expire{}:
      tl_expire(nd)
    case M.Crash{}:
      tl_crash(nd)

# handle_vote
def tl_vote_store(-lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, -from: M.Host, -asked: Nat,
  -clog: List<&2, M.Entry>, stored: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.vote_store(self, nd, gh, from, asked, clog, stored))):
  match nd stored:
    case M.Node{M.Disk{t, v, l}, m} True{}:
      w
    case nd0 False{}:
      w

def tl_vote_check(-lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok2: Bool, can: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.vote_check(self, nd, gh, from, asked, clog, ok2, can))):
  match can:
    case True{}:
      tl_vote_store(lo, self, nd, gh, from, asked, clog, ok2 && Nat.is_eq(M.term_of(nd), asked), w)
    case False{}:
      w

def tl_vote_stale(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +utd: Bool, stale: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.vote_stale(self, nd, gh, from, asked, clog, ok1, ok2, utd, stale))):
  match stale:
    case True{}:
      w
    case False{}:
      +nd1 = Bool.pick(M.Node, Nat.is_gt(asked, M.term_of(nd)), M.become_follower(nd, asked, None{}, ok1), nd)
      tl_vote_check(lo, self, nd1, gh, from, asked, clog, ok2,
        utd && M.vote_free(M.voted_for(M.vote_of(nd1), asked), from),
        pick_case(M.Node, z => TL(lo, z), Nat.is_gt(asked, M.term_of(nd)),
          M.become_follower(nd, asked, None{}, ok1), nd,
          hc => tl_bf_up(lo, nd, asked, None{}, ok1, w, gt_le(asked, M.term_of(nd), hc)),
          hn => w))

def tl_vote_pre(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2))):
  match pre:
    case True{}:
      w
    case False{}:
      tl_vote_stale(lo, self, nd, gh, from, asked, clog, ok1, ok2,
        M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)), Nat.is_lt(asked, M.term_of(nd)), w)

def tl_vote_alive(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, live: Bool, ld: Maybe<&2, M.Host>, +w: TL(lo, nd))
  -> TL(lo, onode(M.vote_alive(self, nd, gh, from, pre, asked, clog, ok1, ok2, live, ld))):
  match live ld:
    case True{} Some{l}:
      w
    case True{} None{}:
      tl_vote_pre(lo, self, nd, gh, from, pre, asked, clog, ok1, ok2, w)
    case False{} ld0:
      tl_vote_pre(lo, self, nd, gh, from, pre, asked, clog, ok1, ok2, w)

def tl_vote(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.handle_vote(self, nd, gh, from, pre, asked, clog, ok1, ok2))):
  match nd:
    case M.Node{+d, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      tl_vote_alive(lo, self, M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, from, pre, asked, clog, ok1, ok2,
        M.alive(M.Mem{r, ld, f, c, p, e, pa, pb, pc}), ld, w)

# answers to (pre-)votes
def tl_prerep_count(+lo: Nat, +nd: M.Node, -gh: M.Ghost, +rterm: Nat, -granted: Bool, +ok1: Bool,
  -t: Nat, -g: Nat, -leads: Bool, higher: Bool, hh: S.T(S.imp(higher, Nat.is_gt(rterm, M.term_of(nd)))),
  +w: TL(lo, nd)) -> TL(lo, onode(M.prerep_count(nd, gh, rterm, granted, ok1, t, g, leads, higher))):
  match higher:
    case True{}:
      tl_bf_up(lo, nd, rterm, None{}, ok1, w, gt_le(rterm, M.term_of(nd), hh))
    case False{}:
      tl_set_elect(lo, nd, M.PreVoting{t, Bool.pick(Nat, granted, 1n+g, g), leads}, w)

def tl_prerep_leads(+lo: Nat, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, someone: Bool, hs: S.T(S.imp(someone, Nat.is_ge(rterm, M.term_of(nd)))),
  +w: TL(lo, nd)) -> TL(lo, onode(M.prerep_leads(nd, gh, rterm, granted, ok1, t, g, leads, someone))):
  match someone:
    case True{}:
      tl_set_elect(lo, M.become_follower(nd, rterm, None{}, ok1), M.PreVoting{t, g, True{}},
        tl_bf_up(lo, nd, rterm, None{}, ok1, w, ge_le(rterm, M.term_of(nd), hs)))
    case False{}:
      tl_prerep_count(lo, nd, gh, rterm, granted, ok1, t, g, leads, Nat.is_gt(rterm, M.term_of(nd)),
        imp_refl(Nat.is_gt(rterm, M.term_of(nd))), w)

def tl_prerep_mine(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +g: Nat, +leads: Bool, mine: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, mine))):
  match mine:
    case True{}:
      tl_prerep_leads(lo, nd, gh, rterm, granted, ok1, t, g, leads,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)),
        imp_and_r(M.leads_other(self, ldr), Nat.is_ge(rterm, M.term_of(nd))), w)
    case False{}:
      w

def tl_voterep_count(+lo: Nat, +nd: M.Node, -gh: M.Ghost, -from: M.Host, +rterm: Nat, -granted: Bool, +ok1: Bool,
  -t: Nat, -vs: List<&2, M.Host>, higher: Bool, hh: S.T(S.imp(higher, Nat.is_gt(rterm, M.term_of(nd)))),
  +w: TL(lo, nd)) -> TL(lo, onode(M.voterep_count(nd, gh, from, rterm, granted, ok1, t, vs, higher))):
  match higher:
    case True{}:
      tl_bf_up(lo, nd, rterm, None{}, ok1, w, gt_le(rterm, M.term_of(nd), hh))
    case False{}:
      tl_set_elect(lo, nd, M.Voting{t, Bool.pick(List<&2, M.Host>, granted, from <> vs, vs)}, w)

def tl_voterep_leads(+lo: Nat, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +vs: List<&2, M.Host>, someone: Bool, hs: S.T(S.imp(someone, Nat.is_ge(rterm, M.term_of(nd)))),
  +w: TL(lo, nd)) -> TL(lo, onode(M.voterep_leads(nd, gh, from, rterm, granted, ok1, t, vs, someone))):
  match someone:
    case True{}:
      tl_bf_up(lo, nd, rterm, None{}, ok1, w, ge_le(rterm, M.term_of(nd), hs))
    case False{}:
      tl_voterep_count(lo, nd, gh, from, rterm, granted, ok1, t, vs, Nat.is_gt(rterm, M.term_of(nd)),
        imp_refl(Nat.is_gt(rterm, M.term_of(nd))), w)

def tl_voterep_mine(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, mine: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs, mine))):
  match mine:
    case True{}:
      tl_voterep_leads(lo, nd, gh, from, rterm, granted, ok1, t, vs,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)),
        imp_and_r(M.leads_other(self, ldr), Nat.is_ge(rterm, M.term_of(nd))), w)
    case False{}:
      w

def tl_vote_rep_go(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +rterm: Nat, +granted: Bool, +ldr: Maybe<&2, M.Host>, +ok1: Bool, e: M.Elect, +w: TL(lo, nd))
  -> TL(lo, onode(M.on_vote_rep_go(self, nd, gh, from, pre, asked, rterm, granted, ldr, ok1, e))):
  match e:
    case M.Idle{}:
      w
    case M.PreVoting{+t, +g, +leads}:
      tl_prerep_mine(lo, self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, pre && Nat.is_eq(asked, t), w)
    case M.Voting{+t, +vs}:
      tl_voterep_mine(lo, self, nd, gh, from, rterm, granted, ldr, ok1, t, vs,
        Bool.not(pre) && Nat.is_eq(asked, t), w)

# handle_append
def tl_append_done(-lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, -from: M.Host, -their: Nat,
  res: M.AppRes, +w: TL(lo, nd)) -> TL(lo, onode(M.append_done(self, nd, gh, from, their, res))):
  match nd res:
    case M.Node{M.Disk{t, v, l}, m} M.AppRes{rok, rr, xs}:
      w

def tl_append_resync(-lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, -from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +ok2: Bool, resync: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.append_resync(self, nd, gh, from, their, prev, pid, es, ok2, resync))):
  match resync:
    case True{}:
      w
    case False{}:
      tl_append_done(lo, self, nd, gh, from, their,
        M.append_from_leader(M.log_of(nd), M.term_of(nd), prev, pid, es, ok2), w)

def tl_append_stored(-lo: Nat, -self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +resync: Bool, +ok2: Bool, notstored: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.append_stored(self, nd, gh, from, their, prev, pid, es, resync, ok2, notstored))):
  match notstored:
    case True{}:
      w
    case False{}:
      tl_append_resync(lo, self, M.set_contact(nd, from), gh, from, their, prev, pid, es, ok2, resync,
        tl_set_contact(lo, nd, from, w))

def tl_append_stale(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +resync: Bool, +ok1: Bool, +ok2: Bool, stale: Bool,
  hs: S.T(S.imp(Bool.not(stale), Nat.is_le(M.term_of(nd), their))), +w: TL(lo, nd))
  -> TL(lo, onode(M.append_stale(self, nd, gh, from, their, prev, pid, es, resync, ok1, ok2, stale))):
  match stale:
    case True{}:
      w
    case False{}:
      +need = (Bool.not(M.is_follower(M.role_of(nd))) || Bool.not(M.leader_is(M.leader_of(nd), from)))
                || Nat.is_gt(their, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, need, M.become_follower(nd, their, Some{from}, ok1), nd)
      tl_append_stored(lo, self, nd1, gh, from, their, prev, pid, es, resync, ok2, Nat.is_lt(M.term_of(nd1), their),
        pick_case(M.Node, z => TL(lo, z), need, M.become_follower(nd, their, Some{from}, ok1), nd,
          hc => tl_bf_up(lo, nd, their, Some{from}, ok1, w, hs),
          hn => w))

# the leader reads an append's answer
def tl_rep_cont(-lo: Nat, +nd: M.Node, -gh: M.Ghost, +from: M.Host, -hseq: Nat, -r: M.Reason, cont: Bool,
  +w: TL(lo, nd)) -> TL(lo, onode(M.rep_cont(nd, gh, from, hseq, r, cont))):
  match cont:
    case True{}:
      tl_set_peer_of(lo, nd, from, M.Peer{Some{hseq}, M.peer_resync(M.peer_of(M.mem_of(nd), from))}, w)
    case False{}:
      tl_set_peer_of(lo, nd, from, M.Peer{None{}, M.is_behind(r) || M.is_diverged(r)}, w)

def tl_rep_ok(-lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +hseq: Nat, +r: M.Reason,
  +hid: Maybe<&2, Nat>, ok: Bool, +w: TL(lo, nd)) -> TL(lo, onode(M.rep_ok(self, nd, gh, from, hseq, r, hid, ok))):
  match ok:
    case True{}:
      tl_advance(lo, self, M.set_peer_of(nd, from, M.Peer{Some{hseq}, False{}}), gh,
        tl_set_peer_of(lo, nd, from, M.Peer{Some{hseq}, False{}}, w))
    case False{}:
      tl_rep_cont(lo, nd, gh, from, hseq, r,
        M.is_behind(r) && M.can_continue(M.log_of(nd), hseq, hid), w)

def tl_rep_higher(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, higher: Bool,
  hh: S.T(S.imp(higher, Nat.is_gt(rterm, M.term_of(nd)))), +w: TL(lo, nd))
  -> TL(lo, onode(M.rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, higher))):
  match higher:
    case True{}:
      tl_bf_up(lo, nd, rterm, None{}, ok1, w, gt_le(rterm, M.term_of(nd), hh))
    case False{}:
      tl_rep_ok(lo, self, nd, gh, from, hseq, r, hid, ok, w)

def tl_rep_mine(+lo: Nat, +self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, mine: Bool, +w: TL(lo, nd))
  -> TL(lo, onode(M.rep_mine(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, mine))):
  match mine:
    case True{}:
      tl_rep_higher(lo, self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, Nat.is_gt(rterm, M.term_of(nd)),
        imp_refl(Nat.is_gt(rterm, M.term_of(nd))), w)
    case False{}:
      w

def term_recv(+self: M.Host, +nd: M.Node, +gh: M.Ghost, m: M.Msg, +ok1: Bool, +ok2: Bool)
  -> TL(M.term_of(nd), onode(M.recv(self, nd, gh, m, ok1, ok2))):
  match m:
    case M.VoteReq{from, to, pre, t, clog}:
      tl_vote(M.term_of(nd), self, nd, gh, from, pre, t, clog, ok1, ok2, le_refl(M.term_of(nd)))
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      tl_vote_rep_go(M.term_of(nd), self, nd, gh, from, pre, asked, t, granted, ldr, ok1, M.elect_of(nd),
        le_refl(M.term_of(nd)))
    case M.AppReq{from, to, +t, prev, pid, es, resync, base}:
      tl_append_stale(M.term_of(nd), self, nd, gh, from, t, prev, pid, es, resync, ok1, ok2,
        Nat.is_lt(t, M.term_of(nd)), nlt_imp(t, M.term_of(nd)), le_refl(M.term_of(nd)))
    case M.AppRep{from, to, asked, t, ok, r, hseq, hid}:
      tl_rep_mine(M.term_of(nd), self, nd, gh, from, t, ok, r, hseq, hid, ok1,
        M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked), le_refl(M.term_of(nd)))

# a laptop's step changes only that laptop
def run_le(s: M.St, n: M.Host, out: M.Out, -rest: List<&2, M.Msg>, h: M.Host,
  w: TL(M.term_of(M.get(s, n)), onode(out)))
  -> TL(M.term_of(M.get(s, h)), M.get(M.run(s, n, out, rest), h)):
  match s n out h:
    case M.St{a, b, c, net, gh} M.HA{} M.Out{nd, msgs, g2} M.HA{}:
      w
    case M.St{a, +b, c, net, gh} M.HA{} M.Out{nd, msgs, g2} M.HB{}:
      le_refl(M.term_of(b))
    case M.St{a, b, +c, net, gh} M.HA{} M.Out{nd, msgs, g2} M.HC{}:
      le_refl(M.term_of(c))
    case M.St{+a, b, c, net, gh} M.HB{} M.Out{nd, msgs, g2} M.HA{}:
      le_refl(M.term_of(a))
    case M.St{a, b, c, net, gh} M.HB{} M.Out{nd, msgs, g2} M.HB{}:
      w
    case M.St{a, b, +c, net, gh} M.HB{} M.Out{nd, msgs, g2} M.HC{}:
      le_refl(M.term_of(c))
    case M.St{+a, b, c, net, gh} M.HC{} M.Out{nd, msgs, g2} M.HA{}:
      le_refl(M.term_of(a))
    case M.St{a, +b, c, net, gh} M.HC{} M.Out{nd, msgs, g2} M.HB{}:
      le_refl(M.term_of(b))
    case M.St{a, b, c, net, gh} M.HC{} M.Out{nd, msgs, g2} M.HC{}:
      w

def deliver_le(+s: M.St, +i: Nat, +ok1: Bool, +ok2: Bool, m: Maybe<&2, M.Msg>, +h: M.Host)
  -> TL(M.term_of(M.get(s, h)), M.get(M.deliver(s, i, ok1, ok2, m), h)):
  match m:
    case None{}:
      le_refl(M.term_of(M.get(s, h)))
    case Some{+x}:
      run_le(s, M.msg_to(x), M.recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2),
        M.remove(M.net_of(s), i), h,
        term_recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2))

def setnet_le(s: M.St, -l: List<&2, M.Msg>, h: M.Host) -> TL(M.term_of(M.get(s, h)), M.get(M.set_net(s, l), h)):
  match s h:
    case M.St{+a, b, c, net, gh} M.HA{}:
      le_refl(M.term_of(a))
    case M.St{a, +b, c, net, gh} M.HB{}:
      le_refl(M.term_of(b))
    case M.St{a, b, +c, net, gh} M.HC{}:
      le_refl(M.term_of(c))
