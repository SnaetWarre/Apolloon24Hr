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

# More Bool and order facts
# =========================

# a implies b, given a proof of b from a
def imp_from(+a: Bool, -b: Bool, f: S.T(a) -> S.T(b)) -> S.T(S.imp(a, b)):
  match a:
    case True{}:
      f(Unit{})
    case False{}:
      Unit{}

def lt_succ(n: Nat) -> S.T(Nat.is_lt(n, 1n+n)):
  match n:
    case 0n:
      Unit{}
    case 1n+p:
      lt_succ(p)

def le_lt(a: Nat, b: Nat, c: Nat, ab: S.T(Nat.is_le(a, b)), bc: S.T(Nat.is_lt(b, c)))
  -> S.T(Nat.is_lt(a, c)):
  match a b c:
    case 0n 0n 0n:
      Empty.absurd(S.T(Nat.is_lt(0n, 0n)), bc)
    case 0n 0n 1n+cp:
      Unit{}
    case 0n 1n+bp 0n:
      Empty.absurd(S.T(Nat.is_lt(0n, 0n)), bc)
    case 0n 1n+bp 1n+cp:
      Unit{}
    case 1n+ap 0n c0:
      Empty.absurd(S.T(Nat.is_lt(1n+ap, c0)), ab)
    case 1n+ap 1n+bp 0n:
      Empty.absurd(S.T(Nat.is_lt(1n+ap, 0n)), bc)
    case 1n+ap 1n+bp 1n+cp:
      le_lt(ap, bp, cp, ab, bc)

def lt_neq(a: Nat, c: Nat, w: S.T(Nat.is_lt(a, c))) -> S.T(Bool.not(Nat.is_eq(a, c))):
  match a c:
    case 0n 0n:
      Empty.absurd(S.T(Bool.not(Nat.is_eq(0n, 0n))), w)
    case 0n 1n+cp:
      Unit{}
    case 1n+ap 0n:
      Empty.absurd(S.T(Bool.not(Nat.is_eq(1n+ap, 0n))), w)
    case 1n+ap 1n+cp:
      lt_neq(ap, cp, w)

def eq_sym(a: Nat, b: Nat, w: S.T(Nat.is_eq(a, b))) -> S.T(Nat.is_eq(b, a)):
  match a b:
    case 0n 0n:
      Unit{}
    case 0n 1n+bp:
      Empty.absurd(S.T(Nat.is_eq(1n+bp, 0n)), w)
    case 1n+ap 0n:
      Empty.absurd(S.T(Nat.is_eq(0n, 1n+ap)), w)
    case 1n+ap 1n+bp:
      eq_sym(ap, bp, w)

# a <= b and not a < b: a is b
def le_nlt_eq(a: Nat, b: Nat, ab: S.T(Nat.is_le(a, b)), n: S.T(Bool.not(Nat.is_lt(a, b))))
  -> {a == b : Nat}:
  match a b:
    case 0n 0n:
      {==}
    case 0n 1n+bp:
      Empty.absurd({0n == 1n+bp : Nat}, n)
    case 1n+ap 0n:
      Empty.absurd({1n+ap == 0n : Nat}, ab)
    case 1n+ap 1n+bp:
      %le_nlt_eq(ap, bp, ab, n) : {1n+ap == 1n+_ : Nat}
      {==}

def heq_sym(a: M.Host, b: M.Host, w: S.T(M.Host.eq(a, b))) -> S.T(M.Host.eq(b, a)):
  match a b:
    case M.HA{} M.HA{}:
      Unit{}
    case M.HA{} M.HB{}:
      Empty.absurd(S.T(M.Host.eq(M.HB{}, M.HA{})), w)
    case M.HA{} M.HC{}:
      Empty.absurd(S.T(M.Host.eq(M.HC{}, M.HA{})), w)
    case M.HB{} M.HA{}:
      Empty.absurd(S.T(M.Host.eq(M.HA{}, M.HB{})), w)
    case M.HB{} M.HB{}:
      Unit{}
    case M.HB{} M.HC{}:
      Empty.absurd(S.T(M.Host.eq(M.HC{}, M.HB{})), w)
    case M.HC{} M.HA{}:
      Empty.absurd(S.T(M.Host.eq(M.HA{}, M.HC{})), w)
    case M.HC{} M.HB{}:
      Empty.absurd(S.T(M.Host.eq(M.HB{}, M.HC{})), w)
    case M.HC{} M.HC{}:
      Unit{}

def heq_trans(-a: M.Host, b: M.Host, c: M.Host, ab: S.T(M.Host.eq(a, b)), bc: S.T(M.Host.eq(b, c)))
  -> S.T(M.Host.eq(a, c)):
  %heq_sound(b, c, bc) : S.T(M.Host.eq(a, _))
  ab

# a laptop is neither of the other two
def ne1(h: M.Host) -> S.T(Bool.not(M.Host.eq(h, M.other1(h)))):
  match h:
    case M.HA{}:
      Unit{}
    case M.HB{}:
      Unit{}
    case M.HC{}:
      Unit{}

def ne2(h: M.Host) -> S.T(Bool.not(M.Host.eq(h, M.other2(h)))):
  match h:
    case M.HA{}:
      Unit{}
    case M.HB{}:
      Unit{}
    case M.HC{}:
      Unit{}

# Law 2: one vote per term (and law 4's history)
# ==============================================
# The invariant, for the votes gs in the history and each laptop h with term
# t and vote slot v:
# - VI: every vote h gave is in a term <= t, and one in term t is what the
#   slot holds (so the slot, which survives restarts, remembers it);
# - PW: any two votes by one laptop in one term name the same candidate;
# - every vote went to a candidate at least as up to date (law 4).
# A handler step keeps it: only two places add votes (a vote stored in
# handle_vote, a candidate's own vote), and every other change to a term or
# vote slot raises the term.

def vote_is(v: M.Vote, +t: Nat, +c: M.Host) -> Bool:
  match v:
    case M.NoVote{}:
      False{}
    case M.Voted{vt, h}:
      Nat.is_eq(vt, t) && M.Host.eq(h, c)

# a vote in term gt for gc, seen from its voter at term t with slot v
def gok(+gt: Nat, +gc: M.Host, +t: Nat, +v: M.Vote) -> Bool:
  Nat.is_le(gt, t) && S.imp(Nat.is_eq(gt, t), vote_is(v, gt, gc))

def VI(+h: M.Host, +t: Nat, +v: M.Vote, gs: List<&2, M.Grant>) -> Bool:
  match gs:
    case Nil{}:
      True{}
    case M.Grant{gv, gt, gc, vl, cl} <> r:
      S.imp(M.Host.eq(gv, h), gok(gt, gc, t, v)) && VI(h, t, v, r)

# this vote agrees with every vote in gs
def AG(+v1: M.Host, +t1: Nat, +c1: M.Host, gs: List<&2, M.Grant>) -> Bool:
  match gs:
    case Nil{}:
      True{}
    case M.Grant{v2, t2, c2, l2, k2} <> r:
      S.imp(M.Host.eq(v1, v2) && Nat.is_eq(t1, t2), M.Host.eq(c1, c2)) && AG(v1, t1, c1, r)

def PW(gs: List<&2, M.Grant>) -> Bool:
  match gs:
    case Nil{}:
      True{}
    case M.Grant{+v, +t, +c, l, k} <> +r:
      AG(v, t, c, r) && PW(r)

def JA(+gs: List<&2, M.Grant>) -> Bool:
  PW(gs) && S.all_up_to_date(gs)

# the two laptops that are not self, with their nodes x1, x2
def JX(+self: M.Host, +gs: List<&2, M.Grant>, +x1: M.Node, +x2: M.Node) -> Bool:
  VI(M.other1(self), M.term_of(x1), M.vote_of(x1), gs)
    && VI(M.other2(self), M.term_of(x2), M.vote_of(x2), gs)

def Jtv(+self: M.Host, +t: Nat, +v: M.Vote, +gs: List<&2, M.Grant>, +x1: M.Node, +x2: M.Node) -> Bool:
  JA(gs) && (VI(self, t, v, gs) && JX(self, gs, x1, x2))

def ggs(gh: M.Ghost) -> List<&2, M.Grant>:
  M.Ghost{gs, ls, cs, tb} = gh
  gs

# the invariant while laptop self handles an event: nd is its node so far,
# gh the history so far, x1 and x2 the other two laptops (unchanged)
def JN(+self: M.Host, +nd: M.Node, gh: M.Ghost, x1: M.Node, x2: M.Node) -> Data:
  S.T(Jtv(self, M.term_of(nd), M.vote_of(nd), ggs(gh), x1, x2))

def JOut(+self: M.Host, o: M.Out, x1: M.Node, x2: M.Node) -> Data:
  M.Out{nd, msgs, gh} = o
  JN(self, nd, gh, x1, x2)

def jp_a(+self: M.Host, +t: Nat, +v: M.Vote, +gs: List<&2, M.Grant>, +x1: M.Node, +x2: M.Node,
  w: S.T(Jtv(self, t, v, gs, x1, x2))) -> S.T(JA(gs)):
  and_l(JA(gs), VI(self, t, v, gs) && JX(self, gs, x1, x2), w)

def jp_r(+self: M.Host, +t: Nat, +v: M.Vote, +gs: List<&2, M.Grant>, +x1: M.Node, +x2: M.Node,
  w: S.T(Jtv(self, t, v, gs, x1, x2))) -> S.T(VI(self, t, v, gs) && JX(self, gs, x1, x2)):
  and_r(JA(gs), VI(self, t, v, gs) && JX(self, gs, x1, x2), w)

def jp_vi(+self: M.Host, +t: Nat, +v: M.Vote, +gs: List<&2, M.Grant>, +x1: M.Node, +x2: M.Node,
  w: S.T(Jtv(self, t, v, gs, x1, x2))) -> S.T(VI(self, t, v, gs)):
  and_l(VI(self, t, v, gs), JX(self, gs, x1, x2), jp_r(self, t, v, gs, x1, x2, w))

def jp_x(+self: M.Host, +t: Nat, +v: M.Vote, +gs: List<&2, M.Grant>, +x1: M.Node, +x2: M.Node,
  w: S.T(Jtv(self, t, v, gs, x1, x2))) -> S.T(JX(self, gs, x1, x2)):
  and_r(VI(self, t, v, gs), JX(self, gs, x1, x2), jp_r(self, t, v, gs, x1, x2, w))

# A higher term keeps VI, whatever the vote slot then holds
def gok_up(+gt: Nat, +gc: M.Host, +t: Nat, +v: M.Vote, +t2: Nat, +v2: M.Vote,
  w: S.T(gok(gt, gc, t, v)), +lt: S.T(Nat.is_lt(t, t2))) -> S.T(gok(gt, gc, t2, v2)):
  +l2 = le_lt(gt, t, t2, and_l(Nat.is_le(gt, t), S.imp(Nat.is_eq(gt, t), vote_is(v, gt, gc)), w), lt)
  and_i(Nat.is_le(gt, t2), S.imp(Nat.is_eq(gt, t2), vote_is(v2, gt, gc)),
    lt_le(gt, t2, l2),
    imp_no(Nat.is_eq(gt, t2), vote_is(v2, gt, gc), lt_neq(gt, t2, l2)))

def vi_up(+h: M.Host, +t: Nat, +v: M.Vote, +t2: Nat, +v2: M.Vote, gs: List<&2, M.Grant>,
  +w: S.T(VI(h, t, v, gs)), +lt: S.T(Nat.is_lt(t, t2))) -> S.T(VI(h, t2, v2, gs)):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+gv, +gt, +gc, vl, cl} <> +r:
      and_i(S.imp(M.Host.eq(gv, h), gok(gt, gc, t2, v2)), VI(h, t2, v2, r),
        imp_from(M.Host.eq(gv, h), gok(gt, gc, t2, v2),
          +y => gok_up(gt, gc, t, v, t2, v2,
            imp_e(M.Host.eq(gv, h), gok(gt, gc, t, v),
              and_l(S.imp(M.Host.eq(gv, h), gok(gt, gc, t, v)), VI(h, t, v, r), w), y), lt)),
        vi_up(h, t, v, t2, v2, r, and_r(S.imp(M.Host.eq(gv, h), gok(gt, gc, t, v)), VI(h, t, v, r), w), lt))

def j_up(+self: M.Host, +t: Nat, +v: M.Vote, +t2: Nat, +v2: M.Vote, +gs: List<&2, M.Grant>,
  +x1: M.Node, +x2: M.Node, +w: S.T(Jtv(self, t, v, gs, x1, x2)), +lt: S.T(Nat.is_lt(t, t2)))
  -> S.T(Jtv(self, t2, v2, gs, x1, x2)):
  and_i(JA(gs), VI(self, t2, v2, gs) && JX(self, gs, x1, x2), jp_a(self, t, v, gs, x1, x2, w),
    and_i(VI(self, t2, v2, gs), JX(self, gs, x1, x2),
      vi_up(self, t, v, t2, v2, gs, jp_vi(self, t, v, gs, x1, x2, w), lt),
      jp_x(self, t, v, gs, x1, x2, w)))

def j_same(-self: M.Host, -t: Nat, -t2: Nat, -v: M.Vote, -gs: List<&2, M.Grant>, -x1: M.Node, -x2: M.Node,
  e: {t == t2 : Nat}, w: S.T(Jtv(self, t, v, gs, x1, x2))) -> S.T(Jtv(self, t2, v, gs, x1, x2)):
  %e : S.T(Jtv(self, _, v, gs, x1, x2))
  w

# a term t2 >= t with the same slot keeps the invariant
def j_le(+self: M.Host, +t: Nat, +v: M.Vote, +t2: Nat, +gs: List<&2, M.Grant>, +x1: M.Node, +x2: M.Node,
  +w: S.T(Jtv(self, t, v, gs, x1, x2)), +up: S.T(Nat.is_le(t, t2))) -> S.T(Jtv(self, t2, v, gs, x1, x2)):
  bool_case(Nat.is_lt(t, t2), b => S.T(Jtv(self, t2, v, gs, x1, x2)),
    +y => j_up(self, t, v, t2, v, gs, x1, x2, w, y),
    +n => j_same(self, t, t2, v, gs, x1, x2, le_nlt_eq(t, t2, up, n), w))

# A new vote by self: what it needs to keep the invariant
def gok_refl(+t: Nat, +c: M.Host) -> S.T(gok(t, c, t, M.Voted{t, c})):
  and_i(Nat.is_le(t, t), S.imp(Nat.is_eq(t, t), Nat.is_eq(t, t) && M.Host.eq(c, c)), le_refl(t),
    imp_yes(Nat.is_eq(t, t), Nat.is_eq(t, t) && M.Host.eq(c, c),
      and_i(Nat.is_eq(t, t), M.Host.eq(c, c), eq_refl(t), heq_refl(c))))

def vi_other(+self: M.Host, +h: M.Host, +t: Nat, +v: M.Vote, +gt: Nat, +gc: M.Host,
  -l: List<&2, M.Entry>, -k: List<&2, M.Entry>, -gs: List<&2, M.Grant>,
  ne: S.T(Bool.not(M.Host.eq(self, h))), w: S.T(VI(h, t, v, gs)))
  -> S.T(VI(h, t, v, M.Grant{self, gt, gc, l, k} <> gs)):
  and_i(S.imp(M.Host.eq(self, h), gok(gt, gc, t, v)), VI(h, t, v, gs),
    imp_no(M.Host.eq(self, h), gok(gt, gc, t, v), ne), w)

def j_add(+self: M.Host, +t2: Nat, +v2: M.Vote, +c: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  +gs: List<&2, M.Grant>, +x1: M.Node, +x2: M.Node,
  ag: S.T(AG(self, t2, c, gs)), hu: S.T(M.up_to_date(M.head_epoch(k), M.len(k), l)),
  hg: S.T(gok(t2, c, t2, v2)), hv: S.T(VI(self, t2, v2, gs)),
  +wa: S.T(JA(gs)), +wx: S.T(JX(self, gs, x1, x2)))
  -> S.T(Jtv(self, t2, v2, M.Grant{self, t2, c, l, k} <> gs, x1, x2)):
  +o1 = M.other1(self)
  +o2 = M.other2(self)
  +g = {M.Grant{self, t2, c, l, k} : M.Grant}
  and_i(JA(g <> gs), VI(self, t2, v2, g <> gs) && JX(self, g <> gs, x1, x2),
    and_i(PW(g <> gs), S.all_up_to_date(g <> gs),
      and_i(AG(self, t2, c, gs), PW(gs), ag, and_l(PW(gs), S.all_up_to_date(gs), wa)),
      and_i(M.up_to_date(M.head_epoch(k), M.len(k), l), S.all_up_to_date(gs), hu,
        and_r(PW(gs), S.all_up_to_date(gs), wa))),
    and_i(VI(self, t2, v2, g <> gs), JX(self, g <> gs, x1, x2),
      and_i(S.imp(M.Host.eq(self, self), gok(t2, c, t2, v2)), VI(self, t2, v2, gs),
        imp_yes(M.Host.eq(self, self), gok(t2, c, t2, v2), hg), hv),
      and_i(VI(o1, M.term_of(x1), M.vote_of(x1), g <> gs), VI(o2, M.term_of(x2), M.vote_of(x2), g <> gs),
        vi_other(self, o1, M.term_of(x1), M.vote_of(x1), t2, c, l, k, gs, ne1(self),
          and_l(VI(o1, M.term_of(x1), M.vote_of(x1), gs), VI(o2, M.term_of(x2), M.vote_of(x2), gs), wx)),
        vi_other(self, o2, M.term_of(x2), M.vote_of(x2), t2, c, l, k, gs, ne2(self),
          and_r(VI(o1, M.term_of(x1), M.vote_of(x1), gs), VI(o2, M.term_of(x2), M.vote_of(x2), gs), wx)))))

# The candidate's own vote, in a term above every earlier one
def ag_up_one(+self: M.Host, +t: Nat, +v: M.Vote, +v2: M.Host, +t2: Nat, +c2: M.Host,
  wi: S.T(S.imp(M.Host.eq(v2, self), gok(t2, c2, t, v))),
  +y: S.T(M.Host.eq(self, v2) && Nat.is_eq(1n+t, t2))) -> Empty:
  +g = imp_e(M.Host.eq(v2, self), gok(t2, c2, t, v), wi,
         heq_sym(self, v2, and_l(M.Host.eq(self, v2), Nat.is_eq(1n+t, t2), y)))
  +wle = and_l(Nat.is_le(t2, t), S.imp(Nat.is_eq(t2, t), vote_is(v, t2, c2)), g)
  not_e(Nat.is_eq(t2, 1n+t), lt_neq(t2, 1n+t, le_lt(t2, t, 1n+t, wle, lt_succ(t))),
    eq_sym(1n+t, t2, and_r(M.Host.eq(self, v2), Nat.is_eq(1n+t, t2), y)))

def ag_up(+self: M.Host, +t: Nat, +v: M.Vote, gs: List<&2, M.Grant>, +w: S.T(VI(self, t, v, gs)))
  -> S.T(AG(self, 1n+t, self, gs)):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+v2, +t2, +c2, l2, k2} <> +r:
      and_i(S.imp(M.Host.eq(self, v2) && Nat.is_eq(1n+t, t2), M.Host.eq(self, c2)), AG(self, 1n+t, self, r),
        imp_from(M.Host.eq(self, v2) && Nat.is_eq(1n+t, t2), M.Host.eq(self, c2),
          +y => Empty.absurd(S.T(M.Host.eq(self, c2)),
            ag_up_one(self, t, v, v2, t2, c2,
              and_l(S.imp(M.Host.eq(v2, self), gok(t2, c2, t, v)), VI(self, t, v, r), w), y))),
        ag_up(self, t, v, r, and_r(S.imp(M.Host.eq(v2, self), gok(t2, c2, t, v)), VI(self, t, v, r), w)))

def utd_refl(+l: List<&2, M.Entry>) -> S.T(M.up_to_date(M.head_epoch(l), M.len(l), l)):
  or_r(Nat.is_gt(M.head_epoch(l), M.head_epoch(l)),
    Nat.is_eq(M.head_epoch(l), M.head_epoch(l)) && Nat.is_ge(M.len(l), M.len(l)),
    and_i(Nat.is_eq(M.head_epoch(l), M.head_epoch(l)), Nat.is_ge(M.len(l), M.len(l)),
      eq_refl(M.head_epoch(l)), ge_refl(M.len(l))))

def j_self_vote(+self: M.Host, +t: Nat, +v: M.Vote, +l: List<&2, M.Entry>, +gs: List<&2, M.Grant>,
  +x1: M.Node, +x2: M.Node, +w: S.T(Jtv(self, t, v, gs, x1, x2)))
  -> S.T(Jtv(self, 1n+t, M.Voted{1n+t, self}, M.Grant{self, 1n+t, self, l, l} <> gs, x1, x2)):
  j_add(self, 1n+t, M.Voted{1n+t, self}, self, l, l, gs, x1, x2,
    ag_up(self, t, v, gs, jp_vi(self, t, v, gs, x1, x2, w)),
    utd_refl(l), gok_refl(1n+t, self),
    vi_up(self, t, v, 1n+t, M.Voted{1n+t, self}, gs, jp_vi(self, t, v, gs, x1, x2, w), lt_succ(t)),
    jp_a(self, t, v, gs, x1, x2, w), jp_x(self, t, v, gs, x1, x2, w))

# A vote stored by handle_vote: the slot was free for this candidate
def vf_go(+b: Bool, +h: M.Host, +gc: M.Host, +from: M.Host, w1: S.T(b && M.Host.eq(h, gc)),
  w2: S.T(M.vote_free(Bool.pick(Maybe<&2, M.Host>, b, Some{h}, None{}), from)))
  -> S.T(M.Host.eq(gc, from)):
  match b:
    case True{}:
      heq_trans(gc, h, from, heq_sym(h, gc, w1), w2)
    case False{}:
      Empty.absurd(S.T(M.Host.eq(gc, from)), w1)

def vf_same(+v: M.Vote, +t: Nat, +gc: M.Host, +from: M.Host, w1: S.T(vote_is(v, t, gc)),
  w2: S.T(M.vote_free(M.voted_for(v, t), from))) -> S.T(M.Host.eq(gc, from)):
  match v:
    case M.NoVote{}:
      Empty.absurd(S.T(M.Host.eq(gc, from)), w1)
    case M.Voted{+vt, +h}:
      vf_go(Nat.is_eq(vt, t), h, gc, from, w1, w2)

def vis_at(-v: M.Vote, -t2: Nat, -t: Nat, -c: M.Host, e: {t2 == t : Nat}, w: S.T(vote_is(v, t2, c)))
  -> S.T(vote_is(v, t, c)):
  %e : S.T(vote_is(v, _, c))
  w

def ag_one(+self: M.Host, +t: Nat, +v: M.Vote, +from: M.Host, +v2: M.Host, +t2: Nat, +c2: M.Host,
  wi: S.T(S.imp(M.Host.eq(v2, self), gok(t2, c2, t, v))),
  hf: S.T(M.vote_free(M.voted_for(v, t), from)),
  +y: S.T(M.Host.eq(self, v2) && Nat.is_eq(t, t2))) -> S.T(M.Host.eq(from, c2)):
  +g = imp_e(M.Host.eq(v2, self), gok(t2, c2, t, v), wi,
         heq_sym(self, v2, and_l(M.Host.eq(self, v2), Nat.is_eq(t, t2), y)))
  +et = eq_sym(t, t2, and_r(M.Host.eq(self, v2), Nat.is_eq(t, t2), y))
  +vi = imp_e(Nat.is_eq(t2, t), vote_is(v, t2, c2),
          and_r(Nat.is_le(t2, t), S.imp(Nat.is_eq(t2, t), vote_is(v, t2, c2)), g), et)
  heq_sym(c2, from, vf_same(v, t, c2, from, vis_at(v, t2, t, c2, eq_sound(t2, t, et), vi), hf))

def ag_new(+self: M.Host, +t: Nat, +v: M.Vote, +from: M.Host, gs: List<&2, M.Grant>,
  +w: S.T(VI(self, t, v, gs)), +hf: S.T(M.vote_free(M.voted_for(v, t), from)))
  -> S.T(AG(self, t, from, gs)):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+v2, +t2, +c2, l2, k2} <> +r:
      and_i(S.imp(M.Host.eq(self, v2) && Nat.is_eq(t, t2), M.Host.eq(from, c2)), AG(self, t, from, r),
        imp_from(M.Host.eq(self, v2) && Nat.is_eq(t, t2), M.Host.eq(from, c2),
          +y => ag_one(self, t, v, from, v2, t2, c2,
            and_l(S.imp(M.Host.eq(v2, self), gok(t2, c2, t, v)), VI(self, t, v, r), w), hf, y)),
        ag_new(self, t, v, from, r, and_r(S.imp(M.Host.eq(v2, self), gok(t2, c2, t, v)), VI(self, t, v, r), w), hf))

def gok_vote(+gt: Nat, +gc: M.Host, +t: Nat, +v: M.Vote, +from: M.Host, +w: S.T(gok(gt, gc, t, v)),
  +hf: S.T(M.vote_free(M.voted_for(v, t), from))) -> S.T(gok(gt, gc, t, M.Voted{t, from})):
  and_i(Nat.is_le(gt, t), S.imp(Nat.is_eq(gt, t), vote_is(M.Voted{t, from}, gt, gc)),
    and_l(Nat.is_le(gt, t), S.imp(Nat.is_eq(gt, t), vote_is(v, gt, gc)), w),
    imp_from(Nat.is_eq(gt, t), vote_is(M.Voted{t, from}, gt, gc),
      +y => and_i(Nat.is_eq(t, gt), M.Host.eq(from, gc), eq_sym(gt, t, y),
        heq_sym(gc, from, vf_same(v, t, gc, from,
          vis_at(v, gt, t, gc, eq_sound(gt, t, y),
            imp_e(Nat.is_eq(gt, t), vote_is(v, gt, gc),
              and_r(Nat.is_le(gt, t), S.imp(Nat.is_eq(gt, t), vote_is(v, gt, gc)), w), y)), hf)))))

def vi_vote(+self: M.Host, +t: Nat, +v: M.Vote, +from: M.Host, gs: List<&2, M.Grant>,
  +w: S.T(VI(self, t, v, gs)), +hf: S.T(M.vote_free(M.voted_for(v, t), from)))
  -> S.T(VI(self, t, M.Voted{t, from}, gs)):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+gv, +gt, +gc, vl, cl} <> +r:
      and_i(S.imp(M.Host.eq(gv, self), gok(gt, gc, t, M.Voted{t, from})), VI(self, t, M.Voted{t, from}, r),
        imp_from(M.Host.eq(gv, self), gok(gt, gc, t, M.Voted{t, from}),
          +y => gok_vote(gt, gc, t, v, from,
            imp_e(M.Host.eq(gv, self), gok(gt, gc, t, v),
              and_l(S.imp(M.Host.eq(gv, self), gok(gt, gc, t, v)), VI(self, t, v, r), w), y), hf)),
        vi_vote(self, t, v, from, r, and_r(S.imp(M.Host.eq(gv, self), gok(gt, gc, t, v)), VI(self, t, v, r), w), hf))

def j_grant(+self: M.Host, +t: Nat, +v: M.Vote, +from: M.Host, +l: List<&2, M.Entry>, +clog: List<&2, M.Entry>,
  +gs: List<&2, M.Grant>, +x1: M.Node, +x2: M.Node,
  hu: S.T(M.up_to_date(M.head_epoch(clog), M.len(clog), l)),
  +hf: S.T(M.vote_free(M.voted_for(v, t), from)), +w: S.T(Jtv(self, t, v, gs, x1, x2)))
  -> S.T(Jtv(self, t, M.Voted{t, from}, M.Grant{self, t, from, l, clog} <> gs, x1, x2)):
  j_add(self, t, M.Voted{t, from}, from, l, clog, gs, x1, x2,
    ag_new(self, t, v, from, gs, jp_vi(self, t, v, gs, x1, x2, w), hf),
    hu, gok_refl(t, from),
    vi_vote(self, t, v, from, gs, jp_vi(self, t, v, gs, x1, x2, w), hf),
    jp_a(self, t, v, gs, x1, x2, w), jp_x(self, t, v, gs, x1, x2, w))

def vf_at(-v: M.Vote, -t: Nat, -asked: Nat, -from: M.Host, e: {asked == t : Nat},
  hf: S.T(M.vote_free(M.voted_for(v, asked), from))) -> S.T(M.vote_free(M.voted_for(v, t), from)):
  %e : S.T(M.vote_free(M.voted_for(v, _), from))
  hf

# Law 2, handler by handler
# -------------------------
# Each lemma follows one stage of a handler, like the law 1 lemmas, and
# carries the invariant JN through it.

# changes that touch neither the term, the vote slot nor the votes
def j_set_elect(-self: M.Host, nd: M.Node, -gh: M.Ghost, -x: M.Elect, -x1: M.Node, -x2: M.Node,
  w: JN(self, nd, gh, x1, x2)) -> JN(self, M.set_elect(nd, x), gh, x1, x2):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def j_to_follower(-self: M.Host, nd: M.Node, -gh: M.Ghost, -ld: Maybe<&2, M.Host>, -x1: M.Node, -x2: M.Node,
  w: JN(self, nd, gh, x1, x2)) -> JN(self, M.to_follower(nd, ld), gh, x1, x2):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}}:
      w

def j_set_contact(-self: M.Host, nd: M.Node, -gh: M.Ghost, -h: M.Host, -x1: M.Node, -x2: M.Node,
  w: JN(self, nd, gh, x1, x2)) -> JN(self, M.set_contact(nd, h), gh, x1, x2):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def j_set_peer_of(-self: M.Host, nd: M.Node, -gh: M.Ghost, -h: M.Host, -x: M.Peer, -x1: M.Node, -x2: M.Node,
  w: JN(self, nd, gh, x1, x2)) -> JN(self, M.set_peer_of(nd, h, x), gh, x1, x2):
  match nd:
    case M.Node{M.Disk{t, v, l}, m}:
      w

# become_follower to a term at least the current one
def j_bf(+self: M.Host, nd: M.Node, +gh: M.Ghost, +t2: Nat, -ld: Maybe<&2, M.Host>, ok: Bool,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2), +up: S.T(Nat.is_le(M.term_of(nd), t2)))
  -> JN(self, M.become_follower(nd, t2, ld, ok), gh, x1, x2):
  match nd ok:
    case M.Node{M.Disk{+t, +v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} True{}:
      j_le(self, t, v, t2, ggs(gh), x1, x2, w, up)
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} False{}:
      w

def j_commit_go(-self: M.Host, nd: M.Node, gh: M.Ghost, -c: Nat, -m1: Nat, good: Bool, -x1: M.Node, -x2: M.Node,
  w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.commit_go(self, nd, gh, c, m1, good), x1, x2):
  match nd gh good:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c0, p, e, pa, pb, pc}} M.Ghost{gs, ls, cs, tb} True{}:
      w
    case nd0 gh0 False{}:
      w

def j_advance(+self: M.Host, +nd: M.Node, gh: M.Ghost, -x1: M.Node, -x2: M.Node,
  w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.advance_commit(self, nd, gh), x1, x2):
  j_commit_go(self, nd, gh,
    M.mid(M.len(M.log_of(nd)), M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self))),
      M.match_or0(M.peer_of(M.mem_of(nd), M.other2(self)))),
    M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self))),
    M.opt_eq(M.entry_term(M.log_of(nd), M.mid(M.len(M.log_of(nd)), M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self))),
      M.match_or0(M.peer_of(M.mem_of(nd), M.other2(self))))), Some{M.term_of(nd)}),
    x1, x2, w)

# Timeout
def j_timeout_go(-self: M.Host, +nd: M.Node, -gh: M.Ghost, busy: Bool, -x1: M.Node, -x2: M.Node,
  +w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.timeout_go(self, nd, gh, busy), x1, x2):
  match busy:
    case True{}:
      w
    case False{}:
      j_set_elect(self, nd, gh, M.PreVoting{1n+M.term_of(nd), 0n, False{}}, x1, x2, w)

def j_timeout(-self: M.Host, +nd: M.Node, -gh: M.Ghost, -x1: M.Node, -x2: M.Node,
  +w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.on_timeout(self, nd, gh), x1, x2):
  j_timeout_go(self, nd, gh, M.is_leader(M.role_of(nd)) || Bool.not(M.is_idle(M.elect_of(nd))), x1, x2, w)

# Campaign: term+1, then a vote for itself
def j_campaign_vote(+self: M.Host, nd: M.Node, gh: M.Ghost, ok_vote: Bool, +x1: M.Node, +x2: M.Node,
  +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.campaign_vote(self, M.set_term(nd, 1n+M.term_of(nd), True{}), gh, ok_vote), x1, x2):
  match nd gh ok_vote:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.Ghost{+gs, ls, cs, tb} True{}:
      j_self_vote(self, t, v, l, gs, x1, x2, w)
    case M.Node{M.Disk{+t, +v, l}, m} +gh0 False{}:
      j_up(self, t, v, 1n+t, v, ggs(gh0), x1, x2, w, lt_succ(t))

def j_campaign_store(+self: M.Host, nd: M.Node, gh: M.Ghost, ok_term: Bool, ok_vote: Bool,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.campaign_store(self, nd, gh, ok_term, ok_vote), x1, x2):
  match ok_term:
    case True{}:
      j_campaign_vote(self, nd, gh, ok_vote, x1, x2, w)
    case False{}:
      w

def j_campaign_run(+self: M.Host, nd: M.Node, gh: M.Ghost, ok_term: Bool, ok_vote: Bool, go: Bool,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.campaign_run(self, nd, gh, ok_term, ok_vote, go), x1, x2):
  match go:
    case True{}:
      j_campaign_store(self, nd, gh, ok_term, ok_vote, x1, x2, w)
    case False{}:
      w

def j_campaign_go(+self: M.Host, +nd: M.Node, gh: M.Ghost, ok_term: Bool, ok_vote: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.campaign_go(self, nd, gh, ok_term, ok_vote, e), x1, x2):
  match e:
    case M.PreVoting{t, +g, +leads}:
      j_campaign_run(self, M.set_elect(nd, M.Idle{}), gh, ok_term, ok_vote,
        (M.is_follower(M.role_of(nd)) && Bool.not(M.alive(M.mem_of(nd))))
          && (Bool.not(leads) && Nat.is_ge(1n+g, 2n)),
        x1, x2, j_set_elect(self, nd, gh, M.Idle{}, x1, x2, w))
    case M.Idle{}:
      w
    case M.Voting{t, vs}:
      w

def j_campaign(+self: M.Host, +nd: M.Node, gh: M.Ghost, ok_term: Bool, ok_vote: Bool,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.on_campaign(self, nd, gh, ok_term, ok_vote), x1, x2):
  j_campaign_go(self, nd, gh, ok_term, ok_vote, M.elect_of(nd), x1, x2, w)

# EndVote
def j_endvote_won(-self: M.Host, nd: M.Node, gh: M.Ghost, ok: Bool, won: Bool, cand: Bool,
  -x1: M.Node, -x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.endvote_won(self, nd, gh, ok, won, cand), x1, x2):
  match nd gh ok won cand:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.Ghost{gs, ls, cs, tb} True{} True{} c0:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.Ghost{gs, ls, cs, tb} False{} True{} c0:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} gh0 o False{} True{}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} gh0 o False{} False{}:
      w

def j_endvote_go(-self: M.Host, +nd: M.Node, gh: M.Ghost, ok: Bool, e: M.Elect,
  -x1: M.Node, -x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.endvote_go(self, nd, gh, ok, e), x1, x2):
  match e:
    case M.Voting{+t, +vs}:
      j_endvote_won(self, M.set_elect(nd, M.Idle{}), gh, ok,
        (M.is_candidate(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), t)) && Nat.is_ge(1n+M.hlen(vs), 2n),
        M.is_candidate(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), t),
        x1, x2, j_set_elect(self, nd, gh, M.Idle{}, x1, x2, w))
    case M.Idle{}:
      w
    case M.PreVoting{t, g, leads}:
      w

# Send, ClientWrite, the leader's own events, Expire, Crash
def j_send_go(-self: M.Host, -nd: M.Node, -gh: M.Ghost, -to: M.Host, -k: Nat, go: Bool,
  -x1: M.Node, -x2: M.Node, w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.send_go(self, nd, gh, to, k, go), x1, x2):
  match go:
    case True{}:
      w
    case False{}:
      w

def j_write_go(-self: M.Host, nd: M.Node, gh: M.Ghost, -req: Nat, go: Bool, -x1: M.Node, -x2: M.Node,
  +w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.write_go(nd, gh, req, go), x1, x2):
  match nd gh go:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.Ghost{gs, ls, cs, tb} True{}:
      w
    case nd0 gh0 False{}:
      w

def j_confirm_go(+self: M.Host, nd: M.Node, gh: M.Ghost, lead: Bool, p: Maybe<&2, M.Entry>,
  -x1: M.Node, -x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.confirm_go(self, nd, gh, lead, p), x1, x2):
  match nd lead p:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p0, +e, +pa, +pb, +pc}} True{} Some{+x}:
      j_advance(self,
        M.set_pending(M.set_log(M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p0, e, pa, pb, pc}}, x <> l), None{}),
        gh, x1, x2, w)
    case nd0 True{} None{}:
      w
    case nd0 False{} p1:
      w

def j_fail_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, ok: Bool, go: Bool, +x1: M.Node, +x2: M.Node,
  +w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.fail_go(nd, gh, ok, go), x1, x2):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      j_bf(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, 1n+t, None{}, ok, x1, x2, w,
        le_succ(t))
    case nd0 False{}:
      w

def j_lead_go(+self: M.Host, +nd: M.Node, gh: M.Ghost, go: Bool, -x1: M.Node, -x2: M.Node,
  +w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.lead_go(self, nd, gh, go), x1, x2):
  match go:
    case True{}:
      j_advance(self, nd, gh, x1, x2, w)
    case False{}:
      w

def j_stepdown_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, go: Bool, +x1: M.Node, +x2: M.Node,
  +w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.stepdown_go(nd, gh, go), x1, x2):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      j_bf(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, t, None{}, True{}, x1, x2, w,
        le_refl(t))
    case nd0 False{}:
      w

def j_noanswer_go(-self: M.Host, nd: M.Node, -gh: M.Ghost, -to: M.Host, go: Bool, -x1: M.Node, -x2: M.Node,
  +w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.noanswer_go(nd, gh, to, go), x1, x2):
  match nd go:
    case M.Node{M.Disk{t, v, l}, m} True{}:
      w
    case nd0 False{}:
      w

def j_expire(-self: M.Host, nd: M.Node, -gh: M.Ghost, -x1: M.Node, -x2: M.Node, w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.skip(M.set_quiet(nd), gh), x1, x2):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def j_crash(-self: M.Host, nd: M.Node, -gh: M.Ghost, -x1: M.Node, -x2: M.Node, w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.skip(M.Node{M.disk_of(nd), M.fresh_mem()}, gh), x1, x2):
  match nd:
    case M.Node{M.Disk{t, v, l}, m}:
      w

def j_handle(+self: M.Host, +nd: M.Node, +gh: M.Ghost, inp: M.Inp, +x1: M.Node, +x2: M.Node,
  +w: JN(self, nd, gh, x1, x2)) -> JOut(self, M.handle(self, nd, gh, inp), x1, x2):
  match inp:
    case M.Timeout{}:
      j_timeout(self, nd, gh, x1, x2, w)
    case M.Campaign{ok_term, ok_vote}:
      j_campaign(self, nd, gh, ok_term, ok_vote, x1, x2, w)
    case M.EndVote{ok}:
      j_endvote_go(self, nd, gh, ok, M.elect_of(nd), x1, x2, w)
    case M.Send{to, k}:
      j_send_go(self, nd, gh, to, k, M.is_leader(M.role_of(nd)) && Bool.not(M.Host.eq(to, self)), x1, x2, w)
    case M.ClientWrite{req}:
      j_write_go(self, nd, gh, req,
        (M.is_leader(M.role_of(nd)) && M.is_none_entry(M.pending_of(nd))) && Bool.not(M.has_req(M.log_of(nd), req)),
        x1, x2, w)
    case M.ConfirmOk{}:
      j_confirm_go(self, nd, gh, M.is_leader(M.role_of(nd)), M.pending_of(nd), x1, x2, w)
    case M.ConfirmFail{ok}:
      j_fail_go(self, nd, gh, ok, M.is_leader(M.role_of(nd)) && Bool.not(M.is_none_entry(M.pending_of(nd))),
        x1, x2, w)
    case M.Advance{}:
      j_lead_go(self, nd, gh, M.is_leader(M.role_of(nd)), x1, x2, w)
    case M.StepDown{}:
      j_stepdown_go(self, nd, gh, M.is_leader(M.role_of(nd)), x1, x2, w)
    case M.NoAnswer{to}:
      j_noanswer_go(self, nd, gh, to, M.is_leader(M.role_of(nd)), x1, x2, w)
    case M.Expire{}:
      j_expire(self, nd, gh, x1, x2, w)
    case M.Crash{}:
      j_crash(self, nd, gh, x1, x2, w)

# handle_vote: only vote_store adds a vote
def j_vote_store(+self: M.Host, nd: M.Node, gh: M.Ghost, +from: M.Host, +asked: Nat,
  +clog: List<&2, M.Entry>, stored: Bool, +x1: M.Node, +x2: M.Node,
  +hs: S.T(S.imp(stored, Nat.is_eq(M.term_of(nd), asked))),
  hu: S.T(M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd))),
  hf: S.T(M.vote_free(M.voted_for(M.vote_of(nd), asked), from)),
  +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.vote_store(self, nd, gh, from, asked, clog, stored), x1, x2):
  match nd gh stored:
    case M.Node{M.Disk{+t, +v, +l}, m} M.Ghost{+gs, ls, cs, tb} True{}:
      %eq_sound(t, asked, hs) : S.T(Jtv(self, t, M.Voted{_, from}, M.Grant{self, _, from, l, clog} <> gs, x1, x2))
      j_grant(self, t, v, from, l, clog, gs, x1, x2, hu,
        vf_at(v, t, asked, from, eq_sound(asked, t, eq_sym(t, asked, hs)), hf), w)
    case nd0 gh0 False{}:
      w

def j_vote_check(+self: M.Host, +nd: M.Node, gh: M.Ghost, +from: M.Host, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok2: Bool, can: Bool, +x1: M.Node, +x2: M.Node,
  +hc: S.T(S.imp(can, M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd))
                   && M.vote_free(M.voted_for(M.vote_of(nd), asked), from))),
  +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.vote_check(self, nd, gh, from, asked, clog, ok2, can), x1, x2):
  match can:
    case True{}:
      j_vote_store(self, nd, gh, from, asked, clog, ok2 && Nat.is_eq(M.term_of(nd), asked), x1, x2,
        imp_and_r(ok2, Nat.is_eq(M.term_of(nd), asked)),
        and_l(M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)),
          M.vote_free(M.voted_for(M.vote_of(nd), asked), from), hc),
        and_r(M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)),
          M.vote_free(M.voted_for(M.vote_of(nd), asked), from), hc),
        w)
    case False{}:
      w

# become_follower leaves the log alone
def log_pick(+c: Bool, nd: M.Node, -asked: Nat, -ld: Maybe<&2, M.Host>, ok1: Bool)
  -> {M.log_of(nd) == M.log_of(Bool.pick(M.Node, c, M.become_follower(nd, asked, ld, ok1), nd)) : List<&2, M.Entry>}:
  match c nd ok1:
    case True{} M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, cm, p, e, pa, pb, pc}} True{}:
      {==}
    case True{} M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, cm, p, e, pa, pb, pc}} False{}:
      {==}
    case False{} nd0 o:
      {==}

def utd_at(-clog: List<&2, M.Entry>, -l: List<&2, M.Entry>, -l1: List<&2, M.Entry>, e: {l == l1 : List<&2, M.Entry>},
  w: S.T(M.up_to_date(M.head_epoch(clog), M.len(clog), l)))
  -> S.T(M.up_to_date(M.head_epoch(clog), M.len(clog), l1)):
  %e : S.T(M.up_to_date(M.head_epoch(clog), M.len(clog), _))
  w

def hc_build(+utd: Bool, +vf: Bool, +clog: List<&2, M.Entry>, -l: List<&2, M.Entry>, +l1: List<&2, M.Entry>,
  hu: S.T(S.imp(utd, M.up_to_date(M.head_epoch(clog), M.len(clog), l))), e: {l == l1 : List<&2, M.Entry>})
  -> S.T(S.imp(utd && vf, M.up_to_date(M.head_epoch(clog), M.len(clog), l1) && vf)):
  imp_from(utd && vf, M.up_to_date(M.head_epoch(clog), M.len(clog), l1) && vf,
    +y => and_i(M.up_to_date(M.head_epoch(clog), M.len(clog), l1), vf,
      utd_at(clog, l, l1, e, imp_e(utd, M.up_to_date(M.head_epoch(clog), M.len(clog), l), hu, and_l(utd, vf, y))),
      and_r(utd, vf, y)))

def j_vote_stale(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +utd: Bool, stale: Bool, +x1: M.Node, +x2: M.Node,
  hu: S.T(S.imp(utd, M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)))),
  +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.vote_stale(self, nd, gh, from, asked, clog, ok1, ok2, utd, stale), x1, x2):
  match stale:
    case True{}:
      w
    case False{}:
      +up = Nat.is_gt(asked, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, up, M.become_follower(nd, asked, None{}, ok1), nd)
      j_vote_check(self, nd1, gh, from, asked, clog, ok2,
        utd && M.vote_free(M.voted_for(M.vote_of(nd1), asked), from), x1, x2,
        hc_build(utd, M.vote_free(M.voted_for(M.vote_of(nd1), asked), from), clog, M.log_of(nd), M.log_of(nd1),
          hu, log_pick(up, nd, asked, None{}, ok1)),
        pick_case(M.Node, z => JN(self, z, gh, x1, x2), up, M.become_follower(nd, asked, None{}, ok1), nd,
          +hc => j_bf(self, nd, gh, asked, None{}, ok1, x1, x2, w, gt_le(asked, M.term_of(nd), hc)),
          +hn => w))

def j_vote_pre(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2), x1, x2):
  match pre:
    case True{}:
      w
    case False{}:
      j_vote_stale(self, nd, gh, from, asked, clog, ok1, ok2,
        M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)), Nat.is_lt(asked, M.term_of(nd)), x1, x2,
        imp_refl(M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd))), w)

def j_vote_alive(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, live: Bool, ld: Maybe<&2, M.Host>,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.vote_alive(self, nd, gh, from, pre, asked, clog, ok1, ok2, live, ld), x1, x2):
  match live ld:
    case True{} Some{l}:
      w
    case True{} None{}:
      j_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, x1, x2, w)
    case False{} ld0:
      j_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, x1, x2, w)

def j_vote(+self: M.Host, nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.handle_vote(self, nd, gh, from, pre, asked, clog, ok1, ok2), x1, x2):
  match nd:
    case M.Node{+d, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      j_vote_alive(self, M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, from, pre, asked, clog, ok1, ok2,
        M.alive(M.Mem{r, ld, f, c, p, e, pa, pb, pc}), ld, x1, x2, w)

# answers to (pre-)votes
def j_prerep_count(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, -granted: Bool, +ok1: Bool,
  -t: Nat, -g: Nat, -leads: Bool, higher: Bool, hh: S.T(S.imp(higher, Nat.is_gt(rterm, M.term_of(nd)))),
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.prerep_count(nd, gh, rterm, granted, ok1, t, g, leads, higher), x1, x2):
  match higher:
    case True{}:
      j_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, w, gt_le(rterm, M.term_of(nd), hh))
    case False{}:
      j_set_elect(self, nd, gh, M.PreVoting{t, Bool.pick(Nat, granted, 1n+g, g), leads}, x1, x2, w)

def j_prerep_leads(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, someone: Bool, hs: S.T(S.imp(someone, Nat.is_ge(rterm, M.term_of(nd)))),
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.prerep_leads(nd, gh, rterm, granted, ok1, t, g, leads, someone), x1, x2):
  match someone:
    case True{}:
      j_set_elect(self, M.become_follower(nd, rterm, None{}, ok1), gh, M.PreVoting{t, g, True{}}, x1, x2,
        j_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, w, ge_le(rterm, M.term_of(nd), hs)))
    case False{}:
      j_prerep_count(self, nd, gh, rterm, granted, ok1, t, g, leads, Nat.is_gt(rterm, M.term_of(nd)),
        imp_refl(Nat.is_gt(rterm, M.term_of(nd))), x1, x2, w)

def j_prerep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +g: Nat, +leads: Bool, mine: Bool,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, mine), x1, x2):
  match mine:
    case True{}:
      j_prerep_leads(self, nd, gh, rterm, granted, ok1, t, g, leads,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)),
        imp_and_r(M.leads_other(self, ldr), Nat.is_ge(rterm, M.term_of(nd))), x1, x2, w)
    case False{}:
      w

def j_voterep_count(+self: M.Host, +nd: M.Node, +gh: M.Ghost, -from: M.Host, +rterm: Nat, -granted: Bool,
  +ok1: Bool, -t: Nat, -vs: List<&2, M.Host>, higher: Bool,
  hh: S.T(S.imp(higher, Nat.is_gt(rterm, M.term_of(nd)))), +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.voterep_count(nd, gh, from, rterm, granted, ok1, t, vs, higher), x1, x2):
  match higher:
    case True{}:
      j_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, w, gt_le(rterm, M.term_of(nd), hh))
    case False{}:
      j_set_elect(self, nd, gh, M.Voting{t, Bool.pick(List<&2, M.Host>, granted, from <> vs, vs)}, x1, x2, w)

def j_voterep_leads(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, someone: Bool,
  hs: S.T(S.imp(someone, Nat.is_ge(rterm, M.term_of(nd)))), +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.voterep_leads(nd, gh, from, rterm, granted, ok1, t, vs, someone), x1, x2):
  match someone:
    case True{}:
      j_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, w, ge_le(rterm, M.term_of(nd), hs))
    case False{}:
      j_voterep_count(self, nd, gh, from, rterm, granted, ok1, t, vs, Nat.is_gt(rterm, M.term_of(nd)),
        imp_refl(Nat.is_gt(rterm, M.term_of(nd))), x1, x2, w)

def j_voterep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, mine: Bool,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs, mine), x1, x2):
  match mine:
    case True{}:
      j_voterep_leads(self, nd, gh, from, rterm, granted, ok1, t, vs,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)),
        imp_and_r(M.leads_other(self, ldr), Nat.is_ge(rterm, M.term_of(nd))), x1, x2, w)
    case False{}:
      w

def j_vote_rep_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +rterm: Nat, +granted: Bool, +ldr: Maybe<&2, M.Host>, +ok1: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.on_vote_rep_go(self, nd, gh, from, pre, asked, rterm, granted, ldr, ok1, e), x1, x2):
  match e:
    case M.Idle{}:
      w
    case M.PreVoting{+t, +g, +leads}:
      j_prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, pre && Nat.is_eq(asked, t), x1, x2, w)
    case M.Voting{+t, +vs}:
      j_voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs,
        Bool.not(pre) && Nat.is_eq(asked, t), x1, x2, w)

# handle_append
def j_append_done(-self: M.Host, nd: M.Node, -gh: M.Ghost, -from: M.Host, -their: Nat, res: M.AppRes,
  -x1: M.Node, -x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.append_done(self, nd, gh, from, their, res), x1, x2):
  match nd res:
    case M.Node{M.Disk{t, v, l}, m} M.AppRes{rok, rr, xs}:
      w

def j_append_resync(-self: M.Host, +nd: M.Node, -gh: M.Ghost, -from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +ok2: Bool, resync: Bool,
  -x1: M.Node, -x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.append_resync(self, nd, gh, from, their, prev, pid, es, ok2, resync), x1, x2):
  match resync:
    case True{}:
      w
    case False{}:
      j_append_done(self, nd, gh, from, their,
        M.append_from_leader(M.log_of(nd), M.term_of(nd), prev, pid, es, ok2), x1, x2, w)

def j_append_stored(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +resync: Bool, +ok2: Bool, notstored: Bool,
  -x1: M.Node, -x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.append_stored(self, nd, gh, from, their, prev, pid, es, resync, ok2, notstored), x1, x2):
  match notstored:
    case True{}:
      w
    case False{}:
      j_append_resync(self, M.set_contact(nd, from), gh, from, their, prev, pid, es, ok2, resync, x1, x2,
        j_set_contact(self, nd, gh, from, x1, x2, w))

def j_append_stale(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +resync: Bool, +ok1: Bool, +ok2: Bool, stale: Bool,
  hs: S.T(S.imp(Bool.not(stale), Nat.is_le(M.term_of(nd), their))),
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.append_stale(self, nd, gh, from, their, prev, pid, es, resync, ok1, ok2, stale), x1, x2):
  match stale:
    case True{}:
      w
    case False{}:
      +need = (Bool.not(M.is_follower(M.role_of(nd))) || Bool.not(M.leader_is(M.leader_of(nd), from)))
                || Nat.is_gt(their, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, need, M.become_follower(nd, their, Some{from}, ok1), nd)
      j_append_stored(self, nd1, gh, from, their, prev, pid, es, resync, ok2, Nat.is_lt(M.term_of(nd1), their),
        x1, x2,
        pick_case(M.Node, z => JN(self, z, gh, x1, x2), need, M.become_follower(nd, their, Some{from}, ok1), nd,
          hc => j_bf(self, nd, gh, their, Some{from}, ok1, x1, x2, w, hs),
          hn => w))

# the leader reads an append's answer
def j_rep_cont(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, -hseq: Nat, -r: M.Reason, cont: Bool,
  -x1: M.Node, -x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.rep_cont(nd, gh, from, hseq, r, cont), x1, x2):
  match cont:
    case True{}:
      j_set_peer_of(self, nd, gh, from, M.Peer{Some{hseq}, M.peer_resync(M.peer_of(M.mem_of(nd), from))}, x1, x2, w)
    case False{}:
      j_set_peer_of(self, nd, gh, from, M.Peer{None{}, M.is_behind(r) || M.is_diverged(r)}, x1, x2, w)

def j_rep_ok(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +hseq: Nat, +r: M.Reason,
  +hid: Maybe<&2, Nat>, ok: Bool, -x1: M.Node, -x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.rep_ok(self, nd, gh, from, hseq, r, hid, ok), x1, x2):
  match ok:
    case True{}:
      j_advance(self, M.set_peer_of(nd, from, M.Peer{Some{hseq}, False{}}), gh, x1, x2,
        j_set_peer_of(self, nd, gh, from, M.Peer{Some{hseq}, False{}}, x1, x2, w))
    case False{}:
      j_rep_cont(self, nd, gh, from, hseq, r, M.is_behind(r) && M.can_continue(M.log_of(nd), hseq, hid), x1, x2, w)

def j_rep_higher(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, higher: Bool,
  hh: S.T(S.imp(higher, Nat.is_gt(rterm, M.term_of(nd)))), +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, higher), x1, x2):
  match higher:
    case True{}:
      j_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, w, gt_le(rterm, M.term_of(nd), hh))
    case False{}:
      j_rep_ok(self, nd, gh, from, hseq, r, hid, ok, x1, x2, w)

def j_rep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, mine: Bool,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.rep_mine(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, mine), x1, x2):
  match mine:
    case True{}:
      j_rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, Nat.is_gt(rterm, M.term_of(nd)),
        imp_refl(Nat.is_gt(rterm, M.term_of(nd))), x1, x2, w)
    case False{}:
      w

def j_recv(+self: M.Host, +nd: M.Node, +gh: M.Ghost, m: M.Msg, +ok1: Bool, +ok2: Bool,
  +x1: M.Node, +x2: M.Node, +w: JN(self, nd, gh, x1, x2))
  -> JOut(self, M.recv(self, nd, gh, m, ok1, ok2), x1, x2):
  match m:
    case M.VoteReq{from, to, pre, t, clog}:
      j_vote(self, nd, gh, from, pre, t, clog, ok1, ok2, x1, x2, w)
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      j_vote_rep_go(self, nd, gh, from, pre, asked, t, granted, ldr, ok1, M.elect_of(nd), x1, x2, w)
    case M.AppReq{from, to, +t, prev, pid, es, resync, base}:
      j_append_stale(self, nd, gh, from, t, prev, pid, es, resync, ok1, ok2,
        Nat.is_lt(t, M.term_of(nd)), nlt_imp(t, M.term_of(nd)), x1, x2, w)
    case M.AppRep{from, to, asked, t, ok, r, hseq, hid}:
      j_rep_mine(self, nd, gh, from, t, ok, r, hseq, hid, ok1,
        M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked), x1, x2, w)

# Law 2 over whole states
# -----------------------

def INV(+s: M.St) -> Bool:
  JA(S.grants(s))
    && (VI(M.HA{}, M.term_of(M.get(s, M.HA{})), M.vote_of(M.get(s, M.HA{})), S.grants(s))
      && (VI(M.HB{}, M.term_of(M.get(s, M.HB{})), M.vote_of(M.get(s, M.HB{})), S.grants(s))
        && VI(M.HC{}, M.term_of(M.get(s, M.HC{})), M.vote_of(M.get(s, M.HC{})), S.grants(s))))

def sw12(+x: Bool, +p: Bool, +q: Bool, +r: Bool, +w: S.T(x && (p && (q && r)))) -> S.T(x && (q && (p && r))):
  +wr = and_r(x, p && (q && r), w)
  +wqr = and_r(p, q && r, wr)
  and_i(x, q && (p && r), and_l(x, p && (q && r), w),
    and_i(q, p && r, and_l(q, r, wqr), and_i(p, r, and_l(p, q && r, wr), and_r(q, r, wqr))))

def rot(+x: Bool, +p: Bool, +q: Bool, +r: Bool, +w: S.T(x && (p && (q && r)))) -> S.T(x && (r && (p && q))):
  +wr = and_r(x, p && (q && r), w)
  +wqr = and_r(p, q && r, wr)
  and_i(x, r && (p && q), and_l(x, p && (q && r), w),
    and_i(r, p && q, and_r(q, r, wqr), and_i(p, q, and_l(p, q && r, wr), and_l(q, r, wqr))))

def rot_back(+x: Bool, +p: Bool, +q: Bool, +r: Bool, +w: S.T(x && (r && (p && q)))) -> S.T(x && (p && (q && r))):
  +wr = and_r(x, r && (p && q), w)
  +wpq = and_r(r, p && q, wr)
  and_i(x, p && (q && r), and_l(x, r && (p && q), w),
    and_i(p, q && r, and_l(p, q, wpq), and_i(q, r, and_r(p, q, wpq), and_l(r, p && q, wr))))

# the state invariant, seen from the laptop that acts
def inv_j(s: M.St, n: M.Host, w: S.T(INV(s)))
  -> JN(n, M.get(s, n), M.gh_of(s), M.get(s, M.other1(n)), M.get(s, M.other2(n))):
  match s n:
    case M.St{a, b, c, net, M.Ghost{gs, ls, cs, tb}} M.HA{}:
      w
    case M.St{+a, +b, +c, net, M.Ghost{+gs, ls, cs, tb}} M.HB{}:
      sw12(JA(gs), VI(M.HA{}, M.term_of(a), M.vote_of(a), gs), VI(M.HB{}, M.term_of(b), M.vote_of(b), gs),
        VI(M.HC{}, M.term_of(c), M.vote_of(c), gs), w)
    case M.St{+a, +b, +c, net, M.Ghost{+gs, ls, cs, tb}} M.HC{}:
      rot(JA(gs), VI(M.HA{}, M.term_of(a), M.vote_of(a), gs), VI(M.HB{}, M.term_of(b), M.vote_of(b), gs),
        VI(M.HC{}, M.term_of(c), M.vote_of(c), gs), w)

# and back, once the laptop's step is done
def j_inv(s: M.St, n: M.Host, o: M.Out, -rest: List<&2, M.Msg>,
  w: JOut(n, o, M.get(s, M.other1(n)), M.get(s, M.other2(n)))) -> S.T(INV(M.run(s, n, o, rest))):
  match s n o:
    case M.St{a, b, c, net, gh0} M.HA{} M.Out{nd, msgs, M.Ghost{gs, ls, cs, tb}}:
      w
    case M.St{+a, b, +c, net, gh0} M.HB{} M.Out{+nd, msgs, M.Ghost{+gs, ls, cs, tb}}:
      sw12(JA(gs), VI(M.HB{}, M.term_of(nd), M.vote_of(nd), gs), VI(M.HA{}, M.term_of(a), M.vote_of(a), gs),
        VI(M.HC{}, M.term_of(c), M.vote_of(c), gs), w)
    case M.St{+a, +b, c, net, gh0} M.HC{} M.Out{+nd, msgs, M.Ghost{+gs, ls, cs, tb}}:
      rot_back(JA(gs), VI(M.HA{}, M.term_of(a), M.vote_of(a), gs), VI(M.HB{}, M.term_of(b), M.vote_of(b), gs),
        VI(M.HC{}, M.term_of(nd), M.vote_of(nd), gs), w)

def j_deliver(+s: M.St, +i: Nat, +ok1: Bool, +ok2: Bool, m: Maybe<&2, M.Msg>, +w: S.T(INV(s)))
  -> S.T(INV(M.deliver(s, i, ok1, ok2, m))):
  match m:
    case None{}:
      w
    case Some{+x}:
      j_inv(s, M.msg_to(x), M.recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2),
        M.remove(M.net_of(s), i),
        j_recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2,
          M.get(s, M.other1(M.msg_to(x))), M.get(s, M.other2(M.msg_to(x))), inv_j(s, M.msg_to(x), w)))

def j_setnet(s: M.St, -l: List<&2, M.Msg>, w: S.T(INV(s))) -> S.T(INV(M.set_net(s, l))):
  match s:
    case M.St{a, b, c, net, M.Ghost{gs, ls, cs, tb}}:
      w

def j_step(+s: M.St, ev: M.Ev, +w: S.T(INV(s))) -> S.T(INV(M.step(s, ev))):
  match ev:
    case M.Act{+n, +inp}:
      j_inv(s, n, M.handle(n, M.get(s, n), M.gh_of(s), inp), M.net_of(s),
        j_handle(n, M.get(s, n), M.gh_of(s), inp, M.get(s, M.other1(n)), M.get(s, M.other2(n)), inv_j(s, n, w)))
    case M.Deliver{+i, +ok1, +ok2}:
      j_deliver(s, i, ok1, ok2, M.nth(M.net_of(s), i), w)
    case M.Drop{i}:
      j_setnet(s, M.remove(M.net_of(s), i), w)
    case M.Dup{i}:
      j_setnet(s, M.dup(M.net_of(s), i), w)

# every reachable state keeps the invariant
def inv_reach(-s: M.St, r: M.Reach<s>) -> S.T(INV(s)):
  match r:
    case M.RInit{e}:
      %e : S.T(INV(_))
      Unit{}
    case M.RStep{+p, r0, ev, e}:
      %e : S.T(INV(_))
      j_step(p, ev, inv_reach(p, r0))

def inv_pw(+s: M.St, w: S.T(INV(s))) -> S.T(PW(S.grants(s))):
  +rest = VI(M.HA{}, M.term_of(M.get(s, M.HA{})), M.vote_of(M.get(s, M.HA{})), S.grants(s))
      && (VI(M.HB{}, M.term_of(M.get(s, M.HB{})), M.vote_of(M.get(s, M.HB{})), S.grants(s))
        && VI(M.HC{}, M.term_of(M.get(s, M.HC{})), M.vote_of(M.get(s, M.HC{})), S.grants(s)))
  and_l(PW(S.grants(s)), S.all_up_to_date(S.grants(s)), and_l(JA(S.grants(s)), rest, w))

def inv_utd(+s: M.St, w: S.T(INV(s))) -> S.T(S.all_up_to_date(S.grants(s))):
  +rest = VI(M.HA{}, M.term_of(M.get(s, M.HA{})), M.vote_of(M.get(s, M.HA{})), S.grants(s))
      && (VI(M.HB{}, M.term_of(M.get(s, M.HB{})), M.vote_of(M.get(s, M.HB{})), S.grants(s))
        && VI(M.HC{}, M.term_of(M.get(s, M.HC{})), M.vote_of(M.get(s, M.HC{})), S.grants(s)))
  and_r(PW(S.grants(s)), S.all_up_to_date(S.grants(s)), and_l(JA(S.grants(s)), rest, w))

# From PW to any two votes in the history
def sv_sym(+v1: M.Host, +t1: Nat, +c1: M.Host, +v2: M.Host, +t2: Nat, +c2: M.Host,
  w: S.T(S.imp(M.Host.eq(v1, v2) && Nat.is_eq(t1, t2), M.Host.eq(c1, c2))))
  -> S.T(S.imp(M.Host.eq(v2, v1) && Nat.is_eq(t2, t1), M.Host.eq(c2, c1))):
  imp_from(M.Host.eq(v2, v1) && Nat.is_eq(t2, t1), M.Host.eq(c2, c1),
    +y => heq_sym(c1, c2, imp_e(M.Host.eq(v1, v2) && Nat.is_eq(t1, t2), M.Host.eq(c1, c2), w,
      and_i(M.Host.eq(v1, v2), Nat.is_eq(t1, t2),
        heq_sym(v2, v1, and_l(M.Host.eq(v2, v1), Nat.is_eq(t2, t1), y)),
        eq_sym(t2, t1, and_r(M.Host.eq(v2, v1), Nat.is_eq(t2, t1), y))))))

def ag_nth(+v1: M.Host, +t1: Nat, +c1: M.Host, -l1: List<&2, M.Entry>, -k1: List<&2, M.Entry>,
  gs: List<&2, M.Grant>, j: Nat, w: S.T(AG(v1, t1, c1, gs)))
  -> S.T(S.same_vote(Some{M.Grant{v1, t1, c1, l1, k1}}, S.nth_grant(gs, j))):
  match gs j:
    case Nil{} j0:
      Unit{}
    case M.Grant{+v2, +t2, +c2, l2, k2} <> +r 0n:
      and_l(S.imp(M.Host.eq(v1, v2) && Nat.is_eq(t1, t2), M.Host.eq(c1, c2)), AG(v1, t1, c1, r), w)
    case M.Grant{+v2, +t2, +c2, l2, k2} <> +r 1n+j0:
      ag_nth(v1, t1, c1, l1, k1, r, j0,
        and_r(S.imp(M.Host.eq(v1, v2) && Nat.is_eq(t1, t2), M.Host.eq(c1, c2)), AG(v1, t1, c1, r), w))

def ag_nth_sym(+v1: M.Host, +t1: Nat, +c1: M.Host, -l1: List<&2, M.Entry>, -k1: List<&2, M.Entry>,
  gs: List<&2, M.Grant>, j: Nat, w: S.T(AG(v1, t1, c1, gs)))
  -> S.T(S.same_vote(S.nth_grant(gs, j), Some{M.Grant{v1, t1, c1, l1, k1}})):
  match gs j:
    case Nil{} j0:
      Unit{}
    case M.Grant{+v2, +t2, +c2, l2, k2} <> +r 0n:
      sv_sym(v1, t1, c1, v2, t2, c2,
        and_l(S.imp(M.Host.eq(v1, v2) && Nat.is_eq(t1, t2), M.Host.eq(c1, c2)), AG(v1, t1, c1, r), w))
    case M.Grant{+v2, +t2, +c2, l2, k2} <> +r 1n+j0:
      ag_nth_sym(v1, t1, c1, l1, k1, r, j0,
        and_r(S.imp(M.Host.eq(v1, v2) && Nat.is_eq(t1, t2), M.Host.eq(c1, c2)), AG(v1, t1, c1, r), w))

def pw_nth(gs: List<&2, M.Grant>, i: Nat, j: Nat, w: S.T(PW(gs)))
  -> S.T(S.same_vote(S.nth_grant(gs, i), S.nth_grant(gs, j))):
  match gs i j:
    case Nil{} i0 j0:
      Unit{}
    case M.Grant{+v, +t, +c, l, k} <> r 0n 0n:
      imp_yes(M.Host.eq(v, v) && Nat.is_eq(t, t), M.Host.eq(c, c), heq_refl(c))
    case M.Grant{+v, +t, +c, l, k} <> +r 0n 1n+j0:
      ag_nth(v, t, c, l, k, r, j0, and_l(AG(v, t, c, r), PW(r), w))
    case M.Grant{+v, +t, +c, l, k} <> +r 1n+i0 0n:
      ag_nth_sym(v, t, c, l, k, r, i0, and_l(AG(v, t, c, r), PW(r), w))
    case M.Grant{+v, +t, +c, l, k} <> +r 1n+i0 1n+j0:
      pw_nth(r, i0, j0, and_r(AG(v, t, c, r), PW(r), w))

# Law 3: a pre-vote touches no disk
# =================================

def dv_alive(-self: M.Host, -nd: M.Node, -gh: M.Ghost, -from: M.Host, -asked: Nat, -clog: List<&2, M.Entry>,
  -ok1: Bool, -ok2: Bool, live: Bool, ld: Maybe<&2, M.Host>)
  -> {M.disk_of(onode(M.vote_alive(self, nd, gh, from, True{}, asked, clog, ok1, ok2, live, ld))) == M.disk_of(nd) : M.Disk}:
  match live ld:
    case True{} Some{l}:
      {==}
    case True{} None{}:
      {==}
    case False{} ld0:
      {==}

def dv(-self: M.Host, nd: M.Node, -gh: M.Ghost, -from: M.Host, -asked: Nat, -clog: List<&2, M.Entry>,
  -ok1: Bool, -ok2: Bool)
  -> {M.disk_of(onode(M.handle_vote(self, nd, gh, from, True{}, asked, clog, ok1, ok2))) == M.disk_of(nd) : M.Disk}:
  match nd:
    case M.Node{+d, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      dv_alive(self, M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, from, asked, clog, ok1, ok2,
        M.alive(M.Mem{r, ld, f, c, p, e, pa, pb, pc}), ld)

# a laptop's step changes only that laptop's disk
def d_run(s: M.St, n: M.Host, out: M.Out, -rest: List<&2, M.Msg>, h: M.Host,
  e: {M.disk_of(onode(out)) == M.disk_of(M.get(s, n)) : M.Disk})
  -> {M.disk_of(M.get(M.run(s, n, out, rest), h)) == M.disk_of(M.get(s, h)) : M.Disk}:
  match s n out h:
    case M.St{a, b, c, net, gh} M.HA{} M.Out{nd, msgs, g2} M.HA{}:
      e
    case M.St{a, b, c, net, gh} M.HA{} M.Out{nd, msgs, g2} M.HB{}:
      {==}
    case M.St{a, b, c, net, gh} M.HA{} M.Out{nd, msgs, g2} M.HC{}:
      {==}
    case M.St{a, b, c, net, gh} M.HB{} M.Out{nd, msgs, g2} M.HA{}:
      {==}
    case M.St{a, b, c, net, gh} M.HB{} M.Out{nd, msgs, g2} M.HB{}:
      e
    case M.St{a, b, c, net, gh} M.HB{} M.Out{nd, msgs, g2} M.HC{}:
      {==}
    case M.St{a, b, c, net, gh} M.HC{} M.Out{nd, msgs, g2} M.HA{}:
      {==}
    case M.St{a, b, c, net, gh} M.HC{} M.Out{nd, msgs, g2} M.HB{}:
      {==}
    case M.St{a, b, c, net, gh} M.HC{} M.Out{nd, msgs, g2} M.HC{}:
      e

def pv_req(+s: M.St, +i: Nat, +ok1: Bool, +ok2: Bool, +from: M.Host, +to: M.Host, pre: Bool, +t: Nat,
  +clog: List<&2, M.Entry>, +h: M.Host, w: S.T(pre))
  -> {M.disk_of(M.get(M.deliver(s, i, ok1, ok2, Some{M.VoteReq{from, to, pre, t, clog}}), h))
        == M.disk_of(M.get(s, h)) : M.Disk}:
  match pre:
    case True{}:
      d_run(s, to, M.recv(to, M.get(s, to), M.gh_of(s), M.VoteReq{from, to, True{}, t, clog}, ok1, ok2),
        M.remove(M.net_of(s), i), h,
        dv(to, M.get(s, to), M.gh_of(s), from, t, clog, ok1, ok2))
    case False{}:
      Empty.absurd({M.disk_of(M.get(M.deliver(s, i, ok1, ok2, Some{M.VoteReq{from, to, False{}, t, clog}}), h))
        == M.disk_of(M.get(s, h)) : M.Disk}, w)

def pv_deliver(+s: M.St, +i: Nat, +ok1: Bool, +ok2: Bool, m: Maybe<&2, M.Msg>, +h: M.Host,
  w: S.T(S.is_prevote(m)))
  -> {M.disk_of(M.get(M.deliver(s, i, ok1, ok2, m), h)) == M.disk_of(M.get(s, h)) : M.Disk}:
  match m:
    case None{}:
      {==}
    case Some{M.VoteReq{from, to, pre, t, clog}}:
      pv_req(s, i, ok1, ok2, from, to, pre, t, clog, h, w)
    case Some{M.VoteRep{from, to, pre, asked, t, granted, ldr}}:
      Empty.absurd({M.disk_of(M.get(M.deliver(s, i, ok1, ok2,
        Some{M.VoteRep{from, to, pre, asked, t, granted, ldr}}), h)) == M.disk_of(M.get(s, h)) : M.Disk}, w)
    case Some{M.AppReq{from, to, t, prev, pid, es, resync, base}}:
      Empty.absurd({M.disk_of(M.get(M.deliver(s, i, ok1, ok2,
        Some{M.AppReq{from, to, t, prev, pid, es, resync, base}}), h)) == M.disk_of(M.get(s, h)) : M.Disk}, w)
    case Some{M.AppRep{from, to, asked, t, ok, r, hseq, hid}}:
      Empty.absurd({M.disk_of(M.get(M.deliver(s, i, ok1, ok2,
        Some{M.AppRep{from, to, asked, t, ok, r, hseq, hid}}), h)) == M.disk_of(M.get(s, h)) : M.Disk}, w)

# Law 4: a vote is granted only to an up-to-date candidate
# ========================================================
# UQ: if the answer grants, the candidate's log (clog) is at least as up to
# date as l, the voter's log when the request came in.

def UQ(o: M.Out, +clog: List<&2, M.Entry>, l: List<&2, M.Entry>) -> Data:
  S.T(S.imp(S.granted_in(S.out_msgs(o)), M.up_to_date(M.head_epoch(clog), M.len(clog), l)))

def or_false(+g: Bool, w: S.T(g || False{})) -> S.T(g):
  match g:
    case True{}:
      Unit{}
    case False{}:
      w

def u_store(-self: M.Host, -nd: M.Node, -gh: M.Ghost, -from: M.Host, -asked: Nat, -clog: List<&2, M.Entry>,
  stored: Bool, -l: List<&2, M.Entry>, hu: S.T(M.up_to_date(M.head_epoch(clog), M.len(clog), l)))
  -> UQ(M.vote_store(self, nd, gh, from, asked, clog, stored), clog, l):
  match stored:
    case True{}:
      hu
    case False{}:
      Unit{}

def u_check(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, +asked: Nat, -clog: List<&2, M.Entry>,
  +ok2: Bool, can: Bool, -l: List<&2, M.Entry>,
  hc: S.T(S.imp(can, M.up_to_date(M.head_epoch(clog), M.len(clog), l))))
  -> UQ(M.vote_check(self, nd, gh, from, asked, clog, ok2, can), clog, l):
  match can:
    case True{}:
      u_store(self, nd, gh, from, asked, clog, ok2 && Nat.is_eq(M.term_of(nd), asked), l, hc)
    case False{}:
      Unit{}

def imp_and_into(+a: Bool, +b: Bool, -c: Bool, w: S.T(S.imp(a, c))) -> S.T(S.imp(a && b, c)):
  match a:
    case True{}:
      imp_yes(b, c, w)
    case False{}:
      Unit{}

def u_stale(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, +asked: Nat, -clog: List<&2, M.Entry>,
  +ok1: Bool, +ok2: Bool, +utd: Bool, stale: Bool, -l: List<&2, M.Entry>,
  hu: S.T(S.imp(utd, M.up_to_date(M.head_epoch(clog), M.len(clog), l))))
  -> UQ(M.vote_stale(self, nd, gh, from, asked, clog, ok1, ok2, utd, stale), clog, l):
  match stale:
    case True{}:
      Unit{}
    case False{}:
      +nd1 = Bool.pick(M.Node, Nat.is_gt(asked, M.term_of(nd)), M.become_follower(nd, asked, None{}, ok1), nd)
      u_check(self, nd1, gh, from, asked, clog, ok2, utd && M.vote_free(M.voted_for(M.vote_of(nd1), asked), from), l,
        imp_and_into(utd, M.vote_free(M.voted_for(M.vote_of(nd1), asked), from),
          M.up_to_date(M.head_epoch(clog), M.len(clog), l), hu))

def u_pre(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool)
  -> UQ(M.vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2), clog, M.log_of(nd)):
  match pre:
    case True{}:
      +u = M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd))
      +g = Nat.is_gt(asked, M.term_of(nd))
      imp_from((u && g) || False{}, u, +y => and_l(u, g, or_false(u && g, y)))
    case False{}:
      u_stale(self, nd, gh, from, asked, clog, ok1, ok2,
        M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)), Nat.is_lt(asked, M.term_of(nd)),
        M.log_of(nd), imp_refl(M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd))))

def u_alive(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, live: Bool, ld: Maybe<&2, M.Host>)
  -> UQ(M.vote_alive(self, nd, gh, from, pre, asked, clog, ok1, ok2, live, ld), clog, M.log_of(nd)):
  match live ld:
    case True{} Some{l}:
      Unit{}
    case True{} None{}:
      u_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2)
    case False{} ld0:
      u_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2)

# Law 5: a leader commits only an entry of its own term
# =====================================================
# Through a handler, the commit index stays at most c0 (its value before),
# except in advance_commit, which only a leader reaches. KC is the law for
# one laptop: if the index rose above c0, the laptop leads and the entry
# there is of its term.

def LC(c0: Nat, nd: M.Node) -> Data:
  S.T(Nat.is_le(M.committed_of(nd), c0))

def LO(c0: Nat, o: M.Out) -> Data:
  LC(c0, onode(o))

def KC(+c0: Nat, +nd: M.Node) -> Data:
  S.T(S.imp(Nat.is_lt(c0, M.committed_of(nd)),
    M.is_leader(M.role_of(nd)) && M.opt_eq(M.entry_term(M.log_of(nd), M.committed_of(nd)), Some{M.term_of(nd)})))

def KO(+c0: Nat, o: M.Out) -> Data:
  KC(c0, onode(o))

def le_nlt(a: Nat, b: Nat, w: S.T(Nat.is_le(a, b))) -> S.T(Bool.not(Nat.is_lt(b, a))):
  match a b:
    case 0n 0n:
      Unit{}
    case 0n 1n+bp:
      Unit{}
    case 1n+ap 0n:
      Empty.absurd(S.T(Bool.not(Nat.is_lt(0n, 1n+ap))), w)
    case 1n+ap 1n+bp:
      le_nlt(ap, bp, w)

def lc_kc(+c0: Nat, +nd: M.Node, w: LC(c0, nd)) -> KC(c0, nd):
  imp_no(Nat.is_lt(c0, M.committed_of(nd)),
    M.is_leader(M.role_of(nd)) && M.opt_eq(M.entry_term(M.log_of(nd), M.committed_of(nd)), Some{M.term_of(nd)}),
    le_nlt(M.committed_of(nd), c0, w))

def imp_and_l(+a: Bool, +b: Bool) -> S.T(S.imp(a && b, a)):
  match a b:
    case True{} True{}:
      Unit{}
    case True{} False{}:
      Unit{}
    case False{} b0:
      Unit{}

# the commit index went above c0 >= cm, so the max picked the new index
def max_is(+cm: Nat, +c: Nat, +c0: Nat, w: S.T(Nat.is_le(cm, c0)), y: S.T(Nat.is_lt(c0, Nat.max(cm, c))))
  -> {c == Nat.max(cm, c) : Nat}:
  match cm c c0:
    case 0n c1 c2:
      {==}
    case 1n+ap 0n c2:
      Empty.absurd({0n == 1n+ap : Nat}, not_e(Nat.is_lt(c2, 1n+ap), le_nlt(1n+ap, c2, w), y))
    case 1n+ap 1n+cp 0n:
      Empty.absurd({1n+cp == 1n+Nat.max(ap, cp) : Nat}, w)
    case 1n+ap 1n+cp 1n+c0p:
      %max_is(ap, cp, c0p, w, y) : {1n+cp == 1n+_ : Nat}
      {==}

def et_at(-l: List<&2, M.Entry>, -a: Nat, -b: Nat, -t: Nat, e: {a == b : Nat},
  w: S.T(M.opt_eq(M.entry_term(l, a), Some{t}))) -> S.T(M.opt_eq(M.entry_term(l, b), Some{t})):
  %e : S.T(M.opt_eq(M.entry_term(l, _), Some{t}))
  w

# frame lemmas: these keep the commit index
def c_set_elect(-c0: Nat, nd: M.Node, -x: M.Elect, w: LC(c0, nd)) -> LC(c0, M.set_elect(nd, x)):
  match nd:
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def c_set_contact(-c0: Nat, nd: M.Node, -h: M.Host, w: LC(c0, nd)) -> LC(c0, M.set_contact(nd, h)):
  match nd:
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def c_set_peer_of(-c0: Nat, nd: M.Node, h: M.Host, -x: M.Peer, w: LC(c0, nd)) -> LC(c0, M.set_peer_of(nd, h, x)):
  match nd h:
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HA{}:
      w
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HB{}:
      w
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HC{}:
      w

def c_bf(-c0: Nat, nd: M.Node, -t2: Nat, -ld: Maybe<&2, M.Host>, ok: Bool, w: LC(c0, nd))
  -> LC(c0, M.become_follower(nd, t2, ld, ok)):
  match nd ok:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} True{}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} False{}:
      w

def lead_set_peer(nd: M.Node, h: M.Host, -x: M.Peer, w: S.T(M.is_leader(M.role_of(nd))))
  -> S.T(M.is_leader(M.role_of(M.set_peer_of(nd, h, x)))):
  match nd h:
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HA{}:
      w
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HB{}:
      w
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HC{}:
      w

# advance_commit
def k_commit_go(+self: M.Host, nd: M.Node, -gh: M.Ghost, +c: Nat, -m1: Nat, good: Bool, +c0: Nat,
  hg: S.T(S.imp(good, M.opt_eq(M.entry_term(M.log_of(nd), c), Some{M.term_of(nd)}))),
  hl: S.T(M.is_leader(M.role_of(nd))), +w: LC(c0, nd))
  -> KO(c0, M.commit_go(self, nd, gh, c, m1, good)):
  match nd good:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, +cm, p, e, pa, pb, pc}} True{}:
      imp_from(Nat.is_lt(c0, Nat.max(cm, c)), M.is_leader(r) && M.opt_eq(M.entry_term(l, Nat.max(cm, c)), Some{t}),
        +y => and_i(M.is_leader(r), M.opt_eq(M.entry_term(l, Nat.max(cm, c)), Some{t}), hl,
          et_at(l, c, Nat.max(cm, c), t, max_is(cm, c, c0, w, y), hg)))
    case +nd0 False{}:
      lc_kc(c0, nd0, w)

def k_advance(+self: M.Host, +nd: M.Node, -gh: M.Ghost, +c0: Nat, hl: S.T(M.is_leader(M.role_of(nd))),
  +w: LC(c0, nd)) -> KO(c0, M.advance_commit(self, nd, gh)):
  +m1 = M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self)))
  +c = M.mid(M.len(M.log_of(nd)), m1, M.match_or0(M.peer_of(M.mem_of(nd), M.other2(self))))
  k_commit_go(self, nd, gh, c, m1, M.opt_eq(M.entry_term(M.log_of(nd), c), Some{M.term_of(nd)}), c0,
    imp_refl(M.opt_eq(M.entry_term(M.log_of(nd), c), Some{M.term_of(nd)})), hl, w)

# Timeout
def c_timeout_go(-self: M.Host, +nd: M.Node, -gh: M.Ghost, busy: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.timeout_go(self, nd, gh, busy)):
  match busy:
    case True{}:
      w
    case False{}:
      c_set_elect(c0, nd, M.PreVoting{1n+M.term_of(nd), 0n, False{}}, w)

def c_timeout(-self: M.Host, +nd: M.Node, -gh: M.Ghost, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.on_timeout(self, nd, gh)):
  c_timeout_go(self, nd, gh, M.is_leader(M.role_of(nd)) || Bool.not(M.is_idle(M.elect_of(nd))), c0, w)

# Campaign
def c_campaign_vote(-self: M.Host, nd: M.Node, -gh: M.Ghost, ok_vote: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.campaign_vote(self, M.set_term(nd, 1n+M.term_of(nd), True{}), gh, ok_vote)):
  match nd ok_vote:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} True{}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} False{}:
      w

def c_campaign_store(-self: M.Host, nd: M.Node, -gh: M.Ghost, ok_term: Bool, ok_vote: Bool, -c0: Nat,
  +w: LC(c0, nd)) -> LO(c0, M.campaign_store(self, nd, gh, ok_term, ok_vote)):
  match ok_term:
    case True{}:
      c_campaign_vote(self, nd, gh, ok_vote, c0, w)
    case False{}:
      w

def c_campaign_run(-self: M.Host, nd: M.Node, -gh: M.Ghost, ok_term: Bool, ok_vote: Bool, go: Bool, -c0: Nat,
  +w: LC(c0, nd)) -> LO(c0, M.campaign_run(self, nd, gh, ok_term, ok_vote, go)):
  match go:
    case True{}:
      c_campaign_store(self, nd, gh, ok_term, ok_vote, c0, w)
    case False{}:
      w

def c_campaign_go(-self: M.Host, +nd: M.Node, -gh: M.Ghost, ok_term: Bool, ok_vote: Bool, e: M.Elect, -c0: Nat,
  +w: LC(c0, nd)) -> LO(c0, M.campaign_go(self, nd, gh, ok_term, ok_vote, e)):
  match e:
    case M.PreVoting{t, +g, +leads}:
      c_campaign_run(self, M.set_elect(nd, M.Idle{}), gh, ok_term, ok_vote,
        (M.is_follower(M.role_of(nd)) && Bool.not(M.alive(M.mem_of(nd))))
          && (Bool.not(leads) && Nat.is_ge(1n+g, 2n)),
        c0, c_set_elect(c0, nd, M.Idle{}, w))
    case M.Idle{}:
      w
    case M.Voting{t, vs}:
      w

def c_campaign(-self: M.Host, +nd: M.Node, -gh: M.Ghost, ok_term: Bool, ok_vote: Bool, -c0: Nat,
  +w: LC(c0, nd)) -> LO(c0, M.on_campaign(self, nd, gh, ok_term, ok_vote)):
  c_campaign_go(self, nd, gh, ok_term, ok_vote, M.elect_of(nd), c0, w)

# EndVote: a new leader starts at commit index 0
def c_endvote_won(-self: M.Host, nd: M.Node, -gh: M.Ghost, ok: Bool, won: Bool, cand: Bool, +c0: Nat,
  +w: LC(c0, nd)) -> LO(c0, M.endvote_won(self, nd, gh, ok, won, cand)):
  match nd ok won cand:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} True{} True{} c1:
      le_zero(c0)
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} False{} True{} c1:
      le_zero(c0)
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} o False{} True{}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} o False{} False{}:
      w

def c_endvote_go(-self: M.Host, +nd: M.Node, -gh: M.Ghost, ok: Bool, e: M.Elect, +c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.endvote_go(self, nd, gh, ok, e)):
  match e:
    case M.Voting{+t, +vs}:
      c_endvote_won(self, M.set_elect(nd, M.Idle{}), gh, ok,
        (M.is_candidate(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), t)) && Nat.is_ge(1n+M.hlen(vs), 2n),
        M.is_candidate(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), t),
        c0, c_set_elect(c0, nd, M.Idle{}, w))
    case M.Idle{}:
      w
    case M.PreVoting{t, g, leads}:
      w

# Send, ClientWrite, the leader's own events, Expire, Crash
def c_send_go(-self: M.Host, -nd: M.Node, -gh: M.Ghost, -to: M.Host, -k: Nat, go: Bool, -c0: Nat,
  w: LC(c0, nd)) -> LO(c0, M.send_go(self, nd, gh, to, k, go)):
  match go:
    case True{}:
      w
    case False{}:
      w

def c_write_go(nd: M.Node, -gh: M.Ghost, -req: Nat, go: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.write_go(nd, gh, req, go)):
  match nd go:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} True{}:
      w
    case nd0 False{}:
      w

def c_fail_go(+nd: M.Node, -gh: M.Ghost, ok: Bool, go: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.fail_go(nd, gh, ok, go)):
  match go:
    case True{}:
      c_bf(c0, nd, 1n+M.term_of(nd), None{}, ok, w)
    case False{}:
      w

def c_stepdown_go(+nd: M.Node, -gh: M.Ghost, go: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.stepdown_go(nd, gh, go)):
  match go:
    case True{}:
      c_bf(c0, nd, M.term_of(nd), None{}, True{}, w)
    case False{}:
      w

def c_noanswer_go(+nd: M.Node, -gh: M.Ghost, +to: M.Host, go: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.noanswer_go(nd, gh, to, go)):
  match go:
    case True{}:
      c_set_peer_of(c0, nd, to, M.Peer{None{}, M.peer_resync(M.peer_of(M.mem_of(nd), to))}, w)
    case False{}:
      w

def c_expire(nd: M.Node, -c0: Nat, w: LC(c0, nd)) -> LC(c0, M.set_quiet(nd)):
  match nd:
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

# handle_vote
def c_vote_store(-self: M.Host, nd: M.Node, -gh: M.Ghost, -from: M.Host, -asked: Nat, -clog: List<&2, M.Entry>,
  stored: Bool, -c0: Nat, +w: LC(c0, nd)) -> LO(c0, M.vote_store(self, nd, gh, from, asked, clog, stored)):
  match nd stored:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} True{}:
      w
    case nd0 False{}:
      w

def c_vote_check(-self: M.Host, +nd: M.Node, -gh: M.Ghost, -from: M.Host, +asked: Nat, -clog: List<&2, M.Entry>,
  +ok2: Bool, can: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.vote_check(self, nd, gh, from, asked, clog, ok2, can)):
  match can:
    case True{}:
      c_vote_store(self, nd, gh, from, asked, clog, ok2 && Nat.is_eq(M.term_of(nd), asked), c0, w)
    case False{}:
      w

def c_vote_stale(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, +asked: Nat, -clog: List<&2, M.Entry>,
  +ok1: Bool, +ok2: Bool, +utd: Bool, stale: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.vote_stale(self, nd, gh, from, asked, clog, ok1, ok2, utd, stale)):
  match stale:
    case True{}:
      w
    case False{}:
      +up = Nat.is_gt(asked, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, up, M.become_follower(nd, asked, None{}, ok1), nd)
      c_vote_check(self, nd1, gh, from, asked, clog, ok2,
        utd && M.vote_free(M.voted_for(M.vote_of(nd1), asked), from), c0,
        pick_case(M.Node, z => LC(c0, z), up, M.become_follower(nd, asked, None{}, ok1), nd,
          hc => c_bf(c0, nd, asked, None{}, ok1, w),
          hn => w))

def c_vote_pre(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2)):
  match pre:
    case True{}:
      w
    case False{}:
      c_vote_stale(self, nd, gh, from, asked, clog, ok1, ok2,
        M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)), Nat.is_lt(asked, M.term_of(nd)), c0, w)

def c_vote_alive(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, live: Bool, ld: Maybe<&2, M.Host>, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.vote_alive(self, nd, gh, from, pre, asked, clog, ok1, ok2, live, ld)):
  match live ld:
    case True{} Some{l}:
      w
    case True{} None{}:
      c_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, c0, w)
    case False{} ld0:
      c_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, c0, w)

def c_vote(-self: M.Host, nd: M.Node, -gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.handle_vote(self, nd, gh, from, pre, asked, clog, ok1, ok2)):
  match nd:
    case M.Node{+d, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      c_vote_alive(self, M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, from, pre, asked, clog, ok1, ok2,
        M.alive(M.Mem{r, ld, f, c, p, e, pa, pb, pc}), ld, c0, w)

# answers to (pre-)votes
def c_prerep_count(+nd: M.Node, -gh: M.Ghost, +rterm: Nat, -granted: Bool, +ok1: Bool,
  -t: Nat, -g: Nat, -leads: Bool, higher: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.prerep_count(nd, gh, rterm, granted, ok1, t, g, leads, higher)):
  match higher:
    case True{}:
      c_bf(c0, nd, rterm, None{}, ok1, w)
    case False{}:
      c_set_elect(c0, nd, M.PreVoting{t, Bool.pick(Nat, granted, 1n+g, g), leads}, w)

def c_prerep_leads(+nd: M.Node, -gh: M.Ghost, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, someone: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.prerep_leads(nd, gh, rterm, granted, ok1, t, g, leads, someone)):
  match someone:
    case True{}:
      c_set_elect(c0, M.become_follower(nd, rterm, None{}, ok1), M.PreVoting{t, g, True{}},
        c_bf(c0, nd, rterm, None{}, ok1, w))
    case False{}:
      c_prerep_count(nd, gh, rterm, granted, ok1, t, g, leads, Nat.is_gt(rterm, M.term_of(nd)), c0, w)

def c_prerep_mine(+self: M.Host, +nd: M.Node, -gh: M.Ghost, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +g: Nat, +leads: Bool, mine: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, mine)):
  match mine:
    case True{}:
      c_prerep_leads(nd, gh, rterm, granted, ok1, t, g, leads,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)), c0, w)
    case False{}:
      w

def c_voterep_count(+nd: M.Node, -gh: M.Ghost, -from: M.Host, +rterm: Nat, -granted: Bool, +ok1: Bool,
  -t: Nat, -vs: List<&2, M.Host>, higher: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.voterep_count(nd, gh, from, rterm, granted, ok1, t, vs, higher)):
  match higher:
    case True{}:
      c_bf(c0, nd, rterm, None{}, ok1, w)
    case False{}:
      c_set_elect(c0, nd, M.Voting{t, Bool.pick(List<&2, M.Host>, granted, from <> vs, vs)}, w)

def c_voterep_leads(+nd: M.Node, -gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +vs: List<&2, M.Host>, someone: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.voterep_leads(nd, gh, from, rterm, granted, ok1, t, vs, someone)):
  match someone:
    case True{}:
      c_bf(c0, nd, rterm, None{}, ok1, w)
    case False{}:
      c_voterep_count(nd, gh, from, rterm, granted, ok1, t, vs, Nat.is_gt(rterm, M.term_of(nd)), c0, w)

def c_voterep_mine(+self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, mine: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs, mine)):
  match mine:
    case True{}:
      c_voterep_leads(nd, gh, from, rterm, granted, ok1, t, vs,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)), c0, w)
    case False{}:
      w

def c_vote_rep_go(+self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +rterm: Nat, +granted: Bool, +ldr: Maybe<&2, M.Host>, +ok1: Bool, e: M.Elect, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.on_vote_rep_go(self, nd, gh, from, pre, asked, rterm, granted, ldr, ok1, e)):
  match e:
    case M.Idle{}:
      w
    case M.PreVoting{+t, +g, +leads}:
      c_prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, pre && Nat.is_eq(asked, t), c0, w)
    case M.Voting{+t, +vs}:
      c_voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs, Bool.not(pre) && Nat.is_eq(asked, t), c0, w)

# handle_append
def c_append_done(-self: M.Host, nd: M.Node, -gh: M.Ghost, -from: M.Host, -their: Nat, res: M.AppRes,
  -c0: Nat, +w: LC(c0, nd)) -> LO(c0, M.append_done(self, nd, gh, from, their, res)):
  match nd res:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.AppRes{rok, rr, xs}:
      w

def c_append_resync(-self: M.Host, +nd: M.Node, -gh: M.Ghost, -from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +ok2: Bool, resync: Bool, -c0: Nat, +w: LC(c0, nd))
  -> LO(c0, M.append_resync(self, nd, gh, from, their, prev, pid, es, ok2, resync)):
  match resync:
    case True{}:
      w
    case False{}:
      c_append_done(self, nd, gh, from, their, M.append_from_leader(M.log_of(nd), M.term_of(nd), prev, pid, es, ok2),
        c0, w)

def c_append_stored(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +resync: Bool, +ok2: Bool, notstored: Bool, -c0: Nat,
  +w: LC(c0, nd)) -> LO(c0, M.append_stored(self, nd, gh, from, their, prev, pid, es, resync, ok2, notstored)):
  match notstored:
    case True{}:
      w
    case False{}:
      c_append_resync(self, M.set_contact(nd, from), gh, from, their, prev, pid, es, ok2, resync, c0,
        c_set_contact(c0, nd, from, w))

def c_append_stale(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +resync: Bool, +ok1: Bool, +ok2: Bool, stale: Bool, -c0: Nat,
  +w: LC(c0, nd)) -> LO(c0, M.append_stale(self, nd, gh, from, their, prev, pid, es, resync, ok1, ok2, stale)):
  match stale:
    case True{}:
      w
    case False{}:
      +need = (Bool.not(M.is_follower(M.role_of(nd))) || Bool.not(M.leader_is(M.leader_of(nd), from)))
                || Nat.is_gt(their, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, need, M.become_follower(nd, their, Some{from}, ok1), nd)
      c_append_stored(self, nd1, gh, from, their, prev, pid, es, resync, ok2, Nat.is_lt(M.term_of(nd1), their), c0,
        pick_case(M.Node, z => LC(c0, z), need, M.become_follower(nd, their, Some{from}, ok1), nd,
          hc => c_bf(c0, nd, their, Some{from}, ok1, w),
          hn => w))

# the leader reads an append's answer; an accepted one advances the commit
def c_rep_cont(+nd: M.Node, -gh: M.Ghost, +from: M.Host, -hseq: Nat, -r: M.Reason, cont: Bool, -c0: Nat,
  +w: LC(c0, nd)) -> LO(c0, M.rep_cont(nd, gh, from, hseq, r, cont)):
  match cont:
    case True{}:
      c_set_peer_of(c0, nd, from, M.Peer{Some{hseq}, M.peer_resync(M.peer_of(M.mem_of(nd), from))}, w)
    case False{}:
      c_set_peer_of(c0, nd, from, M.Peer{None{}, M.is_behind(r) || M.is_diverged(r)}, w)

def k_rep_ok(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +hseq: Nat, +r: M.Reason,
  +hid: Maybe<&2, Nat>, ok: Bool, +c0: Nat, hl: S.T(M.is_leader(M.role_of(nd))), +w: LC(c0, nd))
  -> KO(c0, M.rep_ok(self, nd, gh, from, hseq, r, hid, ok)):
  match ok:
    case True{}:
      k_advance(self, M.set_peer_of(nd, from, M.Peer{Some{hseq}, False{}}), gh, c0,
        lead_set_peer(nd, from, M.Peer{Some{hseq}, False{}}, hl),
        c_set_peer_of(c0, nd, from, M.Peer{Some{hseq}, False{}}, w))
    case False{}:
      lc_kc(c0, onode(M.rep_cont(nd, gh, from, hseq, r, M.is_behind(r) && M.can_continue(M.log_of(nd), hseq, hid))),
        c_rep_cont(nd, gh, from, hseq, r, M.is_behind(r) && M.can_continue(M.log_of(nd), hseq, hid), c0, w))

def k_rep_higher(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, higher: Bool, +c0: Nat,
  hl: S.T(M.is_leader(M.role_of(nd))), +w: LC(c0, nd))
  -> KO(c0, M.rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, higher)):
  match higher:
    case True{}:
      lc_kc(c0, M.become_follower(nd, rterm, None{}, ok1), c_bf(c0, nd, rterm, None{}, ok1, w))
    case False{}:
      k_rep_ok(self, nd, gh, from, hseq, r, hid, ok, c0, hl, w)

def k_rep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, mine: Bool, +c0: Nat,
  hm: S.T(S.imp(mine, M.is_leader(M.role_of(nd)))), +w: LC(c0, nd))
  -> KO(c0, M.rep_mine(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, mine)):
  match mine:
    case True{}:
      k_rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, Nat.is_gt(rterm, M.term_of(nd)), c0, hm, w)
    case False{}:
      lc_kc(c0, nd, w)

# the leader stores its write, or advances on its own tick
def k_confirm_go(+self: M.Host, nd: M.Node, -gh: M.Ghost, lead: Bool, p: Maybe<&2, M.Entry>, +c0: Nat,
  hl: S.T(S.imp(lead, M.is_leader(M.role_of(nd)))), +w: LC(c0, nd))
  -> KO(c0, M.confirm_go(self, nd, gh, lead, p)):
  match nd lead p:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p0, +e, +pa, +pb, +pc}} True{} Some{+x}:
      k_advance(self,
        M.set_pending(M.set_log(M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p0, e, pa, pb, pc}}, x <> l), None{}),
        gh, c0, hl, w)
    case +nd0 True{} None{}:
      lc_kc(c0, nd0, w)
    case +nd0 False{} p1:
      lc_kc(c0, nd0, w)

def k_lead_go(+self: M.Host, +nd: M.Node, -gh: M.Ghost, go: Bool, +c0: Nat,
  hl: S.T(S.imp(go, M.is_leader(M.role_of(nd)))), +w: LC(c0, nd)) -> KO(c0, M.lead_go(self, nd, gh, go)):
  match go:
    case True{}:
      k_advance(self, nd, gh, c0, hl, w)
    case False{}:
      lc_kc(c0, nd, w)

def k_handle(+self: M.Host, +nd: M.Node, +gh: M.Ghost, inp: M.Inp, +c0: Nat, +w: LC(c0, nd))
  -> KO(c0, M.handle(self, nd, gh, inp)):
  match inp:
    case M.Timeout{}:
      lc_kc(c0, onode(M.on_timeout(self, nd, gh)), c_timeout(self, nd, gh, c0, w))
    case M.Campaign{+ok_term, +ok_vote}:
      lc_kc(c0, onode(M.on_campaign(self, nd, gh, ok_term, ok_vote)), c_campaign(self, nd, gh, ok_term, ok_vote, c0, w))
    case M.EndVote{+ok}:
      lc_kc(c0, onode(M.on_endvote(self, nd, gh, ok)), c_endvote_go(self, nd, gh, ok, M.elect_of(nd), c0, w))
    case M.Send{+to, +k}:
      lc_kc(c0, onode(M.on_send(self, nd, gh, to, k)),
        c_send_go(self, nd, gh, to, k, M.is_leader(M.role_of(nd)) && Bool.not(M.Host.eq(to, self)), c0, w))
    case M.ClientWrite{+req}:
      lc_kc(c0, onode(M.on_write(nd, gh, req)),
        c_write_go(nd, gh, req,
          (M.is_leader(M.role_of(nd)) && M.is_none_entry(M.pending_of(nd))) && Bool.not(M.has_req(M.log_of(nd), req)),
          c0, w))
    case M.ConfirmOk{}:
      k_confirm_go(self, nd, gh, M.is_leader(M.role_of(nd)), M.pending_of(nd), c0,
        imp_refl(M.is_leader(M.role_of(nd))), w)
    case M.ConfirmFail{+ok}:
      lc_kc(c0, onode(M.on_confirm_fail(nd, gh, ok)),
        c_fail_go(nd, gh, ok, M.is_leader(M.role_of(nd)) && Bool.not(M.is_none_entry(M.pending_of(nd))), c0, w))
    case M.Advance{}:
      k_lead_go(self, nd, gh, M.is_leader(M.role_of(nd)), c0, imp_refl(M.is_leader(M.role_of(nd))), w)
    case M.StepDown{}:
      lc_kc(c0, onode(M.stepdown_go(nd, gh, M.is_leader(M.role_of(nd)))),
        c_stepdown_go(nd, gh, M.is_leader(M.role_of(nd)), c0, w))
    case M.NoAnswer{+to}:
      lc_kc(c0, onode(M.noanswer_go(nd, gh, to, M.is_leader(M.role_of(nd)))),
        c_noanswer_go(nd, gh, to, M.is_leader(M.role_of(nd)), c0, w))
    case M.Expire{}:
      lc_kc(c0, M.set_quiet(nd), c_expire(nd, c0, w))
    case M.Crash{}:
      lc_kc(c0, M.Node{M.disk_of(nd), M.fresh_mem()}, le_zero(c0))

def k_recv(+self: M.Host, +nd: M.Node, +gh: M.Ghost, m: M.Msg, +ok1: Bool, +ok2: Bool, +c0: Nat, +w: LC(c0, nd))
  -> KO(c0, M.recv(self, nd, gh, m, ok1, ok2)):
  match m:
    case M.VoteReq{+from, to, +pre, +t, +clog}:
      lc_kc(c0, onode(M.handle_vote(self, nd, gh, from, pre, t, clog, ok1, ok2)),
        c_vote(self, nd, gh, from, pre, t, clog, ok1, ok2, c0, w))
    case M.VoteRep{+from, to, +pre, +asked, +t, +granted, +ldr}:
      lc_kc(c0, onode(M.on_vote_rep(self, nd, gh, from, pre, asked, t, granted, ldr, ok1)),
        c_vote_rep_go(self, nd, gh, from, pre, asked, t, granted, ldr, ok1, M.elect_of(nd), c0, w))
    case M.AppReq{+from, to, +t, +prev, +pid, +es, +resync, base}:
      lc_kc(c0, onode(M.on_append(self, nd, gh, from, t, prev, pid, es, resync, ok1, ok2)),
        c_append_stale(self, nd, gh, from, t, prev, pid, es, resync, ok1, ok2, Nat.is_lt(t, M.term_of(nd)), c0, w))
    case M.AppRep{+from, to, +asked, +t, +ok, +r, +hseq, +hid}:
      k_rep_mine(self, nd, gh, from, t, ok, r, hseq, hid, ok1,
        M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked), c0,
        imp_and_l(M.is_leader(M.role_of(nd)), Nat.is_eq(M.term_of(nd), asked)), w)

# over whole states
def kc_refl(+x: M.Node) -> KC(M.committed_of(x), x):
  lc_kc(M.committed_of(x), x, le_refl(M.committed_of(x)))

def k_run(s: M.St, n: M.Host, out: M.Out, -rest: List<&2, M.Msg>, h: M.Host,
  w: KC(M.committed_of(M.get(s, n)), onode(out)))
  -> KC(M.committed_of(M.get(s, h)), M.get(M.run(s, n, out, rest), h)):
  match s n out h:
    case M.St{a, b, c, net, gh} M.HA{} M.Out{nd, msgs, g2} M.HA{}:
      w
    case M.St{a, +b, c, net, gh} M.HA{} M.Out{nd, msgs, g2} M.HB{}:
      kc_refl(b)
    case M.St{a, b, +c, net, gh} M.HA{} M.Out{nd, msgs, g2} M.HC{}:
      kc_refl(c)
    case M.St{+a, b, c, net, gh} M.HB{} M.Out{nd, msgs, g2} M.HA{}:
      kc_refl(a)
    case M.St{a, b, c, net, gh} M.HB{} M.Out{nd, msgs, g2} M.HB{}:
      w
    case M.St{a, b, +c, net, gh} M.HB{} M.Out{nd, msgs, g2} M.HC{}:
      kc_refl(c)
    case M.St{+a, b, c, net, gh} M.HC{} M.Out{nd, msgs, g2} M.HA{}:
      kc_refl(a)
    case M.St{a, +b, c, net, gh} M.HC{} M.Out{nd, msgs, g2} M.HB{}:
      kc_refl(b)
    case M.St{a, b, c, net, gh} M.HC{} M.Out{nd, msgs, g2} M.HC{}:
      w

def k_deliver(+s: M.St, +i: Nat, +ok1: Bool, +ok2: Bool, m: Maybe<&2, M.Msg>, +h: M.Host)
  -> KC(M.committed_of(M.get(s, h)), M.get(M.deliver(s, i, ok1, ok2, m), h)):
  match m:
    case None{}:
      kc_refl(M.get(s, h))
    case Some{+x}:
      k_run(s, M.msg_to(x), M.recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2),
        M.remove(M.net_of(s), i), h,
        k_recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2,
          M.committed_of(M.get(s, M.msg_to(x))), le_refl(M.committed_of(M.get(s, M.msg_to(x))))))

def k_setnet(s: M.St, -l: List<&2, M.Msg>, h: M.Host)
  -> KC(M.committed_of(M.get(s, h)), M.get(M.set_net(s, l), h)):
  match s h:
    case M.St{+a, b, c, net, gh} M.HA{}:
      kc_refl(a)
    case M.St{a, +b, c, net, gh} M.HB{}:
      kc_refl(b)
    case M.St{a, b, +c, net, gh} M.HC{}:
      kc_refl(c)

# Law 6: at most one leader per term
# ==================================
# The invariant, for the votes gs and the election wins ls in the history:
# - AL: every win of laptop c in term t has c's own vote for c in t and a
#   vote for c in t by one of the two other laptops;
# - BN: a laptop counting votes in term t (Voting{t, vs}) voted for itself
#   in t, and every laptop in vs is another laptop that voted for it in t;
# - CN: every granted vote answer on the network, from v to c for term t,
#   has a vote of v for c in t behind it, and v is not c; every vote request
#   goes to another laptop.
# Only a vote stored by handle_vote or a candidate's own vote adds a vote,
# and the history never loses one, so every step keeps the invariant. With
# law 2 (one vote per laptop per term), two wins in one term share a voter,
# so they are wins of the same laptop.

def has_grant(gs: List<&2, M.Grant>, +v: M.Host, +t: Nat, +c: M.Host) -> Bool:
  match gs:
    case Nil{}:
      False{}
    case M.Grant{gv, gt, gc, l, k} <> r:
      (M.Host.eq(gv, v) && (Nat.is_eq(gt, t) && M.Host.eq(gc, c))) || has_grant(r, v, t, c)

# c's own vote and another laptop's vote for c, in term t
def HG(+gs: List<&2, M.Grant>, +c: M.Host, +t: Nat) -> Bool:
  has_grant(gs, c, t, c) && (has_grant(gs, M.other1(c), t, c) || has_grant(gs, M.other2(c), t, c))

def AL(ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>) -> Bool:
  match ls:
    case Nil{}:
      True{}
    case M.LeaderRec{+c, +t, w} <> r:
      HG(gs, c, t) && AL(r, gs)

def VS(+n: M.Host, +t: Nat, vs: List<&2, M.Host>, +gs: List<&2, M.Grant>) -> Bool:
  match vs:
    case Nil{}:
      True{}
    case +v <> r:
      (Bool.not(M.Host.eq(v, n)) && has_grant(gs, v, t, n)) && VS(n, t, r, gs)

def BN(+n: M.Host, e: M.Elect, +gs: List<&2, M.Grant>) -> Bool:
  match e:
    case M.Voting{+t, vs}:
      has_grant(gs, n, t, n) && VS(n, t, vs, gs)
    case M.Idle{}:
      True{}
    case M.PreVoting{t, g, leads}:
      True{}

# a vote answer from `from` to `to`, for the term asked
def crep(pre: Bool, granted: Bool, +from: M.Host, +to: M.Host, asked: Nat, gs: List<&2, M.Grant>) -> Bool:
  S.imp(Bool.not(pre) && granted, Bool.not(M.Host.eq(from, to)) && has_grant(gs, from, asked, to))

# a message, seen by the laptop self that receives it
def cmsg_at(+self: M.Host, m: M.Msg, gs: List<&2, M.Grant>) -> Bool:
  match m:
    case M.VoteReq{from, to, pre, t, clog}:
      Bool.not(M.Host.eq(from, self))
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      crep(pre, granted, from, self, asked, gs)
    case M.AppReq{from, to, t, prev, pid, es, resync, base}:
      True{}
    case M.AppRep{from, to, asked, t, ok, r, hseq, hid}:
      True{}

def cmsg(+m: M.Msg, gs: List<&2, M.Grant>) -> Bool:
  cmsg_at(M.msg_to(m), m, gs)

def CN(ms: List<&2, M.Msg>, +gs: List<&2, M.Grant>) -> Bool:
  match ms:
    case Nil{}:
      True{}
    case +m <> r:
      cmsg(m, gs) && CN(r, gs)

def gls(gh: M.Ghost) -> List<&2, M.LeaderRec>:
  M.Ghost{gs, ls, cs, tb} = gh
  ls

# the other two laptops' elections and the rest of the network
def EX(+self: M.Host, +gs: List<&2, M.Grant>, x1: M.Node, x2: M.Node, rest: List<&2, M.Msg>) -> Bool:
  BN(M.other1(self), M.elect_of(x1), gs) && (BN(M.other2(self), M.elect_of(x2), gs) && CN(rest, gs))

def EB(+self: M.Host, e: M.Elect, +gs: List<&2, M.Grant>, ls: List<&2, M.LeaderRec>, x1: M.Node, x2: M.Node,
  rest: List<&2, M.Msg>) -> Bool:
  AL(ls, gs) && (BN(self, e, gs) && EX(self, gs, x1, x2, rest))

# the invariant while laptop self handles an event: nd is its node so far,
# gh the history so far, x1 and x2 the other two laptops, rest the network
# (without the message being handled)
def EN(+self: M.Host, nd: M.Node, +gh: M.Ghost, x1: M.Node, x2: M.Node, rest: List<&2, M.Msg>) -> Data:
  S.T(EB(self, M.elect_of(nd), ggs(gh), gls(gh), x1, x2, rest))

# and once it is done: its messages are good too
def EOut(+self: M.Host, o: M.Out, x1: M.Node, x2: M.Node, rest: List<&2, M.Msg>) -> Data:
  M.Out{nd, msgs, +gh} = o
  S.T(CN(msgs, ggs(gh)) && EB(self, M.elect_of(nd), ggs(gh), gls(gh), x1, x2, rest))

def eq_trans(-a: Nat, b: Nat, c: Nat, ab: S.T(Nat.is_eq(a, b)), bc: S.T(Nat.is_eq(b, c))) -> S.T(Nat.is_eq(a, c)):
  %eq_sound(b, c, bc) : S.T(Nat.is_eq(a, _))
  ab

def neq_sym(+a: M.Host, +b: M.Host, w: S.T(Bool.not(M.Host.eq(a, b)))) -> S.T(Bool.not(M.Host.eq(b, a))):
  not_i(M.Host.eq(b, a), +y => not_e(M.Host.eq(a, b), w, heq_sym(b, a, y)))

# Pieces of EB
def eb_set(+self: M.Host, +e: M.Elect, +e2: M.Elect, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: S.T(EB(self, e, gs, ls, x1, x2, rest)),
  hb: S.T(BN(self, e2, gs))) -> S.T(EB(self, e2, gs, ls, x1, x2, rest)):
  and_i(AL(ls, gs), BN(self, e2, gs) && EX(self, gs, x1, x2, rest),
    and_l(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, rest), w),
    and_i(BN(self, e2, gs), EX(self, gs, x1, x2, rest), hb,
      and_r(BN(self, e, gs), EX(self, gs, x1, x2, rest),
        and_r(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, rest), w))))

def eb_bself(+self: M.Host, +e: M.Elect, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, w: S.T(EB(self, e, gs, ls, x1, x2, rest)))
  -> S.T(BN(self, e, gs)):
  and_l(BN(self, e, gs), EX(self, gs, x1, x2, rest),
    and_r(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, rest), w))

def eb_lead(+self: M.Host, +e: M.Elect, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +c: M.Host, +t: Nat, -wl: List<&2, M.Entry>,
  hg: S.T(HG(gs, c, t)), +w: S.T(EB(self, e, gs, ls, x1, x2, rest)))
  -> S.T(EB(self, e, gs, M.LeaderRec{c, t, wl} <> ls, x1, x2, rest)):
  and_i(HG(gs, c, t) && AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, rest),
    and_i(HG(gs, c, t), AL(ls, gs), hg, and_l(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, rest), w)),
    and_r(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, rest), w))

def eb_cn(+self: M.Host, +e: M.Elect, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, w: S.T(EB(self, e, gs, ls, x1, x2, rest)))
  -> S.T(CN(rest, gs)):
  and_r(BN(M.other2(self), M.elect_of(x2), gs), CN(rest, gs),
    and_r(BN(M.other1(self), M.elect_of(x1), gs), BN(M.other2(self), M.elect_of(x2), gs) && CN(rest, gs),
      and_r(BN(self, e, gs), EX(self, gs, x1, x2, rest),
        and_r(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, rest), w))))

def eb_rest(+self: M.Host, +e: M.Elect, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +x1: M.Node, +x2: M.Node, +r1: List<&2, M.Msg>, +r2: List<&2, M.Msg>,
  +w: S.T(EB(self, e, gs, ls, x1, x2, r1)), h: S.T(CN(r2, gs))) -> S.T(EB(self, e, gs, ls, x1, x2, r2)):
  +o1 = M.other1(self)
  +o2 = M.other2(self)
  +wr = and_r(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, r1), w)
  +wx = and_r(BN(self, e, gs), EX(self, gs, x1, x2, r1), wr)
  +wx2 = and_r(BN(o1, M.elect_of(x1), gs), BN(o2, M.elect_of(x2), gs) && CN(r1, gs), wx)
  and_i(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, r2),
    and_l(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, r1), w),
    and_i(BN(self, e, gs), EX(self, gs, x1, x2, r2),
      and_l(BN(self, e, gs), EX(self, gs, x1, x2, r1), wr),
      and_i(BN(o1, M.elect_of(x1), gs), BN(o2, M.elect_of(x2), gs) && CN(r2, gs),
        and_l(BN(o1, M.elect_of(x1), gs), BN(o2, M.elect_of(x2), gs) && CN(r1, gs), wx),
        and_i(BN(o2, M.elect_of(x2), gs), CN(r2, gs), and_l(BN(o2, M.elect_of(x2), gs), CN(r1, gs), wx2), h))))

# One more vote in the history keeps every part
def hg_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, -l: List<&2, M.Entry>, -k: List<&2, M.Entry>,
  -gs: List<&2, M.Grant>, +v: M.Host, +t: Nat, +c: M.Host, w: S.T(has_grant(gs, v, t, c)))
  -> S.T(has_grant(M.Grant{gv, gt, gc, l, k} <> gs, v, t, c)):
  or_r(M.Host.eq(gv, v) && (Nat.is_eq(gt, t) && M.Host.eq(gc, c)), has_grant(gs, v, t, c), w)

def hg_own(+v: M.Host, +t: Nat, +c: M.Host, -l: List<&2, M.Entry>, -k: List<&2, M.Entry>, -gs: List<&2, M.Grant>)
  -> S.T(has_grant(M.Grant{v, t, c, l, k} <> gs, v, t, c)):
  or_l(M.Host.eq(v, v) && (Nat.is_eq(t, t) && M.Host.eq(c, c)), has_grant(gs, v, t, c),
    and_i(M.Host.eq(v, v), Nat.is_eq(t, t) && M.Host.eq(c, c), heq_refl(v),
      and_i(Nat.is_eq(t, t), M.Host.eq(c, c), eq_refl(t), heq_refl(c))))

def hgg_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  +gs: List<&2, M.Grant>, +c: M.Host, +t: Nat, +w: S.T(HG(gs, c, t)))
  -> S.T(HG(M.Grant{gv, gt, gc, l, k} <> gs, c, t)):
  +g = {M.Grant{gv, gt, gc, l, k} : M.Grant}
  +o1 = M.other1(c)
  +o2 = M.other2(c)
  and_i(has_grant(g <> gs, c, t, c), has_grant(g <> gs, o1, t, c) || has_grant(g <> gs, o2, t, c),
    hg_mono(gv, gt, gc, l, k, gs, c, t, c,
      and_l(has_grant(gs, c, t, c), has_grant(gs, o1, t, c) || has_grant(gs, o2, t, c), w)),
    or_e(has_grant(gs, o1, t, c), has_grant(gs, o2, t, c),
      and_r(has_grant(gs, c, t, c), has_grant(gs, o1, t, c) || has_grant(gs, o2, t, c), w),
      S.T(has_grant(g <> gs, o1, t, c) || has_grant(g <> gs, o2, t, c)),
      +y => or_l(has_grant(g <> gs, o1, t, c), has_grant(g <> gs, o2, t, c), hg_mono(gv, gt, gc, l, k, gs, o1, t, c, y)),
      +y => or_r(has_grant(g <> gs, o1, t, c), has_grant(g <> gs, o2, t, c), hg_mono(gv, gt, gc, l, k, gs, o2, t, c, y))))

def al_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +w: S.T(AL(ls, gs)))
  -> S.T(AL(ls, M.Grant{gv, gt, gc, l, k} <> gs)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+c, +t, wl} <> +r:
      +g = {M.Grant{gv, gt, gc, l, k} : M.Grant}
      and_i(HG(g <> gs, c, t), AL(r, g <> gs),
        hgg_mono(gv, gt, gc, l, k, gs, c, t, and_l(HG(gs, c, t), AL(r, gs), w)),
        al_mono(gv, gt, gc, l, k, r, gs, and_r(HG(gs, c, t), AL(r, gs), w)))

def vs_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  +n: M.Host, +t: Nat, vs: List<&2, M.Host>, +gs: List<&2, M.Grant>, +w: S.T(VS(n, t, vs, gs)))
  -> S.T(VS(n, t, vs, M.Grant{gv, gt, gc, l, k} <> gs)):
  match vs:
    case Nil{}:
      Unit{}
    case +v <> +r:
      +g = {M.Grant{gv, gt, gc, l, k} : M.Grant}
      +wh = and_l(Bool.not(M.Host.eq(v, n)) && has_grant(gs, v, t, n), VS(n, t, r, gs), w)
      and_i(Bool.not(M.Host.eq(v, n)) && has_grant(g <> gs, v, t, n), VS(n, t, r, g <> gs),
        and_i(Bool.not(M.Host.eq(v, n)), has_grant(g <> gs, v, t, n),
          and_l(Bool.not(M.Host.eq(v, n)), has_grant(gs, v, t, n), wh),
          hg_mono(gv, gt, gc, l, k, gs, v, t, n, and_r(Bool.not(M.Host.eq(v, n)), has_grant(gs, v, t, n), wh))),
        vs_mono(gv, gt, gc, l, k, n, t, r, gs,
          and_r(Bool.not(M.Host.eq(v, n)) && has_grant(gs, v, t, n), VS(n, t, r, gs), w)))

def bn_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  +n: M.Host, e: M.Elect, +gs: List<&2, M.Grant>, +w: S.T(BN(n, e, gs)))
  -> S.T(BN(n, e, M.Grant{gv, gt, gc, l, k} <> gs)):
  match e:
    case M.Voting{+t, +vs}:
      +g = {M.Grant{gv, gt, gc, l, k} : M.Grant}
      and_i(has_grant(g <> gs, n, t, n), VS(n, t, vs, g <> gs),
        hg_mono(gv, gt, gc, l, k, gs, n, t, n, and_l(has_grant(gs, n, t, n), VS(n, t, vs, gs), w)),
        vs_mono(gv, gt, gc, l, k, n, t, vs, gs, and_r(has_grant(gs, n, t, n), VS(n, t, vs, gs), w)))
    case M.Idle{}:
      Unit{}
    case M.PreVoting{t, gr, leads}:
      Unit{}

def nehg_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  +from: M.Host, +to: M.Host, +asked: Nat, +gs: List<&2, M.Grant>,
  +x: S.T(Bool.not(M.Host.eq(from, to)) && has_grant(gs, from, asked, to)))
  -> S.T(Bool.not(M.Host.eq(from, to)) && has_grant(M.Grant{gv, gt, gc, l, k} <> gs, from, asked, to)):
  and_i(Bool.not(M.Host.eq(from, to)), has_grant(M.Grant{gv, gt, gc, l, k} <> gs, from, asked, to),
    and_l(Bool.not(M.Host.eq(from, to)), has_grant(gs, from, asked, to), x),
    hg_mono(gv, gt, gc, l, k, gs, from, asked, to,
      and_r(Bool.not(M.Host.eq(from, to)), has_grant(gs, from, asked, to), x)))

def crep_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  +pre: Bool, +granted: Bool, +from: M.Host, +to: M.Host, +asked: Nat, +gs: List<&2, M.Grant>,
  w: S.T(crep(pre, granted, from, to, asked, gs)))
  -> S.T(crep(pre, granted, from, to, asked, M.Grant{gv, gt, gc, l, k} <> gs)):
  imp_from(Bool.not(pre) && granted,
    Bool.not(M.Host.eq(from, to)) && has_grant(M.Grant{gv, gt, gc, l, k} <> gs, from, asked, to),
    +y => nehg_mono(gv, gt, gc, l, k, from, to, asked, gs,
      imp_e(Bool.not(pre) && granted, Bool.not(M.Host.eq(from, to)) && has_grant(gs, from, asked, to), w, y)))

def cmsg_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  +self: M.Host, m: M.Msg, +gs: List<&2, M.Grant>, w: S.T(cmsg_at(self, m, gs)))
  -> S.T(cmsg_at(self, m, M.Grant{gv, gt, gc, l, k} <> gs)):
  match m:
    case M.VoteReq{from, to, pre, t, clog}:
      w
    case M.VoteRep{+from, to, +pre, +asked, t, +granted, ldr}:
      crep_mono(gv, gt, gc, l, k, pre, granted, from, self, asked, gs, w)
    case M.AppReq{from, to, t, prev, pid, es, resync, base}:
      w
    case M.AppRep{from, to, asked, t, ok, r, hseq, hid}:
      w

def cn_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  ms: List<&2, M.Msg>, +gs: List<&2, M.Grant>, +w: S.T(CN(ms, gs)))
  -> S.T(CN(ms, M.Grant{gv, gt, gc, l, k} <> gs)):
  match ms:
    case Nil{}:
      Unit{}
    case +m <> +r:
      +g = {M.Grant{gv, gt, gc, l, k} : M.Grant}
      and_i(cmsg(m, g <> gs), CN(r, g <> gs),
        cmsg_mono(gv, gt, gc, l, k, M.msg_to(m), m, gs, and_l(cmsg(m, gs), CN(r, gs), w)),
        cn_mono(gv, gt, gc, l, k, r, gs, and_r(cmsg(m, gs), CN(r, gs), w)))

def eb_mono(+gv: M.Host, +gt: Nat, +gc: M.Host, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>,
  +self: M.Host, +e: M.Elect, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: S.T(EB(self, e, gs, ls, x1, x2, rest)))
  -> S.T(EB(self, e, M.Grant{gv, gt, gc, l, k} <> gs, ls, x1, x2, rest)):
  +g = {M.Grant{gv, gt, gc, l, k} : M.Grant}
  +o1 = M.other1(self)
  +o2 = M.other2(self)
  +wr = and_r(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, rest), w)
  +wx = and_r(BN(self, e, gs), EX(self, gs, x1, x2, rest), wr)
  +wx2 = and_r(BN(o1, M.elect_of(x1), gs), BN(o2, M.elect_of(x2), gs) && CN(rest, gs), wx)
  and_i(AL(ls, g <> gs), BN(self, e, g <> gs) && EX(self, g <> gs, x1, x2, rest),
    al_mono(gv, gt, gc, l, k, ls, gs, and_l(AL(ls, gs), BN(self, e, gs) && EX(self, gs, x1, x2, rest), w)),
    and_i(BN(self, e, g <> gs), EX(self, g <> gs, x1, x2, rest),
      bn_mono(gv, gt, gc, l, k, self, e, gs, and_l(BN(self, e, gs), EX(self, gs, x1, x2, rest), wr)),
      and_i(BN(o1, M.elect_of(x1), g <> gs), BN(o2, M.elect_of(x2), g <> gs) && CN(rest, g <> gs),
        bn_mono(gv, gt, gc, l, k, o1, M.elect_of(x1), gs,
          and_l(BN(o1, M.elect_of(x1), gs), BN(o2, M.elect_of(x2), gs) && CN(rest, gs), wx)),
        and_i(BN(o2, M.elect_of(x2), g <> gs), CN(rest, g <> gs),
          bn_mono(gv, gt, gc, l, k, o2, M.elect_of(x2), gs, and_l(BN(o2, M.elect_of(x2), gs), CN(rest, gs), wx2)),
          cn_mono(gv, gt, gc, l, k, rest, gs, and_r(BN(o2, M.elect_of(x2), gs), CN(rest, gs), wx2))))))

# Law 6, handler by handler
# -------------------------
# Each lemma follows one stage of a handler and carries EN through it, like
# the law 2 lemmas.

def e_set_elect(+self: M.Host, nd: M.Node, +gh: M.Ghost, +x: M.Elect, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, hb: S.T(BN(self, x, ggs(gh))), w: EN(self, nd, gh, x1, x2, rest))
  -> EN(self, M.set_elect(nd, x), gh, x1, x2, rest):
  match nd:
    case M.Node{d, M.Mem{r, ld, f, c, p, +e, pa, pb, pc}}:
      eb_set(self, e, x, ggs(gh), gls(gh), x1, x2, rest, w, hb)

def e_to_follower(-self: M.Host, nd: M.Node, -gh: M.Ghost, -ld: Maybe<&2, M.Host>, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, w: EN(self, nd, gh, x1, x2, rest)) -> EN(self, M.to_follower(nd, ld), gh, x1, x2, rest):
  match nd:
    case M.Node{d, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}}:
      w

def e_set_contact(-self: M.Host, nd: M.Node, -gh: M.Ghost, -h: M.Host, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, w: EN(self, nd, gh, x1, x2, rest)) -> EN(self, M.set_contact(nd, h), gh, x1, x2, rest):
  match nd:
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def e_set_peer_of(-self: M.Host, nd: M.Node, -gh: M.Ghost, h: M.Host, -x: M.Peer, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, w: EN(self, nd, gh, x1, x2, rest)) -> EN(self, M.set_peer_of(nd, h, x), gh, x1, x2, rest):
  match nd h:
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HA{}:
      w
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HB{}:
      w
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HC{}:
      w

def e_bf(-self: M.Host, nd: M.Node, -gh: M.Ghost, -t2: Nat, -ld: Maybe<&2, M.Host>, ok: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, w: EN(self, nd, gh, x1, x2, rest))
  -> EN(self, M.become_follower(nd, t2, ld, ok), gh, x1, x2, rest):
  match nd ok:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} True{}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} False{}:
      w

def e_commit_go(-self: M.Host, nd: M.Node, gh: M.Ghost, -c: Nat, -m1: Nat, good: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.commit_go(self, nd, gh, c, m1, good), x1, x2, rest):
  match nd gh good:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c0, p, e, pa, pb, pc}} M.Ghost{gs, ls, cs, tb} True{}:
      w
    case nd0 gh0 False{}:
      w

def e_advance(+self: M.Host, +nd: M.Node, gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.advance_commit(self, nd, gh), x1, x2, rest):
  e_commit_go(self, nd, gh,
    M.mid(M.len(M.log_of(nd)), M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self))),
      M.match_or0(M.peer_of(M.mem_of(nd), M.other2(self)))),
    M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self))),
    M.opt_eq(M.entry_term(M.log_of(nd), M.mid(M.len(M.log_of(nd)), M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self))),
      M.match_or0(M.peer_of(M.mem_of(nd), M.other2(self))))), Some{M.term_of(nd)}),
    x1, x2, rest, w)

# vote requests go to the other two laptops
def cn_reqs(+self: M.Host, -pre: Bool, -t: Nat, -clog: List<&2, M.Entry>, -gs: List<&2, M.Grant>)
  -> S.T(CN(M.vote_reqs(self, pre, t, clog), gs)):
  and_i(Bool.not(M.Host.eq(self, M.other1(self))), Bool.not(M.Host.eq(self, M.other2(self))) && True{},
    ne1(self), and_i(Bool.not(M.Host.eq(self, M.other2(self))), True{}, ne2(self), Unit{}))

# Timeout
def e_timeout_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, busy: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.timeout_go(self, nd, gh, busy), x1, x2, rest):
  match busy:
    case True{}:
      w
    case False{}:
      +x = {M.PreVoting{1n+M.term_of(nd), 0n, False{}} : M.Elect}
      and_i(CN(M.vote_reqs(self, True{}, 1n+M.term_of(nd), M.log_of(nd)), ggs(gh)),
        EB(self, M.elect_of(M.set_elect(nd, x)), ggs(gh), gls(gh), x1, x2, rest),
        cn_reqs(self, True{}, 1n+M.term_of(nd), M.log_of(nd), ggs(gh)),
        e_set_elect(self, nd, gh, x, x1, x2, rest, Unit{}, w))

def e_timeout(+self: M.Host, +nd: M.Node, +gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.on_timeout(self, nd, gh), x1, x2, rest):
  e_timeout_go(self, nd, gh, M.is_leader(M.role_of(nd)) || Bool.not(M.is_idle(M.elect_of(nd))), x1, x2, rest, w)

# Campaign: term+1, then a vote for itself, and it starts counting votes
def bn_own(+c: M.Host, +t: Nat, +l: List<&2, M.Entry>, +k: List<&2, M.Entry>, +gs: List<&2, M.Grant>)
  -> S.T(BN(c, M.Voting{t, []}, M.Grant{c, t, c, l, k} <> gs)):
  and_i(has_grant(M.Grant{c, t, c, l, k} <> gs, c, t, c), True{}, hg_own(c, t, c, l, k, gs), Unit{})

def e_campaign_vote(+self: M.Host, nd: M.Node, gh: M.Ghost, ok_vote: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.campaign_vote(self, M.set_term(nd, 1n+M.term_of(nd), True{}), gh, ok_vote), x1, x2, rest):
  match nd gh ok_vote:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{r, ld, f, c, p, +e, pa, pb, pc}} M.Ghost{+gs, +ls, cs, tb} True{}:
      +t1 = {1n+t : Nat}
      +gs1 = {M.Grant{self, t1, self, l, l} <> gs : List<&2, M.Grant>}
      and_i(CN(M.vote_reqs(self, False{}, t1, l), gs1), EB(self, M.Voting{t1, []}, gs1, ls, x1, x2, rest),
        cn_reqs(self, False{}, t1, l, gs1),
        eb_set(self, e, M.Voting{t1, []}, gs1, ls, x1, x2, rest,
          eb_mono(self, t1, self, l, l, self, e, gs, ls, x1, x2, rest, w),
          bn_own(self, t1, l, l, gs)))
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} gh0 False{}:
      w

def e_campaign_store(+self: M.Host, nd: M.Node, gh: M.Ghost, ok_term: Bool, ok_vote: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.campaign_store(self, nd, gh, ok_term, ok_vote), x1, x2, rest):
  match ok_term:
    case True{}:
      e_campaign_vote(self, nd, gh, ok_vote, x1, x2, rest, w)
    case False{}:
      w

def e_campaign_run(+self: M.Host, nd: M.Node, gh: M.Ghost, ok_term: Bool, ok_vote: Bool, go: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.campaign_run(self, nd, gh, ok_term, ok_vote, go), x1, x2, rest):
  match go:
    case True{}:
      e_campaign_store(self, nd, gh, ok_term, ok_vote, x1, x2, rest, w)
    case False{}:
      w

def e_campaign_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.campaign_go(self, nd, gh, ok_term, ok_vote, e), x1, x2, rest):
  match e:
    case M.PreVoting{t, +g, +leads}:
      e_campaign_run(self, M.set_elect(nd, M.Idle{}), gh, ok_term, ok_vote,
        (M.is_follower(M.role_of(nd)) && Bool.not(M.alive(M.mem_of(nd))))
          && (Bool.not(leads) && Nat.is_ge(1n+g, 2n)),
        x1, x2, rest, e_set_elect(self, nd, gh, M.Idle{}, x1, x2, rest, Unit{}, w))
    case M.Idle{}:
      w
    case M.Voting{t, vs}:
      w

def e_campaign(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.on_campaign(self, nd, gh, ok_term, ok_vote), x1, x2, rest):
  e_campaign_go(self, nd, gh, ok_term, ok_vote, M.elect_of(nd), x1, x2, rest, w)

# EndVote: a win needs the laptop's own vote and one more, both in its term
def other_vote(self: M.Host, v: M.Host, +t: Nat, +gs: List<&2, M.Grant>,
  hne: S.T(Bool.not(M.Host.eq(v, self))), hg: S.T(has_grant(gs, v, t, self)))
  -> S.T(has_grant(gs, M.other1(self), t, self) || has_grant(gs, M.other2(self), t, self)):
  match self v:
    case M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, t, M.HA{}) || has_grant(gs, M.HC{}, t, M.HA{})), hne)
    case M.HA{} M.HB{}:
      or_l(has_grant(gs, M.HB{}, t, M.HA{}), has_grant(gs, M.HC{}, t, M.HA{}), hg)
    case M.HA{} M.HC{}:
      or_r(has_grant(gs, M.HB{}, t, M.HA{}), has_grant(gs, M.HC{}, t, M.HA{}), hg)
    case M.HB{} M.HA{}:
      or_l(has_grant(gs, M.HA{}, t, M.HB{}), has_grant(gs, M.HC{}, t, M.HB{}), hg)
    case M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, t, M.HB{}) || has_grant(gs, M.HC{}, t, M.HB{})), hne)
    case M.HB{} M.HC{}:
      or_r(has_grant(gs, M.HA{}, t, M.HB{}), has_grant(gs, M.HC{}, t, M.HB{}), hg)
    case M.HC{} M.HA{}:
      or_l(has_grant(gs, M.HA{}, t, M.HC{}), has_grant(gs, M.HB{}, t, M.HC{}), hg)
    case M.HC{} M.HB{}:
      or_r(has_grant(gs, M.HA{}, t, M.HC{}), has_grant(gs, M.HB{}, t, M.HC{}), hg)
    case M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, t, M.HC{}) || has_grant(gs, M.HB{}, t, M.HC{})), hne)

def won_hg(+self: M.Host, +t: Nat, vs: List<&2, M.Host>, +gs: List<&2, M.Grant>,
  +hb: S.T(BN(self, M.Voting{t, vs}, gs)), hn: S.T(Nat.is_ge(1n+M.hlen(vs), 2n))) -> S.T(HG(gs, self, t)):
  match vs:
    case Nil{}:
      Empty.absurd(S.T(HG(gs, self, t)), hn)
    case +v <> +r:
      +hv = and_l(Bool.not(M.Host.eq(v, self)) && has_grant(gs, v, t, self), VS(self, t, r, gs),
              and_r(has_grant(gs, self, t, self), VS(self, t, v <> r, gs), hb))
      and_i(has_grant(gs, self, t, self), has_grant(gs, M.other1(self), t, self) || has_grant(gs, M.other2(self), t, self),
        and_l(has_grant(gs, self, t, self), VS(self, t, v <> r, gs), hb),
        other_vote(self, v, t, gs, and_l(Bool.not(M.Host.eq(v, self)), has_grant(gs, v, t, self), hv),
          and_r(Bool.not(M.Host.eq(v, self)), has_grant(gs, v, t, self), hv)))

def hg_at(-gs: List<&2, M.Grant>, -c: M.Host, -t: Nat, -t0: Nat, e: {t == t0 : Nat}, w: S.T(HG(gs, c, t)))
  -> S.T(HG(gs, c, t0)):
  %e : S.T(HG(gs, c, _))
  w

def won_at(+self: M.Host, +r: M.Role, +t0: Nat, +t: Nat, +vs: List<&2, M.Host>, +gs: List<&2, M.Grant>,
  +hb: S.T(BN(self, M.Voting{t, vs}, gs)))
  -> S.T(S.imp((M.is_candidate(r) && Nat.is_eq(t0, t)) && Nat.is_ge(1n+M.hlen(vs), 2n), HG(gs, self, t0))):
  imp_from((M.is_candidate(r) && Nat.is_eq(t0, t)) && Nat.is_ge(1n+M.hlen(vs), 2n), HG(gs, self, t0),
    +y => hg_at(gs, self, t, t0,
      eq_sound(t, t0, eq_sym(t0, t, and_r(M.is_candidate(r), Nat.is_eq(t0, t),
        and_l(M.is_candidate(r) && Nat.is_eq(t0, t), Nat.is_ge(1n+M.hlen(vs), 2n), y)))),
      won_hg(self, t, vs, gs, hb, and_r(M.is_candidate(r) && Nat.is_eq(t0, t), Nat.is_ge(1n+M.hlen(vs), 2n), y))))

def e_endvote_won(+self: M.Host, nd: M.Node, gh: M.Ghost, ok: Bool, won: Bool, cand: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  hw: S.T(S.imp(won, HG(ggs(gh), self, M.term_of(nd)))), +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.endvote_won(self, nd, gh, ok, won, cand), x1, x2, rest):
  match nd gh ok won cand:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{r, ld, f, c, p, +e, pa, pb, pc}} M.Ghost{+gs, +ls, cs, tb} True{} True{} c0:
      eb_lead(self, e, gs, ls, x1, x2, rest, self, t, l, hw, w)
    case M.Node{M.Disk{+t, v, +l}, M.Mem{r, ld, f, c, p, +e, pa, pb, pc}} M.Ghost{+gs, +ls, cs, tb} False{} True{} c0:
      eb_lead(self, e, gs, ls, x1, x2, rest, self, t, l, hw, w)
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} gh0 o False{} True{}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} gh0 o False{} False{}:
      w

def e_endvote_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, ok: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, hb: S.T(BN(self, e, ggs(gh))),
  +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.endvote_go(self, nd, gh, ok, e), x1, x2, rest):
  match nd e:
    case M.Node{M.Disk{+t0, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e0, +pa, +pb, +pc}} M.Voting{+t, +vs}:
      +nd0 = {M.Node{M.Disk{t0, v, l}, M.Mem{r, ld, f, c, p, e0, pa, pb, pc}} : M.Node}
      e_endvote_won(self, M.set_elect(nd0, M.Idle{}), gh, ok,
        (M.is_candidate(r) && Nat.is_eq(t0, t)) && Nat.is_ge(1n+M.hlen(vs), 2n),
        M.is_candidate(r) && Nat.is_eq(t0, t),
        x1, x2, rest, won_at(self, r, t0, t, vs, ggs(gh), hb),
        e_set_elect(self, nd0, gh, M.Idle{}, x1, x2, rest, Unit{}, w))
    case nd1 M.Idle{}:
      w
    case nd1 M.PreVoting{t, g, leads}:
      w

# Send, ClientWrite, the leader's own events, Expire, Crash
def e_send_go(-self: M.Host, -nd: M.Node, -gh: M.Ghost, -to: M.Host, -k: Nat, go: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.send_go(self, nd, gh, to, k, go), x1, x2, rest):
  match go:
    case True{}:
      w
    case False{}:
      w

def e_write_go(-self: M.Host, nd: M.Node, gh: M.Ghost, -req: Nat, go: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.write_go(nd, gh, req, go), x1, x2, rest):
  match nd gh go:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.Ghost{gs, ls, cs, tb} True{}:
      w
    case nd0 gh0 False{}:
      w

def e_confirm_go(+self: M.Host, nd: M.Node, gh: M.Ghost, lead: Bool, p: Maybe<&2, M.Entry>,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.confirm_go(self, nd, gh, lead, p), x1, x2, rest):
  match nd lead p:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p0, +e, +pa, +pb, +pc}} True{} Some{+x}:
      e_advance(self,
        M.set_pending(M.set_log(M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p0, e, pa, pb, pc}}, x <> l), None{}),
        gh, x1, x2, rest, w)
    case nd0 True{} None{}:
      w
    case nd0 False{} p1:
      w

def e_fail_go(-self: M.Host, nd: M.Node, -gh: M.Ghost, ok: Bool, go: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.fail_go(nd, gh, ok, go), x1, x2, rest):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      e_bf(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, 1n+t, None{}, ok, x1, x2, rest, w)
    case nd0 False{}:
      w

def e_lead_go(+self: M.Host, +nd: M.Node, gh: M.Ghost, go: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.lead_go(self, nd, gh, go), x1, x2, rest):
  match go:
    case True{}:
      e_advance(self, nd, gh, x1, x2, rest, w)
    case False{}:
      w

def e_stepdown_go(-self: M.Host, nd: M.Node, -gh: M.Ghost, go: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.stepdown_go(nd, gh, go), x1, x2, rest):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      e_bf(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, t, None{}, True{}, x1, x2, rest, w)
    case nd0 False{}:
      w

def e_noanswer_go(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +to: M.Host, go: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.noanswer_go(nd, gh, to, go), x1, x2, rest):
  match go:
    case True{}:
      e_set_peer_of(self, nd, gh, to, M.Peer{None{}, M.peer_resync(M.peer_of(M.mem_of(nd), to))}, x1, x2, rest, w)
    case False{}:
      w

def e_expire(-self: M.Host, nd: M.Node, -gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.skip(M.set_quiet(nd), gh), x1, x2, rest):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def e_crash(+self: M.Host, nd: M.Node, +gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.skip(M.Node{M.disk_of(nd), M.fresh_mem()}, gh), x1, x2, rest):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, +e, pa, pb, pc}}:
      eb_set(self, e, M.Idle{}, ggs(gh), gls(gh), x1, x2, rest, w, Unit{})

def e_handle(+self: M.Host, +nd: M.Node, +gh: M.Ghost, inp: M.Inp, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.handle(self, nd, gh, inp), x1, x2, rest):
  match inp:
    case M.Timeout{}:
      e_timeout(self, nd, gh, x1, x2, rest, w)
    case M.Campaign{ok_term, ok_vote}:
      e_campaign(self, nd, gh, ok_term, ok_vote, x1, x2, rest, w)
    case M.EndVote{ok}:
      e_endvote_go(self, nd, gh, ok, M.elect_of(nd), x1, x2, rest,
        eb_bself(self, M.elect_of(nd), ggs(gh), gls(gh), x1, x2, rest, w), w)
    case M.Send{to, k}:
      e_send_go(self, nd, gh, to, k, M.is_leader(M.role_of(nd)) && Bool.not(M.Host.eq(to, self)), x1, x2, rest, w)
    case M.ClientWrite{req}:
      e_write_go(self, nd, gh, req,
        (M.is_leader(M.role_of(nd)) && M.is_none_entry(M.pending_of(nd))) && Bool.not(M.has_req(M.log_of(nd), req)),
        x1, x2, rest, w)
    case M.ConfirmOk{}:
      e_confirm_go(self, nd, gh, M.is_leader(M.role_of(nd)), M.pending_of(nd), x1, x2, rest, w)
    case M.ConfirmFail{ok}:
      e_fail_go(self, nd, gh, ok, M.is_leader(M.role_of(nd)) && Bool.not(M.is_none_entry(M.pending_of(nd))),
        x1, x2, rest, w)
    case M.Advance{}:
      e_lead_go(self, nd, gh, M.is_leader(M.role_of(nd)), x1, x2, rest, w)
    case M.StepDown{}:
      e_stepdown_go(self, nd, gh, M.is_leader(M.role_of(nd)), x1, x2, rest, w)
    case M.NoAnswer{to}:
      e_noanswer_go(self, nd, gh, to, M.is_leader(M.role_of(nd)), x1, x2, rest, w)
    case M.Expire{}:
      e_expire(self, nd, gh, x1, x2, rest, w)
    case M.Crash{}:
      e_crash(self, nd, gh, x1, x2, rest, w)

# handle_vote: only vote_store adds a vote, and its answer carries it. hn:
# the request came from another laptop.
def e_vote_store(+self: M.Host, nd: M.Node, gh: M.Ghost, +from: M.Host, +asked: Nat,
  +clog: List<&2, M.Entry>, stored: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  hn: S.T(Bool.not(M.Host.eq(from, self))), +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.vote_store(self, nd, gh, from, asked, clog, stored), x1, x2, rest):
  match nd gh stored:
    case M.Node{M.Disk{t, v, +l}, M.Mem{r, ld, f, c, p, +e, pa, pb, pc}} M.Ghost{+gs, +ls, cs, tb} True{}:
      +gs1 = {M.Grant{self, asked, from, l, clog} <> gs : List<&2, M.Grant>}
      and_i(CN([M.VoteRep{self, from, False{}, asked, asked, True{}, None{}}], gs1), EB(self, e, gs1, ls, x1, x2, rest),
        and_i(Bool.not(M.Host.eq(self, from)) && has_grant(gs1, self, asked, from), True{},
          and_i(Bool.not(M.Host.eq(self, from)), has_grant(gs1, self, asked, from),
            neq_sym(from, self, hn), hg_own(self, asked, from, l, clog, gs)),
          Unit{}),
        eb_mono(self, asked, from, l, clog, self, e, gs, ls, x1, x2, rest, w))
    case nd0 gh0 False{}:
      w

def e_vote_check(+self: M.Host, +nd: M.Node, gh: M.Ghost, +from: M.Host, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok2: Bool, can: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  hn: S.T(Bool.not(M.Host.eq(from, self))), +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.vote_check(self, nd, gh, from, asked, clog, ok2, can), x1, x2, rest):
  match can:
    case True{}:
      e_vote_store(self, nd, gh, from, asked, clog, ok2 && Nat.is_eq(M.term_of(nd), asked), x1, x2, rest, hn, w)
    case False{}:
      w

def e_vote_stale(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +utd: Bool, stale: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, hn: S.T(Bool.not(M.Host.eq(from, self))), +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.vote_stale(self, nd, gh, from, asked, clog, ok1, ok2, utd, stale), x1, x2, rest):
  match stale:
    case True{}:
      w
    case False{}:
      +up = Nat.is_gt(asked, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, up, M.become_follower(nd, asked, None{}, ok1), nd)
      e_vote_check(self, nd1, gh, from, asked, clog, ok2,
        utd && M.vote_free(M.voted_for(M.vote_of(nd1), asked), from), x1, x2, rest, hn,
        pick_case(M.Node, z => EN(self, z, gh, x1, x2, rest), up, M.become_follower(nd, asked, None{}, ok1), nd,
          +hc => e_bf(self, nd, gh, asked, None{}, ok1, x1, x2, rest, w),
          +hn2 => w))

def e_vote_pre(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  hn: S.T(Bool.not(M.Host.eq(from, self))), +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2), x1, x2, rest):
  match pre:
    case True{}:
      w
    case False{}:
      e_vote_stale(self, nd, gh, from, asked, clog, ok1, ok2,
        M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)), Nat.is_lt(asked, M.term_of(nd)),
        x1, x2, rest, hn, w)

# a live leader's answer grants nothing
def e_alive_rep(-self: M.Host, -nd: M.Node, -gh: M.Ghost, -from: M.Host, pre: Bool, -asked: Nat,
  -l: M.Host, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.Out{nd, [M.VoteRep{self, from, pre, asked, M.term_of(nd), False{}, Some{l}}], gh}, x1, x2, rest):
  match pre:
    case True{}:
      w
    case False{}:
      w

def e_vote_alive(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, live: Bool, ld: Maybe<&2, M.Host>,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, hn: S.T(Bool.not(M.Host.eq(from, self))),
  +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.vote_alive(self, nd, gh, from, pre, asked, clog, ok1, ok2, live, ld), x1, x2, rest):
  match live ld:
    case True{} Some{l}:
      e_alive_rep(self, nd, gh, from, pre, asked, l, x1, x2, rest, w)
    case True{} None{}:
      e_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, x1, x2, rest, hn, w)
    case False{} ld0:
      e_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, x1, x2, rest, hn, w)

def e_vote(+self: M.Host, nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  hn: S.T(Bool.not(M.Host.eq(from, self))), +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.handle_vote(self, nd, gh, from, pre, asked, clog, ok1, ok2), x1, x2, rest):
  match nd:
    case M.Node{+d, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      e_vote_alive(self, M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, from, pre, asked, clog, ok1, ok2,
        M.alive(M.Mem{r, ld, f, c, p, e, pa, pb, pc}), ld, x1, x2, rest, hn, w)

# answers to (pre-)votes: a counted vote has a vote behind it
def e_prerep_count(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, higher: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.prerep_count(nd, gh, rterm, granted, ok1, t, g, leads, higher), x1, x2, rest):
  match higher:
    case True{}:
      e_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w)
    case False{}:
      e_set_elect(self, nd, gh, M.PreVoting{t, Bool.pick(Nat, granted, 1n+g, g), leads}, x1, x2, rest, Unit{}, w)

def e_prerep_leads(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, someone: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.prerep_leads(nd, gh, rterm, granted, ok1, t, g, leads, someone), x1, x2, rest):
  match someone:
    case True{}:
      e_set_elect(self, M.become_follower(nd, rterm, None{}, ok1), gh, M.PreVoting{t, g, True{}}, x1, x2, rest, Unit{},
        e_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w))
    case False{}:
      e_prerep_count(self, nd, gh, rterm, granted, ok1, t, g, leads, Nat.is_gt(rterm, M.term_of(nd)), x1, x2, rest, w)

def e_prerep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +g: Nat, +leads: Bool, mine: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, mine), x1, x2, rest):
  match mine:
    case True{}:
      e_prerep_leads(self, nd, gh, rterm, granted, ok1, t, g, leads,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)), x1, x2, rest, w)
    case False{}:
      w

def bn_count(+self: M.Host, +from: M.Host, +t: Nat, +vs: List<&2, M.Host>, +granted: Bool, +gs: List<&2, M.Grant>,
  +hb: S.T(BN(self, M.Voting{t, vs}, gs)),
  hv: S.T(S.imp(granted, Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, t, self))))
  -> S.T(BN(self, M.Voting{t, Bool.pick(List<&2, M.Host>, granted, from <> vs, vs)}, gs)):
  pick_case(List<&2, M.Host>, z => S.T(BN(self, M.Voting{t, z}, gs)), granted, from <> vs, vs,
    +y => and_i(has_grant(gs, self, t, self), VS(self, t, from <> vs, gs),
      and_l(has_grant(gs, self, t, self), VS(self, t, vs, gs), hb),
      and_i(Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, t, self), VS(self, t, vs, gs),
        imp_e(granted, Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, t, self), hv, y),
        and_r(has_grant(gs, self, t, self), VS(self, t, vs, gs), hb))),
    +n => hb)

def e_voterep_count(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, higher: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  hb: S.T(BN(self, M.Voting{t, vs}, ggs(gh))),
  hv: S.T(S.imp(granted, Bool.not(M.Host.eq(from, self)) && has_grant(ggs(gh), from, t, self))),
  +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.voterep_count(nd, gh, from, rterm, granted, ok1, t, vs, higher), x1, x2, rest):
  match higher:
    case True{}:
      e_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w)
    case False{}:
      e_set_elect(self, nd, gh, M.Voting{t, Bool.pick(List<&2, M.Host>, granted, from <> vs, vs)}, x1, x2, rest,
        bn_count(self, from, t, vs, granted, ggs(gh), hb, hv), w)

def e_voterep_leads(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, someone: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  hb: S.T(BN(self, M.Voting{t, vs}, ggs(gh))),
  hv: S.T(S.imp(granted, Bool.not(M.Host.eq(from, self)) && has_grant(ggs(gh), from, t, self))),
  +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.voterep_leads(nd, gh, from, rterm, granted, ok1, t, vs, someone), x1, x2, rest):
  match someone:
    case True{}:
      e_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w)
    case False{}:
      e_voterep_count(self, nd, gh, from, rterm, granted, ok1, t, vs, Nat.is_gt(rterm, M.term_of(nd)),
        x1, x2, rest, hb, hv, w)

def e_voterep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, mine: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, hb: S.T(BN(self, M.Voting{t, vs}, ggs(gh))),
  hv: S.T(S.imp(mine, S.imp(granted, Bool.not(M.Host.eq(from, self)) && has_grant(ggs(gh), from, t, self)))),
  +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs, mine), x1, x2, rest):
  match mine:
    case True{}:
      e_voterep_leads(self, nd, gh, from, rterm, granted, ok1, t, vs,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)), x1, x2, rest, hb, hv, w)
    case False{}:
      w

def rep_at(-from: M.Host, -self: M.Host, -asked: Nat, -t: Nat, -gs: List<&2, M.Grant>, e: {asked == t : Nat},
  w: S.T(Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, asked, self)))
  -> S.T(Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, t, self)):
  %e : S.T(Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, _, self))
  w

# an answer counts only in its own round: a vote (not a pre-vote) for the term asked
def mine_rep(+pre: Bool, +granted: Bool, +from: M.Host, +self: M.Host, +asked: Nat, +t: Nat, +gs: List<&2, M.Grant>,
  hm: S.T(crep(pre, granted, from, self, asked, gs)))
  -> S.T(S.imp(Bool.not(pre) && Nat.is_eq(asked, t),
       S.imp(granted, Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, t, self)))):
  imp_from(Bool.not(pre) && Nat.is_eq(asked, t),
    S.imp(granted, Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, t, self)),
    +y => imp_from(granted, Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, t, self),
      +g => rep_at(from, self, asked, t, gs, eq_sound(asked, t, and_r(Bool.not(pre), Nat.is_eq(asked, t), y)),
        imp_e(Bool.not(pre) && granted, Bool.not(M.Host.eq(from, self)) && has_grant(gs, from, asked, self), hm,
          and_i(Bool.not(pre), granted, and_l(Bool.not(pre), Nat.is_eq(asked, t), y), g)))))

def e_vote_rep_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +rterm: Nat, +granted: Bool, +ldr: Maybe<&2, M.Host>, +ok1: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, hb: S.T(BN(self, e, ggs(gh))),
  hm: S.T(crep(pre, granted, from, self, asked, ggs(gh))), +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.on_vote_rep_go(self, nd, gh, from, pre, asked, rterm, granted, ldr, ok1, e), x1, x2, rest):
  match e:
    case M.Idle{}:
      w
    case M.PreVoting{+t, +g, +leads}:
      e_prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, pre && Nat.is_eq(asked, t), x1, x2, rest, w)
    case M.Voting{+t, +vs}:
      e_voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs,
        Bool.not(pre) && Nat.is_eq(asked, t), x1, x2, rest, hb,
        mine_rep(pre, granted, from, self, asked, t, ggs(gh), hm), w)

# handle_append
def e_append_done(-self: M.Host, nd: M.Node, -gh: M.Ghost, -from: M.Host, -their: Nat, res: M.AppRes,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.append_done(self, nd, gh, from, their, res), x1, x2, rest):
  match nd res:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.AppRes{rok, rr, xs}:
      w

def e_append_resync(-self: M.Host, +nd: M.Node, -gh: M.Ghost, -from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +ok2: Bool, resync: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.append_resync(self, nd, gh, from, their, prev, pid, es, ok2, resync), x1, x2, rest):
  match resync:
    case True{}:
      w
    case False{}:
      e_append_done(self, nd, gh, from, their,
        M.append_from_leader(M.log_of(nd), M.term_of(nd), prev, pid, es, ok2), x1, x2, rest, w)

def e_append_stored(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +resync: Bool, +ok2: Bool, notstored: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.append_stored(self, nd, gh, from, their, prev, pid, es, resync, ok2, notstored), x1, x2, rest):
  match notstored:
    case True{}:
      w
    case False{}:
      e_append_resync(self, M.set_contact(nd, from), gh, from, their, prev, pid, es, ok2, resync, x1, x2, rest,
        e_set_contact(self, nd, gh, from, x1, x2, rest, w))

def e_append_stale(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +resync: Bool, +ok1: Bool, +ok2: Bool, stale: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.append_stale(self, nd, gh, from, their, prev, pid, es, resync, ok1, ok2, stale), x1, x2, rest):
  match stale:
    case True{}:
      w
    case False{}:
      +need = (Bool.not(M.is_follower(M.role_of(nd))) || Bool.not(M.leader_is(M.leader_of(nd), from)))
                || Nat.is_gt(their, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, need, M.become_follower(nd, their, Some{from}, ok1), nd)
      e_append_stored(self, nd1, gh, from, their, prev, pid, es, resync, ok2, Nat.is_lt(M.term_of(nd1), their),
        x1, x2, rest,
        pick_case(M.Node, z => EN(self, z, gh, x1, x2, rest), need, M.become_follower(nd, their, Some{from}, ok1), nd,
          hc => e_bf(self, nd, gh, their, Some{from}, ok1, x1, x2, rest, w),
          hn => w))

# the leader reads an append's answer
def e_rep_cont(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, -hseq: Nat, -r: M.Reason, cont: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.rep_cont(nd, gh, from, hseq, r, cont), x1, x2, rest):
  match cont:
    case True{}:
      e_set_peer_of(self, nd, gh, from, M.Peer{Some{hseq}, M.peer_resync(M.peer_of(M.mem_of(nd), from))}, x1, x2, rest, w)
    case False{}:
      e_set_peer_of(self, nd, gh, from, M.Peer{None{}, M.is_behind(r) || M.is_diverged(r)}, x1, x2, rest, w)

def e_rep_ok(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +hseq: Nat, +r: M.Reason,
  +hid: Maybe<&2, Nat>, ok: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.rep_ok(self, nd, gh, from, hseq, r, hid, ok), x1, x2, rest):
  match ok:
    case True{}:
      e_advance(self, M.set_peer_of(nd, from, M.Peer{Some{hseq}, False{}}), gh, x1, x2, rest,
        e_set_peer_of(self, nd, gh, from, M.Peer{Some{hseq}, False{}}, x1, x2, rest, w))
    case False{}:
      e_rep_cont(self, nd, gh, from, hseq, r, M.is_behind(r) && M.can_continue(M.log_of(nd), hseq, hid), x1, x2, rest, w)

def e_rep_higher(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, higher: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, higher), x1, x2, rest):
  match higher:
    case True{}:
      e_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w)
    case False{}:
      e_rep_ok(self, nd, gh, from, hseq, r, hid, ok, x1, x2, rest, w)

def e_rep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, mine: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: EN(self, nd, gh, x1, x2, rest))
  -> EOut(self, M.rep_mine(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, mine), x1, x2, rest):
  match mine:
    case True{}:
      e_rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, Nat.is_gt(rterm, M.term_of(nd)), x1, x2, rest, w)
    case False{}:
      w

def e_recv(+self: M.Host, +nd: M.Node, +gh: M.Ghost, m: M.Msg, +ok1: Bool, +ok2: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, hm: S.T(cmsg_at(self, m, ggs(gh))),
  +w: EN(self, nd, gh, x1, x2, rest)) -> EOut(self, M.recv(self, nd, gh, m, ok1, ok2), x1, x2, rest):
  match m:
    case M.VoteReq{from, to, pre, t, clog}:
      e_vote(self, nd, gh, from, pre, t, clog, ok1, ok2, x1, x2, rest, hm, w)
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      e_vote_rep_go(self, nd, gh, from, pre, asked, t, granted, ldr, ok1, M.elect_of(nd), x1, x2, rest,
        eb_bself(self, M.elect_of(nd), ggs(gh), gls(gh), x1, x2, rest, w), hm, w)
    case M.AppReq{from, to, +t, prev, pid, es, resync, base}:
      e_append_stale(self, nd, gh, from, t, prev, pid, es, resync, ok1, ok2,
        Nat.is_lt(t, M.term_of(nd)), x1, x2, rest, w)
    case M.AppRep{from, to, asked, t, ok, r, hseq, hid}:
      e_rep_mine(self, nd, gh, from, t, ok, r, hseq, hid, ok1,
        M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked), x1, x2, rest, w)

# Law 6 over whole states
# -----------------------

def INV6(s: M.St) -> Bool:
  M.St{a, b, c, net, M.Ghost{+gs, ls, cs, tb}} = s
  AL(ls, gs) && (BN(M.HA{}, M.elect_of(a), gs) && (BN(M.HB{}, M.elect_of(b), gs)
    && (BN(M.HC{}, M.elect_of(c), gs) && CN(net, gs))))

def rot5(+x: Bool, +p: Bool, +q: Bool, +r: Bool, +n: Bool, +w: S.T(x && (p && (q && (r && n)))))
  -> S.T(x && (r && (p && (q && n)))):
  +w1 = and_r(x, p && (q && (r && n)), w)
  +w2 = and_r(p, q && (r && n), w1)
  +w3 = and_r(q, r && n, w2)
  and_i(x, r && (p && (q && n)), and_l(x, p && (q && (r && n)), w),
    and_i(r, p && (q && n), and_l(r, n, w3),
      and_i(p, q && n, and_l(p, q && (r && n), w1),
        and_i(q, n, and_l(q, r && n, w2), and_r(r, n, w3)))))

def rot5_back(+x: Bool, +p: Bool, +q: Bool, +r: Bool, +n: Bool, +w: S.T(x && (r && (p && (q && n)))))
  -> S.T(x && (p && (q && (r && n)))):
  +w1 = and_r(x, r && (p && (q && n)), w)
  +w2 = and_r(r, p && (q && n), w1)
  +w3 = and_r(p, q && n, w2)
  and_i(x, p && (q && (r && n)), and_l(x, r && (p && (q && n)), w),
    and_i(p, q && (r && n), and_l(p, q && n, w2),
      and_i(q, r && n, and_l(q, n, w3),
        and_i(r, n, and_l(r, p && (q && n), w1), and_r(q, n, w3)))))

def cn_of6(+a: M.Node, +b: M.Node, +c: M.Node, +net: List<&2, M.Msg>, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  w: S.T(AL(ls, gs) && (BN(M.HA{}, M.elect_of(a), gs) && (BN(M.HB{}, M.elect_of(b), gs)
    && (BN(M.HC{}, M.elect_of(c), gs) && CN(net, gs))))))
  -> S.T(CN(net, gs)):
  and_r(BN(M.HC{}, M.elect_of(c), gs), CN(net, gs),
    and_r(BN(M.HB{}, M.elect_of(b), gs), BN(M.HC{}, M.elect_of(c), gs) && CN(net, gs),
      and_r(BN(M.HA{}, M.elect_of(a), gs), BN(M.HB{}, M.elect_of(b), gs) && (BN(M.HC{}, M.elect_of(c), gs) && CN(net, gs)),
        and_r(AL(ls, gs), BN(M.HA{}, M.elect_of(a), gs) && (BN(M.HB{}, M.elect_of(b), gs)
          && (BN(M.HC{}, M.elect_of(c), gs) && CN(net, gs))), w))))

# the state invariant, seen from the laptop that acts, with the network rest
def e6_j(+s: M.St, +n: M.Host, +rest: List<&2, M.Msg>, +w: S.T(INV6(s)), h: S.T(CN(rest, S.grants(s))))
  -> EN(n, M.get(s, n), M.gh_of(s), M.get(s, M.other1(n)), M.get(s, M.other2(n)), rest):
  match s n:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, cs, tb}} M.HA{}:
      eb_rest(M.HA{}, M.elect_of(a), gs, ls, b, c, net, rest, w, h)
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, cs, tb}} M.HB{}:
      eb_rest(M.HB{}, M.elect_of(b), gs, ls, a, c, net, rest,
        sw12(AL(ls, gs), BN(M.HA{}, M.elect_of(a), gs), BN(M.HB{}, M.elect_of(b), gs),
          BN(M.HC{}, M.elect_of(c), gs) && CN(net, gs), w), h)
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, cs, tb}} M.HC{}:
      eb_rest(M.HC{}, M.elect_of(c), gs, ls, a, b, net, rest,
        rot5(AL(ls, gs), BN(M.HA{}, M.elect_of(a), gs), BN(M.HB{}, M.elect_of(b), gs),
          BN(M.HC{}, M.elect_of(c), gs), CN(net, gs), w), h)

def cn_app(ms: List<&2, M.Msg>, +rest: List<&2, M.Msg>, +gs: List<&2, M.Grant>, +w1: S.T(CN(ms, gs)),
  w2: S.T(CN(rest, gs))) -> S.T(CN(M.mapp(ms, rest), gs)):
  match ms:
    case Nil{}:
      w2
    case +m <> +r:
      and_i(cmsg(m, gs), CN(M.mapp(r, rest), gs), and_l(cmsg(m, gs), CN(r, gs), w1),
        cn_app(r, rest, gs, and_r(cmsg(m, gs), CN(r, gs), w1), w2))

# and back, once the laptop's step is done: its messages join the network
def e6_inv(+s: M.St, +n: M.Host, o: M.Out, +rest: List<&2, M.Msg>,
  +w: EOut(n, o, M.get(s, M.other1(n)), M.get(s, M.other2(n)), rest)) -> S.T(INV6(M.run(s, n, o, rest))):
  match s n o:
    case M.St{a, +b, +c, net, gh0} M.HA{} M.Out{+nd, +msgs, M.Ghost{+gs, +ls, cs, tb}}:
      +wb = and_r(CN(msgs, gs), EB(M.HA{}, M.elect_of(nd), gs, ls, b, c, rest), w)
      eb_rest(M.HA{}, M.elect_of(nd), gs, ls, b, c, rest, M.mapp(msgs, rest), wb,
        cn_app(msgs, rest, gs, and_l(CN(msgs, gs), EB(M.HA{}, M.elect_of(nd), gs, ls, b, c, rest), w),
          eb_cn(M.HA{}, M.elect_of(nd), gs, ls, b, c, rest, wb)))
    case M.St{+a, b, +c, net, gh0} M.HB{} M.Out{+nd, +msgs, M.Ghost{+gs, +ls, cs, tb}}:
      +wb = and_r(CN(msgs, gs), EB(M.HB{}, M.elect_of(nd), gs, ls, a, c, rest), w)
      sw12(AL(ls, gs), BN(M.HB{}, M.elect_of(nd), gs), BN(M.HA{}, M.elect_of(a), gs),
        BN(M.HC{}, M.elect_of(c), gs) && CN(M.mapp(msgs, rest), gs),
        eb_rest(M.HB{}, M.elect_of(nd), gs, ls, a, c, rest, M.mapp(msgs, rest), wb,
          cn_app(msgs, rest, gs, and_l(CN(msgs, gs), EB(M.HB{}, M.elect_of(nd), gs, ls, a, c, rest), w),
            eb_cn(M.HB{}, M.elect_of(nd), gs, ls, a, c, rest, wb))))
    case M.St{+a, +b, c, net, gh0} M.HC{} M.Out{+nd, +msgs, M.Ghost{+gs, +ls, cs, tb}}:
      +wb = and_r(CN(msgs, gs), EB(M.HC{}, M.elect_of(nd), gs, ls, a, b, rest), w)
      rot5_back(AL(ls, gs), BN(M.HA{}, M.elect_of(a), gs), BN(M.HB{}, M.elect_of(b), gs),
        BN(M.HC{}, M.elect_of(nd), gs), CN(M.mapp(msgs, rest), gs),
        eb_rest(M.HC{}, M.elect_of(nd), gs, ls, a, b, rest, M.mapp(msgs, rest), wb,
          cn_app(msgs, rest, gs, and_l(CN(msgs, gs), EB(M.HC{}, M.elect_of(nd), gs, ls, a, b, rest), w),
            eb_cn(M.HC{}, M.elect_of(nd), gs, ls, a, b, rest, wb))))

# the network: removing, picking out or copying a message keeps CN
def cn_remove(ms: List<&2, M.Msg>, i: Nat, +gs: List<&2, M.Grant>, +w: S.T(CN(ms, gs)))
  -> S.T(CN(M.remove(ms, i), gs)):
  match ms i:
    case Nil{} j:
      Unit{}
    case +m <> +r 0n:
      and_r(cmsg(m, gs), CN(r, gs), w)
    case +m <> +r 1n+j:
      and_i(cmsg(m, gs), CN(M.remove(r, j), gs), and_l(cmsg(m, gs), CN(r, gs), w),
        cn_remove(r, j, gs, and_r(cmsg(m, gs), CN(r, gs), w)))

def cmaybe(m: Maybe<&2, M.Msg>, gs: List<&2, M.Grant>) -> Bool:
  match m:
    case None{}:
      True{}
    case Some{+x}:
      cmsg(x, gs)

def cn_nth(ms: List<&2, M.Msg>, i: Nat, +gs: List<&2, M.Grant>, w: S.T(CN(ms, gs)))
  -> S.T(cmaybe(M.nth(ms, i), gs)):
  match ms i:
    case Nil{} j:
      Unit{}
    case +m <> +r 0n:
      and_l(cmsg(m, gs), CN(r, gs), w)
    case +m <> +r 1n+j:
      cn_nth(r, j, gs, and_r(cmsg(m, gs), CN(r, gs), w))

def cn_dup(+ms: List<&2, M.Msg>, m: Maybe<&2, M.Msg>, +gs: List<&2, M.Grant>, hm: S.T(cmaybe(m, gs)),
  w: S.T(CN(ms, gs))) -> S.T(CN(M.dup_go(ms, m), gs)):
  match m:
    case None{}:
      w
    case Some{+x}:
      and_i(cmsg(x, gs), CN(ms, gs), hm, w)

def cn_net(+s: M.St, w: S.T(INV6(s))) -> S.T(CN(M.net_of(s), S.grants(s))):
  match s:
    case M.St{a, b, c, +net, M.Ghost{+gs, ls, cs, tb}}:
      cn_of6(a, b, c, net, gs, ls, w)

def cn_rm(+s: M.St, +i: Nat, w: S.T(INV6(s))) -> S.T(CN(M.remove(M.net_of(s), i), S.grants(s))):
  match s:
    case M.St{a, b, c, +net, M.Ghost{+gs, ls, cs, tb}}:
      cn_remove(net, i, gs, cn_of6(a, b, c, net, gs, ls, w))

def cn_nth6(+s: M.St, +i: Nat, w: S.T(INV6(s))) -> S.T(cmaybe(M.nth(M.net_of(s), i), S.grants(s))):
  match s:
    case M.St{a, b, c, +net, M.Ghost{+gs, ls, cs, tb}}:
      cn_nth(net, i, gs, cn_of6(a, b, c, net, gs, ls, w))

def cn_dup6(+s: M.St, +i: Nat, w: S.T(INV6(s))) -> S.T(CN(M.dup(M.net_of(s), i), S.grants(s))):
  match s:
    case M.St{a, b, c, +net, M.Ghost{+gs, ls, cs, tb}}:
      +wn = cn_of6(a, b, c, net, gs, ls, w)
      cn_dup(net, M.nth(net, i), gs, cn_nth(net, i, gs, wn), wn)

def cm_at(+s: M.St, -x: M.Msg, hm: S.T(cmsg(x, S.grants(s))))
  -> S.T(cmsg_at(M.msg_to(x), x, ggs(M.gh_of(s)))):
  match s:
    case M.St{a, b, c, net, M.Ghost{gs, ls, cs, tb}}:
      hm

def e6_deliver(+s: M.St, +i: Nat, +ok1: Bool, +ok2: Bool, m: Maybe<&2, M.Msg>,
  hm: S.T(cmaybe(m, S.grants(s))), +w: S.T(INV6(s))) -> S.T(INV6(M.deliver(s, i, ok1, ok2, m))):
  match m:
    case None{}:
      w
    case Some{+x}:
      e6_inv(s, M.msg_to(x), M.recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2),
        M.remove(M.net_of(s), i),
        e_recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2,
          M.get(s, M.other1(M.msg_to(x))), M.get(s, M.other2(M.msg_to(x))), M.remove(M.net_of(s), i),
          cm_at(s, x, hm), e6_j(s, M.msg_to(x), M.remove(M.net_of(s), i), w, cn_rm(s, i, w))))

def e6_setnet(+s: M.St, +l: List<&2, M.Msg>, +w: S.T(INV6(s)), h: S.T(CN(l, S.grants(s))))
  -> S.T(INV6(M.set_net(s, l))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, cs, tb}}:
      +p = BN(M.HA{}, M.elect_of(a), gs)
      +q = BN(M.HB{}, M.elect_of(b), gs)
      +r = BN(M.HC{}, M.elect_of(c), gs)
      +w1 = and_r(AL(ls, gs), p && (q && (r && CN(net, gs))), w)
      +w2 = and_r(p, q && (r && CN(net, gs)), w1)
      +w3 = and_r(q, r && CN(net, gs), w2)
      and_i(AL(ls, gs), p && (q && (r && CN(l, gs))), and_l(AL(ls, gs), p && (q && (r && CN(net, gs))), w),
        and_i(p, q && (r && CN(l, gs)), and_l(p, q && (r && CN(net, gs)), w1),
          and_i(q, r && CN(l, gs), and_l(q, r && CN(net, gs), w2),
            and_i(r, CN(l, gs), and_l(r, CN(net, gs), w3), h))))

def e6_step(+s: M.St, ev: M.Ev, +w: S.T(INV6(s))) -> S.T(INV6(M.step(s, ev))):
  match ev:
    case M.Act{+n, +inp}:
      e6_inv(s, n, M.handle(n, M.get(s, n), M.gh_of(s), inp), M.net_of(s),
        e_handle(n, M.get(s, n), M.gh_of(s), inp, M.get(s, M.other1(n)), M.get(s, M.other2(n)), M.net_of(s),
          e6_j(s, n, M.net_of(s), w, cn_net(s, w))))
    case M.Deliver{+i, +ok1, +ok2}:
      e6_deliver(s, i, ok1, ok2, M.nth(M.net_of(s), i), cn_nth6(s, i, w), w)
    case M.Drop{+i}:
      e6_setnet(s, M.remove(M.net_of(s), i), w, cn_rm(s, i, w))
    case M.Dup{+i}:
      e6_setnet(s, M.dup(M.net_of(s), i), w, cn_dup6(s, i, w))

# laws 2 and 6 together, so one trace gives both
def INV26(+s: M.St) -> Bool:
  INV(s) && INV6(s)

def inv26_reach(-s: M.St, r: M.Reach<s>) -> S.T(INV26(s)):
  match r:
    case M.RInit{e}:
      %e : S.T(INV26(_))
      Unit{}
    case M.RStep{+p, r0, +ev, e}:
      %e : S.T(INV26(_))
      +w = inv26_reach(p, r0)
      and_i(INV(M.step(p, ev)), INV6(M.step(p, ev)), j_step(p, ev, and_l(INV(p), INV6(p), w)),
        e6_step(p, ev, and_r(INV(p), INV6(p), w)))

# From the invariant to any two wins in the history
def hd_v(+gv: M.Host, +v: M.Host, +gt: Nat, +t: Nat, +gc: M.Host, +c: M.Host,
  w: S.T(M.Host.eq(gv, v) && (Nat.is_eq(gt, t) && M.Host.eq(gc, c)))) -> S.T(M.Host.eq(gv, v)):
  and_l(M.Host.eq(gv, v), Nat.is_eq(gt, t) && M.Host.eq(gc, c), w)

def hd_t(+gv: M.Host, +v: M.Host, +gt: Nat, +t: Nat, +gc: M.Host, +c: M.Host,
  w: S.T(M.Host.eq(gv, v) && (Nat.is_eq(gt, t) && M.Host.eq(gc, c)))) -> S.T(Nat.is_eq(gt, t)):
  and_l(Nat.is_eq(gt, t), M.Host.eq(gc, c), and_r(M.Host.eq(gv, v), Nat.is_eq(gt, t) && M.Host.eq(gc, c), w))

def hd_c(+gv: M.Host, +v: M.Host, +gt: Nat, +t: Nat, +gc: M.Host, +c: M.Host,
  w: S.T(M.Host.eq(gv, v) && (Nat.is_eq(gt, t) && M.Host.eq(gc, c)))) -> S.T(M.Host.eq(gc, c)):
  and_r(Nat.is_eq(gt, t), M.Host.eq(gc, c), and_r(M.Host.eq(gv, v), Nat.is_eq(gt, t) && M.Host.eq(gc, c), w))

# a vote that agrees with every vote in r, and a vote in r by the same
# laptop in the same term: same candidate
def ag_has(+gv: M.Host, +gt: Nat, +gc: M.Host, r: List<&2, M.Grant>, +v: M.Host, +t: Nat, +c: M.Host,
  +ag: S.T(AG(gv, gt, gc, r)), h: S.T(has_grant(r, v, t, c)), +ev: S.T(M.Host.eq(gv, v)),
  +et: S.T(Nat.is_eq(gt, t))) -> S.T(M.Host.eq(gc, c)):
  match r:
    case Nil{}:
      Empty.absurd(S.T(M.Host.eq(gc, c)), h)
    case M.Grant{+v2, +t2, +c2, l2, k2} <> +r2:
      +ag1 = and_l(S.imp(M.Host.eq(gv, v2) && Nat.is_eq(gt, t2), M.Host.eq(gc, c2)), AG(gv, gt, gc, r2), ag)
      +ag2 = and_r(S.imp(M.Host.eq(gv, v2) && Nat.is_eq(gt, t2), M.Host.eq(gc, c2)), AG(gv, gt, gc, r2), ag)
      or_e(M.Host.eq(v2, v) && (Nat.is_eq(t2, t) && M.Host.eq(c2, c)), has_grant(r2, v, t, c), h, S.T(M.Host.eq(gc, c)),
        +y => heq_trans(gc, c2, c,
          imp_e(M.Host.eq(gv, v2) && Nat.is_eq(gt, t2), M.Host.eq(gc, c2), ag1,
            and_i(M.Host.eq(gv, v2), Nat.is_eq(gt, t2),
              heq_trans(gv, v, v2, ev, heq_sym(v2, v, hd_v(v2, v, t2, t, c2, c, y))),
              eq_trans(gt, t, t2, et, eq_sym(t2, t, hd_t(v2, v, t2, t, c2, c, y))))),
          hd_c(v2, v, t2, t, c2, c, y)),
        +y => ag_has(gv, gt, gc, r2, v, t, c, ag2, y, ev, et))

# two votes by one laptop in one term name the same candidate
def uniq(gs: List<&2, M.Grant>, +v: M.Host, +t1: Nat, +c1: M.Host, +t2: Nat, +c2: M.Host,
  +pw: S.T(PW(gs)), h1: S.T(has_grant(gs, v, t1, c1)), +h2: S.T(has_grant(gs, v, t2, c2)),
  +et: S.T(Nat.is_eq(t1, t2))) -> S.T(M.Host.eq(c1, c2)):
  match gs:
    case Nil{}:
      Empty.absurd(S.T(M.Host.eq(c1, c2)), h1)
    case M.Grant{+gv, +gt, +gc, l, k} <> +r:
      +ag = and_l(AG(gv, gt, gc, r), PW(r), pw)
      or_e(M.Host.eq(gv, v) && (Nat.is_eq(gt, t1) && M.Host.eq(gc, c1)), has_grant(r, v, t1, c1), h1,
        S.T(M.Host.eq(c1, c2)),
        +a1 => or_e(M.Host.eq(gv, v) && (Nat.is_eq(gt, t2) && M.Host.eq(gc, c2)), has_grant(r, v, t2, c2), h2,
          S.T(M.Host.eq(c1, c2)),
          +a2 => heq_trans(c1, gc, c2, heq_sym(gc, c1, hd_c(gv, v, gt, t1, gc, c1, a1)),
            hd_c(gv, v, gt, t2, gc, c2, a2)),
          +b2 => heq_trans(c1, gc, c2, heq_sym(gc, c1, hd_c(gv, v, gt, t1, gc, c1, a1)),
            ag_has(gv, gt, gc, r, v, t2, c2, ag, b2, hd_v(gv, v, gt, t1, gc, c1, a1),
              eq_trans(gt, t1, t2, hd_t(gv, v, gt, t1, gc, c1, a1), et)))),
        +b1 => or_e(M.Host.eq(gv, v) && (Nat.is_eq(gt, t2) && M.Host.eq(gc, c2)), has_grant(r, v, t2, c2), h2,
          S.T(M.Host.eq(c1, c2)),
          +a2 => heq_sym(c2, c1, heq_trans(c2, gc, c1, heq_sym(gc, c2, hd_c(gv, v, gt, t2, gc, c2, a2)),
            ag_has(gv, gt, gc, r, v, t1, c1, ag, b1, hd_v(gv, v, gt, t2, gc, c2, a2),
              eq_trans(gt, t2, t1, hd_t(gv, v, gt, t2, gc, c2, a2), eq_sym(t1, t2, et))))),
          +b2 => uniq(r, v, t1, c1, t2, c2, and_r(AG(gv, gt, gc, r), PW(r), pw), b1, b2, et)))
# Two wins in one term: with three laptops, the two pairs of voters share a
# laptop, and that laptop voted once in the term (law 2).
def leader_unique(+gs: List<&2, M.Grant>, c1: M.Host, c2: M.Host, +t1: Nat, +t2: Nat, +pw: S.T(PW(gs)),
  +hg1: S.T(HG(gs, c1, t1)), +hg2: S.T(HG(gs, c2, t2)), +et: S.T(Nat.is_eq(t1, t2)))
  -> S.T(M.Host.eq(c1, c2)):
  match c1 c2:
    case M.HA{} M.HA{}:
      Unit{}
    case M.HA{} M.HB{}:
      or_e(has_grant(gs, M.HB{}, t1, M.HA{}), has_grant(gs, M.HC{}, t1, M.HA{}), and_r(has_grant(gs, M.HA{}, t1, M.HA{}), has_grant(gs, M.HB{}, t1, M.HA{}) || has_grant(gs, M.HC{}, t1, M.HA{}), hg1), S.T(M.Host.eq(M.HA{}, M.HB{})),
        +y => uniq(gs, M.HB{}, t1, M.HA{}, t2, M.HB{}, pw, y, and_l(has_grant(gs, M.HB{}, t2, M.HB{}), has_grant(gs, M.HA{}, t2, M.HB{}) || has_grant(gs, M.HC{}, t2, M.HB{}), hg2), et),
        +y => or_e(has_grant(gs, M.HA{}, t2, M.HB{}), has_grant(gs, M.HC{}, t2, M.HB{}), and_r(has_grant(gs, M.HB{}, t2, M.HB{}), has_grant(gs, M.HA{}, t2, M.HB{}) || has_grant(gs, M.HC{}, t2, M.HB{}), hg2), S.T(M.Host.eq(M.HA{}, M.HB{})),
          +z => uniq(gs, M.HA{}, t1, M.HA{}, t2, M.HB{}, pw, and_l(has_grant(gs, M.HA{}, t1, M.HA{}), has_grant(gs, M.HB{}, t1, M.HA{}) || has_grant(gs, M.HC{}, t1, M.HA{}), hg1), z, et),
          +z => uniq(gs, M.HC{}, t1, M.HA{}, t2, M.HB{}, pw, y, z, et)))
    case M.HA{} M.HC{}:
      or_e(has_grant(gs, M.HB{}, t1, M.HA{}), has_grant(gs, M.HC{}, t1, M.HA{}), and_r(has_grant(gs, M.HA{}, t1, M.HA{}), has_grant(gs, M.HB{}, t1, M.HA{}) || has_grant(gs, M.HC{}, t1, M.HA{}), hg1), S.T(M.Host.eq(M.HA{}, M.HC{})),
        +y => or_e(has_grant(gs, M.HA{}, t2, M.HC{}), has_grant(gs, M.HB{}, t2, M.HC{}), and_r(has_grant(gs, M.HC{}, t2, M.HC{}), has_grant(gs, M.HA{}, t2, M.HC{}) || has_grant(gs, M.HB{}, t2, M.HC{}), hg2), S.T(M.Host.eq(M.HA{}, M.HC{})),
          +z => uniq(gs, M.HA{}, t1, M.HA{}, t2, M.HC{}, pw, and_l(has_grant(gs, M.HA{}, t1, M.HA{}), has_grant(gs, M.HB{}, t1, M.HA{}) || has_grant(gs, M.HC{}, t1, M.HA{}), hg1), z, et),
          +z => uniq(gs, M.HB{}, t1, M.HA{}, t2, M.HC{}, pw, y, z, et)),
        +y => uniq(gs, M.HC{}, t1, M.HA{}, t2, M.HC{}, pw, y, and_l(has_grant(gs, M.HC{}, t2, M.HC{}), has_grant(gs, M.HA{}, t2, M.HC{}) || has_grant(gs, M.HB{}, t2, M.HC{}), hg2), et))
    case M.HB{} M.HA{}:
      or_e(has_grant(gs, M.HA{}, t1, M.HB{}), has_grant(gs, M.HC{}, t1, M.HB{}), and_r(has_grant(gs, M.HB{}, t1, M.HB{}), has_grant(gs, M.HA{}, t1, M.HB{}) || has_grant(gs, M.HC{}, t1, M.HB{}), hg1), S.T(M.Host.eq(M.HB{}, M.HA{})),
        +y => uniq(gs, M.HA{}, t1, M.HB{}, t2, M.HA{}, pw, y, and_l(has_grant(gs, M.HA{}, t2, M.HA{}), has_grant(gs, M.HB{}, t2, M.HA{}) || has_grant(gs, M.HC{}, t2, M.HA{}), hg2), et),
        +y => or_e(has_grant(gs, M.HB{}, t2, M.HA{}), has_grant(gs, M.HC{}, t2, M.HA{}), and_r(has_grant(gs, M.HA{}, t2, M.HA{}), has_grant(gs, M.HB{}, t2, M.HA{}) || has_grant(gs, M.HC{}, t2, M.HA{}), hg2), S.T(M.Host.eq(M.HB{}, M.HA{})),
          +z => uniq(gs, M.HB{}, t1, M.HB{}, t2, M.HA{}, pw, and_l(has_grant(gs, M.HB{}, t1, M.HB{}), has_grant(gs, M.HA{}, t1, M.HB{}) || has_grant(gs, M.HC{}, t1, M.HB{}), hg1), z, et),
          +z => uniq(gs, M.HC{}, t1, M.HB{}, t2, M.HA{}, pw, y, z, et)))
    case M.HB{} M.HB{}:
      Unit{}
    case M.HB{} M.HC{}:
      or_e(has_grant(gs, M.HA{}, t1, M.HB{}), has_grant(gs, M.HC{}, t1, M.HB{}), and_r(has_grant(gs, M.HB{}, t1, M.HB{}), has_grant(gs, M.HA{}, t1, M.HB{}) || has_grant(gs, M.HC{}, t1, M.HB{}), hg1), S.T(M.Host.eq(M.HB{}, M.HC{})),
        +y => or_e(has_grant(gs, M.HA{}, t2, M.HC{}), has_grant(gs, M.HB{}, t2, M.HC{}), and_r(has_grant(gs, M.HC{}, t2, M.HC{}), has_grant(gs, M.HA{}, t2, M.HC{}) || has_grant(gs, M.HB{}, t2, M.HC{}), hg2), S.T(M.Host.eq(M.HB{}, M.HC{})),
          +z => uniq(gs, M.HA{}, t1, M.HB{}, t2, M.HC{}, pw, y, z, et),
          +z => uniq(gs, M.HB{}, t1, M.HB{}, t2, M.HC{}, pw, and_l(has_grant(gs, M.HB{}, t1, M.HB{}), has_grant(gs, M.HA{}, t1, M.HB{}) || has_grant(gs, M.HC{}, t1, M.HB{}), hg1), z, et)),
        +y => uniq(gs, M.HC{}, t1, M.HB{}, t2, M.HC{}, pw, y, and_l(has_grant(gs, M.HC{}, t2, M.HC{}), has_grant(gs, M.HA{}, t2, M.HC{}) || has_grant(gs, M.HB{}, t2, M.HC{}), hg2), et))
    case M.HC{} M.HA{}:
      or_e(has_grant(gs, M.HA{}, t1, M.HC{}), has_grant(gs, M.HB{}, t1, M.HC{}), and_r(has_grant(gs, M.HC{}, t1, M.HC{}), has_grant(gs, M.HA{}, t1, M.HC{}) || has_grant(gs, M.HB{}, t1, M.HC{}), hg1), S.T(M.Host.eq(M.HC{}, M.HA{})),
        +y => uniq(gs, M.HA{}, t1, M.HC{}, t2, M.HA{}, pw, y, and_l(has_grant(gs, M.HA{}, t2, M.HA{}), has_grant(gs, M.HB{}, t2, M.HA{}) || has_grant(gs, M.HC{}, t2, M.HA{}), hg2), et),
        +y => or_e(has_grant(gs, M.HB{}, t2, M.HA{}), has_grant(gs, M.HC{}, t2, M.HA{}), and_r(has_grant(gs, M.HA{}, t2, M.HA{}), has_grant(gs, M.HB{}, t2, M.HA{}) || has_grant(gs, M.HC{}, t2, M.HA{}), hg2), S.T(M.Host.eq(M.HC{}, M.HA{})),
          +z => uniq(gs, M.HB{}, t1, M.HC{}, t2, M.HA{}, pw, y, z, et),
          +z => uniq(gs, M.HC{}, t1, M.HC{}, t2, M.HA{}, pw, and_l(has_grant(gs, M.HC{}, t1, M.HC{}), has_grant(gs, M.HA{}, t1, M.HC{}) || has_grant(gs, M.HB{}, t1, M.HC{}), hg1), z, et)))
    case M.HC{} M.HB{}:
      or_e(has_grant(gs, M.HA{}, t1, M.HC{}), has_grant(gs, M.HB{}, t1, M.HC{}), and_r(has_grant(gs, M.HC{}, t1, M.HC{}), has_grant(gs, M.HA{}, t1, M.HC{}) || has_grant(gs, M.HB{}, t1, M.HC{}), hg1), S.T(M.Host.eq(M.HC{}, M.HB{})),
        +y => or_e(has_grant(gs, M.HA{}, t2, M.HB{}), has_grant(gs, M.HC{}, t2, M.HB{}), and_r(has_grant(gs, M.HB{}, t2, M.HB{}), has_grant(gs, M.HA{}, t2, M.HB{}) || has_grant(gs, M.HC{}, t2, M.HB{}), hg2), S.T(M.Host.eq(M.HC{}, M.HB{})),
          +z => uniq(gs, M.HA{}, t1, M.HC{}, t2, M.HB{}, pw, y, z, et),
          +z => uniq(gs, M.HC{}, t1, M.HC{}, t2, M.HB{}, pw, and_l(has_grant(gs, M.HC{}, t1, M.HC{}), has_grant(gs, M.HA{}, t1, M.HC{}) || has_grant(gs, M.HB{}, t1, M.HC{}), hg1), z, et)),
        +y => uniq(gs, M.HB{}, t1, M.HC{}, t2, M.HB{}, pw, y, and_l(has_grant(gs, M.HB{}, t2, M.HB{}), has_grant(gs, M.HA{}, t2, M.HB{}) || has_grant(gs, M.HC{}, t2, M.HB{}), hg2), et))
    case M.HC{} M.HC{}:
      Unit{}

def hg_opt(x: Maybe<&2, M.LeaderRec>, +gs: List<&2, M.Grant>) -> Bool:
  match x:
    case None{}:
      True{}
    case Some{M.LeaderRec{+c, +t, w}}:
      HG(gs, c, t)

def al_nth(ls: List<&2, M.LeaderRec>, i: Nat, +gs: List<&2, M.Grant>, w: S.T(AL(ls, gs)))
  -> S.T(hg_opt(S.nth_leader(ls, i), gs)):
  match ls i:
    case Nil{} j:
      Unit{}
    case M.LeaderRec{+c, +t, wl} <> +r 0n:
      and_l(HG(gs, c, t), AL(r, gs), w)
    case M.LeaderRec{+c, +t, wl} <> +r 1n+j:
      al_nth(r, j, gs, and_r(HG(gs, c, t), AL(r, gs), w))

def two_same(x: Maybe<&2, M.LeaderRec>, y: Maybe<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +pw: S.T(PW(gs)),
  hx: S.T(hg_opt(x, gs)), hy: S.T(hg_opt(y, gs))) -> S.T(S.same_leader(x, y)):
  match x y:
    case None{} y0:
      Unit{}
    case Some{M.LeaderRec{c1, t1, w1}} None{}:
      Unit{}
    case Some{M.LeaderRec{+c1, +t1, w1}} Some{M.LeaderRec{+c2, +t2, w2}}:
      imp_from(Nat.is_eq(t1, t2), M.Host.eq(c1, c2), +et => leader_unique(gs, c1, c2, t1, t2, pw, hx, hy, et))

def l6_go(+s: M.St, +i: Nat, +j: Nat, w6: S.T(INV6(s)), +pw: S.T(PW(S.grants(s))))
  -> S.T(S.same_leader(S.nth_leader(S.leaders(s), i), S.nth_leader(S.leaders(s), j))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, cs, tb}}:
      +al = and_l(AL(ls, gs), BN(M.HA{}, M.elect_of(a), gs) && (BN(M.HB{}, M.elect_of(b), gs)
              && (BN(M.HC{}, M.elect_of(c), gs) && CN(net, gs))), w6)
      two_same(S.nth_leader(ls, i), S.nth_leader(ls, j), gs, pw, al_nth(ls, i, gs, al), al_nth(ls, j, gs, al))

def l6_final(+s: M.St, +i: Nat, +j: Nat, +w: S.T(INV26(s)))
  -> S.T(S.same_leader(S.nth_leader(S.leaders(s), i), S.nth_leader(S.leaders(s), j))):
  +pw = inv_pw(s, and_l(INV(s), INV6(s), w))
  l6_go(s, i, j, and_r(INV(s), INV6(s), w), pw)

# Law 7: log matching
# ===================
# The ghost table remembers every entry ever made as the log it was made on
# top of. The invariant:
# - TC: every log is a chain of table records: each entry, with what lies
#   below it, is the table's record for that entry's id (the leader's log
#   with its pending write on top, and every append request, too);
# - UQ: two table records of the same term and length are the same list;
# - a leader's term: every table record of its term lies below the top of
#   its log (with the pending write), so a new entry of that term is longer
#   than all of them; its win is in the history, and a candidate has no win
#   in its own term yet;
# - every table record's term has a win in the history.
# A new leader finds no record of its term: one win per term (law 6), and
# none of its own. Two entries at one place with one term are then one
# record, so the logs below them are the same.

# Equality, for rewriting
def tr(-A: Type, -P: A -> Type, -a: A, -b: A, e: {a == b : A}, w: P(a)) -> P(b):
  %e : P(_)
  w

def sym(-A: Type, -a: A, -b: A, e: {a == b : A}) -> {b == a : A}:
  %e : {_ == a : A}
  {==}

def kind_eq(a: M.EKind, b: M.EKind) -> Bool:
  match a b:
    case M.NewLeader{} M.NewLeader{}:
      True{}
    case M.Write{q1} M.Write{q2}:
      Nat.is_eq(q1, q2)
    case x y:
      False{}

def ent_eq(a: M.Entry, b: M.Entry) -> Bool:
  match a b:
    case M.Entry{e1, i1, k1} M.Entry{e2, i2, k2}:
      Nat.is_eq(e1, e2) && (Nat.is_eq(i1, i2) && kind_eq(k1, k2))

# two lists of entries are equal
def leq(xs: List<&2, M.Entry>, ys: List<&2, M.Entry>) -> Bool:
  match xs ys:
    case Nil{} Nil{}:
      True{}
    case x <> r y <> t:
      ent_eq(x, y) && leq(r, t)
    case xs ys:
      False{}

def kind_sound(a: M.EKind, b: M.EKind, w: S.T(kind_eq(a, b))) -> {a == b : M.EKind}:
  match a b:
    case M.NewLeader{} M.NewLeader{}:
      {==}
    case M.NewLeader{} M.Write{q}:
      Empty.absurd({M.NewLeader{} == M.Write{q} : M.EKind}, w)
    case M.Write{q} M.NewLeader{}:
      Empty.absurd({M.Write{q} == M.NewLeader{} : M.EKind}, w)
    case M.Write{q1} M.Write{q2}:
      %eq_sound(q1, q2, w) : {M.Write{q1} == M.Write{_} : M.EKind}
      {==}

def ent_sound(a: M.Entry, b: M.Entry, +w: S.T(ent_eq(a, b))) -> {a == b : M.Entry}:
  match a b:
    case M.Entry{+e1, +i1, +k1} M.Entry{+e2, +i2, +k2}:
      +w2 = and_r(Nat.is_eq(e1, e2), Nat.is_eq(i1, i2) && kind_eq(k1, k2), w)
      %eq_sound(e1, e2, and_l(Nat.is_eq(e1, e2), Nat.is_eq(i1, i2) && kind_eq(k1, k2), w)) : {M.Entry{e1, i1, k1} == M.Entry{_, i2, k2} : M.Entry}
      %eq_sound(i1, i2, and_l(Nat.is_eq(i1, i2), kind_eq(k1, k2), w2)) : {M.Entry{e1, i1, k1} == M.Entry{e1, _, k2} : M.Entry}
      %kind_sound(k1, k2, and_r(Nat.is_eq(i1, i2), kind_eq(k1, k2), w2)) : {M.Entry{e1, i1, k1} == M.Entry{e1, i1, _} : M.Entry}
      {==}

def leq_sound(xs: List<&2, M.Entry>, ys: List<&2, M.Entry>, +w: S.T(leq(xs, ys))) -> {xs == ys : List<&2, M.Entry>}:
  match xs ys:
    case Nil{} Nil{}:
      {==}
    case Nil{} y <> t:
      Empty.absurd({[] == y <> t : List<&2, M.Entry>}, w)
    case x <> r Nil{}:
      Empty.absurd({x <> r == [] : List<&2, M.Entry>}, w)
    case +x <> +r +y <> +t:
      %ent_sound(x, y, and_l(ent_eq(x, y), leq(r, t), w)) : {x <> r == _ <> t : List<&2, M.Entry>}
      %leq_sound(r, t, and_r(ent_eq(x, y), leq(r, t), w)) : {x <> r == x <> _ : List<&2, M.Entry>}
      {==}

def kind_refl(k: M.EKind) -> S.T(kind_eq(k, k)):
  match k:
    case M.NewLeader{}:
      Unit{}
    case M.Write{q}:
      eq_refl(q)

def ent_refl(x: M.Entry) -> S.T(ent_eq(x, x)):
  match x:
    case M.Entry{+e, +i, +k}:
      and_i(Nat.is_eq(e, e), Nat.is_eq(i, i) && kind_eq(k, k), eq_refl(e),
        and_i(Nat.is_eq(i, i), kind_eq(k, k), eq_refl(i), kind_refl(k)))

def leq_refl(xs: List<&2, M.Entry>) -> S.T(leq(xs, xs)):
  match xs:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(ent_eq(x, x), leq(r, r), ent_refl(x), leq_refl(r))

def sent_refl(x: M.Entry) -> S.T(S.same_entry(x, x)):
  match x:
    case M.Entry{+e, +i, k}:
      and_i(Nat.is_eq(e, e), Nat.is_eq(i, i), eq_refl(e), eq_refl(i))

def same_log_refl(xs: List<&2, M.Entry>) -> S.T(S.same_log(xs, xs)):
  match xs:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(S.same_entry(x, x), S.same_log(r, r), sent_refl(x), same_log_refl(r))

# The table
def tget(tb: List<&2, List<&2, M.Entry>>, i: Nat) -> List<&2, M.Entry>:
  match tb i:
    case Nil{} j:
      []
    case x <> r 0n:
      x
    case x <> r 1n+j:
      tget(r, j)

def eid(x: M.Entry) -> Nat:
  M.Entry{e, i, k} = x
  i

# every entry of l, with what lies below it, is the table's record for it
def TC(+tb: List<&2, List<&2, M.Entry>>, l: List<&2, M.Entry>) -> Bool:
  match l:
    case Nil{}:
      True{}
    case +x <> +r:
      leq(x <> r, tget(tb, eid(x))) && TC(tb, r)

# a new record keeps every record that was there
def tget_add(tb: List<&2, List<&2, M.Entry>>, i: Nat, -z: List<&2, M.Entry>, -x: M.Entry, -r: List<&2, M.Entry>,
  w: S.T(leq(x <> r, tget(tb, i)))) -> {tget(tb, i) == tget(M.tadd(tb, z), i) : List<&2, M.Entry>}:
  match tb i:
    case Nil{} j:
      Empty.absurd({tget([], j) == tget(M.tadd([], z), j) : List<&2, M.Entry>}, w)
    case y <> rr 0n:
      {==}
    case y <> rr 1n+j:
      tget_add(rr, j, z, x, r, w)

def tc_add(+tb: List<&2, List<&2, M.Entry>>, l: List<&2, M.Entry>, +z: List<&2, M.Entry>,
  +w: S.T(TC(tb, l))) -> S.T(TC(M.tadd(tb, z), l)):
  match l:
    case Nil{}:
      Unit{}
    case +x <> +r:
      +h = and_l(leq(x <> r, tget(tb, eid(x))), TC(tb, r), w)
      and_i(leq(x <> r, tget(M.tadd(tb, z), eid(x))), TC(M.tadd(tb, z), r),
        tr(List<&2, M.Entry>, y => S.T(leq(x <> r, y)), tget(tb, eid(x)), tget(M.tadd(tb, z), eid(x)),
          tget_add(tb, eid(x), z, x, r, h), h),
        tc_add(tb, r, z, and_r(leq(x <> r, tget(tb, eid(x))), TC(tb, r), w)))

def tget_new(tb: List<&2, List<&2, M.Entry>>, -z: List<&2, M.Entry>)
  -> {z == tget(M.tadd(tb, z), M.tlen(tb)) : List<&2, M.Entry>}:
  match tb:
    case Nil{}:
      {==}
    case y <> r:
      tget_new(r, z)

# a new entry with the next id, on top of a log of records
def tc_new(+tb: List<&2, List<&2, M.Entry>>, +e: M.Entry, +l: List<&2, M.Entry>, ei: {M.tlen(tb) == eid(e) : Nat},
  +w: S.T(TC(tb, l))) -> S.T(TC(M.tadd(tb, e <> l), e <> l)):
  and_i(leq(e <> l, tget(M.tadd(tb, e <> l), eid(e))), TC(M.tadd(tb, e <> l), l),
    tr(Nat, i => S.T(leq(e <> l, tget(M.tadd(tb, e <> l), i))), M.tlen(tb), eid(e), ei,
      tr(List<&2, M.Entry>, y => S.T(leq(e <> l, y)), e <> l, tget(M.tadd(tb, e <> l), M.tlen(tb)),
        tget_new(tb, e <> l), leq_refl(e <> l))),
    tc_add(tb, l, e <> l, w))

def tc_ext(+tb: List<&2, List<&2, M.Entry>>, p: Maybe<&2, M.Entry>, +l: List<&2, M.Entry>,
  +w: S.T(TC(tb, M.ext(p, l)))) -> S.T(TC(tb, l)):
  match p:
    case None{}:
      w
    case Some{+e}:
      and_r(leq(e <> l, tget(tb, eid(e))), TC(tb, l), w)

# x is l, or lies below its top
def suf(+x: List<&2, M.Entry>, l: List<&2, M.Entry>) -> Bool:
  match l:
    case Nil{}:
      leq(x, [])
    case +y <> +r:
      leq(x, y <> r) || suf(x, r)

def suf_refl(l: List<&2, M.Entry>) -> S.T(suf(l, l)):
  match l:
    case Nil{}:
      Unit{}
    case +y <> +r:
      or_l(leq(y <> r, y <> r), suf(y <> r, r), leq_refl(y <> r))

def suf_cons(+x: List<&2, M.Entry>, +e: M.Entry, +l: List<&2, M.Entry>, w: S.T(suf(x, l))) -> S.T(suf(x, e <> l)):
  or_r(leq(x, e <> l), suf(x, l), w)

def suf_len(+x: List<&2, M.Entry>, l: List<&2, M.Entry>, +w: S.T(suf(x, l))) -> S.T(Nat.is_le(M.len(x), M.len(l))):
  match l:
    case Nil{}:
      tr(List<&2, M.Entry>, y => S.T(Nat.is_le(M.len(y), 0n)), [], x,
        sym(List<&2, M.Entry>, x, [], leq_sound(x, [], w)), Unit{})
    case +y <> +r:
      or_e(leq(x, y <> r), suf(x, r), w, S.T(Nat.is_le(M.len(x), 1n+M.len(r))),
        +h => tr(List<&2, M.Entry>, z => S.T(Nat.is_le(M.len(z), 1n+M.len(r))), y <> r, x,
          sym(List<&2, M.Entry>, x, y <> r, leq_sound(x, y <> r, h)), le_refl(1n+M.len(r))),
        +h => le_trans(M.len(x), M.len(r), 1n+M.len(r), suf_len(x, r, h), le_succ(M.len(r))))

# every record of term t lies below the top of l
def CHt(tb: List<&2, List<&2, M.Entry>>, +t: Nat, +l: List<&2, M.Entry>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +x <> r:
      S.imp(Nat.is_eq(M.head_epoch(x), t), suf(x, l)) && CHt(r, t, l)

def cht_cons(tb: List<&2, List<&2, M.Entry>>, +t: Nat, +e: M.Entry, +l: List<&2, M.Entry>, +w: S.T(CHt(tb, t, l)))
  -> S.T(CHt(tb, t, e <> l)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(S.imp(Nat.is_eq(M.head_epoch(x), t), suf(x, e <> l)), CHt(r, t, e <> l),
        imp_from(Nat.is_eq(M.head_epoch(x), t), suf(x, e <> l),
          +y => suf_cons(x, e, l, imp_e(Nat.is_eq(M.head_epoch(x), t), suf(x, l),
            and_l(S.imp(Nat.is_eq(M.head_epoch(x), t), suf(x, l)), CHt(r, t, l), w), y))),
        cht_cons(r, t, e, l, and_r(S.imp(Nat.is_eq(M.head_epoch(x), t), suf(x, l)), CHt(r, t, l), w)))

def cht_add(tb: List<&2, List<&2, M.Entry>>, +t: Nat, +l: List<&2, M.Entry>, +z: List<&2, M.Entry>,
  +w: S.T(CHt(tb, t, l)), h: S.T(S.imp(Nat.is_eq(M.head_epoch(z), t), suf(z, l))))
  -> S.T(CHt(M.tadd(tb, z), t, l)):
  match tb:
    case Nil{}:
      and_i(S.imp(Nat.is_eq(M.head_epoch(z), t), suf(z, l)), True{}, h, Unit{})
    case +x <> +r:
      and_i(S.imp(Nat.is_eq(M.head_epoch(x), t), suf(x, l)), CHt(M.tadd(r, z), t, l),
        and_l(S.imp(Nat.is_eq(M.head_epoch(x), t), suf(x, l)), CHt(r, t, l), w),
        cht_add(r, t, l, z, and_r(S.imp(Nat.is_eq(M.head_epoch(x), t), suf(x, l)), CHt(r, t, l), w), h))

# no record of term t
def NOEP(tb: List<&2, List<&2, M.Entry>>, +t: Nat) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +x <> r:
      Bool.not(Nat.is_eq(M.head_epoch(x), t)) && NOEP(r, t)

def cht_none(tb: List<&2, List<&2, M.Entry>>, +t: Nat, +l: List<&2, M.Entry>, +w: S.T(NOEP(tb, t)))
  -> S.T(CHt(tb, t, l)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(S.imp(Nat.is_eq(M.head_epoch(x), t), suf(x, l)), CHt(r, t, l),
        imp_no(Nat.is_eq(M.head_epoch(x), t), suf(x, l),
          and_l(Bool.not(Nat.is_eq(M.head_epoch(x), t)), NOEP(r, t), w)),
        cht_none(r, t, l, and_r(Bool.not(Nat.is_eq(M.head_epoch(x), t)), NOEP(r, t), w)))

# Two records of the same length and term are the same list
def agree(+x: List<&2, M.Entry>, +y: List<&2, M.Entry>) -> Bool:
  S.imp(Nat.is_eq(M.len(x), M.len(y)) && Nat.is_eq(M.head_epoch(x), M.head_epoch(y)), leq(x, y))

def AGT(+x: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +y <> r:
      agree(x, y) && AGT(x, r)

def UQ2(tb1: List<&2, List<&2, M.Entry>>, +tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match tb1:
    case Nil{}:
      True{}
    case +x <> r:
      AGT(x, tb) && UQ2(r, tb)

def TU(+tb: List<&2, List<&2, M.Entry>>) -> Bool:
  UQ2(tb, tb)

# every record agrees with z
def AGZ(tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +x <> r:
      agree(x, z) && AGZ(r, z)

# z has the length and term of no record
def ND(+z: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +x <> r:
      Bool.not(Nat.is_eq(M.len(x), M.len(z)) && Nat.is_eq(M.head_epoch(x), M.head_epoch(z))) && ND(z, r)

def agt_add(+x: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>,
  +w: S.T(AGT(x, tb)), h: S.T(agree(x, z))) -> S.T(AGT(x, M.tadd(tb, z))):
  match tb:
    case Nil{}:
      and_i(agree(x, z), True{}, h, Unit{})
    case +y <> +r:
      and_i(agree(x, y), AGT(x, M.tadd(r, z)), and_l(agree(x, y), AGT(x, r), w),
        agt_add(x, r, z, and_r(agree(x, y), AGT(x, r), w), h))

def uq2_addl(tb1: List<&2, List<&2, M.Entry>>, +tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>,
  +w: S.T(UQ2(tb1, tb)), h: S.T(AGT(z, tb))) -> S.T(UQ2(M.tadd(tb1, z), tb)):
  match tb1:
    case Nil{}:
      and_i(AGT(z, tb), True{}, h, Unit{})
    case +x <> +r:
      and_i(AGT(x, tb), UQ2(M.tadd(r, z), tb), and_l(AGT(x, tb), UQ2(r, tb), w),
        uq2_addl(r, tb, z, and_r(AGT(x, tb), UQ2(r, tb), w), h))

def uq2_addr(tb1: List<&2, List<&2, M.Entry>>, +tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>,
  +w: S.T(UQ2(tb1, tb)), +h: S.T(AGZ(tb1, z))) -> S.T(UQ2(tb1, M.tadd(tb, z))):
  match tb1:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(AGT(x, M.tadd(tb, z)), UQ2(r, M.tadd(tb, z)),
        agt_add(x, tb, z, and_l(AGT(x, tb), UQ2(r, tb), w), and_l(agree(x, z), AGZ(r, z), h)),
        uq2_addr(r, tb, z, and_r(AGT(x, tb), UQ2(r, tb), w), and_r(agree(x, z), AGZ(r, z), h)))

def nd_agz(+z: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>, +w: S.T(ND(z, tb))) -> S.T(AGZ(tb, z)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      +c = Nat.is_eq(M.len(x), M.len(z)) && Nat.is_eq(M.head_epoch(x), M.head_epoch(z))
      and_i(agree(x, z), AGZ(r, z), imp_no(c, leq(x, z), and_l(Bool.not(c), ND(z, r), w)),
        nd_agz(z, r, and_r(Bool.not(c), ND(z, r), w)))

# not (a == b and c == d) gives not (b == a and d == c)
def nand_sym(+a: Nat, +b: Nat, +c: Nat, +d: Nat, w: S.T(Bool.not(Nat.is_eq(a, b) && Nat.is_eq(c, d))))
  -> S.T(Bool.not(Nat.is_eq(b, a) && Nat.is_eq(d, c))):
  not_i(Nat.is_eq(b, a) && Nat.is_eq(d, c),
    +y => not_e(Nat.is_eq(a, b) && Nat.is_eq(c, d), w,
      and_i(Nat.is_eq(a, b), Nat.is_eq(c, d), eq_sym(b, a, and_l(Nat.is_eq(b, a), Nat.is_eq(d, c), y)),
        eq_sym(d, c, and_r(Nat.is_eq(b, a), Nat.is_eq(d, c), y)))))

def nd_agt(+z: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>, +w: S.T(ND(z, tb))) -> S.T(AGT(z, tb)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      +c = Nat.is_eq(M.len(x), M.len(z)) && Nat.is_eq(M.head_epoch(x), M.head_epoch(z))
      and_i(agree(z, x), AGT(z, r),
        imp_no(Nat.is_eq(M.len(z), M.len(x)) && Nat.is_eq(M.head_epoch(z), M.head_epoch(x)), leq(z, x),
          nand_sym(M.len(x), M.len(z), M.head_epoch(x), M.head_epoch(z), and_l(Bool.not(c), ND(z, r), w))),
        nd_agt(z, r, and_r(Bool.not(c), ND(z, r), w)))

def uq_add(+tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>, +w: S.T(TU(tb)), +h: S.T(ND(z, tb)))
  -> S.T(TU(M.tadd(tb, z))):
  uq2_addl(tb, M.tadd(tb, z), z, uq2_addr(tb, tb, z, w, nd_agz(z, tb, h)),
    agt_add(z, tb, z, nd_agt(z, tb, h),
      imp_yes(Nat.is_eq(M.len(z), M.len(z)) && Nat.is_eq(M.head_epoch(z), M.head_epoch(z)), leq(z, z), leq_refl(z))))

# any two records agree
def agree_nil(y: List<&2, M.Entry>) -> S.T(agree([], y)):
  match y:
    case Nil{}:
      Unit{}
    case a <> b:
      Unit{}

def agree_nil_r(x: List<&2, M.Entry>) -> S.T(agree(x, [])):
  match x:
    case Nil{}:
      Unit{}
    case a <> b:
      Unit{}

def agt_nil(tb: List<&2, List<&2, M.Entry>>) -> S.T(AGT([], tb)):
  match tb:
    case Nil{}:
      Unit{}
    case +y <> r:
      and_i(agree([], y), AGT([], r), agree_nil(y), agt_nil(r))

def uq2_get(tb1: List<&2, List<&2, M.Entry>>, +tb: List<&2, List<&2, M.Entry>>, i: Nat, +w: S.T(UQ2(tb1, tb)))
  -> S.T(AGT(tget(tb1, i), tb)):
  match tb1 i:
    case Nil{} j:
      agt_nil(tb)
    case +x <> +r 0n:
      and_l(AGT(x, tb), UQ2(r, tb), w)
    case +x <> +r 1n+j:
      uq2_get(r, tb, j, and_r(AGT(x, tb), UQ2(r, tb), w))

def agt_get(+x: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>, j: Nat, +w: S.T(AGT(x, tb)))
  -> S.T(agree(x, tget(tb, j))):
  match tb j:
    case Nil{} k:
      agree_nil_r(x)
    case +y <> +r 0n:
      and_l(agree(x, y), AGT(x, r), w)
    case +y <> +r 1n+k:
      agt_get(x, r, k, and_r(agree(x, y), AGT(x, r), w))

def uq_get(+tb: List<&2, List<&2, M.Entry>>, +i: Nat, +j: Nat, +w: S.T(TU(tb)))
  -> S.T(agree(tget(tb, i), tget(tb, j))):
  agt_get(tget(tb, i), tb, j, uq2_get(tb, tb, i, w))

# Wins in the history
def hasLR(ls: List<&2, M.LeaderRec>, +u: Nat) -> Bool:
  match ls:
    case Nil{}:
      False{}
    case M.LeaderRec{h, t, w} <> r:
      Nat.is_eq(t, u) || hasLR(r, u)

def hasLRh(ls: List<&2, M.LeaderRec>, +h: M.Host, +u: Nat) -> Bool:
  match ls:
    case Nil{}:
      False{}
    case M.LeaderRec{g, t, w} <> r:
      (M.Host.eq(g, h) && Nat.is_eq(t, u)) || hasLRh(r, h, u)

def noLR(ls: List<&2, M.LeaderRec>, +h: M.Host, +u: Nat) -> Bool:
  match ls:
    case Nil{}:
      True{}
    case M.LeaderRec{g, t, w} <> r:
      Bool.not(M.Host.eq(g, h) && Nat.is_eq(t, u)) && noLR(r, h, u)

def noLRt(ls: List<&2, M.LeaderRec>, +u: Nat) -> Bool:
  match ls:
    case Nil{}:
      True{}
    case M.LeaderRec{g, t, w} <> r:
      Bool.not(Nat.is_eq(t, u)) && noLRt(r, u)

# every record's term has a win in the history
def EX1(tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +x <> r:
      hasLR(ls, M.head_epoch(x)) && EX1(r, ls)

def hlrh_hlr(ls: List<&2, M.LeaderRec>, +h: M.Host, +u: Nat, w: S.T(hasLRh(ls, h, u))) -> S.T(hasLR(ls, u)):
  match ls:
    case Nil{}:
      w
    case M.LeaderRec{+g, +t, wl} <> +r:
      or_e(M.Host.eq(g, h) && Nat.is_eq(t, u), hasLRh(r, h, u), w, S.T(Nat.is_eq(t, u) || hasLR(r, u)),
        +y => or_l(Nat.is_eq(t, u), hasLR(r, u), and_r(M.Host.eq(g, h), Nat.is_eq(t, u), y)),
        +y => or_r(Nat.is_eq(t, u), hasLR(r, u), hlrh_hlr(r, h, u, y)))

def hlr_ne(ls: List<&2, M.LeaderRec>, +u: Nat, +t: Nat, w: S.T(hasLR(ls, u)), +h: S.T(noLRt(ls, t)))
  -> S.T(Bool.not(Nat.is_eq(u, t))):
  match ls:
    case Nil{}:
      Empty.absurd(S.T(Bool.not(Nat.is_eq(u, t))), w)
    case M.LeaderRec{g, +t0, wl} <> +r:
      or_e(Nat.is_eq(t0, u), hasLR(r, u), w, S.T(Bool.not(Nat.is_eq(u, t))),
        +y => not_i(Nat.is_eq(u, t), +z => not_e(Nat.is_eq(t0, t),
          and_l(Bool.not(Nat.is_eq(t0, t)), noLRt(r, t), h), eq_trans(t0, u, t, y, z))),
        +y => hlr_ne(r, u, t, y, and_r(Bool.not(Nat.is_eq(t0, t)), noLRt(r, t), h)))

def hlr_lead(+l: M.LeaderRec, ls: List<&2, M.LeaderRec>, +u: Nat, w: S.T(hasLR(ls, u))) -> S.T(hasLR(l <> ls, u)):
  match l:
    case M.LeaderRec{h, +t, wl}:
      or_r(Nat.is_eq(t, u), hasLR(ls, u), w)

def hlrh_lead(+l: M.LeaderRec, ls: List<&2, M.LeaderRec>, +h: M.Host, +u: Nat, w: S.T(hasLRh(ls, h, u)))
  -> S.T(hasLRh(l <> ls, h, u)):
  match l:
    case M.LeaderRec{+g, +t, wl}:
      or_r(M.Host.eq(g, h) && Nat.is_eq(t, u), hasLRh(ls, h, u), w)

def nolr_lead(+g: M.Host, +t: Nat, -wl: List<&2, M.Entry>, ls: List<&2, M.LeaderRec>, +h: M.Host, +u: Nat,
  hne: S.T(Bool.not(M.Host.eq(g, h))), w: S.T(noLR(ls, h, u))) -> S.T(noLR(M.LeaderRec{g, t, wl} <> ls, h, u)):
  and_i(Bool.not(M.Host.eq(g, h) && Nat.is_eq(t, u)), noLR(ls, h, u),
    not_i(M.Host.eq(g, h) && Nat.is_eq(t, u),
      +y => not_e(M.Host.eq(g, h), hne, and_l(M.Host.eq(g, h), Nat.is_eq(t, u), y))),
    w)

def ex1_add(tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, +z: List<&2, M.Entry>,
  +w: S.T(EX1(tb, ls)), h: S.T(hasLR(ls, M.head_epoch(z)))) -> S.T(EX1(M.tadd(tb, z), ls)):
  match tb:
    case Nil{}:
      and_i(hasLR(ls, M.head_epoch(z)), True{}, h, Unit{})
    case +x <> +r:
      and_i(hasLR(ls, M.head_epoch(x)), EX1(M.tadd(r, z), ls), and_l(hasLR(ls, M.head_epoch(x)), EX1(r, ls), w),
        ex1_add(r, ls, z, and_r(hasLR(ls, M.head_epoch(x)), EX1(r, ls), w), h))

def ex1_lead(tb: List<&2, List<&2, M.Entry>>, +l: M.LeaderRec, +ls: List<&2, M.LeaderRec>,
  +w: S.T(EX1(tb, ls))) -> S.T(EX1(tb, l <> ls)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(hasLR(l <> ls, M.head_epoch(x)), EX1(r, l <> ls),
        hlr_lead(l, ls, M.head_epoch(x), and_l(hasLR(ls, M.head_epoch(x)), EX1(r, ls), w)),
        ex1_lead(r, l, ls, and_r(hasLR(ls, M.head_epoch(x)), EX1(r, ls), w)))

# no win in term t: no record of term t
def ex1_noep(tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, +t: Nat, +w: S.T(EX1(tb, ls)),
  +h: S.T(noLRt(ls, t))) -> S.T(NOEP(tb, t)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(Bool.not(Nat.is_eq(M.head_epoch(x), t)), NOEP(r, t),
        hlr_ne(ls, M.head_epoch(x), t, and_l(hasLR(ls, M.head_epoch(x)), EX1(r, ls), w), h),
        ex1_noep(r, ls, t, and_r(hasLR(ls, M.head_epoch(x)), EX1(r, ls), w), h))

# a new record of a term no record has
def noep_nd(+z: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>, +w: S.T(NOEP(tb, M.head_epoch(z))))
  -> S.T(ND(z, tb)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      +c = Nat.is_eq(M.head_epoch(x), M.head_epoch(z))
      and_i(Bool.not(Nat.is_eq(M.len(x), M.len(z)) && c), ND(z, r),
        not_i(Nat.is_eq(M.len(x), M.len(z)) && c,
          +y => not_e(c, and_l(Bool.not(c), NOEP(r, M.head_epoch(z)), w), and_r(Nat.is_eq(M.len(x), M.len(z)), c, y))),
        noep_nd(z, r, and_r(Bool.not(c), NOEP(r, M.head_epoch(z)), w)))

def le_succ_no(n: Nat) -> S.T(Bool.not(Nat.is_le(1n+n, n))):
  match n:
    case 0n:
      Unit{}
    case 1n+p:
      le_succ_no(p)

# a new entry on top of l, when every record of its term lies below l's top
def cht_nd(tb: List<&2, List<&2, M.Entry>>, +e: M.Entry, +l: List<&2, M.Entry>,
  +w: S.T(CHt(tb, M.head_epoch(e <> l), l))) -> S.T(ND(e <> l, tb)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      +c = Nat.is_eq(M.head_epoch(x), M.head_epoch(e <> l))
      +hx = and_l(S.imp(c, suf(x, l)), CHt(r, M.head_epoch(e <> l), l), w)
      and_i(Bool.not(Nat.is_eq(M.len(x), 1n+M.len(l)) && c), ND(e <> l, r),
        not_i(Nat.is_eq(M.len(x), 1n+M.len(l)) && c,
          +y => not_e(Nat.is_le(1n+M.len(l), M.len(l)), le_succ_no(M.len(l)),
            tr(Nat, k => S.T(Nat.is_le(k, M.len(l))), M.len(x), 1n+M.len(l),
              eq_sound(M.len(x), 1n+M.len(l), and_l(Nat.is_eq(M.len(x), 1n+M.len(l)), c, y)),
              suf_len(x, l, imp_e(c, suf(x, l), hx, and_r(Nat.is_eq(M.len(x), 1n+M.len(l)), c, y)))))),
        cht_nd(r, e, l, and_r(S.imp(c, suf(x, l)), CHt(r, M.head_epoch(e <> l), l), w)))

# From laws 2 and 6
def hlrh_hg(ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +h: M.Host, +u: Nat, +hal: S.T(AL(ls, gs)),
  w: S.T(hasLRh(ls, h, u))) -> S.T(HG(gs, h, u)):
  match ls:
    case Nil{}:
      Empty.absurd(S.T(HG(gs, h, u)), w)
    case M.LeaderRec{+g, +t, wl} <> +r:
      or_e(M.Host.eq(g, h) && Nat.is_eq(t, u), hasLRh(r, h, u), w, S.T(HG(gs, h, u)),
        +y => tr(Nat, k => S.T(HG(gs, h, k)), t, u, eq_sound(t, u, and_r(M.Host.eq(g, h), Nat.is_eq(t, u), y)),
          tr(M.Host, k => S.T(HG(gs, k, t)), g, h, heq_sound(g, h, and_l(M.Host.eq(g, h), Nat.is_eq(t, u), y)),
            and_l(HG(gs, g, t), AL(r, gs), hal))),
        +y => hlrh_hg(r, gs, h, u, and_r(HG(gs, g, t), AL(r, gs), hal), y))

# two laptops that both won, won different terms
def dl_ne(+ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +x: M.Host, +tx: Nat, +self: M.Host, +t: Nat,
  +hal: S.T(AL(ls, gs)), +pw: S.T(PW(gs)), hx: S.T(hasLRh(ls, x, tx)), hs: S.T(hasLRh(ls, self, t)),
  hne: S.T(Bool.not(M.Host.eq(x, self)))) -> S.T(Bool.not(Nat.is_eq(tx, t))):
  not_i(Nat.is_eq(tx, t), +y => not_e(M.Host.eq(x, self), hne,
    leader_unique(gs, x, self, tx, t, pw, hlrh_hg(ls, gs, x, tx, hal, hx), hlrh_hg(ls, gs, self, t, hal, hs), y)))

# a laptop that wins term t, with no earlier win of its own in t: no win in t
def nolrt_of(ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +self: M.Host, +t: Nat, +hal: S.T(AL(ls, gs)),
  +hg: S.T(HG(gs, self, t)), +pw: S.T(PW(gs)), +hn: S.T(noLR(ls, self, t))) -> S.T(noLRt(ls, t)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+g, +t0, wl} <> +r:
      +hn1 = and_l(Bool.not(M.Host.eq(g, self) && Nat.is_eq(t0, t)), noLR(r, self, t), hn)
      and_i(Bool.not(Nat.is_eq(t0, t)), noLRt(r, t),
        not_i(Nat.is_eq(t0, t), +y => not_e(M.Host.eq(g, self) && Nat.is_eq(t0, t), hn1,
          and_i(M.Host.eq(g, self), Nat.is_eq(t0, t),
            leader_unique(gs, g, self, t0, t, pw, and_l(HG(gs, g, t0), AL(r, gs), hal), hg, y), y))),
        nolrt_of(r, gs, self, t, and_r(HG(gs, g, t0), AL(r, gs), hal), hg, pw,
          and_r(Bool.not(M.Host.eq(g, self) && Nat.is_eq(t0, t)), noLR(r, self, t), hn)))

# every vote a laptop gave is in a term up to its own
def vi_le(gs: List<&2, M.Grant>, +h: M.Host, +t: Nat, +v: M.Vote, +u: Nat, +c: M.Host,
  +hvi: S.T(VI(h, t, v, gs)), w: S.T(has_grant(gs, h, u, c))) -> S.T(Nat.is_le(u, t)):
  match gs:
    case Nil{}:
      Empty.absurd(S.T(Nat.is_le(u, t)), w)
    case M.Grant{+gv, +gt, +gc, vl, cl} <> +r:
      +h1 = and_l(S.imp(M.Host.eq(gv, h), gok(gt, gc, t, v)), VI(h, t, v, r), hvi)
      or_e(M.Host.eq(gv, h) && (Nat.is_eq(gt, u) && M.Host.eq(gc, c)), has_grant(r, h, u, c), w,
        S.T(Nat.is_le(u, t)),
        +y => tr(Nat, k => S.T(Nat.is_le(k, t)), gt, u,
          eq_sound(gt, u, and_l(Nat.is_eq(gt, u), M.Host.eq(gc, c),
            and_r(M.Host.eq(gv, h), Nat.is_eq(gt, u) && M.Host.eq(gc, c), y))),
          and_l(Nat.is_le(gt, t), S.imp(Nat.is_eq(gt, t), vote_is(v, gt, gc)),
            imp_e(M.Host.eq(gv, h), gok(gt, gc, t, v), h1,
              and_l(M.Host.eq(gv, h), Nat.is_eq(gt, u) && M.Host.eq(gc, c), y)))),
        +y => vi_le(r, h, t, v, u, c, and_r(S.imp(M.Host.eq(gv, h), gok(gt, gc, t, v)), VI(h, t, v, r), hvi), y))

# a candidate's new term: no win of its own in it yet
def nolr_camp(ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +self: M.Host, +t: Nat, +v: M.Vote,
  +hal: S.T(AL(ls, gs)), +hvi: S.T(VI(self, t, v, gs))) -> S.T(noLR(ls, self, 1n+t)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+g, +t0, wl} <> +r:
      +own = and_l(has_grant(gs, g, t0, g), has_grant(gs, M.other1(g), t0, g) || has_grant(gs, M.other2(g), t0, g),
               and_l(HG(gs, g, t0), AL(r, gs), hal))
      and_i(Bool.not(M.Host.eq(g, self) && Nat.is_eq(t0, 1n+t)), noLR(r, self, 1n+t),
        not_i(M.Host.eq(g, self) && Nat.is_eq(t0, 1n+t),
          +y => not_e(Nat.is_le(1n+t, t), le_succ_no(t),
            vi_le(gs, self, t, v, 1n+t, g, hvi,
              tr(Nat, k => S.T(has_grant(gs, self, k, g)), t0, 1n+t,
                eq_sound(t0, 1n+t, and_r(M.Host.eq(g, self), Nat.is_eq(t0, 1n+t), y)),
                tr(M.Host, k => S.T(has_grant(gs, k, t0, g)), g, self,
                  heq_sound(g, self, and_l(M.Host.eq(g, self), Nat.is_eq(t0, 1n+t), y)), own))))),
        nolr_camp(r, gs, self, t, v, and_r(HG(gs, g, t0), AL(r, gs), hal), hvi))

# From the invariant to log matching
def min_le_l(+a: Nat, +b: Nat) -> S.T(Nat.is_le(Nat.min(a, b), a)):
  match a b:
    case 0n b0:
      Unit{}
    case 1n+ap 0n:
      Unit{}
    case 1n+ap 1n+bp:
      min_le_l(ap, bp)

def min_le_r(+a: Nat, +b: Nat) -> S.T(Nat.is_le(Nat.min(a, b), b)):
  match a b:
    case 0n b0:
      le_zero(b0)
    case 1n+ap 0n:
      Unit{}
    case 1n+ap 1n+bp:
      min_le_r(ap, bp)

# not 1+n <= q gives q <= n
def nle_succ(n: Nat, +q: Nat, w: S.T(Bool.not(Nat.is_le(1n+n, q)))) -> S.T(Nat.is_le(q, n)):
  match n q:
    case n0 0n:
      le_zero(n0)
    case 0n 1n+qp:
      Empty.absurd(S.T(Nat.is_le(1n+qp, 0n)), not_e(Nat.is_le(0n, qp), w, le_zero(qp)))
    case 1n+np 1n+qp:
      nle_succ(np, qp, w)

def le_anti(a: Nat, b: Nat, ab: S.T(Nat.is_le(a, b)), ba: S.T(Nat.is_le(b, a))) -> S.T(Nat.is_eq(a, b)):
  match a b:
    case 0n 0n:
      Unit{}
    case 0n 1n+bp:
      Empty.absurd(S.T(Nat.is_eq(0n, 1n+bp)), ba)
    case 1n+ap 0n:
      Empty.absurd(S.T(Nat.is_eq(1n+ap, 0n)), ab)
    case 1n+ap 1n+bp:
      le_anti(ap, bp, ab, ba)

def le0_eq(q: Nat, h: S.T(Nat.is_le(q, 0n))) -> S.T(Nat.is_eq(0n, q)):
  match q:
    case 0n:
      Unit{}
    case 1n+p:
      Empty.absurd(S.T(Nat.is_eq(0n, 1n+p)), h)

def len_upto(l: List<&2, M.Entry>, +q: Nat, h: S.T(Nat.is_le(q, M.len(l))))
  -> S.T(Nat.is_eq(M.len(M.upto(l, q)), q)):
  match l:
    case Nil{}:
      le0_eq(q, h)
    case +x <> +r:
      pick_case(List<&2, M.Entry>, z => S.T(Nat.is_eq(M.len(z), q)), Nat.is_le(1n+M.len(r), q), x <> r, M.upto(r, q),
        +y => le_anti(1n+M.len(r), q, y, h),
        +y => len_upto(r, q, nle_succ(M.len(r), q, y)))

def tc_upto(+tb: List<&2, List<&2, M.Entry>>, l: List<&2, M.Entry>, +q: Nat, +w: S.T(TC(tb, l)))
  -> S.T(TC(tb, M.upto(l, q))):
  match l:
    case Nil{}:
      Unit{}
    case +x <> +r:
      pick_case(List<&2, M.Entry>, z => S.T(TC(tb, z)), Nat.is_le(1n+M.len(r), q), x <> r, M.upto(r, q),
        +y => w,
        +y => tc_upto(tb, r, q, and_r(leq(x <> r, tget(tb, eid(x))), TC(tb, r), w)))

# two records of one length with one term on top: the same list
def same_at(+tb: List<&2, List<&2, M.Entry>>, +a: List<&2, M.Entry>, +b: List<&2, M.Entry>, +i: Nat, +j: Nat,
  ha: S.T(leq(a, tget(tb, i))), hb: S.T(leq(b, tget(tb, j))), +hu: S.T(TU(tb)),
  hc: S.T(Nat.is_eq(M.len(a), M.len(b)) && Nat.is_eq(M.head_epoch(a), M.head_epoch(b))))
  -> S.T(S.same_log(a, b)):
  +ea = leq_sound(a, tget(tb, i), ha)
  +eb = leq_sound(b, tget(tb, j), hb)
  +ag = tr(List<&2, M.Entry>, z => S.T(agree(a, z)), tget(tb, j), b, sym(List<&2, M.Entry>, b, tget(tb, j), eb),
          tr(List<&2, M.Entry>, z => S.T(agree(z, tget(tb, j))), tget(tb, i), a, sym(List<&2, M.Entry>, a, tget(tb, i), ea),
            uq_get(tb, i, j, hu)))
  tr(List<&2, M.Entry>, z => S.T(S.same_log(a, z)), a, b,
    leq_sound(a, b, imp_e(Nat.is_eq(M.len(a), M.len(b)) && Nat.is_eq(M.head_epoch(a), M.head_epoch(b)), leq(a, b), ag, hc)),
    same_log_refl(a))

def lm_tc(+tb: List<&2, List<&2, M.Entry>>, xs: List<&2, M.Entry>, ys: List<&2, M.Entry>,
  +hx: S.T(TC(tb, xs)), +hy: S.T(TC(tb, ys)), +hl: S.T(Nat.is_eq(M.len(xs), M.len(ys))), +hu: S.T(TU(tb)))
  -> S.T(S.lm_eq(xs, ys)):
  match xs ys:
    case Nil{} Nil{}:
      Unit{}
    case Nil{} y <> r2:
      Unit{}
    case x <> r1 Nil{}:
      Unit{}
    case M.Entry{+e1, +i1, +k1} <> +r1 M.Entry{+e2, +i2, +k2} <> +r2:
      +a = {M.Entry{e1, i1, k1} <> r1 : List<&2, M.Entry>}
      +b = {M.Entry{e2, i2, k2} <> r2 : List<&2, M.Entry>}
      bool_case(Nat.is_eq(e1, e2), c => S.T(Bool.pick(Bool, c, S.same_log(a, b), S.lm_eq(r1, r2))),
        +he => same_at(tb, a, b, i1, i2,
          and_l(leq(a, tget(tb, i1)), TC(tb, r1), hx), and_l(leq(b, tget(tb, i2)), TC(tb, r2), hy), hu,
          and_i(Nat.is_eq(M.len(r1), M.len(r2)), Nat.is_eq(e1, e2), hl, he)),
        +hn => lm_tc(tb, r1, r2, and_r(leq(a, tget(tb, i1)), TC(tb, r1), hx),
          and_r(leq(b, tget(tb, i2)), TC(tb, r2), hy), hl, hu))

def l7_logs(+tb: List<&2, List<&2, M.Entry>>, +l1: List<&2, M.Entry>, +l2: List<&2, M.Entry>,
  +h1: S.T(TC(tb, l1)), +h2: S.T(TC(tb, l2)), +hu: S.T(TU(tb))) -> S.T(S.logs_match(l1, l2)):
  +m = Nat.min(M.len(l1), M.len(l2))
  lm_tc(tb, M.upto(l1, m), M.upto(l2, m), tc_upto(tb, l1, m, h1), tc_upto(tb, l2, m, h2),
    eq_trans(M.len(M.upto(l1, m)), m, M.len(M.upto(l2, m)), len_upto(l1, m, min_le_l(M.len(l1), M.len(l2))),
      eq_sym(M.len(M.upto(l2, m)), m, len_upto(l2, m, min_le_r(M.len(l1), M.len(l2))))), hu)

# The law 7 invariant
# -------------------

def gtb(gh: M.Ghost) -> List<&2, List<&2, M.Entry>>:
  M.Ghost{gs, ls, cs, tb} = gh
  tb

# a leader in term t with log l and pending write p: l with p on top is a
# chain of records, every record of term t lies below that top, and its win
# is in the history
def LI(+h: M.Host, +t: Nat, +l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, +tb: List<&2, List<&2, M.Entry>>,
  +ls: List<&2, M.LeaderRec>) -> Bool:
  TC(tb, M.ext(p, l)) && (CHt(tb, t, M.ext(p, l)) && hasLRh(ls, h, t))

# one laptop: its log is a chain of records; a leader has LI, a candidate
# has no win of its own in its term
def NI(+h: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>) -> Bool:
  M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, pa, pb, pc}} = nd
  TC(tb, l) && (S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)))

# an append request that is not a resync: its entries on top of its base are
# a chain of records, and the base has the seq and id the request names
def mok(+tb: List<&2, List<&2, M.Entry>>, m: M.Msg) -> Bool:
  match m:
    case M.VoteReq{from, to, pre, t, clog}:
      True{}
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      True{}
    case M.AppReq{from, to, t, +prev, pid, +es, resync, +base}:
      S.imp(Bool.not(resync), TC(tb, M.app(es, base)) && (Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid)))
    case M.AppRep{from, to, asked, t, ok, r, hseq, hid}:
      True{}

def MN(ms: List<&2, M.Msg>, +tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match ms:
    case Nil{}:
      True{}
    case +m <> r:
      mok(tb, m) && MN(r, tb)

def TB(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>) -> Bool:
  TU(tb) && EX1(tb, ls)

def FB(+self: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  x1: M.Node, x2: M.Node, rest: List<&2, M.Msg>) -> Bool:
  TB(tb, ls) && (NI(self, nd, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))))

# the invariant while laptop self handles an event, and once it is done
def FN(+self: M.Host, nd: M.Node, +gh: M.Ghost, x1: M.Node, x2: M.Node, rest: List<&2, M.Msg>) -> Data:
  S.T(FB(self, nd, gtb(gh), gls(gh), x1, x2, rest))

def FOut(+self: M.Host, o: M.Out, x1: M.Node, x2: M.Node, rest: List<&2, M.Msg>) -> Data:
  M.Out{nd, msgs, +gh} = o
  S.T(MN(msgs, gtb(gh)) && FB(self, nd, gtb(gh), gls(gh), x1, x2, rest))

# Pieces of FB
def fb_ni(+self: M.Host, +nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, w: S.T(FB(self, nd, tb, ls, x1, x2, rest)))
  -> S.T(NI(self, nd, tb, ls)):
  and_l(NI(self, nd, tb, ls), NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb)),
    and_r(TB(tb, ls), NI(self, nd, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), w))

def fb_set(+self: M.Host, +nd: M.Node, +nd2: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: S.T(FB(self, nd, tb, ls, x1, x2, rest)),
  h: S.T(NI(self, nd2, tb, ls))) -> S.T(FB(self, nd2, tb, ls, x1, x2, rest)):
  and_i(TB(tb, ls), NI(self, nd2, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), and_l(TB(tb, ls), NI(self, nd, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), w),
    and_i(NI(self, nd2, tb, ls), (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), h, and_r(NI(self, nd, tb, ls), (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), and_r(TB(tb, ls), NI(self, nd, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), w))))

# a change to self's node that keeps NI keeps FN
def fn_node(+self: M.Host, +nd: M.Node, +nd2: M.Node, +gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest), f: S.T(NI(self, nd, gtb(gh), gls(gh))) -> S.T(NI(self, nd2, gtb(gh), gls(gh))))
  -> FN(self, nd2, gh, x1, x2, rest):
  fb_set(self, nd, nd2, gtb(gh), gls(gh), x1, x2, rest, w, f(fb_ni(self, nd, gtb(gh), gls(gh), x1, x2, rest, w)))

# NI for a follower needs only the log
def ni_fol(-h: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, -ls: List<&2, M.LeaderRec>, -ld: Maybe<&2, M.Host>,
  w: S.T(NI(h, nd, tb, ls))) -> S.T(NI(h, M.to_follower(nd, ld), tb, ls)):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld0, f, c, +p, e, pa, pb, pc}}:
      and_i(TC(tb, l), True{},
        and_l(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w),
        Unit{})

def ni_bf(-h: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, -ls: List<&2, M.LeaderRec>, -t2: Nat,
  -ld: Maybe<&2, M.Host>, ok: Bool, w: S.T(NI(h, nd, tb, ls))) -> S.T(NI(h, M.become_follower(nd, t2, ld, ok), tb, ls)):
  match nd ok:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld0, f, c, +p, e, pa, pb, pc}} True{}:
      and_i(TC(tb, l), True{},
        and_l(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w),
        Unit{})
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld0, f, c, +p, e, pa, pb, pc}} False{}:
      and_i(TC(tb, l), True{},
        and_l(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w),
        Unit{})

def ni_crash(-h: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, -ls: List<&2, M.LeaderRec>,
  w: S.T(NI(h, nd, tb, ls))) -> S.T(NI(h, M.Node{M.disk_of(nd), M.fresh_mem()}, tb, ls)):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld0, f, c, +p, e, pa, pb, pc}}:
      and_i(TC(tb, l), True{},
        and_l(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w),
        Unit{})

def ni_tc(-h: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, -ls: List<&2, M.LeaderRec>,
  w: S.T(NI(h, nd, tb, ls))) -> S.T(TC(tb, M.log_of(nd))):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld0, f, c, +p, e, pa, pb, pc}}:
      and_l(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w)

# Lists: upto, above, entry_at
# ----------------------------

def t_eq(+b: Bool, w: S.T(b)) -> {True{} == b : Bool}:
  match b:
    case True{}:
      {==}
    case False{}:
      Empty.absurd({True{} == False{} : Bool}, w)

def f_eq(+b: Bool, w: S.T(Bool.not(b))) -> {False{} == b : Bool}:
  match b:
    case True{}:
      Empty.absurd({False{} == True{} : Bool}, w)
    case False{}:
      {==}

def upto_all(l: List<&2, M.Entry>, +q: Nat, h: S.T(Nat.is_le(M.len(l), q))) -> {M.upto(l, q) == l : List<&2, M.Entry>}:
  match l:
    case Nil{}:
      {==}
    case +x <> +r:
      tr(Bool, z => {Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, q)) == x <> r : List<&2, M.Entry>},
        True{}, Nat.is_le(1n+M.len(r), q), t_eq(Nat.is_le(1n+M.len(r), q), h), {==})

def upto_zero(l: List<&2, M.Entry>) -> {M.upto(l, 0n) == [] : List<&2, M.Entry>}:
  match l:
    case Nil{}:
      {==}
    case x <> r:
      upto_zero(r)

def le_up(+a: Nat, +b: Nat, w: S.T(Nat.is_le(a, b))) -> S.T(Nat.is_le(a, 1n+b)):
  le_trans(a, b, 1n+b, w, le_succ(b))

def eid_head(x: M.Entry, -r: List<&2, M.Entry>) -> {M.m_id(Some{x}) == M.head_id(x <> r) : Maybe<&2, Nat>}:
  match x:
    case M.Entry{e, i, k}:
      {==}

# q <= n+1 and q is not n+1 gives q <= n
def le_ne_le(+q: Nat, n: Nat, h: S.T(Nat.is_le(q, 1n+n)), y: S.T(Bool.not(Nat.is_eq(1n+n, q)))) -> S.T(Nat.is_le(q, n)):
  match q n:
    case 0n n0:
      le_zero(n0)
    case 1n+qp 0n:
      Empty.absurd(S.T(Nat.is_le(1n+qp, 0n)), not_e(Nat.is_eq(0n, qp), y, le0_eq(qp, h)))
    case 1n+qp 1n+np:
      le_ne_le(qp, np, h, y)

# the entry at q, for q in the log, heads the log up to q
def eid_upto(l: List<&2, M.Entry>, +q: Nat, +h: S.T(Nat.is_le(q, M.len(l))))
  -> {M.entry_id(l, q) == M.head_id(M.upto(l, q)) : Maybe<&2, Nat>}:
  match l:
    case Nil{}:
      {==}
    case +x <> +r:
      bool_case(Nat.is_eq(1n+M.len(r), q),
        z => {M.m_id(Bool.pick(Maybe<&2, M.Entry>, z, Some{x}, M.entry_at(r, q)))
               == M.head_id(M.upto(x <> r, q)) : Maybe<&2, Nat>},
        +y => tr(Bool, z => {M.m_id(Some{x}) == M.head_id(Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, q))) : Maybe<&2, Nat>},
          True{}, Nat.is_le(1n+M.len(r), q), t_eq(Nat.is_le(1n+M.len(r), q), eq_le(1n+M.len(r), q, y)),
          eid_head(x, r)),
        +y => tr(Bool, z => {M.entry_id(r, q) == M.head_id(Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, q))) : Maybe<&2, Nat>},
          False{}, Nat.is_le(1n+M.len(r), q),
          f_eq(Nat.is_le(1n+M.len(r), q), not_i(Nat.is_le(1n+M.len(r), q),
            +a => not_e(Nat.is_eq(1n+M.len(r), q), y, le_anti(1n+M.len(r), q, a, h)))),
          eid_upto(r, q, le_ne_le(q, M.len(r), h, y))))

def gt_nle(+a: Nat, +b: Nat, w: S.T(Nat.is_gt(a, b))) -> S.T(Bool.not(Nat.is_le(a, b))):
  match a b:
    case 0n 0n:
      Empty.absurd(S.T(Bool.not(Nat.is_le(0n, 0n))), w)
    case 0n 1n+bp:
      Empty.absurd(S.T(Bool.not(Nat.is_le(0n, 1n+bp))), w)
    case 1n+ap 0n:
      Unit{}
    case 1n+ap 1n+bp:
      gt_nle(ap, bp, w)

# not a <= b gives b <= a
def nle_le(+a: Nat, +b: Nat, w: S.T(Bool.not(Nat.is_le(a, b)))) -> S.T(Nat.is_le(b, a)):
  match a b:
    case 0n 0n:
      Empty.absurd(S.T(Nat.is_le(0n, 0n)), w)
    case 0n 1n+bp:
      Empty.absurd(S.T(Nat.is_le(1n+bp, 0n)), w)
    case 1n+ap 0n:
      Unit{}
    case 1n+ap 1n+bp:
      nle_le(ap, bp, w)

# q <= n gives not n+1 <= q
def le_nle_succ(+q: Nat, +n: Nat, w: S.T(Nat.is_le(q, n))) -> S.T(Bool.not(Nat.is_le(1n+n, q))):
  not_i(Nat.is_le(1n+n, q), +y => not_e(Nat.is_le(1n+n, n), le_succ_no(n), le_trans(1n+n, q, n, y, w)))

# the entries above p on top of the log up to p: the whole log
def app_split(l: List<&2, M.Entry>, +p: Nat) -> {M.app(M.above(l, p), M.upto(l, p)) == l : List<&2, M.Entry>}:
  match l:
    case Nil{}:
      {==}
    case +x <> +r:
      bool_case(Nat.is_gt(1n+M.len(r), p),
        z => {M.app(Bool.pick(List<&2, M.Entry>, z, x <> M.above(r, p), []), M.upto(x <> r, p)) == x <> r : List<&2, M.Entry>},
        +y => tr(Bool, z => {x <> M.app(M.above(r, p), Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, p))) == x <> r : List<&2, M.Entry>},
          False{}, Nat.is_le(1n+M.len(r), p), f_eq(Nat.is_le(1n+M.len(r), p), gt_nle(1n+M.len(r), p, y)),
          tr(List<&2, M.Entry>, z => {x <> M.app(M.above(r, p), M.upto(r, p)) == x <> z : List<&2, M.Entry>},
            M.app(M.above(r, p), M.upto(r, p)), r, app_split(r, p), {==})),
        +y => tr(Bool, z => {Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, p)) == x <> r : List<&2, M.Entry>},
          True{}, Nat.is_le(1n+M.len(r), p), t_eq(Nat.is_le(1n+M.len(r), p), ngt_le(1n+M.len(r), p, y)), {==}))

def upto_upto(l: List<&2, M.Entry>, +a: Nat, +b: Nat, +h: S.T(Nat.is_le(b, a)))
  -> {M.upto(M.upto(l, a), b) == M.upto(l, b) : List<&2, M.Entry>}:
  match l:
    case Nil{}:
      {==}
    case +x <> +r:
      bool_case(Nat.is_le(1n+M.len(r), a),
        z => {M.upto(Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, a)), b) == M.upto(x <> r, b) : List<&2, M.Entry>},
        +y => {==},
        +y => tr(Bool, z => {M.upto(M.upto(r, a), b) == Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, b)) : List<&2, M.Entry>},
          False{}, Nat.is_le(1n+M.len(r), b),
          f_eq(Nat.is_le(1n+M.len(r), b), not_i(Nat.is_le(1n+M.len(r), b),
            +c => not_e(Nat.is_le(1n+M.len(r), a), y, le_trans(1n+M.len(r), b, a, c, h)))),
          upto_upto(r, a, b, h)))

def upto_ext(p: Maybe<&2, M.Entry>, +l: List<&2, M.Entry>, +q: Nat, h: S.T(Nat.is_le(q, M.len(l))))
  -> {M.upto(M.ext(p, l), q) == M.upto(l, q) : List<&2, M.Entry>}:
  match p:
    case None{}:
      {==}
    case Some{+e}:
      tr(Bool, z => {Bool.pick(List<&2, M.Entry>, z, e <> l, M.upto(l, q)) == M.upto(l, q) : List<&2, M.Entry>},
        False{}, Nat.is_le(1n+M.len(l), q), f_eq(Nat.is_le(1n+M.len(l), q), le_nle_succ(q, M.len(l), h)), {==})

def len_app(a: List<&2, M.Entry>, +b: List<&2, M.Entry>) -> S.T(Nat.is_eq(M.len(M.app(a, b)), Nat.add(M.len(a), M.len(b)))):
  match a:
    case Nil{}:
      eq_refl(M.len(b))
    case x <> r:
      len_app(r, b)

def add_zero(a: Nat) -> {Nat.add(a, 0n) == a : Nat}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      %add_zero(p) : {1n+Nat.add(p, 0n) == 1n+_ : Nat}
      {==}

def add_succ(a: Nat, -b: Nat) -> {Nat.add(a, 1n+b) == 1n+Nat.add(a, b) : Nat}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      %add_succ(p, b) : {1n+Nat.add(p, 1n+b) == 1n+_ : Nat}
      {==}

def add_comm(+a: Nat, b: Nat) -> {Nat.add(a, b) == Nat.add(b, a) : Nat}:
  match b:
    case 0n:
      add_zero(a)
    case 1n+p:
      %add_comm(a, p) : {Nat.add(a, 1n+p) == 1n+_ : Nat}
      add_succ(a, p)

# the log up to q, as long as the log: the whole log
def upto_full(+l: List<&2, M.Entry>, +q: Nat, +h: S.T(Nat.is_eq(M.len(M.upto(l, q)), M.len(l))))
  -> {M.upto(l, q) == l : List<&2, M.Entry>}:
  bool_case(Nat.is_le(M.len(l), q), z => {M.upto(l, q) == l : List<&2, M.Entry>},
    +y => upto_all(l, q, y),
    +y => Empty.absurd({M.upto(l, q) == l : List<&2, M.Entry>},
      not_e(Nat.is_le(M.len(l), q), y,
        eq_le(M.len(l), q, eq_trans(M.len(l), M.len(M.upto(l, q)), q, eq_sym(M.len(M.upto(l, q)), M.len(l), h),
          len_upto(l, q, nle_le(M.len(l), q, y)))))))

# an entry at q means q is in the log
def eid_some_le(l: List<&2, M.Entry>, +q: Nat, h: S.T(Bool.not(M.is_none_nat(M.entry_id(l, q)))))
  -> S.T(Nat.is_le(q, M.len(l))):
  match l:
    case Nil{}:
      Empty.absurd(S.T(Nat.is_le(q, 0n)), h)
    case +x <> +r:
      bool_case(Nat.is_eq(1n+M.len(r), q),
        z => (S.T(Bool.not(M.is_none_nat(M.m_id(Bool.pick(Maybe<&2, M.Entry>, z, Some{x}, M.entry_at(r, q))))))
               -> S.T(Nat.is_le(q, 1n+M.len(r)))),
        +y => +c => eq_le(q, 1n+M.len(r), eq_sym(1n+M.len(r), q, y)),
        +y => +c => le_up(q, M.len(r), eid_some_le(r, q, c)))(h)

def opt_refl(m: Maybe<&2, Nat>) -> S.T(M.opt_eq(m, m)):
  match m:
    case None{}:
      Unit{}
    case Some{x}:
      eq_refl(x)

# not (a or b) gives not b
def nor_r(+a: Bool, +b: Bool, w: S.T(Bool.not(a || b))) -> S.T(Bool.not(b)):
  match a:
    case True{}:
      Empty.absurd(S.T(Bool.not(b)), w)
    case False{}:
      w

def nor_l(+a: Bool, -b: Bool, w: S.T(Bool.not(a || b))) -> S.T(Bool.not(a)):
  match a:
    case True{}:
      w
    case False{}:
      Unit{}

# The leader's append request (mk_append), with its parts named
# -------------------------------------------------------------

def mk_pid(+l: List<&2, M.Entry>, p: Maybe<&2, M.Entry>, +prev: Nat, ahead: Bool) -> Maybe<&2, Nat>:
  Bool.pick(Maybe<&2, Nat>, Nat.is_eq(prev, 0n), None{}, Bool.pick(Maybe<&2, Nat>, ahead, M.m_id(p), M.entry_id(l, prev)))

def mk_rs(rs: Bool, +prev: Nat, pid: Maybe<&2, Nat>) -> Bool:
  rs || (Nat.is_gt(prev, 0n) && M.is_none_nat(pid))

def mk_es1(+l: List<&2, M.Entry>, +prev: Nat, +k: Nat, b1: Bool, ahead: Bool) -> List<&2, M.Entry>:
  Bool.pick(List<&2, M.Entry>, b1 || ahead, [], M.above(M.upto(l, Nat.add(prev, k)), prev))

def mk_c3(+l: List<&2, M.Entry>, p: Maybe<&2, M.Entry>, +prev: Nat, es1: List<&2, M.Entry>, resync: Bool) -> Bool:
  (Bool.not(resync) && Bool.not(M.is_none_entry(p))) && Nat.is_eq(Nat.add(prev, M.len(es1)), M.len(l))

def mk_es(+l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, +prev: Nat, +es1: List<&2, M.Entry>, +resync: Bool)
  -> List<&2, M.Entry>:
  Bool.pick(List<&2, M.Entry>, mk_c3(l, p, prev, es1, resync), M.ext(p, es1), es1)

# without a resync, the request starts at a seq in the log (or right above it)
def mka_le(+l: List<&2, M.Entry>, p: Maybe<&2, M.Entry>, +prev: Nat, +rs: Bool,
  nr: S.T(Bool.not(mk_rs(rs, prev, mk_pid(l, p, prev, False{}))))) -> S.T(Nat.is_le(prev, M.len(l))):
  match prev:
    case 0n:
      le_zero(M.len(l))
    case 1n+q:
      eid_some_le(l, 1n+q, nor_r(rs, M.is_none_nat(M.entry_id(l, 1n+q)), nr))

def mka_bcf(+l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, +q: Nat, +rs: Bool,
  nr: S.T(Bool.not(mk_rs(rs, 1n+q, mk_pid(l, p, 1n+q, False{})))))
  -> S.T(Nat.is_eq(M.len(M.upto(M.ext(p, l), 1n+q)), 1n+q)
       && M.opt_eq(M.head_id(M.upto(M.ext(p, l), 1n+q)), mk_pid(l, p, 1n+q, False{}))):
  +h = eid_some_le(l, 1n+q, nor_r(rs, M.is_none_nat(M.entry_id(l, 1n+q)), nr))
  tr(List<&2, M.Entry>, z => S.T(Nat.is_eq(M.len(z), 1n+q) && M.opt_eq(M.head_id(z), M.entry_id(l, 1n+q))),
    M.upto(l, 1n+q), M.upto(M.ext(p, l), 1n+q),
    sym(List<&2, M.Entry>, M.upto(M.ext(p, l), 1n+q), M.upto(l, 1n+q), upto_ext(p, l, 1n+q, h)),
    and_i(Nat.is_eq(M.len(M.upto(l, 1n+q)), 1n+q), M.opt_eq(M.head_id(M.upto(l, 1n+q)), M.entry_id(l, 1n+q)),
      len_upto(l, 1n+q, h),
      tr(Maybe<&2, Nat>, z => S.T(M.opt_eq(z, M.entry_id(l, 1n+q))), M.entry_id(l, 1n+q), M.head_id(M.upto(l, 1n+q)),
        eid_upto(l, 1n+q, h), opt_refl(M.entry_id(l, 1n+q)))))

def mka_bc1(+l: List<&2, M.Entry>, p: Maybe<&2, M.Entry>, +q: Nat, +rs: Bool, ahead: Bool,
  +la: S.T(S.imp(ahead, Bool.not(M.is_none_entry(p)) && Nat.is_eq(1n+M.len(l), 1n+q))),
  nr: S.T(Bool.not(mk_rs(rs, 1n+q, mk_pid(l, p, 1n+q, ahead)))))
  -> S.T(Nat.is_eq(M.len(M.upto(M.ext(p, l), 1n+q)), 1n+q)
       && M.opt_eq(M.head_id(M.upto(M.ext(p, l), 1n+q)), mk_pid(l, p, 1n+q, ahead))):
  match p ahead:
    case None{} True{}:
      Empty.absurd(S.T(Nat.is_eq(M.len(M.upto(l, 1n+q)), 1n+q)
        && M.opt_eq(M.head_id(M.upto(l, 1n+q)), mk_pid(l, None{}, 1n+q, True{}))), la)
    case None{} False{}:
      mka_bcf(l, None{}, q, rs, nr)
    case Some{M.Entry{+xe, +xi, +xk}} True{}:
      +x = {M.Entry{xe, xi, xk} : M.Entry}
      tr(Bool, z => S.T(Nat.is_eq(M.len(Bool.pick(List<&2, M.Entry>, z, x <> l, M.upto(l, 1n+q))), 1n+q)
          && M.opt_eq(M.head_id(Bool.pick(List<&2, M.Entry>, z, x <> l, M.upto(l, 1n+q))), Some{xi})),
        True{}, Nat.is_le(1n+M.len(l), 1n+q), t_eq(Nat.is_le(1n+M.len(l), 1n+q), eq_le(1n+M.len(l), 1n+q, la)),
        and_i(Nat.is_eq(1n+M.len(l), 1n+q), M.opt_eq(Some{xi}, Some{xi}), la, eq_refl(xi)))
    case Some{+x} False{}:
      mka_bcf(l, Some{x}, q, rs, nr)

# the base has the seq and the id the request names
def mka_bc(+l: List<&2, M.Entry>, p: Maybe<&2, M.Entry>, prev: Nat, +rs: Bool, ahead: Bool,
  la: S.T(S.imp(ahead, Bool.not(M.is_none_entry(p)) && Nat.is_eq(1n+M.len(l), prev))),
  nr: S.T(Bool.not(mk_rs(rs, prev, mk_pid(l, p, prev, ahead)))))
  -> S.T(Nat.is_eq(M.len(M.upto(M.ext(p, l), prev)), prev) && M.opt_eq(M.head_id(M.upto(M.ext(p, l), prev)), mk_pid(l, p, prev, ahead))):
  match prev:
    case 0n:
      tr(List<&2, M.Entry>, z => S.T(Nat.is_eq(M.len(z), 0n) && M.opt_eq(M.head_id(z), None{})),
        [], M.upto(M.ext(p, l), 0n), sym(List<&2, M.Entry>, M.upto(M.ext(p, l), 0n), [], upto_zero(M.ext(p, l))), Unit{})
    case 1n+q:
      mka_bc1(l, p, q, rs, ahead, la, nr)

def trans(-A: Type, -a: A, -b: A, -c: A, e1: {a == b : A}, e2: {b == c : A}) -> {a == c : A}:
  %e2 : {a == _ : A}
  e1

def le_add(a: Nat, +b: Nat) -> S.T(Nat.is_le(a, Nat.add(a, b))):
  match a:
    case 0n:
      le_zero(b)
    case 1n+p:
      le_add(p, b)

# the request's entries on top of its base, when they are not just the base,
# are the leader's log from seq prev up
def mka_split(+l: List<&2, M.Entry>, +b: List<&2, M.Entry>, +prev: Nat, +k: Nat, +hle: S.T(Nat.is_le(prev, M.len(l))),
  eb: {b == M.upto(l, prev) : List<&2, M.Entry>})
  -> {M.app(M.above(M.upto(l, Nat.add(prev, k)), prev), b) == M.upto(l, Nat.add(prev, k)) : List<&2, M.Entry>}:
  +u = M.upto(l, Nat.add(prev, k))
  +a = M.above(u, prev)
  trans(List<&2, M.Entry>, M.app(a, b), M.app(a, M.upto(u, prev)), u,
    tr(List<&2, M.Entry>, z => {M.app(a, b) == M.app(a, z) : List<&2, M.Entry>}, b, M.upto(u, prev),
      trans(List<&2, M.Entry>, b, M.upto(l, prev), M.upto(u, prev), eb,
        sym(List<&2, M.Entry>, M.upto(u, prev), M.upto(l, prev), upto_upto(l, Nat.add(prev, k), prev, le_add(prev, k)))),
      {==}),
    app_split(u, prev))

def mka_a1(+tb: List<&2, List<&2, M.Entry>>, +l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, +prev: Nat, +k: Nat,
  b1: Bool, +rs: Bool, ahead: Bool, +hw: S.T(TC(tb, M.ext(p, l))),
  nr: S.T(Bool.not(mk_rs(rs, prev, mk_pid(l, p, prev, ahead)))))
  -> S.T(TC(tb, M.app(mk_es1(l, prev, k, b1, ahead), M.upto(M.ext(p, l), prev)))):
  match b1 ahead:
    case True{} a0:
      tc_upto(tb, M.ext(p, l), prev, hw)
    case False{} True{}:
      tc_upto(tb, M.ext(p, l), prev, hw)
    case False{} False{}:
      +hle = mka_le(l, p, prev, rs, nr)
      tr(List<&2, M.Entry>, z => S.T(TC(tb, z)), M.upto(l, Nat.add(prev, k)),
        M.app(M.above(M.upto(l, Nat.add(prev, k)), prev), M.upto(M.ext(p, l), prev)),
        sym(List<&2, M.Entry>, M.app(M.above(M.upto(l, Nat.add(prev, k)), prev), M.upto(M.ext(p, l), prev)),
          M.upto(l, Nat.add(prev, k)),
          mka_split(l, M.upto(M.ext(p, l), prev), prev, k, hle, upto_ext(p, l, prev, hle))),
        tc_upto(tb, l, Nat.add(prev, k), tc_ext(tb, p, l, hw)))

# a request that carries the leader's pending write: below the write, the
# request is the leader's whole log
def mka_eq0(+l: List<&2, M.Entry>, +x: M.Entry, +prev: Nat, hc: S.T(Nat.is_eq(Nat.add(prev, 0n), M.len(l))))
  -> {M.upto(x <> l, prev) == l : List<&2, M.Entry>}:
  +hp = tr(Nat, z => S.T(Nat.is_eq(z, M.len(l))), Nat.add(prev, 0n), prev, add_zero(prev), hc)
  trans(List<&2, M.Entry>, M.upto(x <> l, prev), M.upto(l, prev), l,
    upto_ext(Some{x}, l, prev, eq_le(prev, M.len(l), hp)),
    upto_all(l, prev, eq_le(M.len(l), prev, eq_sym(prev, M.len(l), hp))))

def mka_eq(+l: List<&2, M.Entry>, +x: M.Entry, +prev: Nat, +k: Nat, b1: Bool, ahead: Bool, +rs: Bool,
  nr: S.T(Bool.not(mk_rs(rs, prev, mk_pid(l, Some{x}, prev, ahead)))),
  hc: S.T(Nat.is_eq(Nat.add(prev, M.len(mk_es1(l, prev, k, b1, ahead))), M.len(l))))
  -> {M.app(mk_es1(l, prev, k, b1, ahead), M.upto(x <> l, prev)) == l : List<&2, M.Entry>}:
  match b1 ahead:
    case True{} a0:
      mka_eq0(l, x, prev, hc)
    case False{} True{}:
      mka_eq0(l, x, prev, hc)
    case False{} False{}:
      +hle = mka_le(l, Some{x}, prev, rs, nr)
      +u = M.upto(l, Nat.add(prev, k))
      +a = M.above(u, prev)
      +b = M.upto(x <> l, prev)
      +eb = upto_ext(Some{x}, l, prev, hle)
      +ea = mka_split(l, b, prev, k, hle, eb)
      +lb = tr(List<&2, M.Entry>, z => S.T(Nat.is_eq(M.len(z), prev)), M.upto(l, prev), b,
              sym(List<&2, M.Entry>, b, M.upto(l, prev), eb), len_upto(l, prev, hle))
      +l1 = tr(List<&2, M.Entry>, z => S.T(Nat.is_eq(M.len(z), Nat.add(M.len(a), M.len(b)))), M.app(a, b), u, ea,
              len_app(a, b))
      +l2 = tr(Nat, z => S.T(Nat.is_eq(M.len(u), Nat.add(M.len(a), z))), M.len(b), prev, eq_sound(M.len(b), prev, lb), l1)
      +l3 = tr(Nat, z => S.T(Nat.is_eq(M.len(u), z)), Nat.add(M.len(a), prev), Nat.add(prev, M.len(a)),
              add_comm(M.len(a), prev), l2)
      trans(List<&2, M.Entry>, M.app(a, b), u, l, ea,
        upto_full(l, Nat.add(prev, k), eq_trans(M.len(u), Nat.add(prev, M.len(a)), M.len(l), l3, hc)))

def mka_a3(+tb: List<&2, List<&2, M.Entry>>, +l: List<&2, M.Entry>, p: Maybe<&2, M.Entry>, +prev: Nat, +k: Nat,
  +b1: Bool, +ahead: Bool, +rs: Bool, +hw: S.T(TC(tb, M.ext(p, l))),
  +y: S.T(mk_c3(l, p, prev, mk_es1(l, prev, k, b1, ahead), mk_rs(rs, prev, mk_pid(l, p, prev, ahead)))))
  -> S.T(TC(tb, M.app(M.ext(p, mk_es1(l, prev, k, b1, ahead)), M.upto(M.ext(p, l), prev)))):
  match p:
    case None{}:
      +rsb = mk_rs(rs, prev, mk_pid(l, None{}, prev, ahead))
      +hc = Nat.is_eq(Nat.add(prev, M.len(mk_es1(l, prev, k, b1, ahead))), M.len(l))
      Empty.absurd(S.T(TC(tb, M.app(mk_es1(l, prev, k, b1, ahead), M.upto(l, prev)))),
        and_r(Bool.not(rsb), False{}, and_l(Bool.not(rsb) && False{}, hc, y)))
    case Some{+x}:
      +es1 = mk_es1(l, prev, k, b1, ahead)
      +rsb = mk_rs(rs, prev, mk_pid(l, Some{x}, prev, ahead))
      +hc = Nat.is_eq(Nat.add(prev, M.len(es1)), M.len(l))
      +nr = and_l(Bool.not(rsb), True{}, and_l(Bool.not(rsb) && True{}, hc, y))
      tr(List<&2, M.Entry>, z => S.T(TC(tb, x <> z)), l, M.app(es1, M.upto(x <> l, prev)),
        sym(List<&2, M.Entry>, M.app(es1, M.upto(x <> l, prev)), l,
          mka_eq(l, x, prev, k, b1, ahead, rs, nr, and_r(Bool.not(rsb) && True{}, hc, y))),
        hw)

def mka_a(+tb: List<&2, List<&2, M.Entry>>, +l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, +prev: Nat, +k: Nat,
  +b1: Bool, +rs: Bool, +ahead: Bool, +hw: S.T(TC(tb, M.ext(p, l))),
  nr: S.T(Bool.not(mk_rs(rs, prev, mk_pid(l, p, prev, ahead)))))
  -> S.T(TC(tb, M.app(mk_es(l, p, prev, mk_es1(l, prev, k, b1, ahead), mk_rs(rs, prev, mk_pid(l, p, prev, ahead))),
       M.upto(M.ext(p, l), prev)))):
  +es1 = mk_es1(l, prev, k, b1, ahead)
  +rsb = mk_rs(rs, prev, mk_pid(l, p, prev, ahead))
  bool_case(mk_c3(l, p, prev, es1, rsb),
    z => S.T(TC(tb, M.app(Bool.pick(List<&2, M.Entry>, z, M.ext(p, es1), es1), M.upto(M.ext(p, l), prev)))),
    +y => mka_a3(tb, l, p, prev, k, b1, ahead, rs, hw, y),
    +y => mka_a1(tb, l, p, prev, k, b1, rs, ahead, hw, nr))

# a request, built from these parts, is good
def mka(+tb: List<&2, List<&2, M.Entry>>, -self: M.Host, -to: M.Host, -t: Nat, +l: List<&2, M.Entry>,
  +p: Maybe<&2, M.Entry>, +prev: Nat, +k: Nat, +b1: Bool, +rs: Bool, +ahead: Bool, +hw: S.T(TC(tb, M.ext(p, l))),
  +la: S.T(S.imp(ahead, Bool.not(M.is_none_entry(p)) && Nat.is_eq(1n+M.len(l), prev))))
  -> S.T(mok(tb, M.AppReq{self, to, t, prev, mk_pid(l, p, prev, ahead),
       mk_es(l, p, prev, mk_es1(l, prev, k, b1, ahead), mk_rs(rs, prev, mk_pid(l, p, prev, ahead))),
       mk_rs(rs, prev, mk_pid(l, p, prev, ahead)), M.upto(M.ext(p, l), prev)})):
  +pid = mk_pid(l, p, prev, ahead)
  +rsb = mk_rs(rs, prev, pid)
  +es = mk_es(l, p, prev, mk_es1(l, prev, k, b1, ahead), rsb)
  +base = M.upto(M.ext(p, l), prev)
  imp_from(Bool.not(rsb), TC(tb, M.app(es, base)) && (Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid)),
    +nr => and_i(TC(tb, M.app(es, base)), Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid),
      mka_a(tb, l, p, prev, k, b1, rs, ahead, hw, nr),
      mka_bc(l, p, prev, rs, ahead, la, nr)))

def mka_la(p: Maybe<&2, M.Entry>, +l: List<&2, M.Entry>, +prev: Nat)
  -> S.T(S.imp(M.pend_at(p, M.len(l), prev), Bool.not(M.is_none_entry(p)) && Nat.is_eq(1n+M.len(l), prev))):
  match p:
    case None{}:
      Unit{}
    case Some{e}:
      imp_refl(Nat.is_eq(1n+M.len(l), prev))

def mok_peer(+tb: List<&2, List<&2, M.Entry>>, +self: M.Host, +to: M.Host, +t: Nat, +l: List<&2, M.Entry>,
  +p: Maybe<&2, M.Entry>, x: M.Peer, +k: Nat, +hw: S.T(TC(tb, M.ext(p, l))))
  -> S.T(mok(tb, M.AppReq{self, to, t, M.match_or(M.peer_match(x), M.len(l)),
       mk_pid(l, p, M.match_or(M.peer_match(x), M.len(l)), M.pend_at(p, M.len(l), M.match_or(M.peer_match(x), M.len(l)))),
       mk_es(l, p, M.match_or(M.peer_match(x), M.len(l)),
         mk_es1(l, M.match_or(M.peer_match(x), M.len(l)), k, M.is_none_nat(M.peer_match(x)) || M.peer_resync(x),
           M.pend_at(p, M.len(l), M.match_or(M.peer_match(x), M.len(l)))),
         mk_rs(M.peer_resync(x), M.match_or(M.peer_match(x), M.len(l)),
           mk_pid(l, p, M.match_or(M.peer_match(x), M.len(l)), M.pend_at(p, M.len(l), M.match_or(M.peer_match(x), M.len(l)))))),
       mk_rs(M.peer_resync(x), M.match_or(M.peer_match(x), M.len(l)),
         mk_pid(l, p, M.match_or(M.peer_match(x), M.len(l)), M.pend_at(p, M.len(l), M.match_or(M.peer_match(x), M.len(l))))),
       M.upto(M.ext(p, l), M.match_or(M.peer_match(x), M.len(l)))})):
  match x:
    case M.Peer{+ms, +rs}:
      +prev = M.match_or(ms, M.len(l))
      mka(tb, self, to, t, l, p, prev, k, M.is_none_nat(ms) || rs, rs, M.pend_at(p, M.len(l), prev), hw,
        mka_la(p, l, prev))

# the leader's append request is good
def mok_append(+tb: List<&2, List<&2, M.Entry>>, +self: M.Host, nd: M.Node, +to: M.Host, +k: Nat,
  hw: S.T(TC(tb, M.ext(M.pending_of(nd), M.log_of(nd))))) -> S.T(mok(tb, M.mk_append(self, nd, to, k))):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{r, ld, f, c, +p, e, +pa, +pb, +pc}}:
      mok_peer(tb, self, to, t, l, p, M.peer_of(M.Mem{r, ld, f, c, p, e, pa, pb, pc}, to), k, hw)

# The follower's append (append_from_leader)
# ------------------------------------------

def opt_some(m: Maybe<&2, Nat>, -i: Nat, w: S.T(M.opt_eq(m, Some{i}))) -> S.T(Bool.not(M.is_none_nat(m))):
  match m:
    case None{}:
      Empty.absurd(S.T(Bool.not(True{})), w)
    case Some{x}:
      Unit{}

def not_not(+a: Bool, w: S.T(Bool.not(Bool.not(a)))) -> S.T(a):
  match a:
    case True{}:
      Unit{}
    case False{}:
      w

def len0(l: List<&2, M.Entry>, w: S.T(Nat.is_eq(M.len(l), 0n))) -> {l == [] : List<&2, M.Entry>}:
  match l:
    case Nil{}:
      {==}
    case x <> r:
      Empty.absurd({x <> r == [] : List<&2, M.Entry>}, w)

# the entry with id i at seq s, in a chain of records: the log up to s is
# the record of i
def k_rec(+tb: List<&2, List<&2, M.Entry>>, xs: List<&2, M.Entry>, +s: Nat, +i: Nat, +htc: S.T(TC(tb, xs)),
  h: S.T(M.opt_eq(M.entry_id(xs, s), Some{i}))) -> {M.upto(xs, s) == tget(tb, i) : List<&2, M.Entry>}:
  match xs:
    case Nil{}:
      Empty.absurd({[] == tget(tb, i) : List<&2, M.Entry>}, h)
    case M.Entry{+xe, +xi, +xk} <> +r:
      +x = {M.Entry{xe, xi, xk} : M.Entry}
      bool_case(Nat.is_eq(1n+M.len(r), s),
        z => (S.T(M.opt_eq(M.m_id(Bool.pick(Maybe<&2, M.Entry>, z, Some{x}, M.entry_at(r, s))), Some{i}))
               -> {M.upto(x <> r, s) == tget(tb, i) : List<&2, M.Entry>}),
        +y => +c => tr(Bool, z => {Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, s)) == tget(tb, i) : List<&2, M.Entry>},
          True{}, Nat.is_le(1n+M.len(r), s), t_eq(Nat.is_le(1n+M.len(r), s), eq_le(1n+M.len(r), s, y)),
          tr(Nat, z => {x <> r == tget(tb, z) : List<&2, M.Entry>}, xi, i, eq_sound(xi, i, c),
            leq_sound(x <> r, tget(tb, xi), and_l(leq(x <> r, tget(tb, xi)), TC(tb, r), htc)))),
        +y => +c => bool_case(Nat.is_le(1n+M.len(r), s),
          z => {Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, s)) == tget(tb, i) : List<&2, M.Entry>},
          +d => Empty.absurd({x <> r == tget(tb, i) : List<&2, M.Entry>},
            not_e(Nat.is_le(1n+M.len(r), M.len(r)), le_succ_no(M.len(r)),
              le_trans(1n+M.len(r), s, M.len(r), d, eid_some_le(r, s, opt_some(M.entry_id(r, s), i, c))))),
          +d => k_rec(tb, r, s, i, and_r(leq(x <> r, tget(tb, xi)), TC(tb, r), htc), c)))(h)

# a or b, not a: b
def or_not_l(+a: Bool, -b: Bool, w: S.T(a || b), n: S.T(Bool.not(a))) -> S.T(b):
  match a:
    case True{}:
      Empty.absurd(S.T(b), n)
    case False{}:
      w

# n < a+1 gives n <= a
def gt_succ_le(+a: Nat, +n: Nat, w: S.T(Nat.is_gt(1n+a, n))) -> S.T(Nat.is_le(n, a)):
  match a n:
    case 0n 0n:
      le_zero(0n)
    case 1n+ap 0n:
      le_zero(1n+ap)
    case 0n 1n+np:
      Empty.absurd(S.T(Nat.is_le(1n+np, 0n)), not_e(Nat.is_le(0n, np), gt_nle(1n, 1n+np, w), le_zero(np)))
    case 1n+ap 1n+np:
      gt_succ_le(ap, np, w)

# the follower's log ends where the request's base ends: the same list
def e0_same(+tb: List<&2, List<&2, M.Entry>>, +xs: List<&2, M.Entry>, +prev: Nat, +base: List<&2, M.Entry>,
  +pid: Maybe<&2, Nat>, hle: S.T(Nat.is_le(M.len(xs), Nat.add(prev, 0n))), +htc: S.T(TC(tb, xs)),
  hbt: S.T(TC(tb, base)), hlen: S.T(Nat.is_eq(M.len(base), prev)),
  hp: S.T(Bool.not(Nat.is_gt(prev, 0n) && Bool.not(M.opt_eq(M.entry_id(xs, prev), pid)))),
  hpb: S.T(M.opt_eq(M.head_id(base), pid))) -> {xs == base : List<&2, M.Entry>}:
  match prev base pid:
    case 0n b0 p0:
      trans(List<&2, M.Entry>, xs, [], b0, len0(xs, eq_sym(0n, M.len(xs), le0_eq(M.len(xs), hle))),
        sym(List<&2, M.Entry>, b0, [], len0(b0, hlen)))
    case 1n+q Nil{} p0:
      Empty.absurd({xs == [] : List<&2, M.Entry>}, hlen)
    case 1n+q M.Entry{+be, +bi, +bk} <> +br None{}:
      Empty.absurd({xs == M.Entry{be, bi, bk} <> br : List<&2, M.Entry>}, hpb)
    case 1n+q M.Entry{+be, +bi, +bk} <> +br Some{+i}:
      +hle1 = tr(Nat, z => S.T(Nat.is_le(M.len(xs), z)), Nat.add(1n+q, 0n), 1n+q, add_zero(1n+q), hle)
      +ex = trans(List<&2, M.Entry>, xs, M.upto(xs, 1n+q), tget(tb, i),
              sym(List<&2, M.Entry>, M.upto(xs, 1n+q), xs, upto_all(xs, 1n+q, hle1)),
              k_rec(tb, xs, 1n+q, i, htc, not_not(M.opt_eq(M.entry_id(xs, 1n+q), Some{i}), hp)))
      +eb = tr(Nat, z => {M.Entry{be, bi, bk} <> br == tget(tb, z) : List<&2, M.Entry>}, bi, i, eq_sound(bi, i, hpb),
              leq_sound(M.Entry{be, bi, bk} <> br, tget(tb, bi), and_l(leq(M.Entry{be, bi, bk} <> br, tget(tb, bi)), TC(tb, br), hbt)))
      trans(List<&2, M.Entry>, xs, tget(tb, i), M.Entry{be, bi, bk} <> br, ex,
        sym(List<&2, M.Entry>, M.Entry{be, bi, bk} <> br, tget(tb, i), eb))

# while the sent entries reach past the follower's head, keeping the fresh
# ones on top of its log gives the leader's list
def e_fresh(+tb: List<&2, List<&2, M.Entry>>, +xs: List<&2, M.Entry>, +prev: Nat, +base: List<&2, M.Entry>,
  +pid: Maybe<&2, Nat>, t: List<&2, M.Entry>, +htc: S.T(TC(tb, xs)), +hlen: S.T(Nat.is_eq(M.len(base), prev)),
  +hp: S.T(Bool.not(Nat.is_gt(prev, 0n) && Bool.not(M.opt_eq(M.entry_id(xs, prev), pid)))),
  +hpb: S.T(M.opt_eq(M.head_id(base), pid)), +hid: S.T(M.ids_ok(t, prev, xs)), +ht: S.T(TC(tb, M.app(t, base))),
  hle: S.T(Nat.is_le(M.len(xs), Nat.add(prev, M.len(t)))))
  -> {M.app(M.fresh(t, prev, M.len(xs)), xs) == M.app(t, base) : List<&2, M.Entry>}:
  match t:
    case Nil{}:
      e0_same(tb, xs, prev, base, pid, hle, htc, ht, hlen, hp, hpb)
    case M.Entry{+e, +i, +k} <> +r:
      bool_case(Nat.is_gt(1n+Nat.add(prev, M.len(r)), M.len(xs)),
        z => {M.app(Bool.pick(List<&2, M.Entry>, z, M.Entry{e, i, k} <> M.fresh(r, prev, M.len(xs)), []), xs)
              == M.Entry{e, i, k} <> M.app(r, base) : List<&2, M.Entry>},
        +y => tr(List<&2, M.Entry>,
                w => {M.Entry{e, i, k} <> M.app(M.fresh(r, prev, M.len(xs)), xs) == M.Entry{e, i, k} <> w : List<&2, M.Entry>},
                M.app(M.fresh(r, prev, M.len(xs)), xs), M.app(r, base),
                e_fresh(tb, xs, prev, base, pid, r, htc, hlen, hp, hpb,
                  and_r(Nat.is_gt(1n+Nat.add(prev, M.len(r)), M.len(xs)) || M.opt_eq(M.entry_id(xs, 1n+Nat.add(prev, M.len(r))), Some{i}),
                    M.ids_ok(r, prev, xs), hid),
                  and_r(leq(M.Entry{e, i, k} <> M.app(r, base), tget(tb, i)), TC(tb, M.app(r, base)), ht),
                  gt_succ_le(Nat.add(prev, M.len(r)), M.len(xs), y)),
                {==}),
        +y => trans(List<&2, M.Entry>, xs, tget(tb, i), M.Entry{e, i, k} <> M.app(r, base),
                trans(List<&2, M.Entry>, xs, M.upto(xs, 1n+Nat.add(prev, M.len(r))), tget(tb, i),
                  sym(List<&2, M.Entry>, M.upto(xs, 1n+Nat.add(prev, M.len(r))), xs,
                    upto_all(xs, 1n+Nat.add(prev, M.len(r)),
                      tr(Nat, z => S.T(Nat.is_le(M.len(xs), z)), Nat.add(prev, 1n+M.len(r)), 1n+Nat.add(prev, M.len(r)),
                        add_succ(prev, M.len(r)), hle))),
                  k_rec(tb, xs, 1n+Nat.add(prev, M.len(r)), i, htc,
                    or_not_l(Nat.is_gt(1n+Nat.add(prev, M.len(r)), M.len(xs)),
                      M.opt_eq(M.entry_id(xs, 1n+Nat.add(prev, M.len(r))), Some{i}),
                      and_l(Nat.is_gt(1n+Nat.add(prev, M.len(r)), M.len(xs)) || M.opt_eq(M.entry_id(xs, 1n+Nat.add(prev, M.len(r))), Some{i}),
                        M.ids_ok(r, prev, xs), hid), y))),
                sym(List<&2, M.Entry>, M.Entry{e, i, k} <> M.app(r, base), tget(tb, i),
                  leq_sound(M.Entry{e, i, k} <> M.app(r, base), tget(tb, i),
                    and_l(leq(M.Entry{e, i, k} <> M.app(r, base), tget(tb, i)), TC(tb, M.app(r, base)), ht)))))

# the follower's new log matches the table
def f_fresh(+tb: List<&2, List<&2, M.Entry>>, +xs: List<&2, M.Entry>, +prev: Nat, +base: List<&2, M.Entry>,
  +pid: Maybe<&2, Nat>, t: List<&2, M.Entry>, +htc: S.T(TC(tb, xs)), +hlen: S.T(Nat.is_eq(M.len(base), prev)),
  +hp: S.T(Bool.not(Nat.is_gt(prev, 0n) && Bool.not(M.opt_eq(M.entry_id(xs, prev), pid)))),
  +hpb: S.T(M.opt_eq(M.head_id(base), pid)), +hid: S.T(M.ids_ok(t, prev, xs)), +ht: S.T(TC(tb, M.app(t, base))))
  -> S.T(TC(tb, M.app(M.fresh(t, prev, M.len(xs)), xs))):
  match t:
    case Nil{}:
      htc
    case M.Entry{+e, +i, +k} <> +r:
      bool_case(Nat.is_gt(1n+Nat.add(prev, M.len(r)), M.len(xs)),
        z => S.T(TC(tb, M.app(Bool.pick(List<&2, M.Entry>, z, M.Entry{e, i, k} <> M.fresh(r, prev, M.len(xs)), []), xs))),
        +y => tr(List<&2, M.Entry>, w => S.T(TC(tb, M.Entry{e, i, k} <> w)),
                M.app(r, base), M.app(M.fresh(r, prev, M.len(xs)), xs),
                sym(List<&2, M.Entry>, M.app(M.fresh(r, prev, M.len(xs)), xs), M.app(r, base),
                  e_fresh(tb, xs, prev, base, pid, r, htc, hlen, hp, hpb,
                    and_r(Nat.is_gt(1n+Nat.add(prev, M.len(r)), M.len(xs)) || M.opt_eq(M.entry_id(xs, 1n+Nat.add(prev, M.len(r))), Some{i}),
                      M.ids_ok(r, prev, xs), hid),
                    and_r(leq(M.Entry{e, i, k} <> M.app(r, base), tget(tb, i)), TC(tb, M.app(r, base)), ht),
                    gt_succ_le(Nat.add(prev, M.len(r)), M.len(xs), y))),
                ht),
        +y => htc)

# the log of an append's result
def res_log(r: M.AppRes) -> List<&2, M.Entry>:
  match r:
    case M.AppRes{o, rr, l}:
      l

# the stages of append_from_leader: each keeps the log or stores the fresh entries
def g_tail(+tb: List<&2, List<&2, M.Entry>>, +xs: List<&2, M.Entry>, +prev: Nat, +base: List<&2, M.Entry>,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +ok: Bool, +htc: S.T(TC(tb, xs)), +hlen: S.T(Nat.is_eq(M.len(base), prev)),
  +hp: S.T(Bool.not(Nat.is_gt(prev, 0n) && Bool.not(M.opt_eq(M.entry_id(xs, prev), pid)))),
  +hpb: S.T(M.opt_eq(M.head_id(base), pid)), +ht: S.T(TC(tb, M.app(es, base))), +bad: Bool)
  -> S.T(TC(tb, res_log(M.afl_tail(xs, prev, es, ok, bad)))):
  match bad:
    case True{}:
      htc
    case False{}:
      bool_case(M.ids_ok(es, prev, xs), z => S.T(TC(tb, res_log(M.afl_ids(xs, prev, es, ok, z)))),
        +y => bool_case(ok, z => S.T(TC(tb, res_log(M.afl_store(xs, prev, es, z)))),
                +o => f_fresh(tb, xs, prev, base, pid, es, htc, hlen, hp, hpb, y, ht),
                +o => htc),
        +y => htc)

def g_afl(+tb: List<&2, List<&2, M.Entry>>, +xs: List<&2, M.Entry>, +term: Nat, +prev: Nat, +base: List<&2, M.Entry>,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +ok: Bool, +htc: S.T(TC(tb, xs)), +hlen: S.T(Nat.is_eq(M.len(base), prev)),
  +hpb: S.T(M.opt_eq(M.head_id(base), pid)), +ht: S.T(TC(tb, M.app(es, base))))
  -> S.T(TC(tb, res_log(M.append_from_leader(xs, term, prev, pid, es, ok)))):
  bool_case(Nat.is_gt(prev, M.len(xs)), z => S.T(TC(tb, res_log(M.afl_behind(xs, term, prev, pid, es, ok, z)))),
    +y => htc,
    +y => bool_case(Nat.is_gt(prev, 0n) && Bool.not(M.opt_eq(M.entry_id(xs, prev), pid)),
            z => S.T(TC(tb, res_log(M.afl_prev(xs, term, prev, es, ok, z)))),
            +b => htc,
            +b => g_tail(tb, xs, prev, base, pid, es, ok, htc, hlen, b, hpb, ht,
                    Nat.is_gt(M.len(xs), Nat.add(prev, M.len(es)))
                      && Bool.not(M.opt_eq(M.entry_term(xs, 1n+Nat.add(prev, M.len(es))), Some{term})))))

# Law 7, handler by handler
# -------------------------
# Each lemma follows one stage of a handler and carries FN through it, like
# the law 6 lemmas. Only three steps change the table or the wins: a new
# leader (its win, and its first entry), and a leader's write.

def neq_nsym(+a: Nat, +b: Nat, w: S.T(Bool.not(Nat.is_eq(a, b)))) -> S.T(Bool.not(Nat.is_eq(b, a))):
  not_i(Nat.is_eq(b, a), +y => not_e(Nat.is_eq(a, b), w, eq_sym(b, a, y)))

# Pieces of FB
def fb_mk(+self: M.Host, +nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  +x1: M.Node, +x2: M.Node, -rest: List<&2, M.Msg>, a: S.T(TB(tb, ls)), b: S.T(NI(self, nd, tb, ls)),
  c: S.T(NI(M.other1(self), x1, tb, ls)), d: S.T(NI(M.other2(self), x2, tb, ls)), e: S.T(MN(rest, tb)))
  -> S.T(FB(self, nd, tb, ls, x1, x2, rest)):
  and_i(TB(tb, ls), NI(self, nd, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), a,
    and_i(NI(self, nd, tb, ls), NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb)), b,
      and_i(NI(M.other1(self), x1, tb, ls), NI(M.other2(self), x2, tb, ls) && MN(rest, tb), c,
        and_i(NI(M.other2(self), x2, tb, ls), MN(rest, tb), d, e))))

def fb_tb(+self: M.Host, -nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, w: S.T(FB(self, nd, tb, ls, x1, x2, rest))) -> S.T(TB(tb, ls)):
  and_l(TB(tb, ls), NI(self, nd, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), w)

def fb_x1(+self: M.Host, +nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  +x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, w: S.T(FB(self, nd, tb, ls, x1, x2, rest)))
  -> S.T(NI(M.other1(self), x1, tb, ls)):
  and_l(NI(M.other1(self), x1, tb, ls), NI(M.other2(self), x2, tb, ls) && MN(rest, tb),
    and_r(NI(self, nd, tb, ls), NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb)),
      and_r(TB(tb, ls), NI(self, nd, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), w)))

def fb_x2(+self: M.Host, +nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  +x1: M.Node, +x2: M.Node, -rest: List<&2, M.Msg>, w: S.T(FB(self, nd, tb, ls, x1, x2, rest)))
  -> S.T(NI(M.other2(self), x2, tb, ls)):
  and_l(NI(M.other2(self), x2, tb, ls), MN(rest, tb),
    and_r(NI(M.other1(self), x1, tb, ls), NI(M.other2(self), x2, tb, ls) && MN(rest, tb),
      and_r(NI(self, nd, tb, ls), NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb)),
        and_r(TB(tb, ls), NI(self, nd, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), w))))

def fb_mn(+self: M.Host, +nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, w: S.T(FB(self, nd, tb, ls, x1, x2, rest))) -> S.T(MN(rest, tb)):
  and_r(NI(M.other2(self), x2, tb, ls), MN(rest, tb),
    and_r(NI(M.other1(self), x1, tb, ls), NI(M.other2(self), x2, tb, ls) && MN(rest, tb),
      and_r(NI(self, nd, tb, ls), NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb)),
        and_r(TB(tb, ls), NI(self, nd, tb, ls) && (NI(M.other1(self), x1, tb, ls) && (NI(M.other2(self), x2, tb, ls) && MN(rest, tb))), w))))

# a new record, of a term other than this leader's, keeps LI and NI
def li_add(+h: M.Host, +t: Nat, +l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, +tb: List<&2, List<&2, M.Entry>>,
  +ls: List<&2, M.LeaderRec>, +z: List<&2, M.Entry>,
  hz: S.T(hasLRh(ls, h, t)) -> S.T(Bool.not(Nat.is_eq(M.head_epoch(z), t))), +w: S.T(LI(h, t, l, p, tb, ls)))
  -> S.T(LI(h, t, l, p, M.tadd(tb, z), ls)):
  +el = M.ext(p, l)
  +wr = and_r(TC(tb, el), CHt(tb, t, el) && hasLRh(ls, h, t), w)
  +whl = and_r(CHt(tb, t, el), hasLRh(ls, h, t), wr)
  and_i(TC(M.tadd(tb, z), el), CHt(M.tadd(tb, z), t, el) && hasLRh(ls, h, t),
    tc_add(tb, el, z, and_l(TC(tb, el), CHt(tb, t, el) && hasLRh(ls, h, t), w)),
    and_i(CHt(M.tadd(tb, z), t, el), hasLRh(ls, h, t),
      cht_add(tb, t, el, z, and_l(CHt(tb, t, el), hasLRh(ls, h, t), wr),
        imp_no(Nat.is_eq(M.head_epoch(z), t), suf(z, el), hz(whl))),
      whl))

def ni_add(+h: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, +z: List<&2, M.Entry>,
  hz: S.T(hasLRh(ls, h, M.term_of(nd))) -> S.T(Bool.not(Nat.is_eq(M.head_epoch(z), M.term_of(nd)))),
  +w: S.T(NI(h, nd, tb, ls))) -> S.T(NI(h, nd, M.tadd(tb, z), ls)):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, pa, pb, pc}}:
      +wr = and_r(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w)
      and_i(TC(M.tadd(tb, z), l),
        S.imp(M.is_leader(r), LI(h, t, l, p, M.tadd(tb, z), ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)),
        tc_add(tb, l, z, and_l(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w)),
        and_i(S.imp(M.is_leader(r), LI(h, t, l, p, M.tadd(tb, z), ls)), S.imp(M.is_candidate(r), noLR(ls, h, t)),
          imp_from(M.is_leader(r), LI(h, t, l, p, M.tadd(tb, z), ls),
            +y => li_add(h, t, l, p, tb, ls, z, hz,
              imp_e(M.is_leader(r), LI(h, t, l, p, tb, ls),
                and_l(S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)), S.imp(M.is_candidate(r), noLR(ls, h, t)), wr), y))),
          and_r(S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)), S.imp(M.is_candidate(r), noLR(ls, h, t)), wr)))

# a win by another laptop keeps LI and NI
def li_lr(+h: M.Host, +t: Nat, +l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, +tb: List<&2, List<&2, M.Entry>>,
  +ls: List<&2, M.LeaderRec>, +lr: M.LeaderRec, +w: S.T(LI(h, t, l, p, tb, ls))) -> S.T(LI(h, t, l, p, tb, lr <> ls)):
  +el = M.ext(p, l)
  +wr = and_r(TC(tb, el), CHt(tb, t, el) && hasLRh(ls, h, t), w)
  and_i(TC(tb, el), CHt(tb, t, el) && hasLRh(lr <> ls, h, t), and_l(TC(tb, el), CHt(tb, t, el) && hasLRh(ls, h, t), w),
    and_i(CHt(tb, t, el), hasLRh(lr <> ls, h, t), and_l(CHt(tb, t, el), hasLRh(ls, h, t), wr),
      hlrh_lead(lr, ls, h, t, and_r(CHt(tb, t, el), hasLRh(ls, h, t), wr))))

def ni_lr(+h: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  +g: M.Host, +tw: Nat, +wl: List<&2, M.Entry>, hne: S.T(Bool.not(M.Host.eq(g, h))), +w: S.T(NI(h, nd, tb, ls)))
  -> S.T(NI(h, nd, tb, M.LeaderRec{g, tw, wl} <> ls)):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, pa, pb, pc}}:
      +ls2 = {M.LeaderRec{g, tw, wl} <> ls : List<&2, M.LeaderRec>}
      +wr = and_r(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w)
      and_i(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls2)) && S.imp(M.is_candidate(r), noLR(ls2, h, t)),
        and_l(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w),
        and_i(S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls2)), S.imp(M.is_candidate(r), noLR(ls2, h, t)),
          imp_from(M.is_leader(r), LI(h, t, l, p, tb, ls2),
            +y => li_lr(h, t, l, p, tb, ls, M.LeaderRec{g, tw, wl},
              imp_e(M.is_leader(r), LI(h, t, l, p, tb, ls),
                and_l(S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)), S.imp(M.is_candidate(r), noLR(ls, h, t)), wr), y))),
          imp_from(M.is_candidate(r), noLR(ls2, h, t),
            +y => nolr_lead(g, tw, wl, ls, h, t, hne,
              imp_e(M.is_candidate(r), noLR(ls, h, t),
                and_r(S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)), S.imp(M.is_candidate(r), noLR(ls, h, t)), wr), y)))))

# the network keeps its requests good when the table grows
def mok_add(+tb: List<&2, List<&2, M.Entry>>, m: M.Msg, +z: List<&2, M.Entry>, +w: S.T(mok(tb, m)))
  -> S.T(mok(M.tadd(tb, z), m)):
  match m:
    case M.VoteReq{from, to, pre, t, clog}:
      Unit{}
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      Unit{}
    case M.AppReq{from, to, t, +prev, +pid, +es, +resync, +base}:
      imp_from(Bool.not(resync),
        TC(M.tadd(tb, z), M.app(es, base)) && (Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid)),
        +y => and_i(TC(M.tadd(tb, z), M.app(es, base)), Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid),
          tc_add(tb, M.app(es, base), z,
            and_l(TC(tb, M.app(es, base)), Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid),
              imp_e(Bool.not(resync), TC(tb, M.app(es, base)) && (Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid)), w, y))),
          and_r(TC(tb, M.app(es, base)), Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid),
            imp_e(Bool.not(resync), TC(tb, M.app(es, base)) && (Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid)), w, y))))
    case M.AppRep{from, to, asked, t, ok, r, hseq, hid}:
      Unit{}

def mn_add(ms: List<&2, M.Msg>, +tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>, +w: S.T(MN(ms, tb)))
  -> S.T(MN(ms, M.tadd(tb, z))):
  match ms:
    case Nil{}:
      Unit{}
    case +m <> +r:
      and_i(mok(M.tadd(tb, z), m), MN(r, M.tadd(tb, z)), mok_add(tb, m, z, and_l(mok(tb, m), MN(r, tb), w)),
        mn_add(r, tb, z, and_r(mok(tb, m), MN(r, tb), w)))

# changes to a laptop's node that NI does not read
def f_set_elect(-self: M.Host, nd: M.Node, -gh: M.Ghost, -x: M.Elect, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, w: FN(self, nd, gh, x1, x2, rest)) -> FN(self, M.set_elect(nd, x), gh, x1, x2, rest):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def f_set_contact(-self: M.Host, nd: M.Node, -gh: M.Ghost, -h: M.Host, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, w: FN(self, nd, gh, x1, x2, rest)) -> FN(self, M.set_contact(nd, h), gh, x1, x2, rest):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def f_set_peer_of(-self: M.Host, nd: M.Node, -gh: M.Ghost, h: M.Host, -x: M.Peer, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, w: FN(self, nd, gh, x1, x2, rest)) -> FN(self, M.set_peer_of(nd, h, x), gh, x1, x2, rest):
  match nd h:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HA{}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HB{}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HC{}:
      w

def f_bf(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +t2: Nat, +ld: Maybe<&2, M.Host>, +ok: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FN(self, M.become_follower(nd, t2, ld, ok), gh, x1, x2, rest):
  fn_node(self, nd, M.become_follower(nd, t2, ld, ok), gh, x1, x2, rest, w,
    +y => ni_bf(self, nd, gtb(gh), gls(gh), t2, ld, ok, y))

def f_commit_go(-self: M.Host, nd: M.Node, gh: M.Ghost, -c: Nat, -m1: Nat, good: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.commit_go(self, nd, gh, c, m1, good), x1, x2, rest):
  match nd gh good:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c0, p, e, pa, pb, pc}} M.Ghost{gs, ls, cs, tb} True{}:
      w
    case nd0 gh0 False{}:
      w

def f_advance(+self: M.Host, +nd: M.Node, gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.advance_commit(self, nd, gh), x1, x2, rest):
  f_commit_go(self, nd, gh,
    M.mid(M.len(M.log_of(nd)), M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self))),
      M.match_or0(M.peer_of(M.mem_of(nd), M.other2(self)))),
    M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self))),
    M.opt_eq(M.entry_term(M.log_of(nd), M.mid(M.len(M.log_of(nd)), M.match_or0(M.peer_of(M.mem_of(nd), M.other1(self))),
      M.match_or0(M.peer_of(M.mem_of(nd), M.other2(self))))), Some{M.term_of(nd)}),
    x1, x2, rest, w)

# Timeout
def f_timeout_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, busy: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.timeout_go(self, nd, gh, busy), x1, x2, rest):
  match busy:
    case True{}:
      w
    case False{}:
      f_set_elect(self, nd, gh, M.PreVoting{1n+M.term_of(nd), 0n, False{}}, x1, x2, rest, w)

def f_timeout(+self: M.Host, +nd: M.Node, +gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.on_timeout(self, nd, gh), x1, x2, rest):
  f_timeout_go(self, nd, gh, M.is_leader(M.role_of(nd)) || Bool.not(M.is_idle(M.elect_of(nd))), x1, x2, rest, w)

# Campaign: a follower becomes a candidate in a new term, with no win of its
# own in it (law 2's invariant: it has given no vote in that term)
def ni_term_fol(-h: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, -ls: List<&2, M.LeaderRec>, -t2: Nat,
  hf: S.T(M.is_follower(M.role_of(nd))), w: S.T(NI(h, nd, tb, ls))) -> S.T(NI(h, M.set_term(nd, t2, True{}), tb, ls)):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{M.Follower{}, ld, f, c, +p, e, pa, pb, pc}}:
      and_i(TC(tb, l), True{}, and_l(TC(tb, l), True{}, w), Unit{})
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}}:
      Empty.absurd(S.T(NI(h, M.set_term(M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}}, t2, True{}), tb, ls)), hf)
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, p, e, pa, pb, pc}}:
      Empty.absurd(S.T(NI(h, M.set_term(M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, p, e, pa, pb, pc}}, t2, True{}), tb, ls)), hf)

def f_cv_yes(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +hal: S.T(AL(gls(gh), ggs(gh))), +hvi: S.T(VI(self, M.term_of(nd), M.vote_of(nd), ggs(gh))),
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.campaign_vote(self, M.set_term(nd, 1n+M.term_of(nd), True{}), gh, True{}), x1, x2, rest):
  match nd gh:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.Ghost{+gs, +ls, +cs, +tb}:
      fb_set(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}},
        M.Node{M.Disk{1n+t, M.Voted{1n+t, self}, l}, M.Mem{M.Candidate{}, None{}, f, c, None{}, M.Voting{1n+t, []}, pa, pb, pc}},
        tb, ls, x1, x2, rest, w,
        and_i(TC(tb, l), noLR(ls, self, 1n+t),
          ni_tc(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, tb, ls,
            fb_ni(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, tb, ls, x1, x2, rest, w)),
          nolr_camp(ls, gs, self, t, v, hal, hvi)))

def f_campaign_vote(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_vote: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +hal: S.T(AL(gls(gh), ggs(gh))), +hvi: S.T(VI(self, M.term_of(nd), M.vote_of(nd), ggs(gh))),
  hf: S.T(M.is_follower(M.role_of(nd))), +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.campaign_vote(self, M.set_term(nd, 1n+M.term_of(nd), True{}), gh, ok_vote), x1, x2, rest):
  match ok_vote:
    case True{}:
      f_cv_yes(self, nd, gh, x1, x2, rest, hal, hvi, w)
    case False{}:
      fn_node(self, nd, M.set_term(nd, 1n+M.term_of(nd), True{}), gh, x1, x2, rest, w,
        +y => ni_term_fol(self, nd, gtb(gh), gls(gh), 1n+M.term_of(nd), hf, y))

def f_campaign_store(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +hal: S.T(AL(gls(gh), ggs(gh))),
  +hvi: S.T(VI(self, M.term_of(nd), M.vote_of(nd), ggs(gh))), hf: S.T(M.is_follower(M.role_of(nd))),
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.campaign_store(self, nd, gh, ok_term, ok_vote), x1, x2, rest):
  match ok_term:
    case True{}:
      f_campaign_vote(self, nd, gh, ok_vote, x1, x2, rest, hal, hvi, hf, w)
    case False{}:
      w

def f_campaign_run(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool, go: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +hal: S.T(AL(gls(gh), ggs(gh))),
  +hvi: S.T(VI(self, M.term_of(nd), M.vote_of(nd), ggs(gh))), hg: S.T(S.imp(go, M.is_follower(M.role_of(nd)))),
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.campaign_run(self, nd, gh, ok_term, ok_vote, go), x1, x2, rest):
  match go:
    case True{}:
      f_campaign_store(self, nd, gh, ok_term, ok_vote, x1, x2, rest, hal, hvi, hg, w)
    case False{}:
      w

def f_campaign_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +hal: S.T(AL(gls(gh), ggs(gh))),
  +hvi: S.T(VI(self, M.term_of(nd), M.vote_of(nd), ggs(gh))), +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.campaign_go(self, nd, gh, ok_term, ok_vote, e), x1, x2, rest):
  match nd e:
    case M.Node{M.Disk{+t0, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e0, +pa, +pb, +pc}} M.PreVoting{t, +g, +leads}:
      f_campaign_run(self, M.set_elect(M.Node{M.Disk{t0, v, l}, M.Mem{r, ld, f, c, p, e0, pa, pb, pc}}, M.Idle{}), gh,
        ok_term, ok_vote,
        (M.is_follower(r) && Bool.not(M.alive(M.Mem{r, ld, f, c, p, e0, pa, pb, pc})))
          && (Bool.not(leads) && Nat.is_ge(1n+g, 2n)),
        x1, x2, rest, hal, hvi,
        imp_from((M.is_follower(r) && Bool.not(M.alive(M.Mem{r, ld, f, c, p, e0, pa, pb, pc})))
            && (Bool.not(leads) && Nat.is_ge(1n+g, 2n)), M.is_follower(r),
          +y => and_l(M.is_follower(r), Bool.not(M.alive(M.Mem{r, ld, f, c, p, e0, pa, pb, pc})),
            and_l(M.is_follower(r) && Bool.not(M.alive(M.Mem{r, ld, f, c, p, e0, pa, pb, pc})),
              Bool.not(leads) && Nat.is_ge(1n+g, 2n), y))),
        f_set_elect(self, M.Node{M.Disk{t0, v, l}, M.Mem{r, ld, f, c, p, e0, pa, pb, pc}}, gh, M.Idle{}, x1, x2, rest, w))
    case nd1 M.Idle{}:
      w
    case nd1 M.Voting{t, vs}:
      w

def f_campaign(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +hal: S.T(AL(gls(gh), ggs(gh))),
  +hvi: S.T(VI(self, M.term_of(nd), M.vote_of(nd), ggs(gh))), +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.on_campaign(self, nd, gh, ok_term, ok_vote), x1, x2, rest):
  f_campaign_go(self, nd, gh, ok_term, ok_vote, M.elect_of(nd), x1, x2, rest, hal, hvi, w)

# EndVote: a new leader. Its term has no win yet (law 6, and its own
# candidacy), so the table has no record of that term.
def f_win(+self: M.Host, +t: Nat, +v: M.Vote, +l: List<&2, M.Entry>, +r: M.Role, +ld: Maybe<&2, M.Host>, +f: Bool,
  +c: Nat, +p: Maybe<&2, M.Entry>, +e: M.Elect, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer,
  +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>, +tb: List<&2, List<&2, M.Entry>>,
  +ok: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +hnl: S.T(noLRt(ls, t)),
  +w: FN(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, M.Ghost{gs, ls, cs, tb}, x1, x2, rest))
  -> FOut(self, M.to_leader(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, M.Ghost{gs, ls, cs, tb}, ok),
       x1, x2, rest):
  match ok:
    case True{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +lr = {M.LeaderRec{self, t, l} : M.LeaderRec}
      +wtb = fb_tb(self, nd0, tb, ls, x1, x2, rest, w)
      +wtu = and_l(TU(tb), EX1(tb, ls), wtb)
      +wex = and_r(TU(tb), EX1(tb, ls), wtb)
      +noep = ex1_noep(tb, ls, t, wex, hnl)
      +wtc = ni_tc(self, nd0, tb, ls, fb_ni(self, nd0, tb, ls, x1, x2, rest, w))
      +hown = or_l(M.Host.eq(self, self) && Nat.is_eq(t, t), hasLRh(ls, self, t),
                and_i(M.Host.eq(self, self), Nat.is_eq(t, t), heq_refl(self), eq_refl(t)))
      +en = {M.Entry{t, M.tlen(tb), M.NewLeader{}} : M.Entry}
      +tcz = tc_new(tb, en, l, {==}, wtc)
      fb_mk(self, M.Node{M.Disk{t, v, en <> l}, M.Mem{M.Leader{}, Some{self}, True{}, 0n, None{}, e, M.new_peer(), M.new_peer(), M.new_peer()}},
        M.tadd(tb, en <> l), lr <> ls, x1, x2, rest,
        and_i(TU(M.tadd(tb, en <> l)), EX1(M.tadd(tb, en <> l), lr <> ls),
          uq_add(tb, en <> l, wtu, noep_nd(en <> l, tb, noep)),
          ex1_add(tb, lr <> ls, en <> l, ex1_lead(tb, lr, ls, wex), or_l(Nat.is_eq(t, t), hasLR(ls, t), eq_refl(t)))),
        and_i(TC(M.tadd(tb, en <> l), en <> l), LI(self, t, en <> l, None{}, M.tadd(tb, en <> l), lr <> ls) && True{}, tcz,
          and_i(LI(self, t, en <> l, None{}, M.tadd(tb, en <> l), lr <> ls), True{},
            and_i(TC(M.tadd(tb, en <> l), en <> l), CHt(M.tadd(tb, en <> l), t, en <> l) && hasLRh(lr <> ls, self, t), tcz,
              and_i(CHt(M.tadd(tb, en <> l), t, en <> l), hasLRh(lr <> ls, self, t),
                cht_add(tb, t, en <> l, en <> l, cht_none(tb, t, en <> l, noep),
                  imp_yes(Nat.is_eq(t, t), suf(en <> l, en <> l), suf_refl(en <> l))),
                hown)),
            Unit{})),
        ni_lr(M.other1(self), x1, M.tadd(tb, en <> l), ls, self, t, l, ne1(self),
          ni_add(M.other1(self), x1, tb, ls, en <> l,
            +y => neq_nsym(M.term_of(x1), t, hlr_ne(ls, M.term_of(x1), t, hlrh_hlr(ls, M.other1(self), M.term_of(x1), y), hnl)),
            fb_x1(self, nd0, tb, ls, x1, x2, rest, w))),
        ni_lr(M.other2(self), x2, M.tadd(tb, en <> l), ls, self, t, l, ne2(self),
          ni_add(M.other2(self), x2, tb, ls, en <> l,
            +y => neq_nsym(M.term_of(x2), t, hlr_ne(ls, M.term_of(x2), t, hlrh_hlr(ls, M.other2(self), M.term_of(x2), y), hnl)),
            fb_x2(self, nd0, tb, ls, x1, x2, rest, w))),
        mn_add(rest, tb, en <> l, fb_mn(self, nd0, tb, ls, x1, x2, rest, w)))
    case False{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +lr = {M.LeaderRec{self, t, l} : M.LeaderRec}
      +wtb = fb_tb(self, nd0, tb, ls, x1, x2, rest, w)
      +wtu = and_l(TU(tb), EX1(tb, ls), wtb)
      +wex = and_r(TU(tb), EX1(tb, ls), wtb)
      +noep = ex1_noep(tb, ls, t, wex, hnl)
      +wtc = ni_tc(self, nd0, tb, ls, fb_ni(self, nd0, tb, ls, x1, x2, rest, w))
      +hown = or_l(M.Host.eq(self, self) && Nat.is_eq(t, t), hasLRh(ls, self, t),
                and_i(M.Host.eq(self, self), Nat.is_eq(t, t), heq_refl(self), eq_refl(t)))
      fb_mk(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, Some{self}, True{}, 0n, None{}, e, M.new_peer(), M.new_peer(), M.new_peer()}},
        tb, lr <> ls, x1, x2, rest,
        and_i(TU(tb), EX1(tb, lr <> ls), wtu, ex1_lead(tb, lr, ls, wex)),
        and_i(TC(tb, l), LI(self, t, l, None{}, tb, lr <> ls) && True{}, wtc,
          and_i(LI(self, t, l, None{}, tb, lr <> ls), True{},
            and_i(TC(tb, l), CHt(tb, t, l) && hasLRh(lr <> ls, self, t), wtc,
              and_i(CHt(tb, t, l), hasLRh(lr <> ls, self, t), cht_none(tb, t, l, noep), hown)),
            Unit{})),
        ni_lr(M.other1(self), x1, tb, ls, self, t, l, ne1(self), fb_x1(self, nd0, tb, ls, x1, x2, rest, w)),
        ni_lr(M.other2(self), x2, tb, ls, self, t, l, ne2(self), fb_x2(self, nd0, tb, ls, x1, x2, rest, w)),
        fb_mn(self, nd0, tb, ls, x1, x2, rest, w))

def f_endvote_won(+self: M.Host, nd: M.Node, gh: M.Ghost, +ok: Bool, won: Bool, cand: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  hnl: S.T(S.imp(won, noLRt(gls(gh), M.term_of(nd)))), +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.endvote_won(self, nd, gh, ok, won, cand), x1, x2, rest):
  match nd gh won cand:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.Ghost{+gs, +ls, +cs, +tb} True{} c0:
      f_win(self, t, v, l, r, ld, f, c, p, e, pa, pb, pc, gs, ls, cs, tb, ok, x1, x2, rest, hnl, w)
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} +gh0 False{} True{}:
      fn_node(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}},
        M.to_follower(M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, None{}), gh0, x1, x2, rest, w,
        +y => ni_fol(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gtb(gh0), gls(gh0), None{}, y))
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} gh0 False{} False{}:
      w

def f_endvote_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, +ok: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +hb: S.T(BN(self, e, ggs(gh))),
  +hal: S.T(AL(gls(gh), ggs(gh))), +hpw: S.T(PW(ggs(gh))), +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.endvote_go(self, nd, gh, ok, e), x1, x2, rest):
  match nd e:
    case M.Node{M.Disk{+t0, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e0, +pa, +pb, +pc}} M.Voting{+t, +vs}:
      +nd0 = {M.Node{M.Disk{t0, v, l}, M.Mem{r, ld, f, c, p, e0, pa, pb, pc}} : M.Node}
      +tb = gtb(gh)
      +ls = gls(gh)
      +gs = ggs(gh)
      +hcand = and_r(S.imp(M.is_leader(r), LI(self, t0, l, p, tb, ls)), S.imp(M.is_candidate(r), noLR(ls, self, t0)),
                 and_r(TC(tb, l), S.imp(M.is_leader(r), LI(self, t0, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, self, t0)),
                   fb_ni(self, nd0, tb, ls, x1, x2, rest, w)))
      f_endvote_won(self, M.set_elect(nd0, M.Idle{}), gh, ok,
        (M.is_candidate(r) && Nat.is_eq(t0, t)) && Nat.is_ge(1n+M.hlen(vs), 2n),
        M.is_candidate(r) && Nat.is_eq(t0, t),
        x1, x2, rest,
        imp_from((M.is_candidate(r) && Nat.is_eq(t0, t)) && Nat.is_ge(1n+M.hlen(vs), 2n), noLRt(ls, t0),
          +y => nolrt_of(ls, gs, self, t0, hal,
            imp_e((M.is_candidate(r) && Nat.is_eq(t0, t)) && Nat.is_ge(1n+M.hlen(vs), 2n), HG(gs, self, t0),
              won_at(self, r, t0, t, vs, gs, hb), y),
            hpw,
            imp_e(M.is_candidate(r), noLR(ls, self, t0), hcand,
              and_l(M.is_candidate(r), Nat.is_eq(t0, t),
                and_l(M.is_candidate(r) && Nat.is_eq(t0, t), Nat.is_ge(1n+M.hlen(vs), 2n), y))))),
        f_set_elect(self, nd0, gh, M.Idle{}, x1, x2, rest, w))
    case nd1 M.Idle{}:
      w
    case nd1 M.PreVoting{t, g, leads}:
      w

# Send: a leader's request is good (mok_append)
def ni_lead_tc(+h: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  w: S.T(NI(h, nd, tb, ls)), hl: S.T(M.is_leader(M.role_of(nd))))
  -> S.T(TC(tb, M.ext(M.pending_of(nd), M.log_of(nd)))):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, pa, pb, pc}}:
      and_l(TC(tb, M.ext(p, l)), CHt(tb, t, M.ext(p, l)) && hasLRh(ls, h, t),
        imp_e(M.is_leader(r), LI(h, t, l, p, tb, ls),
          and_l(S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)), S.imp(M.is_candidate(r), noLR(ls, h, t)),
            and_r(TC(tb, l), S.imp(M.is_leader(r), LI(h, t, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, h, t)), w)),
          hl))

def f_send_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +to: M.Host, +k: Nat, go: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, hl: S.T(S.imp(go, M.is_leader(M.role_of(nd)))),
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.send_go(self, nd, gh, to, k, go), x1, x2, rest):
  match go:
    case True{}:
      and_i(mok(gtb(gh), M.mk_append(self, nd, to, k)) && True{}, FB(self, nd, gtb(gh), gls(gh), x1, x2, rest),
        and_i(mok(gtb(gh), M.mk_append(self, nd, to, k)), True{},
          mok_append(gtb(gh), self, nd, to, k,
            ni_lead_tc(self, nd, gtb(gh), gls(gh), fb_ni(self, nd, gtb(gh), gls(gh), x1, x2, rest, w), hl)),
          Unit{}),
        w)
    case False{}:
      w

def f_send(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +to: M.Host, +k: Nat,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.on_send(self, nd, gh, to, k), x1, x2, rest):
  f_send_go(self, nd, gh, to, k, M.is_leader(M.role_of(nd)) && Bool.not(M.Host.eq(to, self)), x1, x2, rest,
    imp_from(M.is_leader(M.role_of(nd)) && Bool.not(M.Host.eq(to, self)), M.is_leader(M.role_of(nd)),
      +y => and_l(M.is_leader(M.role_of(nd)), Bool.not(M.Host.eq(to, self)), y)),
    w)

# ClientWrite: a leader's new entry; every other leader leads another term
# (laws 2 and 6), so the new record leaves their part alone
def f_write_new(+self: M.Host, +t: Nat, +v: M.Vote, +l: List<&2, M.Entry>, +ld: Maybe<&2, M.Host>, +f: Bool,
  +c: Nat, +e: M.Elect, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer,
  +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>, +tb: List<&2, List<&2, M.Entry>>,
  +req: Nat, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +hal: S.T(AL(ls, gs)), +hpw: S.T(PW(gs)),
  +w: FN(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}}, M.Ghost{gs, ls, cs, tb}, x1, x2, rest))
  -> FOut(self, M.write_go(M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}}, M.Ghost{gs, ls, cs, tb},
       req, True{}), x1, x2, rest):
  +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}} : M.Node}
  +en = {M.Entry{t, M.tlen(tb), M.Write{req}} : M.Entry}
  +wtb = fb_tb(self, nd0, tb, ls, x1, x2, rest, w)
  +wtu = and_l(TU(tb), EX1(tb, ls), wtb)
  +wex = and_r(TU(tb), EX1(tb, ls), wtb)
  +wni = fb_ni(self, nd0, tb, ls, x1, x2, rest, w)
  +wtc = and_l(TC(tb, l), LI(self, t, l, None{}, tb, ls) && True{}, wni)
  +wli = and_l(LI(self, t, l, None{}, tb, ls), True{}, and_r(TC(tb, l), LI(self, t, l, None{}, tb, ls) && True{}, wni))
  +wr = and_r(TC(tb, l), CHt(tb, t, l) && hasLRh(ls, self, t), wli)
  +wch = and_l(CHt(tb, t, l), hasLRh(ls, self, t), wr)
  +whl = and_r(CHt(tb, t, l), hasLRh(ls, self, t), wr)
  fb_mk(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, Some{en}, e, pa, pb, pc}},
    M.tadd(tb, en <> l), ls, x1, x2, rest,
    and_i(TU(M.tadd(tb, en <> l)), EX1(M.tadd(tb, en <> l), ls),
      uq_add(tb, en <> l, wtu, cht_nd(tb, en, l, wch)),
      ex1_add(tb, ls, en <> l, wex, hlrh_hlr(ls, self, t, whl))),
    and_i(TC(M.tadd(tb, en <> l), l), LI(self, t, l, Some{en}, M.tadd(tb, en <> l), ls) && True{},
      tc_add(tb, l, en <> l, wtc),
      and_i(LI(self, t, l, Some{en}, M.tadd(tb, en <> l), ls), True{},
        and_i(TC(M.tadd(tb, en <> l), en <> l), CHt(M.tadd(tb, en <> l), t, en <> l) && hasLRh(ls, self, t),
          tc_new(tb, en, l, {==}, wtc),
          and_i(CHt(M.tadd(tb, en <> l), t, en <> l), hasLRh(ls, self, t),
            cht_add(tb, t, en <> l, en <> l, cht_cons(tb, t, en, l, wch),
              imp_yes(Nat.is_eq(t, t), suf(en <> l, en <> l), suf_refl(en <> l))),
            whl)),
        Unit{})),
    ni_add(M.other1(self), x1, tb, ls, en <> l,
      +y => neq_nsym(M.term_of(x1), t,
        dl_ne(ls, gs, M.other1(self), M.term_of(x1), self, t, hal, hpw, y, whl, neq_sym(self, M.other1(self), ne1(self)))),
      fb_x1(self, nd0, tb, ls, x1, x2, rest, w)),
    ni_add(M.other2(self), x2, tb, ls, en <> l,
      +y => neq_nsym(M.term_of(x2), t,
        dl_ne(ls, gs, M.other2(self), M.term_of(x2), self, t, hal, hpw, y, whl, neq_sym(self, M.other2(self), ne2(self)))),
      fb_x2(self, nd0, tb, ls, x1, x2, rest, w)),
    mn_add(rest, tb, en <> l, fb_mn(self, nd0, tb, ls, x1, x2, rest, w)))

def f_write(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +req: Nat, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +hal: S.T(AL(gls(gh), ggs(gh))), +hpw: S.T(PW(ggs(gh))), +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.on_write(nd, gh, req), x1, x2, rest):
  match nd gh:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{M.Leader{}, +ld, +f, +c, None{}, +e, +pa, +pb, +pc}} M.Ghost{+gs, +ls, +cs, +tb}:
      bool_case(M.has_req(l, req),
        z => FOut(self, M.write_go(M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}},
               M.Ghost{gs, ls, cs, tb}, req, Bool.not(z)), x1, x2, rest),
        +y => w,
        +y => f_write_new(self, t, v, l, ld, f, c, e, pa, pb, pc, gs, ls, cs, tb, req, x1, x2, rest, hal, hpw, w))
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, Some{x}, e, pa, pb, pc}} gh0:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}} gh0:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}} gh0:
      w

# ConfirmOk: the pending write moves into the log; the leader's part is the same list
def f_confirm(+self: M.Host, +nd: M.Node, +gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.on_confirm_ok(self, nd, gh), x1, x2, rest):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{M.Leader{}, +ld, +f, +c, Some{+x}, +e, +pa, +pb, +pc}}:
      f_advance(self, M.Node{M.Disk{t, v, x <> l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}}, gh, x1, x2, rest,
        fn_node(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, Some{x}, e, pa, pb, pc}},
          M.Node{M.Disk{t, v, x <> l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}}, gh, x1, x2, rest, w,
          +y => and_i(TC(gtb(gh), x <> l), LI(self, t, x <> l, None{}, gtb(gh), gls(gh)) && True{},
            and_l(TC(gtb(gh), x <> l), CHt(gtb(gh), t, x <> l) && hasLRh(gls(gh), self, t),
              and_l(LI(self, t, l, Some{x}, gtb(gh), gls(gh)), True{},
                and_r(TC(gtb(gh), l), LI(self, t, l, Some{x}, gtb(gh), gls(gh)) && True{}, y))),
            and_i(LI(self, t, x <> l, None{}, gtb(gh), gls(gh)), True{},
              and_l(LI(self, t, l, Some{x}, gtb(gh), gls(gh)), True{},
                and_r(TC(gtb(gh), l), LI(self, t, l, Some{x}, gtb(gh), gls(gh)) && True{}, y)),
              Unit{}))))
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}}:
      w

def f_fail_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, +ok: Bool, go: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.fail_go(nd, gh, ok, go), x1, x2, rest):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      f_bf(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, 1n+t, None{}, ok, x1, x2, rest, w)
    case nd0 False{}:
      w

def f_lead_go(+self: M.Host, +nd: M.Node, gh: M.Ghost, go: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.lead_go(self, nd, gh, go), x1, x2, rest):
  match go:
    case True{}:
      f_advance(self, nd, gh, x1, x2, rest, w)
    case False{}:
      w

def f_stepdown_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, go: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.stepdown_go(nd, gh, go), x1, x2, rest):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      f_bf(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, t, None{}, True{}, x1, x2, rest, w)
    case nd0 False{}:
      w

def f_noanswer_go(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +to: M.Host, go: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.noanswer_go(nd, gh, to, go), x1, x2, rest):
  match go:
    case True{}:
      f_set_peer_of(self, nd, gh, to, M.Peer{None{}, M.peer_resync(M.peer_of(M.mem_of(nd), to))}, x1, x2, rest, w)
    case False{}:
      w

def f_expire(-self: M.Host, nd: M.Node, -gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.skip(M.set_quiet(nd), gh), x1, x2, rest):
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      w

def f_crash(+self: M.Host, +nd: M.Node, +gh: M.Ghost, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.skip(M.Node{M.disk_of(nd), M.fresh_mem()}, gh), x1, x2, rest):
  fn_node(self, nd, M.Node{M.disk_of(nd), M.fresh_mem()}, gh, x1, x2, rest, w,
    +y => ni_crash(self, nd, gtb(gh), gls(gh), y))

def f_handle(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +inp: M.Inp, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +hal: S.T(AL(gls(gh), ggs(gh))), +hpw: S.T(PW(ggs(gh))),
  +hvi: S.T(VI(self, M.term_of(nd), M.vote_of(nd), ggs(gh))), +hb: S.T(BN(self, M.elect_of(nd), ggs(gh))),
  +w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.handle(self, nd, gh, inp), x1, x2, rest):
  match inp:
    case M.Timeout{}:
      f_timeout(self, nd, gh, x1, x2, rest, w)
    case M.Campaign{ok_term, ok_vote}:
      f_campaign(self, nd, gh, ok_term, ok_vote, x1, x2, rest, hal, hvi, w)
    case M.EndVote{+ok}:
      f_endvote_go(self, nd, gh, ok, M.elect_of(nd), x1, x2, rest, hb, hal, hpw, w)
    case M.Send{+to, +k}:
      f_send(self, nd, gh, to, k, x1, x2, rest, w)
    case M.ClientWrite{+req}:
      f_write(self, nd, gh, req, x1, x2, rest, hal, hpw, w)
    case M.ConfirmOk{}:
      f_confirm(self, nd, gh, x1, x2, rest, w)
    case M.ConfirmFail{+ok}:
      f_fail_go(self, nd, gh, ok, M.is_leader(M.role_of(nd)) && Bool.not(M.is_none_entry(M.pending_of(nd))),
        x1, x2, rest, w)
    case M.Advance{}:
      f_lead_go(self, nd, gh, M.is_leader(M.role_of(nd)), x1, x2, rest, w)
    case M.StepDown{}:
      f_stepdown_go(self, nd, gh, M.is_leader(M.role_of(nd)), x1, x2, rest, w)
    case M.NoAnswer{+to}:
      f_noanswer_go(self, nd, gh, to, M.is_leader(M.role_of(nd)), x1, x2, rest, w)
    case M.Expire{}:
      f_expire(self, nd, gh, x1, x2, rest, w)
    case M.Crash{}:
      f_crash(self, nd, gh, x1, x2, rest, w)

# handle_vote: a vote changes the vote slot and the votes, which FN does not read
def f_vote_store(-self: M.Host, nd: M.Node, gh: M.Ghost, -from: M.Host, -asked: Nat,
  -clog: List<&2, M.Entry>, stored: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.vote_store(self, nd, gh, from, asked, clog, stored), x1, x2, rest):
  match nd gh stored:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.Ghost{gs, ls, cs, tb} True{}:
      w
    case nd0 gh0 False{}:
      w

def f_vote_check(+self: M.Host, +nd: M.Node, gh: M.Ghost, +from: M.Host, +asked: Nat,
  -clog: List<&2, M.Entry>, +ok2: Bool, can: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.vote_check(self, nd, gh, from, asked, clog, ok2, can), x1, x2, rest):
  match can:
    case True{}:
      f_vote_store(self, nd, gh, from, asked, clog, ok2 && Nat.is_eq(M.term_of(nd), asked), x1, x2, rest, w)
    case False{}:
      w

def f_vote_stale(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat,
  -clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +utd: Bool, stale: Bool, -x1: M.Node, -x2: M.Node,
  -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.vote_stale(self, nd, gh, from, asked, clog, ok1, ok2, utd, stale), x1, x2, rest):
  match stale:
    case True{}:
      w
    case False{}:
      +up = Nat.is_gt(asked, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, up, M.become_follower(nd, asked, None{}, ok1), nd)
      f_vote_check(self, nd1, gh, from, asked, clog, ok2,
        utd && M.vote_free(M.voted_for(M.vote_of(nd1), asked), from), x1, x2, rest,
        pick_case(M.Node, z => FN(self, z, gh, x1, x2, rest), up, M.become_follower(nd, asked, None{}, ok1), nd,
          +hc => f_bf(self, nd, gh, asked, None{}, ok1, x1, x2, rest, w),
          +hn => w))

def f_vote_pre(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2), x1, x2, rest):
  match pre:
    case True{}:
      w
    case False{}:
      f_vote_stale(self, nd, gh, from, asked, clog, ok1, ok2,
        M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)), Nat.is_lt(asked, M.term_of(nd)),
        x1, x2, rest, w)

def f_alive_rep(-self: M.Host, -nd: M.Node, -gh: M.Ghost, -from: M.Host, pre: Bool, -asked: Nat,
  -l: M.Host, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.Out{nd, [M.VoteRep{self, from, pre, asked, M.term_of(nd), False{}, Some{l}}], gh}, x1, x2, rest):
  match pre:
    case True{}:
      w
    case False{}:
      w

def f_vote_alive(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, live: Bool, ld: Maybe<&2, M.Host>,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.vote_alive(self, nd, gh, from, pre, asked, clog, ok1, ok2, live, ld), x1, x2, rest):
  match live ld:
    case True{} Some{l}:
      f_alive_rep(self, nd, gh, from, pre, asked, l, x1, x2, rest, w)
    case True{} None{}:
      f_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, x1, x2, rest, w)
    case False{} ld0:
      f_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, x1, x2, rest, w)

def f_vote(+self: M.Host, nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.handle_vote(self, nd, gh, from, pre, asked, clog, ok1, ok2), x1, x2, rest):
  match nd:
    case M.Node{+d, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      f_vote_alive(self, M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, from, pre, asked, clog, ok1, ok2,
        M.alive(M.Mem{r, ld, f, c, p, e, pa, pb, pc}), ld, x1, x2, rest, w)

# answers to (pre-)votes
def f_prerep_count(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, higher: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.prerep_count(nd, gh, rterm, granted, ok1, t, g, leads, higher), x1, x2, rest):
  match higher:
    case True{}:
      f_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w)
    case False{}:
      f_set_elect(self, nd, gh, M.PreVoting{t, Bool.pick(Nat, granted, 1n+g, g), leads}, x1, x2, rest, w)

def f_prerep_leads(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, someone: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.prerep_leads(nd, gh, rterm, granted, ok1, t, g, leads, someone), x1, x2, rest):
  match someone:
    case True{}:
      f_set_elect(self, M.become_follower(nd, rterm, None{}, ok1), gh, M.PreVoting{t, g, True{}}, x1, x2, rest,
        f_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w))
    case False{}:
      f_prerep_count(self, nd, gh, rterm, granted, ok1, t, g, leads, Nat.is_gt(rterm, M.term_of(nd)), x1, x2, rest, w)

def f_prerep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +g: Nat, +leads: Bool, mine: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, mine), x1, x2, rest):
  match mine:
    case True{}:
      f_prerep_leads(self, nd, gh, rterm, granted, ok1, t, g, leads,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)), x1, x2, rest, w)
    case False{}:
      w

def f_voterep_count(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, higher: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.voterep_count(nd, gh, from, rterm, granted, ok1, t, vs, higher), x1, x2, rest):
  match higher:
    case True{}:
      f_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w)
    case False{}:
      f_set_elect(self, nd, gh, M.Voting{t, Bool.pick(List<&2, M.Host>, granted, from <> vs, vs)}, x1, x2, rest, w)

def f_voterep_leads(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, someone: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.voterep_leads(nd, gh, from, rterm, granted, ok1, t, vs, someone), x1, x2, rest):
  match someone:
    case True{}:
      f_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w)
    case False{}:
      f_voterep_count(self, nd, gh, from, rterm, granted, ok1, t, vs, Nat.is_gt(rterm, M.term_of(nd)), x1, x2, rest, w)

def f_voterep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, mine: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs, mine), x1, x2, rest):
  match mine:
    case True{}:
      f_voterep_leads(self, nd, gh, from, rterm, granted, ok1, t, vs,
        M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd)), x1, x2, rest, w)
    case False{}:
      w

def f_vote_rep_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +rterm: Nat, +granted: Bool, +ldr: Maybe<&2, M.Host>, +ok1: Bool, e: M.Elect,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.on_vote_rep_go(self, nd, gh, from, pre, asked, rterm, granted, ldr, ok1, e), x1, x2, rest):
  match e:
    case M.Idle{}:
      w
    case M.PreVoting{+t, +g, +leads}:
      f_prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, pre && Nat.is_eq(asked, t), x1, x2, rest, w)
    case M.Voting{+t, +vs}:
      f_voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs,
        Bool.not(pre) && Nat.is_eq(asked, t), x1, x2, rest, w)

# handle_append: the follower's new log is a chain of records (g_afl)
def bf_fol(nd: M.Node, -t2: Nat, -ld: Maybe<&2, M.Host>, ok: Bool)
  -> S.T(M.is_follower(M.role_of(M.become_follower(nd, t2, ld, ok)))):
  match nd ok:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} True{}:
      Unit{}
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} False{}:
      Unit{}

def fol_sc(nd: M.Node, -h: M.Host, hf: S.T(M.is_follower(M.role_of(nd))))
  -> S.T(M.is_follower(M.role_of(M.set_contact(nd, h)))):
  match nd:
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      hf

def f_append_done(+self: M.Host, nd: M.Node, +gh: M.Ghost, -from: M.Host, -their: Nat, res: M.AppRes,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, hr: S.T(TC(gtb(gh), res_log(res))),
  hf: S.T(M.is_follower(M.role_of(nd))), +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.append_done(self, nd, gh, from, their, res), x1, x2, rest):
  match nd res:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{M.Follower{}, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.AppRes{rok, rr, +xs}:
      fb_set(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}},
        M.Node{M.Disk{t, v, xs}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}}, gtb(gh), gls(gh), x1, x2, rest, w,
        and_i(TC(gtb(gh), xs), True{}, hr, Unit{}))
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}} M.AppRes{rok, rr, xs}:
      Empty.absurd(FOut(self, M.append_done(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}},
        gh, from, their, M.AppRes{rok, rr, xs}), x1, x2, rest), hf)
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, p, e, pa, pb, pc}} M.AppRes{rok, rr, xs}:
      Empty.absurd(FOut(self, M.append_done(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, p, e, pa, pb, pc}},
        gh, from, their, M.AppRes{rok, rr, xs}), x1, x2, rest), hf)

def f_append_resync(+self: M.Host, +nd: M.Node, +gh: M.Ghost, -from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +base: List<&2, M.Entry>, +ok2: Bool, resync: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +hm: S.T(S.imp(Bool.not(resync), TC(gtb(gh), M.app(es, base)) && (Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid)))),
  hf: S.T(M.is_follower(M.role_of(nd))), +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.append_resync(self, nd, gh, from, their, prev, pid, es, ok2, resync), x1, x2, rest):
  match resync:
    case True{}:
      w
    case False{}:
      f_append_done(self, nd, gh, from, their, M.append_from_leader(M.log_of(nd), M.term_of(nd), prev, pid, es, ok2),
        x1, x2, rest,
        g_afl(gtb(gh), M.log_of(nd), M.term_of(nd), prev, base, pid, es, ok2,
          ni_tc(self, nd, gtb(gh), gls(gh), fb_ni(self, nd, gtb(gh), gls(gh), x1, x2, rest, w)),
          and_l(Nat.is_eq(M.len(base), prev), M.opt_eq(M.head_id(base), pid),
            and_r(TC(gtb(gh), M.app(es, base)), Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid), hm)),
          and_r(Nat.is_eq(M.len(base), prev), M.opt_eq(M.head_id(base), pid),
            and_r(TC(gtb(gh), M.app(es, base)), Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid), hm)),
          and_l(TC(gtb(gh), M.app(es, base)), Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid), hm)),
        hf, w)

def f_append_stored(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, -their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +base: List<&2, M.Entry>, +resync: Bool, +ok2: Bool, notstored: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +hm: S.T(S.imp(Bool.not(resync), TC(gtb(gh), M.app(es, base)) && (Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid)))),
  hf: S.T(M.is_follower(M.role_of(nd))), +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.append_stored(self, nd, gh, from, their, prev, pid, es, resync, ok2, notstored), x1, x2, rest):
  match notstored:
    case True{}:
      w
    case False{}:
      f_append_resync(self, M.set_contact(nd, from), gh, from, their, prev, pid, es, base, ok2, resync, x1, x2, rest,
        hm, fol_sc(nd, from, hf), f_set_contact(self, nd, gh, from, x1, x2, rest, w))

def f_append_stale(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +base: List<&2, M.Entry>, +resync: Bool, +ok1: Bool, +ok2: Bool,
  stale: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>,
  +hm: S.T(S.imp(Bool.not(resync), TC(gtb(gh), M.app(es, base)) && (Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid)))),
  +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.append_stale(self, nd, gh, from, their, prev, pid, es, resync, ok1, ok2, stale), x1, x2, rest):
  match stale:
    case True{}:
      w
    case False{}:
      +nf = Bool.not(M.is_follower(M.role_of(nd)))
      +need = (nf || Bool.not(M.leader_is(M.leader_of(nd), from))) || Nat.is_gt(their, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, need, M.become_follower(nd, their, Some{from}, ok1), nd)
      f_append_stored(self, nd1, gh, from, their, prev, pid, es, base, resync, ok2, Nat.is_lt(M.term_of(nd1), their),
        x1, x2, rest, hm,
        pick_case(M.Node, z => S.T(M.is_follower(M.role_of(z))), need, M.become_follower(nd, their, Some{from}, ok1), nd,
          +y => bf_fol(nd, their, Some{from}, ok1),
          +y => not_not(M.is_follower(M.role_of(nd)),
            nor_l(nf, Bool.not(M.leader_is(M.leader_of(nd), from)),
              nor_l(nf || Bool.not(M.leader_is(M.leader_of(nd), from)), Nat.is_gt(their, M.term_of(nd)), y)))),
        pick_case(M.Node, z => FN(self, z, gh, x1, x2, rest), need, M.become_follower(nd, their, Some{from}, ok1), nd,
          +y => f_bf(self, nd, gh, their, Some{from}, ok1, x1, x2, rest, w),
          +y => w))

# the leader reads an append's answer
def f_rep_cont(-self: M.Host, +nd: M.Node, -gh: M.Ghost, +from: M.Host, -hseq: Nat, -r: M.Reason, cont: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.rep_cont(nd, gh, from, hseq, r, cont), x1, x2, rest):
  match cont:
    case True{}:
      f_set_peer_of(self, nd, gh, from, M.Peer{Some{hseq}, M.peer_resync(M.peer_of(M.mem_of(nd), from))}, x1, x2, rest, w)
    case False{}:
      f_set_peer_of(self, nd, gh, from, M.Peer{None{}, M.is_behind(r) || M.is_diverged(r)}, x1, x2, rest, w)

def f_rep_ok(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +hseq: Nat, +r: M.Reason,
  +hid: Maybe<&2, Nat>, ok: Bool, -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.rep_ok(self, nd, gh, from, hseq, r, hid, ok), x1, x2, rest):
  match ok:
    case True{}:
      f_advance(self, M.set_peer_of(nd, from, M.Peer{Some{hseq}, False{}}), gh, x1, x2, rest,
        f_set_peer_of(self, nd, gh, from, M.Peer{Some{hseq}, False{}}, x1, x2, rest, w))
    case False{}:
      f_rep_cont(self, nd, gh, from, hseq, r, M.is_behind(r) && M.can_continue(M.log_of(nd), hseq, hid), x1, x2, rest, w)

def f_rep_higher(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, higher: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, higher), x1, x2, rest):
  match higher:
    case True{}:
      f_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w)
    case False{}:
      f_rep_ok(self, nd, gh, from, hseq, r, hid, ok, x1, x2, rest, w)

def f_rep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, mine: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, +w: FN(self, nd, gh, x1, x2, rest))
  -> FOut(self, M.rep_mine(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, mine), x1, x2, rest):
  match mine:
    case True{}:
      f_rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, Nat.is_gt(rterm, M.term_of(nd)), x1, x2, rest, w)
    case False{}:
      w

def f_recv(+self: M.Host, +nd: M.Node, +gh: M.Ghost, m: M.Msg, +ok1: Bool, +ok2: Bool,
  -x1: M.Node, -x2: M.Node, -rest: List<&2, M.Msg>, hm: S.T(mok(gtb(gh), m)),
  +w: FN(self, nd, gh, x1, x2, rest)) -> FOut(self, M.recv(self, nd, gh, m, ok1, ok2), x1, x2, rest):
  match m:
    case M.VoteReq{from, to, pre, t, clog}:
      f_vote(self, nd, gh, from, pre, t, clog, ok1, ok2, x1, x2, rest, w)
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      f_vote_rep_go(self, nd, gh, from, pre, asked, t, granted, ldr, ok1, M.elect_of(nd), x1, x2, rest, w)
    case M.AppReq{from, to, +t, prev, pid, es, resync, base}:
      f_append_stale(self, nd, gh, from, t, prev, pid, es, base, resync, ok1, ok2,
        Nat.is_lt(t, M.term_of(nd)), x1, x2, rest, hm, w)
    case M.AppRep{from, to, asked, t, ok, r, hseq, hid}:
      f_rep_mine(self, nd, gh, from, t, ok, r, hseq, hid, ok1,
        M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked), x1, x2, rest, w)

# Law 7 over whole states
# -----------------------

def INV7(s: M.St) -> Bool:
  M.St{a, b, c, net, M.Ghost{gs, +ls, cs, +tb}} = s
  TB(tb, ls) && (NI(M.HA{}, a, tb, ls) && (NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb))))

def fb_rest(+self: M.Host, +nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  +x1: M.Node, +x2: M.Node, -r1: List<&2, M.Msg>, -r2: List<&2, M.Msg>,
  +w: S.T(FB(self, nd, tb, ls, x1, x2, r1)), h: S.T(MN(r2, tb))) -> S.T(FB(self, nd, tb, ls, x1, x2, r2)):
  fb_mk(self, nd, tb, ls, x1, x2, r2, fb_tb(self, nd, tb, ls, x1, x2, r1, w), fb_ni(self, nd, tb, ls, x1, x2, r1, w),
    fb_x1(self, nd, tb, ls, x1, x2, r1, w), fb_x2(self, nd, tb, ls, x1, x2, r1, w), h)

# the state invariant, seen from the laptop that acts, with the network rest
def f7_j(+s: M.St, +n: M.Host, -rest: List<&2, M.Msg>, +w: S.T(INV7(s)), h: S.T(MN(rest, gtb(M.gh_of(s)))))
  -> FN(n, M.get(s, n), M.gh_of(s), M.get(s, M.other1(n)), M.get(s, M.other2(n)), rest):
  match s n:
    case M.St{+a, +b, +c, net, M.Ghost{gs, +ls, cs, +tb}} M.HA{}:
      fb_rest(M.HA{}, a, tb, ls, b, c, net, rest, w, h)
    case M.St{+a, +b, +c, net, M.Ghost{gs, +ls, cs, +tb}} M.HB{}:
      fb_rest(M.HB{}, b, tb, ls, a, c, net, rest,
        sw12(TB(tb, ls), NI(M.HA{}, a, tb, ls), NI(M.HB{}, b, tb, ls), NI(M.HC{}, c, tb, ls) && MN(net, tb), w), h)
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}} M.HC{}:
      fb_rest(M.HC{}, c, tb, ls, a, b, net, rest,
        rot5(TB(tb, ls), NI(M.HA{}, a, tb, ls), NI(M.HB{}, b, tb, ls), NI(M.HC{}, c, tb, ls), MN(net, tb), w), h)

def mn_app(ms: List<&2, M.Msg>, +rest: List<&2, M.Msg>, +tb: List<&2, List<&2, M.Entry>>, +w1: S.T(MN(ms, tb)),
  w2: S.T(MN(rest, tb))) -> S.T(MN(M.mapp(ms, rest), tb)):
  match ms:
    case Nil{}:
      w2
    case +m <> +r:
      and_i(mok(tb, m), MN(M.mapp(r, rest), tb), and_l(mok(tb, m), MN(r, tb), w1),
        mn_app(r, rest, tb, and_r(mok(tb, m), MN(r, tb), w1), w2))

# and back, once the laptop's step is done: its messages join the network
def f7_inv(+s: M.St, +n: M.Host, o: M.Out, +rest: List<&2, M.Msg>,
  +w: FOut(n, o, M.get(s, M.other1(n)), M.get(s, M.other2(n)), rest)) -> S.T(INV7(M.run(s, n, o, rest))):
  match s n o:
    case M.St{a, +b, +c, net, gh0} M.HA{} M.Out{+nd, +msgs, M.Ghost{gs, +ls, cs, +tb}}:
      +wb = and_r(MN(msgs, tb), FB(M.HA{}, nd, tb, ls, b, c, rest), w)
      fb_rest(M.HA{}, nd, tb, ls, b, c, rest, M.mapp(msgs, rest), wb,
        mn_app(msgs, rest, tb, and_l(MN(msgs, tb), FB(M.HA{}, nd, tb, ls, b, c, rest), w),
          fb_mn(M.HA{}, nd, tb, ls, b, c, rest, wb)))
    case M.St{+a, b, +c, net, gh0} M.HB{} M.Out{+nd, +msgs, M.Ghost{gs, +ls, cs, +tb}}:
      +wb = and_r(MN(msgs, tb), FB(M.HB{}, nd, tb, ls, a, c, rest), w)
      sw12(TB(tb, ls), NI(M.HB{}, nd, tb, ls), NI(M.HA{}, a, tb, ls), NI(M.HC{}, c, tb, ls) && MN(M.mapp(msgs, rest), tb),
        fb_rest(M.HB{}, nd, tb, ls, a, c, rest, M.mapp(msgs, rest), wb,
          mn_app(msgs, rest, tb, and_l(MN(msgs, tb), FB(M.HB{}, nd, tb, ls, a, c, rest), w),
            fb_mn(M.HB{}, nd, tb, ls, a, c, rest, wb))))
    case M.St{+a, +b, c, net, gh0} M.HC{} M.Out{+nd, +msgs, M.Ghost{gs, +ls, cs, +tb}}:
      +wb = and_r(MN(msgs, tb), FB(M.HC{}, nd, tb, ls, a, b, rest), w)
      rot5_back(TB(tb, ls), NI(M.HA{}, a, tb, ls), NI(M.HB{}, b, tb, ls), NI(M.HC{}, nd, tb, ls), MN(M.mapp(msgs, rest), tb),
        fb_rest(M.HC{}, nd, tb, ls, a, b, rest, M.mapp(msgs, rest), wb,
          mn_app(msgs, rest, tb, and_l(MN(msgs, tb), FB(M.HC{}, nd, tb, ls, a, b, rest), w),
            fb_mn(M.HC{}, nd, tb, ls, a, b, rest, wb))))

# the network: removing, picking out or copying a message keeps MN
def mn_remove(ms: List<&2, M.Msg>, i: Nat, +tb: List<&2, List<&2, M.Entry>>, +w: S.T(MN(ms, tb)))
  -> S.T(MN(M.remove(ms, i), tb)):
  match ms i:
    case Nil{} j:
      Unit{}
    case +m <> +r 0n:
      and_r(mok(tb, m), MN(r, tb), w)
    case +m <> +r 1n+j:
      and_i(mok(tb, m), MN(M.remove(r, j), tb), and_l(mok(tb, m), MN(r, tb), w),
        mn_remove(r, j, tb, and_r(mok(tb, m), MN(r, tb), w)))

def mmaybe(m: Maybe<&2, M.Msg>, +tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match m:
    case None{}:
      True{}
    case Some{x}:
      mok(tb, x)

def mn_nth(ms: List<&2, M.Msg>, i: Nat, +tb: List<&2, List<&2, M.Entry>>, w: S.T(MN(ms, tb)))
  -> S.T(mmaybe(M.nth(ms, i), tb)):
  match ms i:
    case Nil{} j:
      Unit{}
    case +m <> +r 0n:
      and_l(mok(tb, m), MN(r, tb), w)
    case +m <> +r 1n+j:
      mn_nth(r, j, tb, and_r(mok(tb, m), MN(r, tb), w))

def mn_dup(+ms: List<&2, M.Msg>, m: Maybe<&2, M.Msg>, +tb: List<&2, List<&2, M.Entry>>, hm: S.T(mmaybe(m, tb)),
  w: S.T(MN(ms, tb))) -> S.T(MN(M.dup_go(ms, m), tb)):
  match m:
    case None{}:
      w
    case Some{+x}:
      and_i(mok(tb, x), MN(ms, tb), hm, w)

def mn_of7(+a: M.Node, +b: M.Node, +c: M.Node, +net: List<&2, M.Msg>, +tb: List<&2, List<&2, M.Entry>>,
  +ls: List<&2, M.LeaderRec>,
  w: S.T(TB(tb, ls) && (NI(M.HA{}, a, tb, ls) && (NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb))))))
  -> S.T(MN(net, tb)):
  and_r(NI(M.HC{}, c, tb, ls), MN(net, tb),
    and_r(NI(M.HB{}, b, tb, ls), NI(M.HC{}, c, tb, ls) && MN(net, tb),
      and_r(NI(M.HA{}, a, tb, ls), NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb)),
        and_r(TB(tb, ls), NI(M.HA{}, a, tb, ls) && (NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb))), w))))

def mn_net(+s: M.St, w: S.T(INV7(s))) -> S.T(MN(M.net_of(s), gtb(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}}:
      mn_of7(a, b, c, net, tb, ls, w)

def mn_rm7(+s: M.St, +i: Nat, w: S.T(INV7(s))) -> S.T(MN(M.remove(M.net_of(s), i), gtb(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}}:
      mn_remove(net, i, tb, mn_of7(a, b, c, net, tb, ls, w))

def mn_nth7(+s: M.St, +i: Nat, w: S.T(INV7(s))) -> S.T(mmaybe(M.nth(M.net_of(s), i), gtb(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}}:
      mn_nth(net, i, tb, mn_of7(a, b, c, net, tb, ls, w))

def mn_dup7(+s: M.St, +i: Nat, w: S.T(INV7(s))) -> S.T(MN(M.dup(M.net_of(s), i), gtb(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}}:
      +wn = mn_of7(a, b, c, net, tb, ls, w)
      mn_dup(net, M.nth(net, i), tb, mn_nth(net, i, tb, wn), wn)

def f7_deliver(+s: M.St, +i: Nat, +ok1: Bool, +ok2: Bool, m: Maybe<&2, M.Msg>,
  hm: S.T(mmaybe(m, gtb(M.gh_of(s)))), +w: S.T(INV7(s))) -> S.T(INV7(M.deliver(s, i, ok1, ok2, m))):
  match m:
    case None{}:
      w
    case Some{+x}:
      f7_inv(s, M.msg_to(x), M.recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2),
        M.remove(M.net_of(s), i),
        f_recv(M.msg_to(x), M.get(s, M.msg_to(x)), M.gh_of(s), x, ok1, ok2,
          M.get(s, M.other1(M.msg_to(x))), M.get(s, M.other2(M.msg_to(x))), M.remove(M.net_of(s), i),
          hm, f7_j(s, M.msg_to(x), M.remove(M.net_of(s), i), w, mn_rm7(s, i, w))))

def f7_setnet(+s: M.St, -l: List<&2, M.Msg>, +w: S.T(INV7(s)), h: S.T(MN(l, gtb(M.gh_of(s)))))
  -> S.T(INV7(M.set_net(s, l))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}}:
      +p = NI(M.HA{}, a, tb, ls)
      +q = NI(M.HB{}, b, tb, ls)
      +r = NI(M.HC{}, c, tb, ls)
      +w1 = and_r(TB(tb, ls), p && (q && (r && MN(net, tb))), w)
      +w2 = and_r(p, q && (r && MN(net, tb)), w1)
      +w3 = and_r(q, r && MN(net, tb), w2)
      and_i(TB(tb, ls), p && (q && (r && MN(l, tb))), and_l(TB(tb, ls), p && (q && (r && MN(net, tb))), w),
        and_i(p, q && (r && MN(l, tb)), and_l(p, q && (r && MN(net, tb)), w1),
          and_i(q, r && MN(l, tb), and_l(q, r && MN(net, tb), w2),
            and_i(r, MN(l, tb), and_l(r, MN(net, tb), w3), h))))

# the facts from laws 2 and 6 that a laptop's step uses
def inv6_al(+s: M.St, w: S.T(INV6(s))) -> S.T(AL(gls(M.gh_of(s)), ggs(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, cs, tb}}:
      and_l(AL(ls, gs), BN(M.HA{}, M.elect_of(a), gs) && (BN(M.HB{}, M.elect_of(b), gs)
        && (BN(M.HC{}, M.elect_of(c), gs) && CN(net, gs))), w)

def inv_pw2(+s: M.St, w: S.T(INV(s))) -> S.T(PW(ggs(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}}:
      inv_pw(M.St{a, b, c, net, M.Ghost{gs, ls, cs, tb}}, w)

def inv_vi(+s: M.St, +n: M.Host, w: S.T(INV(s)))
  -> S.T(VI(n, M.term_of(M.get(s, n)), M.vote_of(M.get(s, n)), ggs(M.gh_of(s)))):
  and_l(VI(n, M.term_of(M.get(s, n)), M.vote_of(M.get(s, n)), ggs(M.gh_of(s))),
    JX(n, ggs(M.gh_of(s)), M.get(s, M.other1(n)), M.get(s, M.other2(n))),
    and_r(JA(ggs(M.gh_of(s))),
      VI(n, M.term_of(M.get(s, n)), M.vote_of(M.get(s, n)), ggs(M.gh_of(s)))
        && JX(n, ggs(M.gh_of(s)), M.get(s, M.other1(n)), M.get(s, M.other2(n))),
      inv_j(s, n, w)))

def inv_bn(+s: M.St, +n: M.Host, +w: S.T(INV6(s))) -> S.T(BN(n, M.elect_of(M.get(s, n)), ggs(M.gh_of(s)))):
  eb_bself(n, M.elect_of(M.get(s, n)), ggs(M.gh_of(s)), gls(M.gh_of(s)), M.get(s, M.other1(n)), M.get(s, M.other2(n)),
    M.net_of(s), e6_j(s, n, M.net_of(s), w, cn_net(s, w)))

def f7_step(+s: M.St, ev: M.Ev, +w2: S.T(INV(s)), +w6: S.T(INV6(s)), +w: S.T(INV7(s)))
  -> S.T(INV7(M.step(s, ev))):
  match ev:
    case M.Act{+n, +inp}:
      f7_inv(s, n, M.handle(n, M.get(s, n), M.gh_of(s), inp), M.net_of(s),
        f_handle(n, M.get(s, n), M.gh_of(s), inp, M.get(s, M.other1(n)), M.get(s, M.other2(n)), M.net_of(s),
          inv6_al(s, w6), inv_pw2(s, w2), inv_vi(s, n, w2), inv_bn(s, n, w6),
          f7_j(s, n, M.net_of(s), w, mn_net(s, w))))
    case M.Deliver{+i, +ok1, +ok2}:
      f7_deliver(s, i, ok1, ok2, M.nth(M.net_of(s), i), mn_nth7(s, i, w), w)
    case M.Drop{+i}:
      f7_setnet(s, M.remove(M.net_of(s), i), w, mn_rm7(s, i, w))
    case M.Dup{+i}:
      f7_setnet(s, M.dup(M.net_of(s), i), w, mn_dup7(s, i, w))

# laws 2, 6 and 7 together, so one trace gives all three
def INV267(+s: M.St) -> Bool:
  INV26(s) && INV7(s)

def inv267_reach(-s: M.St, r: M.Reach<s>) -> S.T(INV267(s)):
  match r:
    case M.RInit{e}:
      %e : S.T(INV267(_))
      Unit{}
    case M.RStep{+p, r0, +ev, e}:
      %e : S.T(INV267(_))
      +w = inv267_reach(p, r0)
      +w26 = and_l(INV26(p), INV7(p), w)
      +wj = and_l(INV(p), INV6(p), w26)
      +we = and_r(INV(p), INV6(p), w26)
      and_i(INV26(M.step(p, ev)), INV7(M.step(p, ev)),
        and_i(INV(M.step(p, ev)), INV6(M.step(p, ev)), j_step(p, ev, wj), e6_step(p, ev, we)),
        f7_step(p, ev, wj, we, and_r(INV26(p), INV7(p), w)))

# From the invariant to log matching
def inv7_tc(+s: M.St, +h: M.Host, w: S.T(INV7(s))) -> S.T(TC(gtb(M.gh_of(s)), M.log_of(M.get(s, h)))):
  match s h:
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}} M.HA{}:
      ni_tc(M.HA{}, a, tb, ls,
        and_l(NI(M.HA{}, a, tb, ls), NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb)),
          and_r(TB(tb, ls), NI(M.HA{}, a, tb, ls) && (NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb))), w)))
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}} M.HB{}:
      ni_tc(M.HB{}, b, tb, ls,
        and_l(NI(M.HB{}, b, tb, ls), NI(M.HC{}, c, tb, ls) && MN(net, tb),
          and_r(NI(M.HA{}, a, tb, ls), NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb)),
            and_r(TB(tb, ls), NI(M.HA{}, a, tb, ls) && (NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb))), w))))
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}} M.HC{}:
      ni_tc(M.HC{}, c, tb, ls,
        and_l(NI(M.HC{}, c, tb, ls), MN(net, tb),
          and_r(NI(M.HB{}, b, tb, ls), NI(M.HC{}, c, tb, ls) && MN(net, tb),
            and_r(NI(M.HA{}, a, tb, ls), NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb)),
              and_r(TB(tb, ls), NI(M.HA{}, a, tb, ls) && (NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb))), w)))))

def inv7_tu(+s: M.St, w: S.T(INV7(s))) -> S.T(TU(gtb(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{gs, +ls, cs, +tb}}:
      and_l(TU(tb), EX1(tb, ls),
        and_l(TB(tb, ls), NI(M.HA{}, a, tb, ls) && (NI(M.HB{}, b, tb, ls) && (NI(M.HC{}, c, tb, ls) && MN(net, tb))), w))

def l7_final(+s: M.St, +h1: M.Host, +h2: M.Host, +w: S.T(INV267(s)))
  -> S.T(S.logs_match(M.log_of(M.get(s, h1)), M.log_of(M.get(s, h2)))):
  +w7 = and_r(INV26(s), INV7(s), w)
  l7_logs(gtb(M.gh_of(s)), M.log_of(M.get(s, h1)), M.log_of(M.get(s, h2)), inv7_tc(s, h1, w7), inv7_tc(s, h2, w7),
    inv7_tu(s, w7))

# Law 8: no committed entry is ever lost
# ======================================
# A commit records the committed prefix P of the leader's log, its term t,
# and the two laptops q1, q2 the leader counted. The invariant:
# - P lies below the top of q1's and q2's logs, and every vote q1 or q2 gave
#   in a term above t was given with P below the voter's log;
# - every election win of a term above t holds P (the law);
# - a leader's progress for a follower names a seq up to which the follower's
#   log is the leader's (with the same fact about the follower's later votes),
#   and so do the append answers on the network;
# - the table's records keep their terms in order down the log, two records
#   of one term lie one below the other, and every record lies above the log
#   its term's winner won with;
# - every vote names the candidate's log as the candidate's own vote did, and
#   a candidate's own votes in its term name its log.
# A new win in a term above t had two voters, and with three laptops one of
# them is q1 or q2; that voter's log held P, and the winner's log was at
# least as up to date. Same top term: the winner's log lies above the
# voter's. Higher top term T: the winner's log lies above the log T's winner
# won with, which holds P. A new commit's P is held by q2 the same way, and
# every win above t holds it by induction on the term.

# Lists: a log below another
# --------------------------

def suf_nil(l: List<&2, M.Entry>) -> S.T(suf([], l)):
  match l:
    case Nil{}:
      Unit{}
    case +y <> +r:
      or_r(leq([], y <> r), suf([], r), suf_nil(r))

def suf_trans(+x: List<&2, M.Entry>, +y: List<&2, M.Entry>, z: List<&2, M.Entry>,
  +hxy: S.T(suf(x, y)), hyz: S.T(suf(y, z))) -> S.T(suf(x, z)):
  match z:
    case Nil{}:
      tr(List<&2, M.Entry>, k => S.T(suf(x, k)), y, [], leq_sound(y, [], hyz), hxy)
    case +a <> +r:
      or_e(leq(y, a <> r), suf(y, r), hyz, S.T(suf(x, a <> r)),
        +e => tr(List<&2, M.Entry>, k => S.T(suf(x, k)), y, a <> r, leq_sound(y, a <> r, e), hxy),
        +e => suf_cons(x, a, r, suf_trans(x, y, r, hxy, e)))

def suf_upto(l: List<&2, M.Entry>, +q: Nat) -> S.T(suf(M.upto(l, q), l)):
  match l:
    case Nil{}:
      Unit{}
    case +x <> +r:
      pick_case(List<&2, M.Entry>, z => S.T(suf(z, x <> r)), Nat.is_le(1n+M.len(r), q), x <> r, M.upto(r, q),
        +y => suf_refl(x <> r),
        +y => suf_cons(M.upto(r, q), x, r, suf_upto(r, q)))

def suf_ext(p: Maybe<&2, M.Entry>, +l: List<&2, M.Entry>) -> S.T(suf(l, M.ext(p, l))):
  match p:
    case None{}:
      suf_refl(l)
    case Some{+e}:
      suf_cons(l, e, l, suf_refl(l))

def suf_app(a: List<&2, M.Entry>, +b: List<&2, M.Entry>) -> S.T(suf(b, M.app(a, b))):
  match a:
    case Nil{}:
      suf_refl(b)
    case +x <> +r:
      suf_cons(b, x, M.app(r, b), suf_app(r, b))

# z below l: l up to z's length is z
def suf_upto_eq(+z: List<&2, M.Entry>, l: List<&2, M.Entry>, +w: S.T(suf(z, l)))
  -> {M.upto(l, M.len(z)) == z : List<&2, M.Entry>}:
  match l:
    case Nil{}:
      sym(List<&2, M.Entry>, z, [], leq_sound(z, [], w))
    case +y <> +r:
      or_e(leq(z, y <> r), suf(z, r), w, {M.upto(y <> r, M.len(z)) == z : List<&2, M.Entry>},
        +e => tr(List<&2, M.Entry>, k => {M.upto(y <> r, M.len(k)) == k : List<&2, M.Entry>}, y <> r, z,
                sym(List<&2, M.Entry>, z, y <> r, leq_sound(z, y <> r, e)),
                upto_all(y <> r, 1n+M.len(r), le_refl(1n+M.len(r)))),
        +e => tr(Bool, k => {Bool.pick(List<&2, M.Entry>, k, y <> r, M.upto(r, M.len(z))) == z : List<&2, M.Entry>},
                False{}, Nat.is_le(1n+M.len(r), M.len(z)),
                f_eq(Nat.is_le(1n+M.len(r), M.len(z)), le_nle_succ(M.len(z), M.len(r), suf_len(z, r, e))),
                suf_upto_eq(z, r, e)))

# a below b: b and a agree up to any seq in a
def upto_suf(+a: List<&2, M.Entry>, b: List<&2, M.Entry>, +m: Nat, +w: S.T(suf(a, b)), +hm: S.T(Nat.is_le(m, M.len(a))))
  -> {M.upto(b, m) == M.upto(a, m) : List<&2, M.Entry>}:
  match b:
    case Nil{}:
      tr(List<&2, M.Entry>, k => {M.upto([], m) == M.upto(k, m) : List<&2, M.Entry>}, [], a,
        sym(List<&2, M.Entry>, a, [], leq_sound(a, [], w)), {==})
    case +y <> +r:
      or_e(leq(a, y <> r), suf(a, r), w, {M.upto(y <> r, m) == M.upto(a, m) : List<&2, M.Entry>},
        +e => tr(List<&2, M.Entry>, k => {M.upto(y <> r, m) == M.upto(k, m) : List<&2, M.Entry>}, y <> r, a,
                sym(List<&2, M.Entry>, a, y <> r, leq_sound(a, y <> r, e)), {==}),
        +e => tr(Bool, k => {Bool.pick(List<&2, M.Entry>, k, y <> r, M.upto(r, m)) == M.upto(a, m) : List<&2, M.Entry>},
                False{}, Nat.is_le(1n+M.len(r), m),
                f_eq(Nat.is_le(1n+M.len(r), m),
                  le_nle_succ(m, M.len(r), le_trans(m, M.len(a), M.len(r), hm, suf_len(a, r, e)))),
                upto_suf(a, r, m, e, hm)))

def nonempty(l: List<&2, M.Entry>) -> Bool:
  match l:
    case Nil{}:
      False{}
    case x <> r:
      True{}

def nil(l: List<&2, M.Entry>) -> Bool:
  match l:
    case Nil{}:
      True{}
    case x <> r:
      False{}

# a non-empty list below l: l is not empty
def suf_ne(+p: List<&2, M.Entry>, l: List<&2, M.Entry>, w: S.T(suf(p, l)), +hn: S.T(nonempty(p)))
  -> S.T(nonempty(l)):
  match l:
    case Nil{}:
      tr(List<&2, M.Entry>, k => S.T(nonempty(k)), p, [], leq_sound(p, [], w), hn)
    case y <> r:
      Unit{}

# Terms in order down a log
# -------------------------

def sorted(l: List<&2, M.Entry>) -> Bool:
  match l:
    case Nil{}:
      True{}
    case M.Entry{+e, i, k} <> +r:
      Nat.is_le(M.head_epoch(r), e) && sorted(r)

def suf_he(+p: List<&2, M.Entry>, l: List<&2, M.Entry>, +w: S.T(suf(p, l)), +hs: S.T(sorted(l)))
  -> S.T(Nat.is_le(M.head_epoch(p), M.head_epoch(l))):
  match l:
    case Nil{}:
      tr(List<&2, M.Entry>, k => S.T(Nat.is_le(M.head_epoch(k), 0n)), [], p,
        sym(List<&2, M.Entry>, p, [], leq_sound(p, [], w)), Unit{})
    case M.Entry{+e, +i, +k} <> +r:
      or_e(leq(p, M.Entry{e, i, k} <> r), suf(p, r), w, S.T(Nat.is_le(M.head_epoch(p), e)),
        +y => tr(List<&2, M.Entry>, z => S.T(Nat.is_le(M.head_epoch(z), e)), M.Entry{e, i, k} <> r, p,
                sym(List<&2, M.Entry>, p, M.Entry{e, i, k} <> r, leq_sound(p, M.Entry{e, i, k} <> r, y)), le_refl(e)),
        +y => le_trans(M.head_epoch(p), M.head_epoch(r), e,
                suf_he(p, r, y, and_r(Nat.is_le(M.head_epoch(r), e), sorted(r), hs)),
                and_l(Nat.is_le(M.head_epoch(r), e), sorted(r), hs)))

def SR(tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +x <> r:
      sorted(x) && SR(r)

def sr_get(tb: List<&2, List<&2, M.Entry>>, i: Nat, +w: S.T(SR(tb))) -> S.T(sorted(tget(tb, i))):
  match tb i:
    case Nil{} j:
      Unit{}
    case +x <> +r 0n:
      and_l(sorted(x), SR(r), w)
    case +x <> +r 1n+j:
      sr_get(r, j, and_r(sorted(x), SR(r), w))

def sr_add(tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>, +w: S.T(SR(tb)), h: S.T(sorted(z)))
  -> S.T(SR(M.tadd(tb, z))):
  match tb:
    case Nil{}:
      and_i(sorted(z), True{}, h, Unit{})
    case +x <> +r:
      and_i(sorted(x), SR(M.tadd(r, z)), and_l(sorted(x), SR(r), w), sr_add(r, z, and_r(sorted(x), SR(r), w), h))

# a non-empty chain of records is the record of its top entry
def rec_eq(+tb: List<&2, List<&2, M.Entry>>, +x: M.Entry, +r: List<&2, M.Entry>, w: S.T(TC(tb, x <> r)))
  -> {x <> r == tget(tb, eid(x)) : List<&2, M.Entry>}:
  leq_sound(x <> r, tget(tb, eid(x)), and_l(leq(x <> r, tget(tb, eid(x))), TC(tb, r), w))

def tc_sorted(+tb: List<&2, List<&2, M.Entry>>, l: List<&2, M.Entry>, ht: S.T(TC(tb, l)), +hs: S.T(SR(tb)))
  -> S.T(sorted(l)):
  match l:
    case Nil{}:
      Unit{}
    case +x <> +r:
      tr(List<&2, M.Entry>, z => S.T(sorted(z)), tget(tb, eid(x)), x <> r,
        sym(List<&2, M.Entry>, x <> r, tget(tb, eid(x)), rec_eq(tb, x, r, ht)), sr_get(tb, eid(x), hs))

# Two records of one term: the shorter lies below the longer
# ----------------------------------------------------------

def fwr(+x: List<&2, M.Entry>, +y: List<&2, M.Entry>) -> Bool:
  S.imp(Nat.is_eq(M.head_epoch(x), M.head_epoch(y)) && Nat.is_le(M.len(x), M.len(y)), suf(x, y))

def FWA(+x: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +y <> r:
      fwr(x, y) && FWA(x, r)

def FWZ(tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +x <> r:
      fwr(x, z) && FWZ(r, z)

def FW2(tb1: List<&2, List<&2, M.Entry>>, +tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match tb1:
    case Nil{}:
      True{}
    case +x <> r:
      FWA(x, tb) && FW2(r, tb)

def FWT(+tb: List<&2, List<&2, M.Entry>>) -> Bool:
  FW2(tb, tb)

def fwr_nil_l(+y: List<&2, M.Entry>) -> S.T(fwr([], y)):
  imp_yes(Nat.is_eq(0n, M.head_epoch(y)) && Nat.is_le(0n, M.len(y)), suf([], y), suf_nil(y))

def fwr_nil_r(x: List<&2, M.Entry>) -> S.T(fwr(x, [])):
  match x:
    case Nil{}:
      Unit{}
    case +a <> +b:
      imp_from(Nat.is_eq(M.head_epoch(a <> b), 0n) && Nat.is_le(1n+M.len(b), 0n), suf(a <> b, []),
        +y => Empty.absurd(S.T(suf(a <> b, [])), and_r(Nat.is_eq(M.head_epoch(a <> b), 0n), Nat.is_le(1n+M.len(b), 0n), y)))

def fwa_nil(tb: List<&2, List<&2, M.Entry>>) -> S.T(FWA([], tb)):
  match tb:
    case Nil{}:
      Unit{}
    case +y <> +r:
      and_i(fwr([], y), FWA([], r), fwr_nil_l(y), fwa_nil(r))

def fwa_get(+x: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>, j: Nat, +w: S.T(FWA(x, tb)))
  -> S.T(fwr(x, tget(tb, j))):
  match tb j:
    case Nil{} k:
      fwr_nil_r(x)
    case +y <> +r 0n:
      and_l(fwr(x, y), FWA(x, r), w)
    case +y <> +r 1n+k:
      fwa_get(x, r, k, and_r(fwr(x, y), FWA(x, r), w))

def fw2_get(tb1: List<&2, List<&2, M.Entry>>, +tb: List<&2, List<&2, M.Entry>>, i: Nat, +w: S.T(FW2(tb1, tb)))
  -> S.T(FWA(tget(tb1, i), tb)):
  match tb1 i:
    case Nil{} j:
      fwa_nil(tb)
    case +x <> +r 0n:
      and_l(FWA(x, tb), FW2(r, tb), w)
    case +x <> +r 1n+j:
      fw2_get(r, tb, j, and_r(FWA(x, tb), FW2(r, tb), w))

def fw_get(+tb: List<&2, List<&2, M.Entry>>, +i: Nat, +j: Nat, +w: S.T(FWT(tb)))
  -> S.T(fwr(tget(tb, i), tget(tb, j))):
  fwa_get(tget(tb, i), tb, j, fw2_get(tb, tb, i, w))

def fwa_add(+x: List<&2, M.Entry>, tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>,
  +w: S.T(FWA(x, tb)), h: S.T(fwr(x, z))) -> S.T(FWA(x, M.tadd(tb, z))):
  match tb:
    case Nil{}:
      and_i(fwr(x, z), True{}, h, Unit{})
    case +y <> +r:
      and_i(fwr(x, y), FWA(x, M.tadd(r, z)), and_l(fwr(x, y), FWA(x, r), w),
        fwa_add(x, r, z, and_r(fwr(x, y), FWA(x, r), w), h))

def fw2_addl(tb1: List<&2, List<&2, M.Entry>>, +tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>,
  +w: S.T(FW2(tb1, tb)), h: S.T(FWA(z, tb))) -> S.T(FW2(M.tadd(tb1, z), tb)):
  match tb1:
    case Nil{}:
      and_i(FWA(z, tb), True{}, h, Unit{})
    case +x <> +r:
      and_i(FWA(x, tb), FW2(M.tadd(r, z), tb), and_l(FWA(x, tb), FW2(r, tb), w),
        fw2_addl(r, tb, z, and_r(FWA(x, tb), FW2(r, tb), w), h))

def fw2_addr(tb1: List<&2, List<&2, M.Entry>>, +tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>,
  +w: S.T(FW2(tb1, tb)), +h: S.T(FWZ(tb1, z))) -> S.T(FW2(tb1, M.tadd(tb, z))):
  match tb1:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(FWA(x, M.tadd(tb, z)), FW2(r, M.tadd(tb, z)),
        fwa_add(x, tb, z, and_l(FWA(x, tb), FW2(r, tb), w), and_l(fwr(x, z), FWZ(r, z), h)),
        fw2_addr(r, tb, z, and_r(FWA(x, tb), FW2(r, tb), w), and_r(fwr(x, z), FWZ(r, z), h)))

# a new record e on top of base, when every record of e's term lies below base
def fwz_ch(tb: List<&2, List<&2, M.Entry>>, +e: M.Entry, +base: List<&2, M.Entry>,
  +w: S.T(CHt(tb, M.head_epoch(e <> base), base))) -> S.T(FWZ(tb, e <> base)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      +c = Nat.is_eq(M.head_epoch(x), M.head_epoch(e <> base))
      and_i(fwr(x, e <> base), FWZ(r, e <> base),
        imp_from(c && Nat.is_le(M.len(x), 1n+M.len(base)), suf(x, e <> base),
          +y => suf_cons(x, e, base, imp_e(c, suf(x, base),
            and_l(S.imp(c, suf(x, base)), CHt(r, M.head_epoch(e <> base), base), w),
            and_l(c, Nat.is_le(M.len(x), 1n+M.len(base)), y)))),
        fwz_ch(r, e, base, and_r(S.imp(c, suf(x, base)), CHt(r, M.head_epoch(e <> base), base), w)))

def fwa_ch(tb: List<&2, List<&2, M.Entry>>, +e: M.Entry, +base: List<&2, M.Entry>,
  +w: S.T(CHt(tb, M.head_epoch(e <> base), base))) -> S.T(FWA(e <> base, tb)):
  match tb:
    case Nil{}:
      Unit{}
    case +y <> +r:
      +c = Nat.is_eq(M.head_epoch(y), M.head_epoch(e <> base))
      +d = Nat.is_eq(M.head_epoch(e <> base), M.head_epoch(y))
      and_i(fwr(e <> base, y), FWA(e <> base, r),
        imp_from(d && Nat.is_le(1n+M.len(base), M.len(y)), suf(e <> base, y),
          +h => Empty.absurd(S.T(suf(e <> base, y)),
            not_e(Nat.is_le(1n+M.len(base), M.len(base)), le_succ_no(M.len(base)),
              le_trans(1n+M.len(base), M.len(y), M.len(base), and_r(d, Nat.is_le(1n+M.len(base), M.len(y)), h),
                suf_len(y, base, imp_e(c, suf(y, base),
                  and_l(S.imp(c, suf(y, base)), CHt(r, M.head_epoch(e <> base), base), w),
                  eq_sym(M.head_epoch(e <> base), M.head_epoch(y), and_l(d, Nat.is_le(1n+M.len(base), M.len(y)), h)))))))),
        fwa_ch(r, e, base, and_r(S.imp(c, suf(y, base)), CHt(r, M.head_epoch(e <> base), base), w)))

def fw_add(+tb: List<&2, List<&2, M.Entry>>, +e: M.Entry, +base: List<&2, M.Entry>, +w: S.T(FWT(tb)),
  +hc: S.T(CHt(tb, M.head_epoch(e <> base), base))) -> S.T(FWT(M.tadd(tb, e <> base))):
  fw2_addl(tb, M.tadd(tb, e <> base), e <> base, fw2_addr(tb, tb, e <> base, w, fwz_ch(tb, e, base, hc)),
    fwa_add(e <> base, tb, e <> base, fwa_ch(tb, e, base, hc),
      imp_yes(Nat.is_eq(M.head_epoch(e <> base), M.head_epoch(e <> base)) && Nat.is_le(1n+M.len(base), 1n+M.len(base)),
        suf(e <> base, e <> base), suf_refl(e <> base))))

# Every record lies above the log its term's winner won with
# ----------------------------------------------------------

def hasLRw(ls: List<&2, M.LeaderRec>, +u: Nat, +x: List<&2, M.Entry>) -> Bool:
  match ls:
    case Nil{}:
      False{}
    case M.LeaderRec{h, +t, +w} <> r:
      (Nat.is_eq(t, u) && suf(w, x)) || hasLRw(r, u, x)

def RW(tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +x <> r:
      hasLRw(ls, M.head_epoch(x), x) && RW(r, ls)

def hlw_suf(ls: List<&2, M.LeaderRec>, +u: Nat, +x: List<&2, M.Entry>, +y: List<&2, M.Entry>,
  w: S.T(hasLRw(ls, u, x)), +h: S.T(suf(x, y))) -> S.T(hasLRw(ls, u, y)):
  match ls:
    case Nil{}:
      w
    case M.LeaderRec{g, +t, +wl} <> +r:
      or_e(Nat.is_eq(t, u) && suf(wl, x), hasLRw(r, u, x), w, S.T((Nat.is_eq(t, u) && suf(wl, y)) || hasLRw(r, u, y)),
        +a => or_l(Nat.is_eq(t, u) && suf(wl, y), hasLRw(r, u, y),
          and_i(Nat.is_eq(t, u), suf(wl, y), and_l(Nat.is_eq(t, u), suf(wl, x), a),
            suf_trans(wl, x, y, and_r(Nat.is_eq(t, u), suf(wl, x), a), h))),
        +a => or_r(Nat.is_eq(t, u) && suf(wl, y), hasLRw(r, u, y), hlw_suf(r, u, x, y, a, h)))

def hlw_lead(+l: M.LeaderRec, ls: List<&2, M.LeaderRec>, +u: Nat, +x: List<&2, M.Entry>, w: S.T(hasLRw(ls, u, x)))
  -> S.T(hasLRw(l <> ls, u, x)):
  match l:
    case M.LeaderRec{h, +t, +wl}:
      or_r(Nat.is_eq(t, u) && suf(wl, x), hasLRw(ls, u, x), w)

def hlw_hlr(ls: List<&2, M.LeaderRec>, +u: Nat, +x: List<&2, M.Entry>, w: S.T(hasLRw(ls, u, x))) -> S.T(hasLR(ls, u)):
  match ls:
    case Nil{}:
      w
    case M.LeaderRec{g, +t, +wl} <> +r:
      or_e(Nat.is_eq(t, u) && suf(wl, x), hasLRw(r, u, x), w, S.T(Nat.is_eq(t, u) || hasLR(r, u)),
        +a => or_l(Nat.is_eq(t, u), hasLR(r, u), and_l(Nat.is_eq(t, u), suf(wl, x), a)),
        +a => or_r(Nat.is_eq(t, u), hasLR(r, u), hlw_hlr(r, u, x, a)))

def rw_lead(tb: List<&2, List<&2, M.Entry>>, +l: M.LeaderRec, +ls: List<&2, M.LeaderRec>, +w: S.T(RW(tb, ls)))
  -> S.T(RW(tb, l <> ls)):
  match tb:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(hasLRw(l <> ls, M.head_epoch(x), x), RW(r, l <> ls),
        hlw_lead(l, ls, M.head_epoch(x), x, and_l(hasLRw(ls, M.head_epoch(x), x), RW(r, ls), w)),
        rw_lead(r, l, ls, and_r(hasLRw(ls, M.head_epoch(x), x), RW(r, ls), w)))

def rw_add(tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, +z: List<&2, M.Entry>,
  +w: S.T(RW(tb, ls)), h: S.T(hasLRw(ls, M.head_epoch(z), z))) -> S.T(RW(M.tadd(tb, z), ls)):
  match tb:
    case Nil{}:
      and_i(hasLRw(ls, M.head_epoch(z), z), True{}, h, Unit{})
    case +x <> +r:
      and_i(hasLRw(ls, M.head_epoch(x), x), RW(M.tadd(r, z), ls), and_l(hasLRw(ls, M.head_epoch(x), x), RW(r, ls), w),
        rw_add(r, ls, z, and_r(hasLRw(ls, M.head_epoch(x), x), RW(r, ls), w), h))

# a record found at place i
def rw_get(tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, i: Nat, +x: M.Entry, +r: List<&2, M.Entry>,
  hl: S.T(leq(x <> r, tget(tb, i))), +w: S.T(RW(tb, ls))) -> S.T(hasLRw(ls, M.head_epoch(x <> r), x <> r)):
  match tb i:
    case Nil{} j:
      Empty.absurd(S.T(hasLRw(ls, M.head_epoch(x <> r), x <> r)), hl)
    case +y <> +rr 0n:
      tr(List<&2, M.Entry>, k => S.T(hasLRw(ls, M.head_epoch(k), k)), y, x <> r,
        sym(List<&2, M.Entry>, x <> r, y, leq_sound(x <> r, y, hl)),
        and_l(hasLRw(ls, M.head_epoch(y), y), RW(rr, ls), w))
    case +y <> +rr 1n+j:
      rw_get(rr, ls, j, x, r, hl, and_r(hasLRw(ls, M.head_epoch(y), y), RW(rr, ls), w))

def ex1_get(tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, i: Nat, +x: M.Entry, +r: List<&2, M.Entry>,
  hl: S.T(leq(x <> r, tget(tb, i))), +w: S.T(EX1(tb, ls))) -> S.T(hasLR(ls, M.head_epoch(x <> r))):
  match tb i:
    case Nil{} j:
      Empty.absurd(S.T(hasLR(ls, M.head_epoch(x <> r))), hl)
    case +y <> +rr 0n:
      tr(List<&2, M.Entry>, k => S.T(hasLR(ls, M.head_epoch(k))), y, x <> r,
        sym(List<&2, M.Entry>, x <> r, y, leq_sound(x <> r, y, hl)),
        and_l(hasLR(ls, M.head_epoch(y)), EX1(rr, ls), w))
    case +y <> +rr 1n+j:
      ex1_get(rr, ls, j, x, r, hl, and_r(hasLR(ls, M.head_epoch(y)), EX1(rr, ls), w))

# Wins that hold a prefix
# -----------------------

# every win of a term above t holds p
def HA(+p: List<&2, M.Entry>, +t: Nat, ls: List<&2, M.LeaderRec>) -> Bool:
  match ls:
    case Nil{}:
      True{}
    case M.LeaderRec{h, +u, +w} <> r:
      S.imp(Nat.is_lt(t, u), suf(p, w)) && HA(p, t, r)

# every win of a term above t and up to n holds p
def HAb(+p: List<&2, M.Entry>, +t: Nat, +n: Nat, ls: List<&2, M.LeaderRec>) -> Bool:
  match ls:
    case Nil{}:
      True{}
    case M.LeaderRec{h, +u, +w} <> r:
      S.imp(Nat.is_lt(t, u) && Nat.is_le(u, n), suf(p, w)) && HAb(p, t, n, r)

def ha_hab(+p: List<&2, M.Entry>, +t: Nat, +n: Nat, ls: List<&2, M.LeaderRec>, +w: S.T(HA(p, t, ls)))
  -> S.T(HAb(p, t, n, ls)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{h, +u, +wl} <> +r:
      and_i(S.imp(Nat.is_lt(t, u) && Nat.is_le(u, n), suf(p, wl)), HAb(p, t, n, r),
        imp_from(Nat.is_lt(t, u) && Nat.is_le(u, n), suf(p, wl),
          +y => imp_e(Nat.is_lt(t, u), suf(p, wl), and_l(S.imp(Nat.is_lt(t, u), suf(p, wl)), HA(p, t, r), w),
            and_l(Nat.is_lt(t, u), Nat.is_le(u, n), y))),
        ha_hab(p, t, n, r, and_r(S.imp(Nat.is_lt(t, u), suf(p, wl)), HA(p, t, r), w)))

def lt_zero(a: Nat, w: S.T(Nat.is_lt(a, 0n))) -> Empty:
  match a:
    case 0n:
      w
    case 1n+p:
      w

def lt_le_trans(a: Nat, b: Nat, c: Nat, ab: S.T(Nat.is_lt(a, b)), bc: S.T(Nat.is_le(b, c))) -> S.T(Nat.is_lt(a, c)):
  match a b c:
    case a0 0n c0:
      Empty.absurd(S.T(Nat.is_lt(a0, c0)), lt_zero(a0, ab))
    case 0n 1n+bp 0n:
      Empty.absurd(S.T(Nat.is_lt(0n, 0n)), bc)
    case 0n 1n+bp 1n+cp:
      Unit{}
    case 1n+ap 1n+bp 0n:
      Empty.absurd(S.T(Nat.is_lt(1n+ap, 0n)), bc)
    case 1n+ap 1n+bp 1n+cp:
      lt_le_trans(ap, bp, cp, ab, bc)

# a win of term E holding x, with every win above t up to n holding p and
# t < E <= n: x holds p
def ha_w(+p: List<&2, M.Entry>, +t: Nat, +n: Nat, ls: List<&2, M.LeaderRec>, +E: Nat, +x: List<&2, M.Entry>,
  +w: S.T(HAb(p, t, n, ls)), h: S.T(hasLRw(ls, E, x)), +hl: S.T(Nat.is_lt(t, E)), +hn: S.T(Nat.is_le(E, n)))
  -> S.T(suf(p, x)):
  match ls:
    case Nil{}:
      Empty.absurd(S.T(suf(p, x)), h)
    case M.LeaderRec{g, +u, +wl} <> +r:
      +c = Nat.is_lt(t, u) && Nat.is_le(u, n)
      or_e(Nat.is_eq(u, E) && suf(wl, x), hasLRw(r, E, x), h, S.T(suf(p, x)),
        +a => suf_trans(p, wl, x,
          imp_e(c, suf(p, wl), and_l(S.imp(c, suf(p, wl)), HAb(p, t, n, r), w),
            tr(Nat, k => S.T(Nat.is_lt(t, k) && Nat.is_le(k, n)), E, u,
              sym(Nat, u, E, eq_sound(u, E, and_l(Nat.is_eq(u, E), suf(wl, x), a))),
              and_i(Nat.is_lt(t, E), Nat.is_le(E, n), hl, hn))),
          and_r(Nat.is_eq(u, E), suf(wl, x), a)),
        +a => ha_w(p, t, n, r, E, x, and_r(S.imp(c, suf(p, wl)), HAb(p, t, n, r), w), a, hl, hn))

def hab_zero(+p: List<&2, M.Entry>, +t: Nat, ls: List<&2, M.LeaderRec>) -> S.T(HAb(p, t, 0n, ls)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{h, +u, +wl} <> +r:
      and_i(S.imp(Nat.is_lt(t, u) && Nat.is_le(u, 0n), suf(p, wl)), HAb(p, t, 0n, r),
        imp_from(Nat.is_lt(t, u) && Nat.is_le(u, 0n), suf(p, wl),
          +y => Empty.absurd(S.T(suf(p, wl)),
            lt_zero(t, lt_le_trans(t, u, 0n, and_l(Nat.is_lt(t, u), Nat.is_le(u, 0n), y),
              and_r(Nat.is_lt(t, u), Nat.is_le(u, 0n), y))))),
        hab_zero(p, t, r))

# every win's term is at most N
def BND(ls: List<&2, M.LeaderRec>, +N: Nat) -> Bool:
  match ls:
    case Nil{}:
      True{}
    case M.LeaderRec{h, u, w} <> r:
      Nat.is_le(u, N) && BND(r, N)

def maxT(ls: List<&2, M.LeaderRec>) -> Nat:
  match ls:
    case Nil{}:
      0n
    case M.LeaderRec{h, u, w} <> r:
      Nat.max(u, maxT(r))

def le_max_l(a: Nat, b: Nat) -> S.T(Nat.is_le(a, Nat.max(a, b))):
  match a b:
    case 0n b0:
      le_zero(b0)
    case 1n+ap 0n:
      le_refl(1n+ap)
    case 1n+ap 1n+bp:
      le_max_l(ap, bp)

def le_max_r(a: Nat, b: Nat) -> S.T(Nat.is_le(b, Nat.max(a, b))):
  match a b:
    case 0n b0:
      le_refl(b0)
    case 1n+ap 0n:
      le_zero(1n+ap)
    case 1n+ap 1n+bp:
      le_max_r(ap, bp)

def bnd_up(ls: List<&2, M.LeaderRec>, +N: Nat, +N2: Nat, +w: S.T(BND(ls, N)), +h: S.T(Nat.is_le(N, N2)))
  -> S.T(BND(ls, N2)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{g, +u, wl} <> +r:
      and_i(Nat.is_le(u, N2), BND(r, N2), le_trans(u, N, N2, and_l(Nat.is_le(u, N), BND(r, N), w), h),
        bnd_up(r, N, N2, and_r(Nat.is_le(u, N), BND(r, N), w), h))

def bnd_max(ls: List<&2, M.LeaderRec>) -> S.T(BND(ls, maxT(ls))):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{g, +u, wl} <> +r:
      and_i(Nat.is_le(u, Nat.max(u, maxT(r))), BND(r, Nat.max(u, maxT(r))), le_max_l(u, maxT(r)),
        bnd_up(r, maxT(r), Nat.max(u, maxT(r)), bnd_max(r), le_max_r(u, maxT(r))))

def ha_of(+p: List<&2, M.Entry>, +t: Nat, +N: Nat, ls: List<&2, M.LeaderRec>, +w: S.T(HAb(p, t, N, ls)),
  +b: S.T(BND(ls, N))) -> S.T(HA(p, t, ls)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{h, +u, +wl} <> +r:
      +c = Nat.is_lt(t, u) && Nat.is_le(u, N)
      and_i(S.imp(Nat.is_lt(t, u), suf(p, wl)), HA(p, t, r),
        imp_from(Nat.is_lt(t, u), suf(p, wl),
          +y => imp_e(c, suf(p, wl), and_l(S.imp(c, suf(p, wl)), HAb(p, t, N, r), w),
            and_i(Nat.is_lt(t, u), Nat.is_le(u, N), y, and_l(Nat.is_le(u, N), BND(r, N), b)))),
        ha_of(p, t, N, r, and_r(S.imp(c, suf(p, wl)), HAb(p, t, N, r), w), and_r(Nat.is_le(u, N), BND(r, N), b)))

def ngt0(x: Nat) -> S.T(Bool.not(Nat.is_gt(0n, x))):
  match x:
    case 0n:
      Unit{}
    case 1n+p:
      Unit{}

def lt_s_le(a: Nat, n: Nat, w: S.T(Nat.is_lt(a, 1n+n))) -> S.T(Nat.is_le(a, n)):
  match a n:
    case 0n n0:
      le_zero(n0)
    case 1n+ap 0n:
      Empty.absurd(S.T(Nat.is_le(1n+ap, 0n)), lt_zero(ap, w))
    case 1n+ap 1n+np:
      lt_s_le(ap, np, w)

# Votes in the history
# --------------------

# every vote q gave in a term above t was given with y below the voter's log
def GC(gs: List<&2, M.Grant>, +q: M.Host, +t: Nat, +y: List<&2, M.Entry>) -> Bool:
  match gs:
    case Nil{}:
      True{}
    case M.Grant{v, u, k, vl, cl} <> r:
      S.imp(M.Host.eq(v, q) && Nat.is_lt(t, u), suf(y, vl)) && GC(r, q, t, y)

def gc_nil(gs: List<&2, M.Grant>, +q: M.Host, +t: Nat) -> S.T(GC(gs, q, t, [])):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+v, +u, k, +vl, cl} <> +r:
      and_i(S.imp(M.Host.eq(v, q) && Nat.is_lt(t, u), suf([], vl)), GC(r, q, t, []),
        imp_yes(M.Host.eq(v, q) && Nat.is_lt(t, u), suf([], vl), suf_nil(vl)), gc_nil(r, q, t))

def gc_suf(gs: List<&2, M.Grant>, +q: M.Host, +t: Nat, +x: List<&2, M.Entry>, +y: List<&2, M.Entry>,
  +h: S.T(suf(x, y)), +w: S.T(GC(gs, q, t, y))) -> S.T(GC(gs, q, t, x)):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+v, +u, k, +vl, cl} <> +r:
      +c = M.Host.eq(v, q) && Nat.is_lt(t, u)
      and_i(S.imp(c, suf(x, vl)), GC(r, q, t, x),
        imp_from(c, suf(x, vl), +a => suf_trans(x, y, vl, h, imp_e(c, suf(y, vl), and_l(S.imp(c, suf(y, vl)), GC(r, q, t, y), w), a))),
        gc_suf(r, q, t, x, y, h, and_r(S.imp(c, suf(y, vl)), GC(r, q, t, y), w)))

# every vote q gave is in a term up to t
def GL(gs: List<&2, M.Grant>, +q: M.Host, +t: Nat) -> Bool:
  match gs:
    case Nil{}:
      True{}
    case M.Grant{v, u, k, vl, cl} <> r:
      S.imp(M.Host.eq(v, q), Nat.is_le(u, t)) && GL(r, q, t)

def gl_of_vi(gs: List<&2, M.Grant>, +q: M.Host, +t: Nat, +v: M.Vote, +w: S.T(VI(q, t, v, gs))) -> S.T(GL(gs, q, t)):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+gv, +gt, +gc, vl, cl} <> +r:
      and_i(S.imp(M.Host.eq(gv, q), Nat.is_le(gt, t)), GL(r, q, t),
        imp_from(M.Host.eq(gv, q), Nat.is_le(gt, t),
          +a => and_l(Nat.is_le(gt, t), S.imp(Nat.is_eq(gt, t), vote_is(v, gt, gc)),
            imp_e(M.Host.eq(gv, q), gok(gt, gc, t, v), and_l(S.imp(M.Host.eq(gv, q), gok(gt, gc, t, v)), VI(q, t, v, r), w), a))),
        gl_of_vi(r, q, t, v, and_r(S.imp(M.Host.eq(gv, q), gok(gt, gc, t, v)), VI(q, t, v, r), w)))

def gl_up(gs: List<&2, M.Grant>, +q: M.Host, +t: Nat, +t2: Nat, +w: S.T(GL(gs, q, t)), +h: S.T(Nat.is_le(t, t2)))
  -> S.T(GL(gs, q, t2)):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+v, +u, k, vl, cl} <> +r:
      and_i(S.imp(M.Host.eq(v, q), Nat.is_le(u, t2)), GL(r, q, t2),
        imp_from(M.Host.eq(v, q), Nat.is_le(u, t2),
          +a => le_trans(u, t, t2, imp_e(M.Host.eq(v, q), Nat.is_le(u, t), and_l(S.imp(M.Host.eq(v, q), Nat.is_le(u, t)), GL(r, q, t), w), a), h)),
        gl_up(r, q, t, t2, and_r(S.imp(M.Host.eq(v, q), Nat.is_le(u, t)), GL(r, q, t), w), h))

def gl_le(gs: List<&2, M.Grant>, +q: M.Host, +t: Nat, +u: Nat, +c: M.Host, +hgl: S.T(GL(gs, q, t)),
  w: S.T(has_grant(gs, q, u, c))) -> S.T(Nat.is_le(u, t)):
  match gs:
    case Nil{}:
      Empty.absurd(S.T(Nat.is_le(u, t)), w)
    case M.Grant{+gv, +gt, +gc, vl, cl} <> +r:
      +h1 = and_l(S.imp(M.Host.eq(gv, q), Nat.is_le(gt, t)), GL(r, q, t), hgl)
      or_e(M.Host.eq(gv, q) && (Nat.is_eq(gt, u) && M.Host.eq(gc, c)), has_grant(r, q, u, c), w, S.T(Nat.is_le(u, t)),
        +y => tr(Nat, k => S.T(Nat.is_le(k, t)), gt, u,
          eq_sound(gt, u, and_l(Nat.is_eq(gt, u), M.Host.eq(gc, c), and_r(M.Host.eq(gv, q), Nat.is_eq(gt, u) && M.Host.eq(gc, c), y))),
          imp_e(M.Host.eq(gv, q), Nat.is_le(gt, t), h1, and_l(M.Host.eq(gv, q), Nat.is_eq(gt, u) && M.Host.eq(gc, c), y))),
        +y => gl_le(r, q, t, u, c, and_r(S.imp(M.Host.eq(gv, q), Nat.is_le(gt, t)), GL(r, q, t), hgl), y))

# a laptop that gave no vote above t: any y
def gc_of_gl(gs: List<&2, M.Grant>, +q: M.Host, +t: Nat, +y: List<&2, M.Entry>, +w: S.T(GL(gs, q, t)))
  -> S.T(GC(gs, q, t, y)):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+v, +u, k, +vl, cl} <> +r:
      +c = M.Host.eq(v, q) && Nat.is_lt(t, u)
      and_i(S.imp(c, suf(y, vl)), GC(r, q, t, y),
        imp_from(c, suf(y, vl),
          +a => Empty.absurd(S.T(suf(y, vl)),
            not_e(Nat.is_lt(t, u),
              le_nlt(u, t, imp_e(M.Host.eq(v, q), Nat.is_le(u, t), and_l(S.imp(M.Host.eq(v, q), Nat.is_le(u, t)), GL(r, q, t), w),
                and_l(M.Host.eq(v, q), Nat.is_lt(t, u), a))),
              and_r(M.Host.eq(v, q), Nat.is_lt(t, u), a)))),
        gc_of_gl(r, q, t, y, and_r(S.imp(M.Host.eq(v, q), Nat.is_le(u, t)), GL(r, q, t), w)))

# every own vote of c in term u names the log w
def all_own(gs: List<&2, M.Grant>, +c: M.Host, +u: Nat, +w: List<&2, M.Entry>) -> Bool:
  match gs:
    case Nil{}:
      True{}
    case M.Grant{v, gt, k, vl, cl} <> r:
      S.imp(M.Host.eq(v, c) && (Nat.is_eq(gt, u) && M.Host.eq(k, c)), leq(cl, w)) && all_own(r, c, u, w)

# some own vote of c in term u names the log cl
def has_ownc(gs: List<&2, M.Grant>, +c: M.Host, +u: Nat, +cl: List<&2, M.Entry>) -> Bool:
  match gs:
    case Nil{}:
      False{}
    case M.Grant{v, gt, k, vl, cl2} <> r:
      ((M.Host.eq(v, c) && (Nat.is_eq(gt, u) && M.Host.eq(k, c))) && leq(cl2, cl)) || has_ownc(r, c, u, cl)

def own_eq(gs: List<&2, M.Grant>, +c: M.Host, +u: Nat, +cl: List<&2, M.Entry>, +w: List<&2, M.Entry>,
  h: S.T(has_ownc(gs, c, u, cl)), +a: S.T(all_own(gs, c, u, w))) -> {cl == w : List<&2, M.Entry>}:
  match gs:
    case Nil{}:
      Empty.absurd({cl == w : List<&2, M.Entry>}, h)
    case M.Grant{+v, +gt, +k, vl, +cl2} <> +r:
      +c0 = M.Host.eq(v, c) && (Nat.is_eq(gt, u) && M.Host.eq(k, c))
      or_e(c0 && leq(cl2, cl), has_ownc(r, c, u, cl), h, {cl == w : List<&2, M.Entry>},
        +y => trans(List<&2, M.Entry>, cl, cl2, w,
          sym(List<&2, M.Entry>, cl2, cl, leq_sound(cl2, cl, and_r(c0, leq(cl2, cl), y))),
          leq_sound(cl2, w, imp_e(c0, leq(cl2, w), and_l(S.imp(c0, leq(cl2, w)), all_own(r, c, u, w), a),
            and_l(c0, leq(cl2, cl), y)))),
        +y => own_eq(r, c, u, cl, w, y, and_r(S.imp(c0, leq(cl2, w)), all_own(r, c, u, w), a)))

def hoc_add(+g: M.Grant, gs: List<&2, M.Grant>, +c: M.Host, +u: Nat, +cl: List<&2, M.Entry>,
  w: S.T(has_ownc(gs, c, u, cl))) -> S.T(has_ownc(g <> gs, c, u, cl)):
  match g:
    case M.Grant{+v, +gt, +k, vl, +cl2}:
      or_r((M.Host.eq(v, c) && (Nat.is_eq(gt, u) && M.Host.eq(k, c))) && leq(cl2, cl), has_ownc(gs, c, u, cl), w)

# a laptop that gave no vote above t: no own vote in a term above t
def ao_of_gl(gs: List<&2, M.Grant>, +c: M.Host, +t: Nat, +u: Nat, +w: List<&2, M.Entry>,
  +hgl: S.T(GL(gs, c, t)), +hlt: S.T(Nat.is_lt(t, u))) -> S.T(all_own(gs, c, u, w)):
  match gs:
    case Nil{}:
      Unit{}
    case M.Grant{+gv, +gt, +gk, vl, +cl} <> +r:
      +c0 = M.Host.eq(gv, c) && (Nat.is_eq(gt, u) && M.Host.eq(gk, c))
      and_i(S.imp(c0, leq(cl, w)), all_own(r, c, u, w),
        imp_from(c0, leq(cl, w),
          +a => Empty.absurd(S.T(leq(cl, w)),
            not_e(Nat.is_lt(t, u),
              le_nlt(u, t, tr(Nat, k => S.T(Nat.is_le(k, t)), gt, u,
                eq_sound(gt, u, and_l(Nat.is_eq(gt, u), M.Host.eq(gk, c), and_r(M.Host.eq(gv, c), Nat.is_eq(gt, u) && M.Host.eq(gk, c), a))),
                imp_e(M.Host.eq(gv, c), Nat.is_le(gt, t), and_l(S.imp(M.Host.eq(gv, c), Nat.is_le(gt, t)), GL(r, c, t), hgl),
                  and_l(M.Host.eq(gv, c), Nat.is_eq(gt, u) && M.Host.eq(gk, c), a)))),
              hlt))),
        ao_of_gl(r, c, t, u, w, and_r(S.imp(M.Host.eq(gv, c), Nat.is_le(gt, t)), GL(r, c, t), hgl), hlt))

# each vote: the candidate's own vote in that term named the same log, and
# the voter's log is a chain of records
def GF(+g: M.Grant, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match g:
    case M.Grant{v, +u, +c, +vl, +cl}:
      has_ownc(gs, c, u, cl) && TC(tb, vl)

def GFS(gs1: List<&2, M.Grant>, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match gs1:
    case Nil{}:
      True{}
    case +g <> r:
      GF(g, gs, tb) && GFS(r, gs, tb)

def gf_mono(+x: M.Grant, +g: M.Grant, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>,
  +w: S.T(GF(x, gs, tb))) -> S.T(GF(x, g <> gs, tb)):
  match x:
    case M.Grant{v, +u, +c, +vl, +cl}:
      and_i(has_ownc(g <> gs, c, u, cl), TC(tb, vl),
        hoc_add(g, gs, c, u, cl, and_l(has_ownc(gs, c, u, cl), TC(tb, vl), w)),
        and_r(has_ownc(gs, c, u, cl), TC(tb, vl), w))

def gfs_mono(gs1: List<&2, M.Grant>, +g: M.Grant, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>,
  +w: S.T(GFS(gs1, gs, tb))) -> S.T(GFS(gs1, g <> gs, tb)):
  match gs1:
    case Nil{}:
      Unit{}
    case +x <> +r:
      and_i(GF(x, g <> gs, tb), GFS(r, g <> gs, tb), gf_mono(x, g, gs, tb, and_l(GF(x, gs, tb), GFS(r, gs, tb), w)),
        gfs_mono(r, g, gs, tb, and_r(GF(x, gs, tb), GFS(r, gs, tb), w)))

def gfs_add(gs1: List<&2, M.Grant>, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>,
  +w: S.T(GFS(gs1, gs, tb))) -> S.T(GFS(gs1, gs, M.tadd(tb, z))):
  match gs1:
    case Nil{}:
      Unit{}
    case M.Grant{v, +u, +c, +vl, +cl} <> +r:
      +h = and_l(has_ownc(gs, c, u, cl) && TC(tb, vl), GFS(r, gs, tb), w)
      and_i(has_ownc(gs, c, u, cl) && TC(M.tadd(tb, z), vl), GFS(r, gs, M.tadd(tb, z)),
        and_i(has_ownc(gs, c, u, cl), TC(M.tadd(tb, z), vl), and_l(has_ownc(gs, c, u, cl), TC(tb, vl), h),
          tc_add(tb, vl, z, and_r(has_ownc(gs, c, u, cl), TC(tb, vl), h))),
        gfs_add(r, gs, tb, z, and_r(has_ownc(gs, c, u, cl) && TC(tb, vl), GFS(r, gs, tb), w)))

# The election argument
# ---------------------
# A voter whose log vl held p voted for a log W at least as up to date. If
# W's top term is above vl's, W lies above the log its top term's winner won
# with, which holds p (when that term is above t and at most n). If the top
# terms are equal, W is at least as long, so vl lies below W.
def core(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, +p: List<&2, M.Entry>, +t: Nat, +n: Nat,
  vl: List<&2, M.Entry>, W: List<&2, M.Entry>, +hsr: S.T(SR(tb)), +hfw: S.T(FWT(tb)), +hrw: S.T(RW(tb, ls)),
  +hpv: S.T(suf(p, vl)), +hne: S.T(nonempty(p)), +hep: S.T(Nat.is_eq(M.head_epoch(p), t)),
  +hu: S.T(M.up_to_date(M.head_epoch(W), M.len(W), vl)), +htv: S.T(TC(tb, vl)), +htw: S.T(TC(tb, W)),
  +hab: S.T(HAb(p, t, n, ls)), +hwn: S.T(Nat.is_le(M.head_epoch(W), n))) -> S.T(suf(p, W)):
  match vl W:
    case Nil{} w0:
      Empty.absurd(S.T(suf(p, w0)), suf_ne(p, [], hpv, hne))
    case M.Entry{+ye, +yi, +yk} <> +s Nil{}:
      or_e(Nat.is_gt(0n, ye), Nat.is_eq(0n, ye) && Nat.is_ge(0n, 1n+M.len(s)), hu, S.T(suf(p, [])),
        +g => Empty.absurd(S.T(suf(p, [])), not_e(Nat.is_gt(0n, ye), ngt0(ye), g)),
        +g => Empty.absurd(S.T(suf(p, [])), and_r(Nat.is_eq(0n, ye), Nat.is_ge(0n, 1n+M.len(s)), g)))
    case M.Entry{+ye, +yi, +yk} <> +s M.Entry{+we, +wi, +wk} <> +r:
      +y = {M.Entry{ye, yi, yk} : M.Entry}
      +x = {M.Entry{we, wi, wk} : M.Entry}
      or_e(Nat.is_gt(we, ye), Nat.is_eq(we, ye) && Nat.is_ge(1n+M.len(r), 1n+M.len(s)), hu, S.T(suf(p, x <> r)),
        +g => ha_w(p, t, n, ls, we, x <> r, hab,
          rw_get(tb, ls, wi, x, r, and_l(leq(x <> r, tget(tb, wi)), TC(tb, r), htw), hrw),
          le_lt(t, ye, we,
            tr(Nat, k => S.T(Nat.is_le(k, ye)), M.head_epoch(p), t, eq_sound(M.head_epoch(p), t, hep),
              suf_he(p, y <> s, hpv, tc_sorted(tb, y <> s, htv, hsr))),
            gt_lt(we, ye, g)),
          hwn),
        +g => suf_trans(p, y <> s, x <> r, hpv,
          imp_e(Nat.is_eq(ye, we) && Nat.is_le(1n+M.len(s), 1n+M.len(r)), suf(y <> s, x <> r),
            tr(List<&2, M.Entry>, k => S.T(fwr(y <> s, k)), tget(tb, wi), x <> r,
              sym(List<&2, M.Entry>, x <> r, tget(tb, wi), rec_eq(tb, x, r, htw)),
              tr(List<&2, M.Entry>, k => S.T(fwr(k, tget(tb, wi))), tget(tb, yi), y <> s,
                sym(List<&2, M.Entry>, y <> s, tget(tb, yi), rec_eq(tb, y, s, htv)),
                fw_get(tb, yi, wi, hfw))),
            and_i(Nat.is_eq(ye, we), Nat.is_le(1n+M.len(s), 1n+M.len(r)),
              eq_sym(we, ye, and_l(Nat.is_eq(we, ye), Nat.is_ge(1n+M.len(r), 1n+M.len(s)), g)),
              ge_le(1n+M.len(r), 1n+M.len(s), and_r(Nat.is_eq(we, ye), Nat.is_ge(1n+M.len(r), 1n+M.len(s)), g))))))

# a vote by q in term u for c, with q's votes above t holding p, and c's own
# votes in u naming W: W holds p
def elect_find(gs1: List<&2, M.Grant>, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>,
  +ls: List<&2, M.LeaderRec>, +q: M.Host, +u: Nat, +c: M.Host, +p: List<&2, M.Entry>, +t: Nat, +n: Nat,
  +W: List<&2, M.Entry>, hg: S.T(has_grant(gs1, q, u, c)), +hgc: S.T(GC(gs1, q, t, p)), +hgf: S.T(GFS(gs1, gs, tb)),
  +hut: S.T(S.all_up_to_date(gs1)), +hao: S.T(all_own(gs, c, u, W)), +hlt: S.T(Nat.is_lt(t, u)),
  +hsr: S.T(SR(tb)), +hfw: S.T(FWT(tb)), +hrw: S.T(RW(tb, ls)), +hne: S.T(nonempty(p)),
  +hep: S.T(Nat.is_eq(M.head_epoch(p), t)), +htw: S.T(TC(tb, W)), +hab: S.T(HAb(p, t, n, ls)),
  +hwn: S.T(Nat.is_le(M.head_epoch(W), n))) -> S.T(suf(p, W)):
  match gs1:
    case Nil{}:
      Empty.absurd(S.T(suf(p, W)), hg)
    case M.Grant{+v, +gt, +gc, +vl, +cl} <> +r:
      +c0 = M.Host.eq(v, q) && (Nat.is_eq(gt, u) && M.Host.eq(gc, c))
      +gch = S.imp(M.Host.eq(v, q) && Nat.is_lt(t, gt), suf(p, vl))
      +gfh = has_ownc(gs, gc, gt, cl) && TC(tb, vl)
      +uth = M.up_to_date(M.head_epoch(cl), M.len(cl), vl)
      or_e(c0, has_grant(r, q, u, c), hg, S.T(suf(p, W)),
        +y => +eu = eq_sound(gt, u, and_l(Nat.is_eq(gt, u), M.Host.eq(gc, c), and_r(M.Host.eq(v, q), Nat.is_eq(gt, u) && M.Host.eq(gc, c), y)))
          +ec = heq_sound(gc, c, and_r(Nat.is_eq(gt, u), M.Host.eq(gc, c), and_r(M.Host.eq(v, q), Nat.is_eq(gt, u) && M.Host.eq(gc, c), y)))
          +hf = and_l(gfh, GFS(r, gs, tb), hgf)
          +hoc = tr(Nat, k => S.T(has_ownc(gs, c, k, cl)), gt, u, eu,
                   tr(M.Host, k => S.T(has_ownc(gs, k, gt, cl)), gc, c, ec, and_l(has_ownc(gs, gc, gt, cl), TC(tb, vl), hf)))
          +ecw = own_eq(gs, c, u, cl, W, hoc, hao)
          core(tb, ls, p, t, n, vl, W, hsr, hfw, hrw,
            imp_e(M.Host.eq(v, q) && Nat.is_lt(t, gt), suf(p, vl), and_l(gch, GC(r, q, t, p), hgc),
              and_i(M.Host.eq(v, q), Nat.is_lt(t, gt), and_l(M.Host.eq(v, q), Nat.is_eq(gt, u) && M.Host.eq(gc, c), y),
                tr(Nat, k => S.T(Nat.is_lt(t, k)), u, gt, sym(Nat, gt, u, eu), hlt))),
            hne, hep,
            tr(List<&2, M.Entry>, k => S.T(M.up_to_date(M.head_epoch(k), M.len(k), vl)), cl, W, ecw,
              and_l(uth, S.all_up_to_date(r), hut)),
            and_r(has_ownc(gs, gc, gt, cl), TC(tb, vl), hf), htw, hab, hwn),
        +y => elect_find(r, gs, tb, ls, q, u, c, p, t, n, W, y, and_r(gch, GC(r, q, t, p), hgc),
          and_r(gfh, GFS(r, gs, tb), hgf), and_r(uth, S.all_up_to_date(r), hut), hao, hlt, hsr, hfw, hrw, hne, hep,
          htw, hab, hwn))

# two voters for c in term u (c itself and g), and two different laptops q1,
# q2: with three laptops, q1 or q2 is one of the voters
def voter_g(+gs: List<&2, M.Grant>, +c: M.Host, +g: M.Host, +u: Nat, +q1: M.Host, +q2: M.Host,
  +hc: S.T(has_grant(gs, c, u, c)), +hg: S.T(has_grant(gs, g, u, c)), +hne: S.T(Bool.not(M.Host.eq(g, c))),
  +hq: S.T(Bool.not(M.Host.eq(q1, q2)))) -> S.T(has_grant(gs, q1, u, c) || has_grant(gs, q2, u, c)):
  match c g q1 q2:
    case M.HA{} M.HA{} M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HA{}) || has_grant(gs, M.HA{}, u, M.HA{})), hne)
    case M.HA{} M.HA{} M.HA{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HA{}) || has_grant(gs, M.HB{}, u, M.HA{})), hne)
    case M.HA{} M.HA{} M.HA{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HA{}) || has_grant(gs, M.HC{}, u, M.HA{})), hne)
    case M.HA{} M.HA{} M.HB{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HA{}) || has_grant(gs, M.HA{}, u, M.HA{})), hne)
    case M.HA{} M.HA{} M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HA{}) || has_grant(gs, M.HB{}, u, M.HA{})), hne)
    case M.HA{} M.HA{} M.HB{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HA{}) || has_grant(gs, M.HC{}, u, M.HA{})), hne)
    case M.HA{} M.HA{} M.HC{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HA{}) || has_grant(gs, M.HA{}, u, M.HA{})), hne)
    case M.HA{} M.HA{} M.HC{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HA{}) || has_grant(gs, M.HB{}, u, M.HA{})), hne)
    case M.HA{} M.HA{} M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HA{}) || has_grant(gs, M.HC{}, u, M.HA{})), hne)
    case M.HA{} M.HB{} M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HA{}) || has_grant(gs, M.HA{}, u, M.HA{})), hq)
    case M.HA{} M.HB{} M.HA{} M.HB{}:
      or_l(has_grant(gs, M.HA{}, u, M.HA{}), has_grant(gs, M.HB{}, u, M.HA{}), hc)
    case M.HA{} M.HB{} M.HA{} M.HC{}:
      or_l(has_grant(gs, M.HA{}, u, M.HA{}), has_grant(gs, M.HC{}, u, M.HA{}), hc)
    case M.HA{} M.HB{} M.HB{} M.HA{}:
      or_l(has_grant(gs, M.HB{}, u, M.HA{}), has_grant(gs, M.HA{}, u, M.HA{}), hg)
    case M.HA{} M.HB{} M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HA{}) || has_grant(gs, M.HB{}, u, M.HA{})), hq)
    case M.HA{} M.HB{} M.HB{} M.HC{}:
      or_l(has_grant(gs, M.HB{}, u, M.HA{}), has_grant(gs, M.HC{}, u, M.HA{}), hg)
    case M.HA{} M.HB{} M.HC{} M.HA{}:
      or_r(has_grant(gs, M.HC{}, u, M.HA{}), has_grant(gs, M.HA{}, u, M.HA{}), hc)
    case M.HA{} M.HB{} M.HC{} M.HB{}:
      or_r(has_grant(gs, M.HC{}, u, M.HA{}), has_grant(gs, M.HB{}, u, M.HA{}), hg)
    case M.HA{} M.HB{} M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HA{}) || has_grant(gs, M.HC{}, u, M.HA{})), hq)
    case M.HA{} M.HC{} M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HA{}) || has_grant(gs, M.HA{}, u, M.HA{})), hq)
    case M.HA{} M.HC{} M.HA{} M.HB{}:
      or_l(has_grant(gs, M.HA{}, u, M.HA{}), has_grant(gs, M.HB{}, u, M.HA{}), hc)
    case M.HA{} M.HC{} M.HA{} M.HC{}:
      or_l(has_grant(gs, M.HA{}, u, M.HA{}), has_grant(gs, M.HC{}, u, M.HA{}), hc)
    case M.HA{} M.HC{} M.HB{} M.HA{}:
      or_r(has_grant(gs, M.HB{}, u, M.HA{}), has_grant(gs, M.HA{}, u, M.HA{}), hc)
    case M.HA{} M.HC{} M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HA{}) || has_grant(gs, M.HB{}, u, M.HA{})), hq)
    case M.HA{} M.HC{} M.HB{} M.HC{}:
      or_r(has_grant(gs, M.HB{}, u, M.HA{}), has_grant(gs, M.HC{}, u, M.HA{}), hg)
    case M.HA{} M.HC{} M.HC{} M.HA{}:
      or_l(has_grant(gs, M.HC{}, u, M.HA{}), has_grant(gs, M.HA{}, u, M.HA{}), hg)
    case M.HA{} M.HC{} M.HC{} M.HB{}:
      or_l(has_grant(gs, M.HC{}, u, M.HA{}), has_grant(gs, M.HB{}, u, M.HA{}), hg)
    case M.HA{} M.HC{} M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HA{}) || has_grant(gs, M.HC{}, u, M.HA{})), hq)
    case M.HB{} M.HA{} M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HB{}) || has_grant(gs, M.HA{}, u, M.HB{})), hq)
    case M.HB{} M.HA{} M.HA{} M.HB{}:
      or_l(has_grant(gs, M.HA{}, u, M.HB{}), has_grant(gs, M.HB{}, u, M.HB{}), hg)
    case M.HB{} M.HA{} M.HA{} M.HC{}:
      or_l(has_grant(gs, M.HA{}, u, M.HB{}), has_grant(gs, M.HC{}, u, M.HB{}), hg)
    case M.HB{} M.HA{} M.HB{} M.HA{}:
      or_l(has_grant(gs, M.HB{}, u, M.HB{}), has_grant(gs, M.HA{}, u, M.HB{}), hc)
    case M.HB{} M.HA{} M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HB{}) || has_grant(gs, M.HB{}, u, M.HB{})), hq)
    case M.HB{} M.HA{} M.HB{} M.HC{}:
      or_l(has_grant(gs, M.HB{}, u, M.HB{}), has_grant(gs, M.HC{}, u, M.HB{}), hc)
    case M.HB{} M.HA{} M.HC{} M.HA{}:
      or_r(has_grant(gs, M.HC{}, u, M.HB{}), has_grant(gs, M.HA{}, u, M.HB{}), hg)
    case M.HB{} M.HA{} M.HC{} M.HB{}:
      or_r(has_grant(gs, M.HC{}, u, M.HB{}), has_grant(gs, M.HB{}, u, M.HB{}), hc)
    case M.HB{} M.HA{} M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HB{}) || has_grant(gs, M.HC{}, u, M.HB{})), hq)
    case M.HB{} M.HB{} M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HB{}) || has_grant(gs, M.HA{}, u, M.HB{})), hne)
    case M.HB{} M.HB{} M.HA{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HB{}) || has_grant(gs, M.HB{}, u, M.HB{})), hne)
    case M.HB{} M.HB{} M.HA{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HB{}) || has_grant(gs, M.HC{}, u, M.HB{})), hne)
    case M.HB{} M.HB{} M.HB{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HB{}) || has_grant(gs, M.HA{}, u, M.HB{})), hne)
    case M.HB{} M.HB{} M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HB{}) || has_grant(gs, M.HB{}, u, M.HB{})), hne)
    case M.HB{} M.HB{} M.HB{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HB{}) || has_grant(gs, M.HC{}, u, M.HB{})), hne)
    case M.HB{} M.HB{} M.HC{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HB{}) || has_grant(gs, M.HA{}, u, M.HB{})), hne)
    case M.HB{} M.HB{} M.HC{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HB{}) || has_grant(gs, M.HB{}, u, M.HB{})), hne)
    case M.HB{} M.HB{} M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HB{}) || has_grant(gs, M.HC{}, u, M.HB{})), hne)
    case M.HB{} M.HC{} M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HB{}) || has_grant(gs, M.HA{}, u, M.HB{})), hq)
    case M.HB{} M.HC{} M.HA{} M.HB{}:
      or_r(has_grant(gs, M.HA{}, u, M.HB{}), has_grant(gs, M.HB{}, u, M.HB{}), hc)
    case M.HB{} M.HC{} M.HA{} M.HC{}:
      or_r(has_grant(gs, M.HA{}, u, M.HB{}), has_grant(gs, M.HC{}, u, M.HB{}), hg)
    case M.HB{} M.HC{} M.HB{} M.HA{}:
      or_l(has_grant(gs, M.HB{}, u, M.HB{}), has_grant(gs, M.HA{}, u, M.HB{}), hc)
    case M.HB{} M.HC{} M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HB{}) || has_grant(gs, M.HB{}, u, M.HB{})), hq)
    case M.HB{} M.HC{} M.HB{} M.HC{}:
      or_l(has_grant(gs, M.HB{}, u, M.HB{}), has_grant(gs, M.HC{}, u, M.HB{}), hc)
    case M.HB{} M.HC{} M.HC{} M.HA{}:
      or_l(has_grant(gs, M.HC{}, u, M.HB{}), has_grant(gs, M.HA{}, u, M.HB{}), hg)
    case M.HB{} M.HC{} M.HC{} M.HB{}:
      or_l(has_grant(gs, M.HC{}, u, M.HB{}), has_grant(gs, M.HB{}, u, M.HB{}), hg)
    case M.HB{} M.HC{} M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HB{}) || has_grant(gs, M.HC{}, u, M.HB{})), hq)
    case M.HC{} M.HA{} M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HC{}) || has_grant(gs, M.HA{}, u, M.HC{})), hq)
    case M.HC{} M.HA{} M.HA{} M.HB{}:
      or_l(has_grant(gs, M.HA{}, u, M.HC{}), has_grant(gs, M.HB{}, u, M.HC{}), hg)
    case M.HC{} M.HA{} M.HA{} M.HC{}:
      or_l(has_grant(gs, M.HA{}, u, M.HC{}), has_grant(gs, M.HC{}, u, M.HC{}), hg)
    case M.HC{} M.HA{} M.HB{} M.HA{}:
      or_r(has_grant(gs, M.HB{}, u, M.HC{}), has_grant(gs, M.HA{}, u, M.HC{}), hg)
    case M.HC{} M.HA{} M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HC{}) || has_grant(gs, M.HB{}, u, M.HC{})), hq)
    case M.HC{} M.HA{} M.HB{} M.HC{}:
      or_r(has_grant(gs, M.HB{}, u, M.HC{}), has_grant(gs, M.HC{}, u, M.HC{}), hc)
    case M.HC{} M.HA{} M.HC{} M.HA{}:
      or_l(has_grant(gs, M.HC{}, u, M.HC{}), has_grant(gs, M.HA{}, u, M.HC{}), hc)
    case M.HC{} M.HA{} M.HC{} M.HB{}:
      or_l(has_grant(gs, M.HC{}, u, M.HC{}), has_grant(gs, M.HB{}, u, M.HC{}), hc)
    case M.HC{} M.HA{} M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HC{}) || has_grant(gs, M.HC{}, u, M.HC{})), hq)
    case M.HC{} M.HB{} M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HC{}) || has_grant(gs, M.HA{}, u, M.HC{})), hq)
    case M.HC{} M.HB{} M.HA{} M.HB{}:
      or_r(has_grant(gs, M.HA{}, u, M.HC{}), has_grant(gs, M.HB{}, u, M.HC{}), hg)
    case M.HC{} M.HB{} M.HA{} M.HC{}:
      or_r(has_grant(gs, M.HA{}, u, M.HC{}), has_grant(gs, M.HC{}, u, M.HC{}), hc)
    case M.HC{} M.HB{} M.HB{} M.HA{}:
      or_l(has_grant(gs, M.HB{}, u, M.HC{}), has_grant(gs, M.HA{}, u, M.HC{}), hg)
    case M.HC{} M.HB{} M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HC{}) || has_grant(gs, M.HB{}, u, M.HC{})), hq)
    case M.HC{} M.HB{} M.HB{} M.HC{}:
      or_l(has_grant(gs, M.HB{}, u, M.HC{}), has_grant(gs, M.HC{}, u, M.HC{}), hg)
    case M.HC{} M.HB{} M.HC{} M.HA{}:
      or_l(has_grant(gs, M.HC{}, u, M.HC{}), has_grant(gs, M.HA{}, u, M.HC{}), hc)
    case M.HC{} M.HB{} M.HC{} M.HB{}:
      or_l(has_grant(gs, M.HC{}, u, M.HC{}), has_grant(gs, M.HB{}, u, M.HC{}), hc)
    case M.HC{} M.HB{} M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HC{}) || has_grant(gs, M.HC{}, u, M.HC{})), hq)
    case M.HC{} M.HC{} M.HA{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HC{}) || has_grant(gs, M.HA{}, u, M.HC{})), hne)
    case M.HC{} M.HC{} M.HA{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HC{}) || has_grant(gs, M.HB{}, u, M.HC{})), hne)
    case M.HC{} M.HC{} M.HA{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HA{}, u, M.HC{}) || has_grant(gs, M.HC{}, u, M.HC{})), hne)
    case M.HC{} M.HC{} M.HB{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HC{}) || has_grant(gs, M.HA{}, u, M.HC{})), hne)
    case M.HC{} M.HC{} M.HB{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HC{}) || has_grant(gs, M.HB{}, u, M.HC{})), hne)
    case M.HC{} M.HC{} M.HB{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HB{}, u, M.HC{}) || has_grant(gs, M.HC{}, u, M.HC{})), hne)
    case M.HC{} M.HC{} M.HC{} M.HA{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HC{}) || has_grant(gs, M.HA{}, u, M.HC{})), hne)
    case M.HC{} M.HC{} M.HC{} M.HB{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HC{}) || has_grant(gs, M.HB{}, u, M.HC{})), hne)
    case M.HC{} M.HC{} M.HC{} M.HC{}:
      Empty.absurd(S.T(has_grant(gs, M.HC{}, u, M.HC{}) || has_grant(gs, M.HC{}, u, M.HC{})), hne)

def voter2(+gs: List<&2, M.Grant>, +c: M.Host, +u: Nat, +q1: M.Host, +q2: M.Host, +hg: S.T(HG(gs, c, u)),
  +hq: S.T(Bool.not(M.Host.eq(q1, q2)))) -> S.T(has_grant(gs, q1, u, c) || has_grant(gs, q2, u, c)):
  +hc = and_l(has_grant(gs, c, u, c), has_grant(gs, M.other1(c), u, c) || has_grant(gs, M.other2(c), u, c), hg)
  or_e(has_grant(gs, M.other1(c), u, c), has_grant(gs, M.other2(c), u, c),
    and_r(has_grant(gs, c, u, c), has_grant(gs, M.other1(c), u, c) || has_grant(gs, M.other2(c), u, c), hg),
    S.T(has_grant(gs, q1, u, c) || has_grant(gs, q2, u, c)),
    +y => voter_g(gs, c, M.other1(c), u, q1, q2, hc, y, neq_sym(c, M.other1(c), ne1(c)), hq),
    +y => voter_g(gs, c, M.other2(c), u, q1, q2, hc, y, neq_sym(c, M.other2(c), ne2(c)), hq))

# Wins, with what they won with
# -----------------------------

# nil, or a top term below u
def hl_ok(+w: List<&2, M.Entry>, +u: Nat) -> Bool:
  nil(w) || Nat.is_lt(M.head_epoch(w), u)

# each win: the log it won with has its top term below the win's term, is a
# chain of records, and is what the winner's own votes in that term named
def LF(+l: M.LeaderRec, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match l:
    case M.LeaderRec{+c, +u, +w}:
      hl_ok(w, u) && (TC(tb, w) && all_own(gs, c, u, w))

def LFS(ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match ls:
    case Nil{}:
      True{}
    case +l <> r:
      LF(l, gs, tb) && LFS(r, gs, tb)

def nil_le(w: List<&2, M.Entry>, n: Nat, h: S.T(nil(w))) -> S.T(Nat.is_le(M.head_epoch(w), n)):
  match w:
    case Nil{}:
      le_zero(n)
    case x <> r:
      Empty.absurd(S.T(Nat.is_le(M.head_epoch(x <> r), n)), h)

def hl_n(+w: List<&2, M.Entry>, +u: Nat, +n: Nat, h: S.T(hl_ok(w, u)), +hu: S.T(Nat.is_le(u, 1n+n)))
  -> S.T(Nat.is_le(M.head_epoch(w), n)):
  or_e(nil(w), Nat.is_lt(M.head_epoch(w), u), h, S.T(Nat.is_le(M.head_epoch(w), n)),
    +a => nil_le(w, n, a),
    +a => lt_s_le(M.head_epoch(w), n, lt_le_trans(M.head_epoch(w), u, 1n+n, a, hu)))

# A new commit: every win above t holds p, by induction on the win's term.
# The committing leader s1 gave no vote above t; q2's votes above t hold p.
def hab_walk(ls1: List<&2, M.LeaderRec>, +ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>,
  +tb: List<&2, List<&2, M.Entry>>, +p: List<&2, M.Entry>, +t: Nat, +n: Nat, +s1: M.Host, +q2: M.Host,
  +hal: S.T(AL(ls1, gs)), +hlf: S.T(LFS(ls1, gs, tb)), +hb1: S.T(HAb(p, t, n, ls1)), +hab: S.T(HAb(p, t, n, ls)),
  +hgl: S.T(GL(gs, s1, t)), +hq: S.T(Bool.not(M.Host.eq(s1, q2))), +hgc: S.T(GC(gs, q2, t, p)),
  +hgf: S.T(GFS(gs, gs, tb)), +hut: S.T(S.all_up_to_date(gs)), +hsr: S.T(SR(tb)), +hfw: S.T(FWT(tb)),
  +hrw: S.T(RW(tb, ls)), +hne: S.T(nonempty(p)), +hep: S.T(Nat.is_eq(M.head_epoch(p), t)))
  -> S.T(HAb(p, t, 1n+n, ls1)):
  match ls1:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+c, +u, +w} <> +r:
      +c1 = Nat.is_lt(t, u) && Nat.is_le(u, 1n+n)
      +c0 = Nat.is_lt(t, u) && Nat.is_le(u, n)
      +lf = and_l(LF(M.LeaderRec{c, u, w}, gs, tb), LFS(r, gs, tb), hlf)
      +hg = and_l(HG(gs, c, u), AL(r, gs), hal)
      and_i(S.imp(c1, suf(p, w)), HAb(p, t, 1n+n, r),
        imp_from(c1, suf(p, w),
          +y => bool_case(Nat.is_le(u, n), z => S.T(suf(p, w)),
            +a => imp_e(c0, suf(p, w), and_l(S.imp(c0, suf(p, w)), HAb(p, t, n, r), hb1),
              and_i(Nat.is_lt(t, u), Nat.is_le(u, n), and_l(Nat.is_lt(t, u), Nat.is_le(u, 1n+n), y), a)),
            +a => or_e(has_grant(gs, s1, u, c), has_grant(gs, q2, u, c), voter2(gs, c, u, s1, q2, hg, hq),
              S.T(suf(p, w)),
              +b => Empty.absurd(S.T(suf(p, w)),
                not_e(Nat.is_lt(t, u), le_nlt(u, t, gl_le(gs, s1, t, u, c, hgl, b)),
                  and_l(Nat.is_lt(t, u), Nat.is_le(u, 1n+n), y))),
              +b => elect_find(gs, gs, tb, ls, q2, u, c, p, t, n, w, b, hgc, hgf, hut,
                and_r(TC(tb, w), all_own(gs, c, u, w), and_r(hl_ok(w, u), TC(tb, w) && all_own(gs, c, u, w), lf)),
                and_l(Nat.is_lt(t, u), Nat.is_le(u, 1n+n), y), hsr, hfw, hrw, hne, hep,
                and_l(TC(tb, w), all_own(gs, c, u, w), and_r(hl_ok(w, u), TC(tb, w) && all_own(gs, c, u, w), lf)),
                hab,
                hl_n(w, u, n, and_l(hl_ok(w, u), TC(tb, w) && all_own(gs, c, u, w), lf),
                  and_r(Nat.is_lt(t, u), Nat.is_le(u, 1n+n), y)))))),
        hab_walk(r, ls, gs, tb, p, t, n, s1, q2, and_r(HG(gs, c, u), AL(r, gs), hal),
          and_r(LF(M.LeaderRec{c, u, w}, gs, tb), LFS(r, gs, tb), hlf), and_r(S.imp(c0, suf(p, w)), HAb(p, t, n, r), hb1),
          hab, hgl, hq, hgc, hgf, hut, hsr, hfw, hrw, hne, hep))

def hab_all(+ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>,
  +p: List<&2, M.Entry>, +t: Nat, n: Nat, +s1: M.Host, +q2: M.Host, +hal: S.T(AL(ls, gs)),
  +hlf: S.T(LFS(ls, gs, tb)), +hgl: S.T(GL(gs, s1, t)), +hq: S.T(Bool.not(M.Host.eq(s1, q2))),
  +hgc: S.T(GC(gs, q2, t, p)), +hgf: S.T(GFS(gs, gs, tb)), +hut: S.T(S.all_up_to_date(gs)), +hsr: S.T(SR(tb)),
  +hfw: S.T(FWT(tb)), +hrw: S.T(RW(tb, ls)), +hne: S.T(nonempty(p)), +hep: S.T(Nat.is_eq(M.head_epoch(p), t)))
  -> S.T(HAb(p, t, n, ls)):
  match n:
    case 0n:
      hab_zero(p, t, ls)
    case 1n+(+k):
      +ih = hab_all(ls, gs, tb, p, t, k, s1, q2, hal, hlf, hgl, hq, hgc, hgf, hut, hsr, hfw, hrw, hne, hep)
      hab_walk(ls, ls, gs, tb, p, t, k, s1, q2, hal, hlf, ih, ih, hgl, hq, hgc, hgf, hut, hsr, hfw, hrw, hne, hep)

def ha_commit(+ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>,
  +p: List<&2, M.Entry>, +t: Nat, +s1: M.Host, +q2: M.Host, +hal: S.T(AL(ls, gs)),
  +hlf: S.T(LFS(ls, gs, tb)), +hgl: S.T(GL(gs, s1, t)), +hq: S.T(Bool.not(M.Host.eq(s1, q2))),
  +hgc: S.T(GC(gs, q2, t, p)), +hgf: S.T(GFS(gs, gs, tb)), +hut: S.T(S.all_up_to_date(gs)), +hsr: S.T(SR(tb)),
  +hfw: S.T(FWT(tb)), +hrw: S.T(RW(tb, ls)), +hne: S.T(nonempty(p)), +hep: S.T(Nat.is_eq(M.head_epoch(p), t)))
  -> S.T(HA(p, t, ls)):
  ha_of(p, t, maxT(ls), ls,
    hab_all(ls, gs, tb, p, t, maxT(ls), s1, q2, hal, hlf, hgl, hq, hgc, hgf, hut, hsr, hfw, hrw, hne, hep),
    bnd_max(ls))

# The law 8 invariant
# -------------------
# Facts that name another laptop's log read it from N3, the three laptops'
# nodes. place puts the acting laptop's node in its slot, with x1 the node of
# other1(self) and x2 the node of other2(self).

type N3 is Data:
  N3{a: M.Node, b: M.Node, c: M.Node}

def get3(n: N3, h: M.Host) -> M.Node:
  N3{a, b, c} = n
  match h:
    case M.HA{}:
      a
    case M.HB{}:
      b
    case M.HC{}:
      c

def place(self: M.Host, nd: M.Node, x1: M.Node, x2: M.Node) -> N3:
  match self:
    case M.HA{}:
      N3{nd, x1, x2}
    case M.HB{}:
      N3{x1, nd, x2}
    case M.HC{}:
      N3{x1, x2, nd}

def gcs(gh: M.Ghost) -> List<&2, M.Commit>:
  M.Ghost{gs, ls, cs, tb} = gh
  cs

# y lies below q's log, and q's votes above t hold y
def HOLDSn(+y: List<&2, M.Entry>, +q: M.Host, +t: Nat, nd: M.Node, +gs: List<&2, M.Grant>) -> Bool:
  suf(y, M.log_of(nd)) && GC(gs, q, t, y)

# a commit: its two laptops differ and hold the prefix, the prefix is not
# empty and its top term is the commit's, and every win above it holds it
def CF(+c: M.Commit, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match c:
    case M.Commit{+t, k, +p, +q1, +q2}:
      Bool.not(M.Host.eq(q1, q2)) && (HOLDSn(p, q1, t, get3(n3, q1), gs) && (HOLDSn(p, q2, t, get3(n3, q2), gs)
        && ((nonempty(p) && Nat.is_eq(M.head_epoch(p), t)) && HA(p, t, ls))))

def CFS(cs: List<&2, M.Commit>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match cs:
    case Nil{}:
      True{}
    case +c <> r:
      CF(c, n3, gs, ls) && CFS(r, n3, gs, ls)

# a leader's progress for follower q: q holds the leader's log up to the seq
def PFq(+q: M.Host, x: M.Peer, +t: Nat, +el: List<&2, M.Entry>, +ndq: M.Node, +gs: List<&2, M.Grant>) -> Bool:
  match x:
    case M.Peer{None{}, rs}:
      True{}
    case M.Peer{Some{+v}, rs}:
      Nat.is_le(v, M.len(el)) && HOLDSn(M.upto(el, v), q, t, ndq, gs)

def pend_ep(p: Maybe<&2, M.Entry>, +t: Nat) -> Bool:
  match p:
    case None{}:
      True{}
    case Some{M.Entry{e, i, k}}:
      Nat.is_eq(e, t)

# the progress for the two other laptops (y1, y2 their nodes)
def PP(+h: M.Host, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer, +t: Nat, +el: List<&2, M.Entry>, +y1: M.Node, +y2: M.Node,
  +gs: List<&2, M.Grant>) -> Bool:
  match h:
    case M.HA{}:
      PFq(M.HB{}, pb, t, el, y1, gs) && PFq(M.HC{}, pc, t, el, y2, gs)
    case M.HB{}:
      PFq(M.HA{}, pa, t, el, y1, gs) && PFq(M.HC{}, pc, t, el, y2, gs)
    case M.HC{}:
      PFq(M.HA{}, pa, t, el, y1, gs) && PFq(M.HB{}, pb, t, el, y2, gs)

# one laptop h, with y1, y2 the nodes of other1(h), other2(h): its log's top
# term is at most its term; a leader's pending write is of its term, its log
# with the write lies above its win's log, and its progress is good; a
# candidate's own votes in its term name its log
def NF(+h: M.Host, nd: M.Node, +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, +pa, +pb, +pc}}:
      Nat.is_le(M.head_epoch(l), t)
        && (S.imp(M.is_leader(r), pend_ep(p, t) && (hasLRw(ls, t, M.ext(p, l)) && PP(h, pa, pb, pc, t, M.ext(p, l), y1, y2, gs)))
          && S.imp(M.is_candidate(r), all_own(gs, h, t, l)))

def NFS(n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match n3:
    case N3{+a, +b, +c}:
      NF(M.HA{}, a, b, c, gs, ls) && (NF(M.HB{}, b, a, c, gs, ls) && NF(M.HC{}, c, a, b, gs, ls))

# if nd leads term t, y lies below its log with the pending write
def LFN(+y: List<&2, M.Entry>, +t: Nat, nd: M.Node) -> Bool:
  match nd:
    case M.Node{M.Disk{+tn, v, +l}, M.Mem{+r, ld, f, c, +p, e, pa, pb, pc}}:
      S.imp(M.is_leader(r) && Nat.is_eq(tn, t), suf(y, M.ext(p, l)))

# an append answer from f to h: f's log up to hseq has the id hid, f's votes
# above the term asked hold it, and an accepted answer's prefix lies below
# h's log while h leads that term
def RZ(+z: List<&2, M.Entry>, +f: M.Host, +h: M.Host, +asked: Nat, +ok: Bool, +hid: Maybe<&2, Nat>, +n3: N3,
  +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>) -> Bool:
  M.opt_eq(M.head_id(z), hid) && (GC(gs, f, asked, z) && S.imp(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3, h))))

def RQ(+f: M.Host, +h: M.Host, +asked: Nat, +ok: Bool, +hseq: Nat, +hid: Maybe<&2, Nat>, +n3: N3,
  +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>) -> Bool:
  Nat.is_le(hseq, M.len(M.log_of(get3(n3, f))))
    && RZ(M.upto(M.log_of(get3(n3, f)), hseq), f, h, asked, ok, hid, n3, gs, ls)

def MF(m: M.Msg, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match m:
    case M.VoteReq{+c, to, +pre, +T, +clog}:
      S.imp(Bool.not(pre), has_ownc(gs, c, T, clog))
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      True{}
    case M.AppReq{+h, to, +t, prev, pid, +es, +resync, +base}:
      S.imp(Bool.not(resync), hasLR(ls, t) && (Nat.is_le(M.head_epoch(M.app(es, base)), t) && LFN(M.app(es, base), t, get3(n3, h))))
    case M.AppRep{+f, +h, +asked, rt, +ok, +r, +hseq, +hid}:
      S.imp(ok || M.is_behind(r), RQ(f, h, asked, ok, hseq, hid, n3, gs, ls))

def MFS(ms: List<&2, M.Msg>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match ms:
    case Nil{}:
      True{}
    case +m <> r:
      MF(m, n3, gs, ls) && MFS(r, n3, gs, ls)

# the top entry of a record has a request id no entry below it has
def HFe(x: List<&2, M.Entry>) -> Bool:
  match x:
    case Nil{}:
      True{}
    case M.Entry{e, i, k} <> +t:
      S.req_fresh(k, t)

def HF(tb: List<&2, List<&2, M.Entry>>) -> Bool:
  match tb:
    case Nil{}:
      True{}
    case +x <> r:
      HFe(x) && HF(r)

def hf_add(tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>, +w: S.T(HF(tb)), +h: S.T(HFe(z)))
  -> S.T(HF(M.tadd(tb, z))):
  match tb:
    case Nil{}:
      and_i(HFe(z), True{}, h, Unit{})
    case +x <> +r:
      and_i(HFe(x), HF(M.tadd(r, z)), and_l(HFe(x), HF(r), w), hf_add(r, z, and_r(HFe(x), HF(r), w), h))

def TF(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>) -> Bool:
  SR(tb) && (FWT(tb) && (RW(tb, ls) && HF(tb)))

def F8B(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, net: List<&2, M.Msg>) -> Bool:
  TF(tb, ls) && (LFS(ls, gs, tb) && (GFS(gs, gs, tb) && (CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls)))))

# the invariant while laptop self handles an event, and once it is done
def H8(+self: M.Host, nd: M.Node, +gh: M.Ghost, x1: M.Node, x2: M.Node, rest: List<&2, M.Msg>) -> Data:
  S.T(F8B(place(self, nd, x1, x2), ggs(gh), gls(gh), gcs(gh), gtb(gh), rest))

def H8Out(+self: M.Host, o: M.Out, +x1: M.Node, +x2: M.Node, rest: List<&2, M.Msg>) -> Data:
  M.Out{+nd, msgs, +gh} = o
  S.T(MFS(msgs, place(self, nd, x1, x2), ggs(gh), gls(gh))
    && F8B(place(self, nd, x1, x2), ggs(gh), gls(gh), gcs(gh), gtb(gh), rest))

# Pieces of F8B
def f8b_mk(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, a: S.T(TF(tb, ls)), b: S.T(LFS(ls, gs, tb)),
  c: S.T(GFS(gs, gs, tb)), d: S.T(CFS(cs, n3, gs, ls)), e: S.T(NFS(n3, gs, ls)), f: S.T(MFS(net, n3, gs, ls)))
  -> S.T(F8B(n3, gs, ls, cs, tb, net)):
  and_i(TF(tb, ls), LFS(ls, gs, tb) && (GFS(gs, gs, tb) && (CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls)))), a,
    and_i(LFS(ls, gs, tb), GFS(gs, gs, tb) && (CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls))), b,
      and_i(GFS(gs, gs, tb), CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls)), c,
        and_i(CFS(cs, n3, gs, ls), NFS(n3, gs, ls) && MFS(net, n3, gs, ls), d,
          and_i(NFS(n3, gs, ls), MFS(net, n3, gs, ls), e, f)))))

def f8b_tf(-n3: N3, -gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, -cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, -net: List<&2, M.Msg>, w: S.T(F8B(n3, gs, ls, cs, tb, net))) -> S.T(TF(tb, ls)):
  and_l(TF(tb, ls), LFS(ls, gs, tb) && (GFS(gs, gs, tb) && (CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls)))), w)

def f8b_r1(-n3: N3, -gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, -cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, -net: List<&2, M.Msg>, w: S.T(F8B(n3, gs, ls, cs, tb, net)))
  -> S.T(LFS(ls, gs, tb) && (GFS(gs, gs, tb) && (CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls))))):
  and_r(TF(tb, ls), LFS(ls, gs, tb) && (GFS(gs, gs, tb) && (CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls)))), w)

def f8b_lfs(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, w: S.T(F8B(n3, gs, ls, cs, tb, net))) -> S.T(LFS(ls, gs, tb)):
  and_l(LFS(ls, gs, tb), GFS(gs, gs, tb) && (CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls))),
    f8b_r1(n3, gs, ls, cs, tb, net, w))

def f8b_r2(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, w: S.T(F8B(n3, gs, ls, cs, tb, net)))
  -> S.T(GFS(gs, gs, tb) && (CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls)))):
  and_r(LFS(ls, gs, tb), GFS(gs, gs, tb) && (CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls))),
    f8b_r1(n3, gs, ls, cs, tb, net, w))

def f8b_gfs(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, w: S.T(F8B(n3, gs, ls, cs, tb, net))) -> S.T(GFS(gs, gs, tb)):
  and_l(GFS(gs, gs, tb), CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls)), f8b_r2(n3, gs, ls, cs, tb, net, w))

def f8b_r3(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, w: S.T(F8B(n3, gs, ls, cs, tb, net)))
  -> S.T(CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls))):
  and_r(GFS(gs, gs, tb), CFS(cs, n3, gs, ls) && (NFS(n3, gs, ls) && MFS(net, n3, gs, ls)), f8b_r2(n3, gs, ls, cs, tb, net, w))

def f8b_cfs(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, w: S.T(F8B(n3, gs, ls, cs, tb, net))) -> S.T(CFS(cs, n3, gs, ls)):
  and_l(CFS(cs, n3, gs, ls), NFS(n3, gs, ls) && MFS(net, n3, gs, ls), f8b_r3(n3, gs, ls, cs, tb, net, w))

def f8b_nfs(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, w: S.T(F8B(n3, gs, ls, cs, tb, net))) -> S.T(NFS(n3, gs, ls)):
  and_l(NFS(n3, gs, ls), MFS(net, n3, gs, ls),
    and_r(CFS(cs, n3, gs, ls), NFS(n3, gs, ls) && MFS(net, n3, gs, ls), f8b_r3(n3, gs, ls, cs, tb, net, w)))

def f8b_mfs(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, w: S.T(F8B(n3, gs, ls, cs, tb, net))) -> S.T(MFS(net, n3, gs, ls)):
  and_r(NFS(n3, gs, ls), MFS(net, n3, gs, ls),
    and_r(CFS(cs, n3, gs, ls), NFS(n3, gs, ls) && MFS(net, n3, gs, ls), f8b_r3(n3, gs, ls, cs, tb, net, w)))

# Logs that only grow
# -------------------

# a step's change at one laptop: if it leads afterwards, it led the same term
# before with its log (and pending write) below the new one, or no win of
# that term was in the history before
def GRL(+nd: M.Node, +nd2: M.Node, +ls: List<&2, M.LeaderRec>) -> Bool:
  S.imp(M.is_leader(M.role_of(nd2)),
    ((M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), M.term_of(nd2)))
      && suf(M.ext(M.pending_of(nd), M.log_of(nd)), M.ext(M.pending_of(nd2), M.log_of(nd2))))
    || noLRt(ls, M.term_of(nd2)))

def G1(+nd: M.Node, +nd2: M.Node, +ls: List<&2, M.LeaderRec>) -> Bool:
  suf(M.log_of(nd), M.log_of(nd2)) && GRL(nd, nd2, ls)

def G3(+n3: N3, +n3b: N3, +ls: List<&2, M.LeaderRec>) -> Bool:
  G1(get3(n3, M.HA{}), get3(n3b, M.HA{}), ls) && (G1(get3(n3, M.HB{}), get3(n3b, M.HB{}), ls)
    && G1(get3(n3, M.HC{}), get3(n3b, M.HC{}), ls))

def grl_refl(+x: M.Node, +ls: List<&2, M.LeaderRec>) -> S.T(GRL(x, x, ls)):
  +el = M.ext(M.pending_of(x), M.log_of(x))
  +a0 = M.is_leader(M.role_of(x)) && Nat.is_eq(M.term_of(x), M.term_of(x))
  imp_from(M.is_leader(M.role_of(x)), (a0 && suf(el, el)) || noLRt(ls, M.term_of(x)),
    +a => or_l(a0 && suf(el, el), noLRt(ls, M.term_of(x)),
      and_i(a0, suf(el, el), and_i(M.is_leader(M.role_of(x)), Nat.is_eq(M.term_of(x), M.term_of(x)), a, eq_refl(M.term_of(x))),
        suf_refl(el))))

def g1_refl(+x: M.Node, +ls: List<&2, M.LeaderRec>) -> S.T(G1(x, x, ls)):
  and_i(suf(M.log_of(x), M.log_of(x)), GRL(x, x, ls), suf_refl(M.log_of(x)), grl_refl(x, ls))

def g3_get(+n3: N3, +n3b: N3, +ls: List<&2, M.LeaderRec>, +q: M.Host, +w: S.T(G3(n3, n3b, ls)))
  -> S.T(G1(get3(n3, q), get3(n3b, q), ls)):
  match q:
    case M.HA{}:
      and_l(G1(get3(n3, M.HA{}), get3(n3b, M.HA{}), ls),
        G1(get3(n3, M.HB{}), get3(n3b, M.HB{}), ls) && G1(get3(n3, M.HC{}), get3(n3b, M.HC{}), ls), w)
    case M.HB{}:
      and_l(G1(get3(n3, M.HB{}), get3(n3b, M.HB{}), ls), G1(get3(n3, M.HC{}), get3(n3b, M.HC{}), ls),
        and_r(G1(get3(n3, M.HA{}), get3(n3b, M.HA{}), ls),
          G1(get3(n3, M.HB{}), get3(n3b, M.HB{}), ls) && G1(get3(n3, M.HC{}), get3(n3b, M.HC{}), ls), w))
    case M.HC{}:
      and_r(G1(get3(n3, M.HB{}), get3(n3b, M.HB{}), ls), G1(get3(n3, M.HC{}), get3(n3b, M.HC{}), ls),
        and_r(G1(get3(n3, M.HA{}), get3(n3b, M.HA{}), ls),
          G1(get3(n3, M.HB{}), get3(n3b, M.HB{}), ls) && G1(get3(n3, M.HC{}), get3(n3b, M.HC{}), ls), w))

def holds_grow(+y: List<&2, M.Entry>, +q: M.Host, +t: Nat, +nd: M.Node, +nd2: M.Node, +gs: List<&2, M.Grant>,
  +h: S.T(suf(M.log_of(nd), M.log_of(nd2))), +w: S.T(HOLDSn(y, q, t, nd, gs))) -> S.T(HOLDSn(y, q, t, nd2, gs)):
  and_i(suf(y, M.log_of(nd2)), GC(gs, q, t, y),
    suf_trans(y, M.log_of(nd), M.log_of(nd2), and_l(suf(y, M.log_of(nd)), GC(gs, q, t, y), w), h),
    and_r(suf(y, M.log_of(nd)), GC(gs, q, t, y), w))

def g1_suf(+nd: M.Node, +nd2: M.Node, +ls: List<&2, M.LeaderRec>, w: S.T(G1(nd, nd2, ls)))
  -> S.T(suf(M.log_of(nd), M.log_of(nd2))):
  and_l(suf(M.log_of(nd), M.log_of(nd2)), GRL(nd, nd2, ls), w)

def g1_grl(+nd: M.Node, +nd2: M.Node, +ls: List<&2, M.LeaderRec>, w: S.T(G1(nd, nd2, ls))) -> S.T(GRL(nd, nd2, ls)):
  and_r(suf(M.log_of(nd), M.log_of(nd2)), GRL(nd, nd2, ls), w)

def g3_suf(+n3: N3, +n3b: N3, +ls: List<&2, M.LeaderRec>, +q: M.Host, +w: S.T(G3(n3, n3b, ls)))
  -> S.T(suf(M.log_of(get3(n3, q)), M.log_of(get3(n3b, q)))):
  g1_suf(get3(n3, q), get3(n3b, q), ls, g3_get(n3, n3b, ls, q, w))

def cf_grow(+c: M.Commit, +n3: N3, +n3b: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +hg: S.T(G3(n3, n3b, ls)), +w: S.T(CF(c, n3, gs, ls))) -> S.T(CF(c, n3b, gs, ls)):
  match c:
    case M.Commit{+t, k, +p, +q1, +q2}:
      +a = Bool.not(M.Host.eq(q1, q2))
      +e = (nonempty(p) && Nat.is_eq(M.head_epoch(p), t)) && HA(p, t, ls)
      +w1 = and_r(a, HOLDSn(p, q1, t, get3(n3, q1), gs) && (HOLDSn(p, q2, t, get3(n3, q2), gs) && e), w)
      +w2 = and_r(HOLDSn(p, q1, t, get3(n3, q1), gs), HOLDSn(p, q2, t, get3(n3, q2), gs) && e, w1)
      and_i(a, HOLDSn(p, q1, t, get3(n3b, q1), gs) && (HOLDSn(p, q2, t, get3(n3b, q2), gs) && e),
        and_l(a, HOLDSn(p, q1, t, get3(n3, q1), gs) && (HOLDSn(p, q2, t, get3(n3, q2), gs) && e), w),
        and_i(HOLDSn(p, q1, t, get3(n3b, q1), gs), HOLDSn(p, q2, t, get3(n3b, q2), gs) && e,
          holds_grow(p, q1, t, get3(n3, q1), get3(n3b, q1), gs, g3_suf(n3, n3b, ls, q1, hg),
            and_l(HOLDSn(p, q1, t, get3(n3, q1), gs), HOLDSn(p, q2, t, get3(n3, q2), gs) && e, w1)),
          and_i(HOLDSn(p, q2, t, get3(n3b, q2), gs), e,
            holds_grow(p, q2, t, get3(n3, q2), get3(n3b, q2), gs, g3_suf(n3, n3b, ls, q2, hg),
              and_l(HOLDSn(p, q2, t, get3(n3, q2), gs), e, w2)),
            and_r(HOLDSn(p, q2, t, get3(n3, q2), gs), e, w2))))

def cfs_grow(cs: List<&2, M.Commit>, +n3: N3, +n3b: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +hg: S.T(G3(n3, n3b, ls)), +w: S.T(CFS(cs, n3, gs, ls))) -> S.T(CFS(cs, n3b, gs, ls)):
  match cs:
    case Nil{}:
      Unit{}
    case +c <> +r:
      and_i(CF(c, n3b, gs, ls), CFS(r, n3b, gs, ls), cf_grow(c, n3, n3b, gs, ls, hg, and_l(CF(c, n3, gs, ls), CFS(r, n3, gs, ls), w)),
        cfs_grow(r, n3, n3b, gs, ls, hg, and_r(CF(c, n3, gs, ls), CFS(r, n3, gs, ls), w)))

def lfn_grow(+y: List<&2, M.Entry>, +t: Nat, nd: M.Node, nd2: M.Node, +ls: List<&2, M.LeaderRec>,
  +hl: S.T(hasLR(ls, t)), +hg: S.T(GRL(nd, nd2, ls)), +w: S.T(LFN(y, t, nd))) -> S.T(LFN(y, t, nd2)):
  match nd nd2:
    case M.Node{M.Disk{+t1, v1, +l1}, M.Mem{+r1, ld1, f1, c1, +p1, e1, pa1, pb1, pc1}}
         M.Node{M.Disk{+t2, v2, +l2}, M.Mem{+r2, ld2, f2, c2, +p2, e2, pa2, pb2, pc2}}:
      +e1x = M.ext(p1, l1)
      +e2x = M.ext(p2, l2)
      +a0 = (M.is_leader(r1) && Nat.is_eq(t1, t2)) && suf(e1x, e2x)
      imp_from(M.is_leader(r2) && Nat.is_eq(t2, t), suf(y, e2x),
        +a => or_e(a0, noLRt(ls, t2), imp_e(M.is_leader(r2), a0 || noLRt(ls, t2), hg, and_l(M.is_leader(r2), Nat.is_eq(t2, t), a)),
          S.T(suf(y, e2x)),
          +b => suf_trans(y, e1x, e2x,
            imp_e(M.is_leader(r1) && Nat.is_eq(t1, t), suf(y, e1x), w,
              and_i(M.is_leader(r1), Nat.is_eq(t1, t), and_l(M.is_leader(r1), Nat.is_eq(t1, t2), and_l(M.is_leader(r1) && Nat.is_eq(t1, t2), suf(e1x, e2x), b)),
                eq_trans(t1, t2, t, and_r(M.is_leader(r1), Nat.is_eq(t1, t2), and_l(M.is_leader(r1) && Nat.is_eq(t1, t2), suf(e1x, e2x), b)),
                  and_r(M.is_leader(r2), Nat.is_eq(t2, t), a)))),
            and_r(M.is_leader(r1) && Nat.is_eq(t1, t2), suf(e1x, e2x), b)),
          +b => Empty.absurd(S.T(suf(y, e2x)),
            not_e(Nat.is_eq(t, t2), hlr_ne(ls, t, t2, hl, b), eq_sym(t2, t, and_r(M.is_leader(r2), Nat.is_eq(t2, t), a))))))

def rz_grow(+z: List<&2, M.Entry>, +f: M.Host, +h: M.Host, +asked: Nat, +ok: Bool, +hid: Maybe<&2, Nat>, +n3: N3,
  +n3b: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +hg: S.T(G3(n3, n3b, ls)),
  +w: S.T(RZ(z, f, h, asked, ok, hid, n3, gs, ls))) -> S.T(RZ(z, f, h, asked, ok, hid, n3b, gs, ls)):
  +a = M.opt_eq(M.head_id(z), hid)
  +b = GC(gs, f, asked, z)
  +wr = and_r(a, b && S.imp(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3, h))), w)
  and_i(a, b && S.imp(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3b, h))),
    and_l(a, b && S.imp(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3, h))), w),
    and_i(b, S.imp(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3b, h))),
      and_l(b, S.imp(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3, h))), wr),
      imp_from(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3b, h)),
        +y => +x = imp_e(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3, h)),
                and_r(b, S.imp(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3, h))), wr), y)
          and_i(hasLR(ls, asked), LFN(z, asked, get3(n3b, h)), and_l(hasLR(ls, asked), LFN(z, asked, get3(n3, h)), x),
            lfn_grow(z, asked, get3(n3, h), get3(n3b, h), ls, and_l(hasLR(ls, asked), LFN(z, asked, get3(n3, h)), x),
              g1_grl(get3(n3, h), get3(n3b, h), ls, g3_get(n3, n3b, ls, h, hg)),
              and_r(hasLR(ls, asked), LFN(z, asked, get3(n3, h)), x))))))

def rq_grow(+f: M.Host, +h: M.Host, +asked: Nat, +ok: Bool, +hseq: Nat, +hid: Maybe<&2, Nat>, +n3: N3, +n3b: N3,
  +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +hg: S.T(G3(n3, n3b, ls)),
  +w: S.T(RQ(f, h, asked, ok, hseq, hid, n3, gs, ls))) -> S.T(RQ(f, h, asked, ok, hseq, hid, n3b, gs, ls)):
  +l1 = M.log_of(get3(n3, f))
  +l2 = M.log_of(get3(n3b, f))
  +hs = g3_suf(n3, n3b, ls, f, hg)
  +hle = and_l(Nat.is_le(hseq, M.len(l1)), RZ(M.upto(l1, hseq), f, h, asked, ok, hid, n3, gs, ls), w)
  and_i(Nat.is_le(hseq, M.len(l2)), RZ(M.upto(l2, hseq), f, h, asked, ok, hid, n3b, gs, ls),
    le_trans(hseq, M.len(l1), M.len(l2), hle, suf_len(l1, l2, hs)),
    tr(List<&2, M.Entry>, k => S.T(RZ(k, f, h, asked, ok, hid, n3b, gs, ls)), M.upto(l1, hseq), M.upto(l2, hseq),
      sym(List<&2, M.Entry>, M.upto(l2, hseq), M.upto(l1, hseq), upto_suf(l1, l2, hseq, hs, hle)),
      rz_grow(M.upto(l1, hseq), f, h, asked, ok, hid, n3, n3b, gs, ls, hg,
        and_r(Nat.is_le(hseq, M.len(l1)), RZ(M.upto(l1, hseq), f, h, asked, ok, hid, n3, gs, ls), w))))

def mf_grow(m: M.Msg, +n3: N3, +n3b: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +hg: S.T(G3(n3, n3b, ls)), +w: S.T(MF(m, n3, gs, ls))) -> S.T(MF(m, n3b, gs, ls)):
  match m:
    case M.VoteReq{+c, to, +pre, +T, +clog}:
      w
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      Unit{}
    case M.AppReq{+h, to, +t, prev, pid, +es, +resync, +base}:
      +y0 = M.app(es, base)
      +a = Nat.is_le(M.head_epoch(y0), t)
      imp_from(Bool.not(resync), hasLR(ls, t) && (a && LFN(y0, t, get3(n3b, h))),
        +y => +x = imp_e(Bool.not(resync), hasLR(ls, t) && (a && LFN(y0, t, get3(n3, h))), w, y)
          +x2 = and_r(hasLR(ls, t), a && LFN(y0, t, get3(n3, h)), x)
          and_i(hasLR(ls, t), a && LFN(y0, t, get3(n3b, h)), and_l(hasLR(ls, t), a && LFN(y0, t, get3(n3, h)), x),
            and_i(a, LFN(y0, t, get3(n3b, h)), and_l(a, LFN(y0, t, get3(n3, h)), x2),
              lfn_grow(y0, t, get3(n3, h), get3(n3b, h), ls, and_l(hasLR(ls, t), a && LFN(y0, t, get3(n3, h)), x),
                g1_grl(get3(n3, h), get3(n3b, h), ls, g3_get(n3, n3b, ls, h, hg)),
                and_r(a, LFN(y0, t, get3(n3, h)), x2)))))
    case M.AppRep{+f, +h, +asked, rt, +ok, +r, +hseq, +hid}:
      imp_from(ok || M.is_behind(r), RQ(f, h, asked, ok, hseq, hid, n3b, gs, ls),
        +y => rq_grow(f, h, asked, ok, hseq, hid, n3, n3b, gs, ls, hg,
          imp_e(ok || M.is_behind(r), RQ(f, h, asked, ok, hseq, hid, n3, gs, ls), w, y)))

def mfs_grow(ms: List<&2, M.Msg>, +n3: N3, +n3b: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +hg: S.T(G3(n3, n3b, ls)), +w: S.T(MFS(ms, n3, gs, ls))) -> S.T(MFS(ms, n3b, gs, ls)):
  match ms:
    case Nil{}:
      Unit{}
    case +m <> +r:
      and_i(MF(m, n3b, gs, ls), MFS(r, n3b, gs, ls), mf_grow(m, n3, n3b, gs, ls, hg, and_l(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w)),
        mfs_grow(r, n3, n3b, gs, ls, hg, and_r(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w)))

def pfq_grow(+q: M.Host, x: M.Peer, +t: Nat, +el: List<&2, M.Entry>, +ndq: M.Node, +ndq2: M.Node, +gs: List<&2, M.Grant>,
  +h: S.T(suf(M.log_of(ndq), M.log_of(ndq2))), +w: S.T(PFq(q, x, t, el, ndq, gs))) -> S.T(PFq(q, x, t, el, ndq2, gs)):
  match x:
    case M.Peer{None{}, rs}:
      Unit{}
    case M.Peer{Some{+v}, rs}:
      and_i(Nat.is_le(v, M.len(el)), HOLDSn(M.upto(el, v), q, t, ndq2, gs),
        and_l(Nat.is_le(v, M.len(el)), HOLDSn(M.upto(el, v), q, t, ndq, gs), w),
        holds_grow(M.upto(el, v), q, t, ndq, ndq2, gs, h,
          and_r(Nat.is_le(v, M.len(el)), HOLDSn(M.upto(el, v), q, t, ndq, gs), w)))

def pp_grow(+h: M.Host, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer, +t: Nat, +el: List<&2, M.Entry>, +y1: M.Node,
  +y2: M.Node, +z1: M.Node, +z2: M.Node, +gs: List<&2, M.Grant>, +h1: S.T(suf(M.log_of(y1), M.log_of(z1))),
  +h2: S.T(suf(M.log_of(y2), M.log_of(z2))), +w: S.T(PP(h, pa, pb, pc, t, el, y1, y2, gs)))
  -> S.T(PP(h, pa, pb, pc, t, el, z1, z2, gs)):
  match h:
    case M.HA{}:
      and_i(PFq(M.HB{}, pb, t, el, z1, gs), PFq(M.HC{}, pc, t, el, z2, gs),
        pfq_grow(M.HB{}, pb, t, el, y1, z1, gs, h1, and_l(PFq(M.HB{}, pb, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)),
        pfq_grow(M.HC{}, pc, t, el, y2, z2, gs, h2, and_r(PFq(M.HB{}, pb, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)))
    case M.HB{}:
      and_i(PFq(M.HA{}, pa, t, el, z1, gs), PFq(M.HC{}, pc, t, el, z2, gs),
        pfq_grow(M.HA{}, pa, t, el, y1, z1, gs, h1, and_l(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)),
        pfq_grow(M.HC{}, pc, t, el, y2, z2, gs, h2, and_r(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)))
    case M.HC{}:
      and_i(PFq(M.HA{}, pa, t, el, z1, gs), PFq(M.HB{}, pb, t, el, z2, gs),
        pfq_grow(M.HA{}, pa, t, el, y1, z1, gs, h1, and_l(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HB{}, pb, t, el, y2, gs), w)),
        pfq_grow(M.HB{}, pb, t, el, y2, z2, gs, h2, and_r(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HB{}, pb, t, el, y2, gs), w)))

def nf_grow(+h: M.Host, nd: M.Node, +y1: M.Node, +y2: M.Node, +z1: M.Node, +z2: M.Node, +gs: List<&2, M.Grant>,
  +ls: List<&2, M.LeaderRec>, +h1: S.T(suf(M.log_of(y1), M.log_of(z1))), +h2: S.T(suf(M.log_of(y2), M.log_of(z2))),
  +w: S.T(NF(h, nd, y1, y2, gs, ls))) -> S.T(NF(h, nd, z1, z2, gs, ls)):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, +pa, +pb, +pc}}:
      +el = M.ext(p, l)
      +ca = S.imp(M.is_candidate(r), all_own(gs, h, t, l))
      +la = pend_ep(p, t) && (hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs))
      +lb = pend_ep(p, t) && (hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, z1, z2, gs))
      +wr = and_r(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && ca, w)
      and_i(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), lb) && ca, and_l(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && ca, w),
        and_i(S.imp(M.is_leader(r), lb), ca,
          imp_from(M.is_leader(r), lb,
            +y => +x = imp_e(M.is_leader(r), la, and_l(S.imp(M.is_leader(r), la), ca, wr), y)
              +x2 = and_r(pend_ep(p, t), hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs), x)
              and_i(pend_ep(p, t), hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, z1, z2, gs),
                and_l(pend_ep(p, t), hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs), x),
                and_i(hasLRw(ls, t, el), PP(h, pa, pb, pc, t, el, z1, z2, gs),
                  and_l(hasLRw(ls, t, el), PP(h, pa, pb, pc, t, el, y1, y2, gs), x2),
                  pp_grow(h, pa, pb, pc, t, el, y1, y2, z1, z2, gs, h1, h2,
                    and_r(hasLRw(ls, t, el), PP(h, pa, pb, pc, t, el, y1, y2, gs), x2))))),
          and_r(S.imp(M.is_leader(r), la), ca, wr)))

# the invariant, carried to a new N3 whose logs grew
def f8_parts(+n3: N3, +n3b: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, +w: S.T(F8B(n3, gs, ls, cs, tb, net)),
  +hg: S.T(G3(n3, n3b, ls)), hn: S.T(NFS(n3b, gs, ls))) -> S.T(F8B(n3b, gs, ls, cs, tb, net)):
  f8b_mk(n3b, gs, ls, cs, tb, net, f8b_tf(n3, gs, ls, cs, tb, net, w), f8b_lfs(n3, gs, ls, cs, tb, net, w),
    f8b_gfs(n3, gs, ls, cs, tb, net, w), cfs_grow(cs, n3, n3b, gs, ls, hg, f8b_cfs(n3, gs, ls, cs, tb, net, w)), hn,
    mfs_grow(net, n3, n3b, gs, ls, hg, f8b_mfs(n3, gs, ls, cs, tb, net, w)))

def g1_mk(+nd: M.Node, +nd2: M.Node, +ls: List<&2, M.LeaderRec>, hs: S.T(suf(M.log_of(nd), M.log_of(nd2))),
  hg: S.T(GRL(nd, nd2, ls))) -> S.T(G1(nd, nd2, ls)):
  and_i(suf(M.log_of(nd), M.log_of(nd2)), GRL(nd, nd2, ls), hs, hg)

# a change to self's node whose log grew
def f8_node(+self: M.Host, +nd: M.Node, +nd2: M.Node, +gh: M.Ghost, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +hs: S.T(suf(M.log_of(nd), M.log_of(nd2))), +hg: S.T(GRL(nd, nd2, gls(gh))),
  +hn: S.T(NF(self, nd2, x1, x2, ggs(gh), gls(gh)))) -> H8(self, nd2, gh, x1, x2, rest):
  match self:
    case M.HA{}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +cs = gcs(gh)
      +tb = gtb(gh)
      +g1 = g1_mk(nd, nd2, ls, hs, hg)
      +r1 = g1_refl(x1, ls)
      +r2 = g1_refl(x2, ls)
      +s1 = suf_refl(M.log_of(x1))
      +s2 = suf_refl(M.log_of(x2))
      +n3 = {N3{nd, x1, x2} : N3}
      +nf = f8b_nfs(n3, gs, ls, cs, tb, rest, w)
      +nr = and_r(NF(M.HA{}, nd, x1, x2, gs, ls), NF(M.HB{}, x1, nd, x2, gs, ls) && NF(M.HC{}, x2, nd, x1, gs, ls), nf)
      f8_parts(n3, N3{nd2, x1, x2}, gs, ls, cs, tb, rest, w,
        and_i(G1(nd, nd2, ls), G1(x1, x1, ls) && G1(x2, x2, ls), g1, and_i(G1(x1, x1, ls), G1(x2, x2, ls), r1, r2)),
        and_i(NF(M.HA{}, nd2, x1, x2, gs, ls), NF(M.HB{}, x1, nd2, x2, gs, ls) && NF(M.HC{}, x2, nd2, x1, gs, ls), hn,
          and_i(NF(M.HB{}, x1, nd2, x2, gs, ls), NF(M.HC{}, x2, nd2, x1, gs, ls),
            nf_grow(M.HB{}, x1, nd, x2, nd2, x2, gs, ls, hs, s2,
              and_l(NF(M.HB{}, x1, nd, x2, gs, ls), NF(M.HC{}, x2, nd, x1, gs, ls), nr)),
            nf_grow(M.HC{}, x2, nd, x1, nd2, x1, gs, ls, hs, s1,
              and_r(NF(M.HB{}, x1, nd, x2, gs, ls), NF(M.HC{}, x2, nd, x1, gs, ls), nr)))))
    case M.HB{}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +cs = gcs(gh)
      +tb = gtb(gh)
      +g1 = g1_mk(nd, nd2, ls, hs, hg)
      +r1 = g1_refl(x1, ls)
      +r2 = g1_refl(x2, ls)
      +s1 = suf_refl(M.log_of(x1))
      +s2 = suf_refl(M.log_of(x2))
      +n3 = {N3{x1, nd, x2} : N3}
      +nf = f8b_nfs(n3, gs, ls, cs, tb, rest, w)
      +nr = and_r(NF(M.HA{}, x1, nd, x2, gs, ls), NF(M.HB{}, nd, x1, x2, gs, ls) && NF(M.HC{}, x2, x1, nd, gs, ls), nf)
      f8_parts(n3, N3{x1, nd2, x2}, gs, ls, cs, tb, rest, w,
        and_i(G1(x1, x1, ls), G1(nd, nd2, ls) && G1(x2, x2, ls), r1, and_i(G1(nd, nd2, ls), G1(x2, x2, ls), g1, r2)),
        and_i(NF(M.HA{}, x1, nd2, x2, gs, ls), NF(M.HB{}, nd2, x1, x2, gs, ls) && NF(M.HC{}, x2, x1, nd2, gs, ls),
          nf_grow(M.HA{}, x1, nd, x2, nd2, x2, gs, ls, hs, s2,
            and_l(NF(M.HA{}, x1, nd, x2, gs, ls), NF(M.HB{}, nd, x1, x2, gs, ls) && NF(M.HC{}, x2, x1, nd, gs, ls), nf)),
          and_i(NF(M.HB{}, nd2, x1, x2, gs, ls), NF(M.HC{}, x2, x1, nd2, gs, ls), hn,
            nf_grow(M.HC{}, x2, x1, nd, x1, nd2, gs, ls, s1, hs,
              and_r(NF(M.HB{}, nd, x1, x2, gs, ls), NF(M.HC{}, x2, x1, nd, gs, ls), nr)))))
    case M.HC{}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +cs = gcs(gh)
      +tb = gtb(gh)
      +g1 = g1_mk(nd, nd2, ls, hs, hg)
      +r1 = g1_refl(x1, ls)
      +r2 = g1_refl(x2, ls)
      +s1 = suf_refl(M.log_of(x1))
      +s2 = suf_refl(M.log_of(x2))
      +n3 = {N3{x1, x2, nd} : N3}
      +nf = f8b_nfs(n3, gs, ls, cs, tb, rest, w)
      +nr = and_r(NF(M.HA{}, x1, x2, nd, gs, ls), NF(M.HB{}, x2, x1, nd, gs, ls) && NF(M.HC{}, nd, x1, x2, gs, ls), nf)
      f8_parts(n3, N3{x1, x2, nd2}, gs, ls, cs, tb, rest, w,
        and_i(G1(x1, x1, ls), G1(x2, x2, ls) && G1(nd, nd2, ls), r1, and_i(G1(x2, x2, ls), G1(nd, nd2, ls), r2, g1)),
        and_i(NF(M.HA{}, x1, x2, nd2, gs, ls), NF(M.HB{}, x2, x1, nd2, gs, ls) && NF(M.HC{}, nd2, x1, x2, gs, ls),
          nf_grow(M.HA{}, x1, x2, nd, x2, nd2, gs, ls, s2, hs,
            and_l(NF(M.HA{}, x1, x2, nd, gs, ls), NF(M.HB{}, x2, x1, nd, gs, ls) && NF(M.HC{}, nd, x1, x2, gs, ls), nf)),
          and_i(NF(M.HB{}, x2, x1, nd2, gs, ls), NF(M.HC{}, nd2, x1, x2, gs, ls),
            nf_grow(M.HB{}, x2, x1, nd, x1, nd2, gs, ls, s1, hs,
              and_l(NF(M.HB{}, x2, x1, nd, gs, ls), NF(M.HC{}, nd, x1, x2, gs, ls), nr)),
            hn)))

# A new vote in the history
# -------------------------
# The vote Grant{gv, gu, gc, gvl, gcl}. GOK: if q gave it, q's log lies below
# the voter's log it names. AOK: if it is h's own vote in term t, it names l.

def GOK(+gv: M.Host, +gvl: List<&2, M.Entry>, +q: M.Host, ndq: M.Node) -> Bool:
  S.imp(M.Host.eq(gv, q), suf(M.log_of(ndq), gvl))

def GOK3(+gv: M.Host, +gvl: List<&2, M.Entry>, n3: N3) -> Bool:
  match n3:
    case N3{+a, +b, +c}:
      GOK(gv, gvl, M.HA{}, a) && (GOK(gv, gvl, M.HB{}, b) && GOK(gv, gvl, M.HC{}, c))

def gok3_get(+gv: M.Host, +gvl: List<&2, M.Entry>, n3: N3, +q: M.Host, +w: S.T(GOK3(gv, gvl, n3)))
  -> S.T(GOK(gv, gvl, q, get3(n3, q))):
  match n3 q:
    case N3{+a, +b, +c} M.HA{}:
      and_l(GOK(gv, gvl, M.HA{}, a), GOK(gv, gvl, M.HB{}, b) && GOK(gv, gvl, M.HC{}, c), w)
    case N3{+a, +b, +c} M.HB{}:
      and_l(GOK(gv, gvl, M.HB{}, b), GOK(gv, gvl, M.HC{}, c),
        and_r(GOK(gv, gvl, M.HA{}, a), GOK(gv, gvl, M.HB{}, b) && GOK(gv, gvl, M.HC{}, c), w))
    case N3{+a, +b, +c} M.HC{}:
      and_r(GOK(gv, gvl, M.HB{}, b), GOK(gv, gvl, M.HC{}, c),
        and_r(GOK(gv, gvl, M.HA{}, a), GOK(gv, gvl, M.HB{}, b) && GOK(gv, gvl, M.HC{}, c), w))

# a vote by self, naming self's log
def gok3_self(+self: M.Host, +nd: M.Node, +x1: M.Node, +x2: M.Node)
  -> S.T(GOK3(self, M.log_of(nd), place(self, nd, x1, x2))):
  match self:
    case M.HA{}:
      +s = imp_yes(True{}, suf(M.log_of(nd), M.log_of(nd)), suf_refl(M.log_of(nd)))
      and_i(GOK(M.HA{}, M.log_of(nd), M.HA{}, nd), GOK(M.HA{}, M.log_of(nd), M.HB{}, x1) && GOK(M.HA{}, M.log_of(nd), M.HC{}, x2),
        s, Unit{})
    case M.HB{}:
      +s = imp_yes(True{}, suf(M.log_of(nd), M.log_of(nd)), suf_refl(M.log_of(nd)))
      and_i(GOK(M.HB{}, M.log_of(nd), M.HA{}, x1), GOK(M.HB{}, M.log_of(nd), M.HB{}, nd) && GOK(M.HB{}, M.log_of(nd), M.HC{}, x2),
        Unit{}, and_i(GOK(M.HB{}, M.log_of(nd), M.HB{}, nd), GOK(M.HB{}, M.log_of(nd), M.HC{}, x2), s, Unit{}))
    case M.HC{}:
      +s = imp_yes(True{}, suf(M.log_of(nd), M.log_of(nd)), suf_refl(M.log_of(nd)))
      and_i(GOK(M.HC{}, M.log_of(nd), M.HA{}, x1), GOK(M.HC{}, M.log_of(nd), M.HB{}, x2) && GOK(M.HC{}, M.log_of(nd), M.HC{}, nd),
        Unit{}, and_i(GOK(M.HC{}, M.log_of(nd), M.HB{}, x2), GOK(M.HC{}, M.log_of(nd), M.HC{}, nd), Unit{}, s))

def AOK(+gv: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>, +h: M.Host, +t: Nat, +l: List<&2, M.Entry>) -> Bool:
  S.imp(M.Host.eq(gv, h) && (Nat.is_eq(gu, t) && M.Host.eq(gc, h)), leq(gcl, l))

def NC(+gv: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>, +h: M.Host, +nd: M.Node) -> Bool:
  S.imp(M.is_candidate(M.role_of(nd)), AOK(gv, gu, gc, gcl, h, M.term_of(nd), M.log_of(nd)))

def NC3(+gv: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>, n3: N3) -> Bool:
  match n3:
    case N3{+a, +b, +c}:
      NC(gv, gu, gc, gcl, M.HA{}, a) && (NC(gv, gu, gc, gcl, M.HB{}, b) && NC(gv, gu, gc, gcl, M.HC{}, c))

def LAOK(ls: List<&2, M.LeaderRec>, +gv: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>) -> Bool:
  match ls:
    case Nil{}:
      True{}
    case M.LeaderRec{+c, +u, +w} <> r:
      AOK(gv, gu, gc, gcl, c, u, w) && LAOK(r, gv, gu, gc, gcl)

def gc_addg(gs: List<&2, M.Grant>, +gv: M.Host, +gu: Nat, +gc: M.Host, +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>,
  +q: M.Host, +t: Nat, +y: List<&2, M.Entry>, +ndq: M.Node, +hok: S.T(GOK(gv, gvl, q, ndq)),
  +hs: S.T(suf(y, M.log_of(ndq))), +w: S.T(GC(gs, q, t, y))) -> S.T(GC(M.Grant{gv, gu, gc, gvl, gcl} <> gs, q, t, y)):
  and_i(S.imp(M.Host.eq(gv, q) && Nat.is_lt(t, gu), suf(y, gvl)), GC(gs, q, t, y),
    imp_from(M.Host.eq(gv, q) && Nat.is_lt(t, gu), suf(y, gvl),
      +a => suf_trans(y, M.log_of(ndq), gvl, hs,
        imp_e(M.Host.eq(gv, q), suf(M.log_of(ndq), gvl), hok, and_l(M.Host.eq(gv, q), Nat.is_lt(t, gu), a)))),
    w)

def holds_addg(+y: List<&2, M.Entry>, +q: M.Host, +t: Nat, +nd: M.Node, +gs: List<&2, M.Grant>, +gv: M.Host, +gu: Nat,
  +gc: M.Host, +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>, +hok: S.T(GOK(gv, gvl, q, nd)),
  +w: S.T(HOLDSn(y, q, t, nd, gs))) -> S.T(HOLDSn(y, q, t, nd, M.Grant{gv, gu, gc, gvl, gcl} <> gs)):
  +hs = and_l(suf(y, M.log_of(nd)), GC(gs, q, t, y), w)
  and_i(suf(y, M.log_of(nd)), GC(M.Grant{gv, gu, gc, gvl, gcl} <> gs, q, t, y), hs,
    gc_addg(gs, gv, gu, gc, gvl, gcl, q, t, y, nd, hok, hs, and_r(suf(y, M.log_of(nd)), GC(gs, q, t, y), w)))

def cf_addg(+c: M.Commit, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +gv: M.Host, +gu: Nat,
  +gc: M.Host, +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>, +hok: S.T(GOK3(gv, gvl, n3)),
  +w: S.T(CF(c, n3, gs, ls))) -> S.T(CF(c, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls)):
  match c:
    case M.Commit{+t, k, +p, +q1, +q2}:
      +gs2 = {M.Grant{gv, gu, gc, gvl, gcl} <> gs : List<&2, M.Grant>}
      +a = Bool.not(M.Host.eq(q1, q2))
      +e = (nonempty(p) && Nat.is_eq(M.head_epoch(p), t)) && HA(p, t, ls)
      +w1 = and_r(a, HOLDSn(p, q1, t, get3(n3, q1), gs) && (HOLDSn(p, q2, t, get3(n3, q2), gs) && e), w)
      +w2 = and_r(HOLDSn(p, q1, t, get3(n3, q1), gs), HOLDSn(p, q2, t, get3(n3, q2), gs) && e, w1)
      and_i(a, HOLDSn(p, q1, t, get3(n3, q1), gs2) && (HOLDSn(p, q2, t, get3(n3, q2), gs2) && e),
        and_l(a, HOLDSn(p, q1, t, get3(n3, q1), gs) && (HOLDSn(p, q2, t, get3(n3, q2), gs) && e), w),
        and_i(HOLDSn(p, q1, t, get3(n3, q1), gs2), HOLDSn(p, q2, t, get3(n3, q2), gs2) && e,
          holds_addg(p, q1, t, get3(n3, q1), gs, gv, gu, gc, gvl, gcl, gok3_get(gv, gvl, n3, q1, hok),
            and_l(HOLDSn(p, q1, t, get3(n3, q1), gs), HOLDSn(p, q2, t, get3(n3, q2), gs) && e, w1)),
          and_i(HOLDSn(p, q2, t, get3(n3, q2), gs2), e,
            holds_addg(p, q2, t, get3(n3, q2), gs, gv, gu, gc, gvl, gcl, gok3_get(gv, gvl, n3, q2, hok),
              and_l(HOLDSn(p, q2, t, get3(n3, q2), gs), e, w2)),
            and_r(HOLDSn(p, q2, t, get3(n3, q2), gs), e, w2))))

def cfs_addg(cs: List<&2, M.Commit>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +gv: M.Host,
  +gu: Nat, +gc: M.Host, +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>, +hok: S.T(GOK3(gv, gvl, n3)),
  +w: S.T(CFS(cs, n3, gs, ls))) -> S.T(CFS(cs, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls)):
  match cs:
    case Nil{}:
      Unit{}
    case +c <> +r:
      and_i(CF(c, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls), CFS(r, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls),
        cf_addg(c, n3, gs, ls, gv, gu, gc, gvl, gcl, hok, and_l(CF(c, n3, gs, ls), CFS(r, n3, gs, ls), w)),
        cfs_addg(r, n3, gs, ls, gv, gu, gc, gvl, gcl, hok, and_r(CF(c, n3, gs, ls), CFS(r, n3, gs, ls), w)))

def pfq_addg(+q: M.Host, x: M.Peer, +t: Nat, +el: List<&2, M.Entry>, +ndq: M.Node, +gs: List<&2, M.Grant>,
  +gv: M.Host, +gu: Nat, +gc: M.Host, +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>,
  +hok: S.T(GOK(gv, gvl, q, ndq)), +w: S.T(PFq(q, x, t, el, ndq, gs)))
  -> S.T(PFq(q, x, t, el, ndq, M.Grant{gv, gu, gc, gvl, gcl} <> gs)):
  match x:
    case M.Peer{None{}, rs}:
      Unit{}
    case M.Peer{Some{+v}, rs}:
      and_i(Nat.is_le(v, M.len(el)), HOLDSn(M.upto(el, v), q, t, ndq, M.Grant{gv, gu, gc, gvl, gcl} <> gs),
        and_l(Nat.is_le(v, M.len(el)), HOLDSn(M.upto(el, v), q, t, ndq, gs), w),
        holds_addg(M.upto(el, v), q, t, ndq, gs, gv, gu, gc, gvl, gcl, hok,
          and_r(Nat.is_le(v, M.len(el)), HOLDSn(M.upto(el, v), q, t, ndq, gs), w)))

def pp_addg(+h: M.Host, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer, +t: Nat, +el: List<&2, M.Entry>, +y1: M.Node,
  +y2: M.Node, +gs: List<&2, M.Grant>, +gv: M.Host, +gu: Nat, +gc: M.Host, +gvl: List<&2, M.Entry>,
  +gcl: List<&2, M.Entry>, +hk1: S.T(GOK(gv, gvl, M.other1(h), y1)), +hk2: S.T(GOK(gv, gvl, M.other2(h), y2)),
  +w: S.T(PP(h, pa, pb, pc, t, el, y1, y2, gs))) -> S.T(PP(h, pa, pb, pc, t, el, y1, y2, M.Grant{gv, gu, gc, gvl, gcl} <> gs)):
  match h:
    case M.HA{}:
      +gs2 = {M.Grant{gv, gu, gc, gvl, gcl} <> gs : List<&2, M.Grant>}
      and_i(PFq(M.HB{}, pb, t, el, y1, gs2), PFq(M.HC{}, pc, t, el, y2, gs2),
        pfq_addg(M.HB{}, pb, t, el, y1, gs, gv, gu, gc, gvl, gcl, hk1, and_l(PFq(M.HB{}, pb, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)),
        pfq_addg(M.HC{}, pc, t, el, y2, gs, gv, gu, gc, gvl, gcl, hk2, and_r(PFq(M.HB{}, pb, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)))
    case M.HB{}:
      +gs2 = {M.Grant{gv, gu, gc, gvl, gcl} <> gs : List<&2, M.Grant>}
      and_i(PFq(M.HA{}, pa, t, el, y1, gs2), PFq(M.HC{}, pc, t, el, y2, gs2),
        pfq_addg(M.HA{}, pa, t, el, y1, gs, gv, gu, gc, gvl, gcl, hk1, and_l(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)),
        pfq_addg(M.HC{}, pc, t, el, y2, gs, gv, gu, gc, gvl, gcl, hk2, and_r(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)))
    case M.HC{}:
      +gs2 = {M.Grant{gv, gu, gc, gvl, gcl} <> gs : List<&2, M.Grant>}
      and_i(PFq(M.HA{}, pa, t, el, y1, gs2), PFq(M.HB{}, pb, t, el, y2, gs2),
        pfq_addg(M.HA{}, pa, t, el, y1, gs, gv, gu, gc, gvl, gcl, hk1, and_l(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HB{}, pb, t, el, y2, gs), w)),
        pfq_addg(M.HB{}, pb, t, el, y2, gs, gv, gu, gc, gvl, gcl, hk2, and_r(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HB{}, pb, t, el, y2, gs), w)))

def nf_addg(+h: M.Host, nd: M.Node, +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +gv: M.Host, +gu: Nat, +gc: M.Host, +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>,
  +hk1: S.T(GOK(gv, gvl, M.other1(h), y1)), +hk2: S.T(GOK(gv, gvl, M.other2(h), y2)), +hc: S.T(NC(gv, gu, gc, gcl, h, nd)),
  +w: S.T(NF(h, nd, y1, y2, gs, ls))) -> S.T(NF(h, nd, y1, y2, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls)):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, +pa, +pb, +pc}}:
      +gs2 = {M.Grant{gv, gu, gc, gvl, gcl} <> gs : List<&2, M.Grant>}
      +el = M.ext(p, l)
      +ca = S.imp(M.is_candidate(r), all_own(gs, h, t, l))
      +cb = S.imp(M.is_candidate(r), all_own(gs2, h, t, l))
      +la = pend_ep(p, t) && (hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs))
      +lb = pend_ep(p, t) && (hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs2))
      +wr = and_r(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && ca, w)
      and_i(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), lb) && cb, and_l(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && ca, w),
        and_i(S.imp(M.is_leader(r), lb), cb,
          imp_from(M.is_leader(r), lb,
            +y => +x = imp_e(M.is_leader(r), la, and_l(S.imp(M.is_leader(r), la), ca, wr), y)
              +x2 = and_r(pend_ep(p, t), hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs), x)
              and_i(pend_ep(p, t), hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs2),
                and_l(pend_ep(p, t), hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs), x),
                and_i(hasLRw(ls, t, el), PP(h, pa, pb, pc, t, el, y1, y2, gs2),
                  and_l(hasLRw(ls, t, el), PP(h, pa, pb, pc, t, el, y1, y2, gs), x2),
                  pp_addg(h, pa, pb, pc, t, el, y1, y2, gs, gv, gu, gc, gvl, gcl, hk1, hk2,
                    and_r(hasLRw(ls, t, el), PP(h, pa, pb, pc, t, el, y1, y2, gs), x2))))),
          imp_from(M.is_candidate(r), all_own(gs2, h, t, l),
            +y => and_i(AOK(gv, gu, gc, gcl, h, t, l), all_own(gs, h, t, l), imp_e(M.is_candidate(r), AOK(gv, gu, gc, gcl, h, t, l), hc, y),
              imp_e(M.is_candidate(r), all_own(gs, h, t, l), and_r(S.imp(M.is_leader(r), la), ca, wr), y)))))

def nfs_addg(n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +gv: M.Host, +gu: Nat, +gc: M.Host,
  +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>, +hok: S.T(GOK3(gv, gvl, n3)), +hnc: S.T(NC3(gv, gu, gc, gcl, n3)),
  +w: S.T(NFS(n3, gs, ls))) -> S.T(NFS(n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls)):
  match n3:
    case N3{+a, +b, +c}:
      +gs2 = {M.Grant{gv, gu, gc, gvl, gcl} <> gs : List<&2, M.Grant>}
      +ka = GOK(gv, gvl, M.HA{}, a)
      +kb = GOK(gv, gvl, M.HB{}, b)
      +kc = GOK(gv, gvl, M.HC{}, c)
      +ha = and_l(ka, kb && kc, hok)
      +hb = and_l(kb, kc, and_r(ka, kb && kc, hok))
      +hc = and_r(kb, kc, and_r(ka, kb && kc, hok))
      +na = NC(gv, gu, gc, gcl, M.HA{}, a)
      +nb = NC(gv, gu, gc, gcl, M.HB{}, b)
      +nc = NC(gv, gu, gc, gcl, M.HC{}, c)
      +fa = NF(M.HA{}, a, b, c, gs, ls)
      +fb = NF(M.HB{}, b, a, c, gs, ls)
      +fc = NF(M.HC{}, c, a, b, gs, ls)
      and_i(NF(M.HA{}, a, b, c, gs2, ls), NF(M.HB{}, b, a, c, gs2, ls) && NF(M.HC{}, c, a, b, gs2, ls),
        nf_addg(M.HA{}, a, b, c, gs, ls, gv, gu, gc, gvl, gcl, hb, hc, and_l(na, nb && nc, hnc), and_l(fa, fb && fc, w)),
        and_i(NF(M.HB{}, b, a, c, gs2, ls), NF(M.HC{}, c, a, b, gs2, ls),
          nf_addg(M.HB{}, b, a, c, gs, ls, gv, gu, gc, gvl, gcl, ha, hc, and_l(nb, nc, and_r(na, nb && nc, hnc)),
            and_l(fb, fc, and_r(fa, fb && fc, w))),
          nf_addg(M.HC{}, c, a, b, gs, ls, gv, gu, gc, gvl, gcl, ha, hb, and_r(nb, nc, and_r(na, nb && nc, hnc)),
            and_r(fb, fc, and_r(fa, fb && fc, w)))))

def rq_addg(+f: M.Host, +h: M.Host, +asked: Nat, +ok: Bool, +hseq: Nat, +hid: Maybe<&2, Nat>, +n3: N3,
  +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +gv: M.Host, +gu: Nat, +gc: M.Host, +gvl: List<&2, M.Entry>,
  +gcl: List<&2, M.Entry>, +hok: S.T(GOK3(gv, gvl, n3)), +w: S.T(RQ(f, h, asked, ok, hseq, hid, n3, gs, ls)))
  -> S.T(RQ(f, h, asked, ok, hseq, hid, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls)):
  +gs2 = {M.Grant{gv, gu, gc, gvl, gcl} <> gs : List<&2, M.Grant>}
  +lf = M.log_of(get3(n3, f))
  +z = M.upto(lf, hseq)
  +a = M.opt_eq(M.head_id(z), hid)
  +lc = S.imp(ok, hasLR(ls, asked) && LFN(z, asked, get3(n3, h)))
  +wz = and_r(Nat.is_le(hseq, M.len(lf)), RZ(z, f, h, asked, ok, hid, n3, gs, ls), w)
  +wz2 = and_r(a, GC(gs, f, asked, z) && lc, wz)
  and_i(Nat.is_le(hseq, M.len(lf)), RZ(z, f, h, asked, ok, hid, n3, gs2, ls),
    and_l(Nat.is_le(hseq, M.len(lf)), RZ(z, f, h, asked, ok, hid, n3, gs, ls), w),
    and_i(a, GC(gs2, f, asked, z) && lc, and_l(a, GC(gs, f, asked, z) && lc, wz),
      and_i(GC(gs2, f, asked, z), lc,
        gc_addg(gs, gv, gu, gc, gvl, gcl, f, asked, z, get3(n3, f), gok3_get(gv, gvl, n3, f, hok), suf_upto(lf, hseq),
          and_l(GC(gs, f, asked, z), lc, wz2)),
        and_r(GC(gs, f, asked, z), lc, wz2))))

def mf_addg(m: M.Msg, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +gv: M.Host, +gu: Nat,
  +gc: M.Host, +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>, +hok: S.T(GOK3(gv, gvl, n3)),
  +w: S.T(MF(m, n3, gs, ls))) -> S.T(MF(m, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls)):
  match m:
    case M.VoteReq{+c, to, +pre, +T, +clog}:
      imp_from(Bool.not(pre), has_ownc(M.Grant{gv, gu, gc, gvl, gcl} <> gs, c, T, clog),
        +y => hoc_add(M.Grant{gv, gu, gc, gvl, gcl}, gs, c, T, clog, imp_e(Bool.not(pre), has_ownc(gs, c, T, clog), w, y)))
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      Unit{}
    case M.AppReq{+h, to, +t, prev, pid, +es, +resync, +base}:
      w
    case M.AppRep{+f, +h, +asked, rt, +ok, +r, +hseq, +hid}:
      imp_from(ok || M.is_behind(r), RQ(f, h, asked, ok, hseq, hid, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls),
        +y => rq_addg(f, h, asked, ok, hseq, hid, n3, gs, ls, gv, gu, gc, gvl, gcl, hok,
          imp_e(ok || M.is_behind(r), RQ(f, h, asked, ok, hseq, hid, n3, gs, ls), w, y)))

def mfs_addg(ms: List<&2, M.Msg>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +gv: M.Host,
  +gu: Nat, +gc: M.Host, +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>, +hok: S.T(GOK3(gv, gvl, n3)),
  +w: S.T(MFS(ms, n3, gs, ls))) -> S.T(MFS(ms, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls)):
  match ms:
    case Nil{}:
      Unit{}
    case +m <> +r:
      and_i(MF(m, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls), MFS(r, n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls),
        mf_addg(m, n3, gs, ls, gv, gu, gc, gvl, gcl, hok, and_l(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w)),
        mfs_addg(r, n3, gs, ls, gv, gu, gc, gvl, gcl, hok, and_r(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w)))

def lfs_addg(ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>, +gv: M.Host,
  +gu: Nat, +gc: M.Host, +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>, +hla: S.T(LAOK(ls, gv, gu, gc, gcl)),
  +w: S.T(LFS(ls, gs, tb))) -> S.T(LFS(ls, M.Grant{gv, gu, gc, gvl, gcl} <> gs, tb)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+c, +u, +w0} <> +r:
      +gs2 = {M.Grant{gv, gu, gc, gvl, gcl} <> gs : List<&2, M.Grant>}
      +lf = and_l(LF(M.LeaderRec{c, u, w0}, gs, tb), LFS(r, gs, tb), w)
      +lf2 = and_r(hl_ok(w0, u), TC(tb, w0) && all_own(gs, c, u, w0), lf)
      and_i(LF(M.LeaderRec{c, u, w0}, gs2, tb), LFS(r, gs2, tb),
        and_i(hl_ok(w0, u), TC(tb, w0) && all_own(gs2, c, u, w0), and_l(hl_ok(w0, u), TC(tb, w0) && all_own(gs, c, u, w0), lf),
          and_i(TC(tb, w0), all_own(gs2, c, u, w0), and_l(TC(tb, w0), all_own(gs, c, u, w0), lf2),
            and_i(AOK(gv, gu, gc, gcl, c, u, w0), all_own(gs, c, u, w0),
              and_l(AOK(gv, gu, gc, gcl, c, u, w0), LAOK(r, gv, gu, gc, gcl), hla),
              and_r(TC(tb, w0), all_own(gs, c, u, w0), lf2)))),
        lfs_addg(r, gs, tb, gv, gu, gc, gvl, gcl, and_r(AOK(gv, gu, gc, gcl, c, u, w0), LAOK(r, gv, gu, gc, gcl), hla),
          and_r(LF(M.LeaderRec{c, u, w0}, gs, tb), LFS(r, gs, tb), w)))

# a new vote keeps the invariant
def f8_addg(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, +gv: M.Host, +gu: Nat, +gc: M.Host,
  +gvl: List<&2, M.Entry>, +gcl: List<&2, M.Entry>, +w: S.T(F8B(n3, gs, ls, cs, tb, net)),
  +hok: S.T(GOK3(gv, gvl, n3)), +hnc: S.T(NC3(gv, gu, gc, gcl, n3)), +hla: S.T(LAOK(ls, gv, gu, gc, gcl)),
  +hgf: S.T(GF(M.Grant{gv, gu, gc, gvl, gcl}, M.Grant{gv, gu, gc, gvl, gcl} <> gs, tb)))
  -> S.T(F8B(n3, M.Grant{gv, gu, gc, gvl, gcl} <> gs, ls, cs, tb, net)):
  +g = {M.Grant{gv, gu, gc, gvl, gcl} : M.Grant}
  f8b_mk(n3, g <> gs, ls, cs, tb, net, f8b_tf(n3, gs, ls, cs, tb, net, w),
    lfs_addg(ls, gs, tb, gv, gu, gc, gvl, gcl, hla, f8b_lfs(n3, gs, ls, cs, tb, net, w)),
    and_i(GF(g, g <> gs, tb), GFS(gs, g <> gs, tb), hgf, gfs_mono(gs, g, gs, tb, f8b_gfs(n3, gs, ls, cs, tb, net, w))),
    cfs_addg(cs, n3, gs, ls, gv, gu, gc, gvl, gcl, hok, f8b_cfs(n3, gs, ls, cs, tb, net, w)),
    nfs_addg(n3, gs, ls, gv, gu, gc, gvl, gcl, hok, hnc, f8b_nfs(n3, gs, ls, cs, tb, net, w)),
    mfs_addg(net, n3, gs, ls, gv, gu, gc, gvl, gcl, hok, f8b_mfs(n3, gs, ls, cs, tb, net, w)))

# a vote for another laptop is no one's own vote
def aok_ne(+gv: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>, +h: M.Host, +t: Nat, +l: List<&2, M.Entry>,
  +hne: S.T(Bool.not(M.Host.eq(gc, gv)))) -> S.T(AOK(gv, gu, gc, gcl, h, t, l)):
  imp_from(M.Host.eq(gv, h) && (Nat.is_eq(gu, t) && M.Host.eq(gc, h)), leq(gcl, l),
    +a => Empty.absurd(S.T(leq(gcl, l)),
      not_e(M.Host.eq(gc, gv), hne,
        heq_trans(gc, h, gv, and_r(Nat.is_eq(gu, t), M.Host.eq(gc, h), and_r(M.Host.eq(gv, h), Nat.is_eq(gu, t) && M.Host.eq(gc, h), a)),
          heq_sym(gv, h, and_l(M.Host.eq(gv, h), Nat.is_eq(gu, t) && M.Host.eq(gc, h), a))))))

def nc3_ne(n3: N3, +gv: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>, +hne: S.T(Bool.not(M.Host.eq(gc, gv))))
  -> S.T(NC3(gv, gu, gc, gcl, n3)):
  match n3:
    case N3{+a, +b, +c}:
      and_i(NC(gv, gu, gc, gcl, M.HA{}, a), NC(gv, gu, gc, gcl, M.HB{}, b) && NC(gv, gu, gc, gcl, M.HC{}, c),
        imp_yes(M.is_candidate(M.role_of(a)), AOK(gv, gu, gc, gcl, M.HA{}, M.term_of(a), M.log_of(a)),
          aok_ne(gv, gu, gc, gcl, M.HA{}, M.term_of(a), M.log_of(a), hne)),
        and_i(NC(gv, gu, gc, gcl, M.HB{}, b), NC(gv, gu, gc, gcl, M.HC{}, c),
          imp_yes(M.is_candidate(M.role_of(b)), AOK(gv, gu, gc, gcl, M.HB{}, M.term_of(b), M.log_of(b)),
            aok_ne(gv, gu, gc, gcl, M.HB{}, M.term_of(b), M.log_of(b), hne)),
          imp_yes(M.is_candidate(M.role_of(c)), AOK(gv, gu, gc, gcl, M.HC{}, M.term_of(c), M.log_of(c)),
            aok_ne(gv, gu, gc, gcl, M.HC{}, M.term_of(c), M.log_of(c), hne))))

def laok_ne(ls: List<&2, M.LeaderRec>, +gv: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>,
  +hne: S.T(Bool.not(M.Host.eq(gc, gv)))) -> S.T(LAOK(ls, gv, gu, gc, gcl)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+c, +u, +w} <> +r:
      and_i(AOK(gv, gu, gc, gcl, c, u, w), LAOK(r, gv, gu, gc, gcl), aok_ne(gv, gu, gc, gcl, c, u, w, hne),
        laok_ne(r, gv, gu, gc, gcl, hne))

# a candidate's own vote in a new term t0+1: no win of its own is in that term
def laok_new(ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +self: M.Host, +t0: Nat, +l: List<&2, M.Entry>,
  +hal: S.T(AL(ls, gs)), +hgl: S.T(GL(gs, self, t0))) -> S.T(LAOK(ls, self, 1n+t0, self, l)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+c, +u, +w} <> +r:
      +own = and_l(has_grant(gs, c, u, c), has_grant(gs, M.other1(c), u, c) || has_grant(gs, M.other2(c), u, c),
               and_l(HG(gs, c, u), AL(r, gs), hal))
      and_i(AOK(self, 1n+t0, self, l, c, u, w), LAOK(r, self, 1n+t0, self, l),
        imp_from(M.Host.eq(self, c) && (Nat.is_eq(1n+t0, u) && M.Host.eq(self, c)), leq(l, w),
          +a => Empty.absurd(S.T(leq(l, w)),
            not_e(Nat.is_le(1n+t0, t0), le_succ_no(t0),
              gl_le(gs, self, t0, 1n+t0, c, hgl,
                tr(Nat, k => S.T(has_grant(gs, self, k, c)), u, 1n+t0,
                  sym(Nat, 1n+t0, u, eq_sound(1n+t0, u, and_l(Nat.is_eq(1n+t0, u), M.Host.eq(self, c),
                    and_r(M.Host.eq(self, c), Nat.is_eq(1n+t0, u) && M.Host.eq(self, c), a)))),
                  tr(M.Host, k => S.T(has_grant(gs, k, u, c)), c, self,
                    sym(M.Host, self, c, heq_sound(self, c, and_l(M.Host.eq(self, c), Nat.is_eq(1n+t0, u) && M.Host.eq(self, c), a))),
                    own)))))),
        laok_new(r, gs, self, t0, l, and_r(HG(gs, c, u), AL(r, gs), hal), hgl))

# Law 8, handler by handler
# -------------------------
# Each lemma follows one stage of a handler and carries H8 through it, like
# the law 7 lemmas. Most stages change only self's node, keeping its log or
# growing it (f8_node).

def get3_self(+self: M.Host, -nd: M.Node, -y1: M.Node, -y2: M.Node)
  -> {get3(place(self, nd, y1, y2), self) == nd : M.Node}:
  match self:
    case M.HA{}:
      {==}
    case M.HB{}:
      {==}
    case M.HC{}:
      {==}

def get3_o1(+self: M.Host, -nd: M.Node, -y1: M.Node, -y2: M.Node)
  -> {get3(place(self, nd, y1, y2), M.other1(self)) == y1 : M.Node}:
  match self:
    case M.HA{}:
      {==}
    case M.HB{}:
      {==}
    case M.HC{}:
      {==}

def get3_o2(+self: M.Host, -nd: M.Node, -y1: M.Node, -y2: M.Node)
  -> {get3(place(self, nd, y1, y2), M.other2(self)) == y2 : M.Node}:
  match self:
    case M.HA{}:
      {==}
    case M.HB{}:
      {==}
    case M.HC{}:
      {==}

# self's own NF
def f8_nf(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest)) -> S.T(NF(self, nd, x1, x2, ggs(gh), gls(gh))):
  match self:
    case M.HA{}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +n3 = {N3{nd, x1, x2} : N3}
      and_l(NF(M.HA{}, nd, x1, x2, gs, ls), NF(M.HB{}, x1, nd, x2, gs, ls) && NF(M.HC{}, x2, nd, x1, gs, ls),
        f8b_nfs(n3, gs, ls, gcs(gh), gtb(gh), rest, w))
    case M.HB{}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +n3 = {N3{x1, nd, x2} : N3}
      and_l(NF(M.HB{}, nd, x1, x2, gs, ls), NF(M.HC{}, x2, x1, nd, gs, ls),
        and_r(NF(M.HA{}, x1, nd, x2, gs, ls), NF(M.HB{}, nd, x1, x2, gs, ls) && NF(M.HC{}, x2, x1, nd, gs, ls),
          f8b_nfs(n3, gs, ls, gcs(gh), gtb(gh), rest, w)))
    case M.HC{}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +n3 = {N3{x1, x2, nd} : N3}
      and_r(NF(M.HB{}, x2, x1, nd, gs, ls), NF(M.HC{}, nd, x1, x2, gs, ls),
        and_r(NF(M.HA{}, x1, x2, nd, gs, ls), NF(M.HB{}, x2, x1, nd, gs, ls) && NF(M.HC{}, nd, x1, x2, gs, ls),
          f8b_nfs(n3, gs, ls, gcs(gh), gtb(gh), rest, w)))

# law 7's NI for any laptop
def ni3(+self: M.Host, +nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +q: M.Host, +w: S.T(FB(self, nd, tb, ls, x1, x2, rest)))
  -> S.T(NI(q, get3(place(self, nd, x1, x2), q), tb, ls)):
  match self q:
    case M.HA{} M.HA{}:
      fb_ni(M.HA{}, nd, tb, ls, x1, x2, rest, w)
    case M.HA{} M.HB{}:
      fb_x1(M.HA{}, nd, tb, ls, x1, x2, rest, w)
    case M.HA{} M.HC{}:
      fb_x2(M.HA{}, nd, tb, ls, x1, x2, rest, w)
    case M.HB{} M.HA{}:
      fb_x1(M.HB{}, nd, tb, ls, x1, x2, rest, w)
    case M.HB{} M.HB{}:
      fb_ni(M.HB{}, nd, tb, ls, x1, x2, rest, w)
    case M.HB{} M.HC{}:
      fb_x2(M.HB{}, nd, tb, ls, x1, x2, rest, w)
    case M.HC{} M.HA{}:
      fb_x1(M.HC{}, nd, tb, ls, x1, x2, rest, w)
    case M.HC{} M.HB{}:
      fb_x2(M.HC{}, nd, tb, ls, x1, x2, rest, w)
    case M.HC{} M.HC{}:
      fb_ni(M.HC{}, nd, tb, ls, x1, x2, rest, w)

# pieces of NF
def nf_n1(+h: M.Host, nd: M.Node, +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  w: S.T(NF(h, nd, y1, y2, gs, ls))) -> S.T(Nat.is_le(M.head_epoch(M.log_of(nd)), M.term_of(nd))):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, +pa, +pb, +pc}}:
      and_l(Nat.is_le(M.head_epoch(l), t),
        S.imp(M.is_leader(r), pend_ep(p, t) && (hasLRw(ls, t, M.ext(p, l)) && PP(h, pa, pb, pc, t, M.ext(p, l), y1, y2, gs)))
          && S.imp(M.is_candidate(r), all_own(gs, h, t, l)), w)

def nf_lead(+h: M.Host, nd: M.Node, +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  w: S.T(NF(h, nd, y1, y2, gs, ls)), hl: S.T(M.is_leader(M.role_of(nd))))
  -> S.T(pend_ep(M.pending_of(nd), M.term_of(nd)) && (hasLRw(ls, M.term_of(nd), M.ext(M.pending_of(nd), M.log_of(nd)))
       && PP(h, M.peer_of(M.mem_of(nd), M.HA{}), M.peer_of(M.mem_of(nd), M.HB{}), M.peer_of(M.mem_of(nd), M.HC{}),
         M.term_of(nd), M.ext(M.pending_of(nd), M.log_of(nd)), y1, y2, gs))):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, +pa, +pb, +pc}}:
      +la = pend_ep(p, t) && (hasLRw(ls, t, M.ext(p, l)) && PP(h, pa, pb, pc, t, M.ext(p, l), y1, y2, gs))
      imp_e(M.is_leader(r), la,
        and_l(S.imp(M.is_leader(r), la), S.imp(M.is_candidate(r), all_own(gs, h, t, l)),
          and_r(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && S.imp(M.is_candidate(r), all_own(gs, h, t, l)), w)),
        hl)

def nf_cand(+h: M.Host, nd: M.Node, +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  w: S.T(NF(h, nd, y1, y2, gs, ls))) -> S.T(S.imp(M.is_candidate(M.role_of(nd)), all_own(gs, h, M.term_of(nd), M.log_of(nd)))):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, +pa, +pb, +pc}}:
      +la = pend_ep(p, t) && (hasLRw(ls, t, M.ext(p, l)) && PP(h, pa, pb, pc, t, M.ext(p, l), y1, y2, gs))
      and_r(S.imp(M.is_leader(r), la), S.imp(M.is_candidate(r), all_own(gs, h, t, l)),
        and_r(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && S.imp(M.is_candidate(r), all_own(gs, h, t, l)), w))

# NF with the leader's progress changed
def nf_pp(+h: M.Host, +t: Nat, -v: M.Vote, +l: List<&2, M.Entry>, +r: M.Role, -ld: Maybe<&2, M.Host>, -f: Bool, -c: Nat,
  +p: Maybe<&2, M.Entry>, -e: M.Elect, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer, +qa: M.Peer, +qb: M.Peer, +qc: M.Peer,
  +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +w: S.T(NF(h, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, y1, y2, gs, ls)),
  hp: S.T(M.is_leader(r)) -> S.T(PP(h, pa, pb, pc, t, M.ext(p, l), y1, y2, gs)) -> S.T(PP(h, qa, qb, qc, t, M.ext(p, l), y1, y2, gs)))
  -> S.T(NF(h, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, qa, qb, qc}}, y1, y2, gs, ls)):
  +el = M.ext(p, l)
  +la = pend_ep(p, t) && (hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs))
  +lb = pend_ep(p, t) && (hasLRw(ls, t, el) && PP(h, qa, qb, qc, t, el, y1, y2, gs))
  +ca = S.imp(M.is_candidate(r), all_own(gs, h, t, l))
  +wr = and_r(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && ca, w)
  and_i(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), lb) && ca,
    and_l(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && ca, w),
    and_i(S.imp(M.is_leader(r), lb), ca,
      imp_from(M.is_leader(r), lb,
        +y => +x = imp_e(M.is_leader(r), la, and_l(S.imp(M.is_leader(r), la), ca, wr), y)
          +x2 = and_r(pend_ep(p, t), hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs), x)
          and_i(pend_ep(p, t), hasLRw(ls, t, el) && PP(h, qa, qb, qc, t, el, y1, y2, gs),
            and_l(pend_ep(p, t), hasLRw(ls, t, el) && PP(h, pa, pb, pc, t, el, y1, y2, gs), x),
            and_i(hasLRw(ls, t, el), PP(h, qa, qb, qc, t, el, y1, y2, gs),
              and_l(hasLRw(ls, t, el), PP(h, pa, pb, pc, t, el, y1, y2, gs), x2),
              hp(y, and_r(hasLRw(ls, t, el), PP(h, pa, pb, pc, t, el, y1, y2, gs), x2))))),
      and_r(S.imp(M.is_leader(r), la), ca, wr)))

# set_peer_of: the progress for h is x, and good when h is not self
def nf_setp_m(+self: M.Host, +h: M.Host, +t: Nat, -v: M.Vote, +l: List<&2, M.Entry>, +r: M.Role, -ld: Maybe<&2, M.Host>,
  -f: Bool, -c: Nat, +p: Maybe<&2, M.Entry>, -e: M.Elect, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer, +x: M.Peer,
  +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +w: S.T(NF(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, y1, y2, gs, ls)),
  +hx: S.T(S.imp(M.is_leader(r), PFq(h, x, t, M.ext(p, l),
    get3(place(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, y1, y2), h), gs))))
  -> S.T(NF(self, M.set_peer_of(M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, h, x), y1, y2, gs, ls)):
  match self h:
    case M.HA{} M.HA{}:
      +el = M.ext(p, l)
      nf_pp(M.HA{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, x, pb, pc, y1, y2, gs, ls, w, +y => +z => z)
    case M.HA{} M.HB{}:
      +el = M.ext(p, l)
      nf_pp(M.HA{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, pa, x, pc, y1, y2, gs, ls, w,
        +y => +z => and_i(PFq(M.HB{}, x, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs),
          imp_e(M.is_leader(r), PFq(M.HB{}, x, t, el, y1, gs), hx, y),
          and_r(PFq(M.HB{}, pb, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), z)))
    case M.HA{} M.HC{}:
      +el = M.ext(p, l)
      nf_pp(M.HA{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, pa, pb, x, y1, y2, gs, ls, w,
        +y => +z => and_i(PFq(M.HB{}, pb, t, el, y1, gs), PFq(M.HC{}, x, t, el, y2, gs),
          and_l(PFq(M.HB{}, pb, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), z),
          imp_e(M.is_leader(r), PFq(M.HC{}, x, t, el, y2, gs), hx, y)))
    case M.HB{} M.HA{}:
      +el = M.ext(p, l)
      nf_pp(M.HB{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, x, pb, pc, y1, y2, gs, ls, w,
        +y => +z => and_i(PFq(M.HA{}, x, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs),
          imp_e(M.is_leader(r), PFq(M.HA{}, x, t, el, y1, gs), hx, y),
          and_r(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), z)))
    case M.HB{} M.HB{}:
      +el = M.ext(p, l)
      nf_pp(M.HB{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, pa, x, pc, y1, y2, gs, ls, w, +y => +z => z)
    case M.HB{} M.HC{}:
      +el = M.ext(p, l)
      nf_pp(M.HB{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, pa, pb, x, y1, y2, gs, ls, w,
        +y => +z => and_i(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HC{}, x, t, el, y2, gs),
          and_l(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), z),
          imp_e(M.is_leader(r), PFq(M.HC{}, x, t, el, y2, gs), hx, y)))
    case M.HC{} M.HA{}:
      +el = M.ext(p, l)
      nf_pp(M.HC{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, x, pb, pc, y1, y2, gs, ls, w,
        +y => +z => and_i(PFq(M.HA{}, x, t, el, y1, gs), PFq(M.HB{}, pb, t, el, y2, gs),
          imp_e(M.is_leader(r), PFq(M.HA{}, x, t, el, y1, gs), hx, y),
          and_r(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HB{}, pb, t, el, y2, gs), z)))
    case M.HC{} M.HB{}:
      +el = M.ext(p, l)
      nf_pp(M.HC{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, pa, x, pc, y1, y2, gs, ls, w,
        +y => +z => and_i(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HB{}, x, t, el, y2, gs),
          and_l(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HB{}, pb, t, el, y2, gs), z),
          imp_e(M.is_leader(r), PFq(M.HB{}, x, t, el, y2, gs), hx, y)))
    case M.HC{} M.HC{}:
      +el = M.ext(p, l)
      nf_pp(M.HC{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, pa, pb, x, y1, y2, gs, ls, w, +y => +z => z)

# Changes to self's node that keep its log and leave it no new leadership
def h8_set_elect(+self: M.Host, nd: M.Node, +gh: M.Ghost, +x: M.Elect, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest)) -> H8(self, M.set_elect(nd, x), gh, x1, x2, rest):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, x, pa, pb, pc}}, gh, x1, x2, rest, w,
        suf_refl(l), grl_refl(nd0, gls(gh)), f8_nf(self, nd0, gh, x1, x2, rest, w))

def h8_set_contact(+self: M.Host, nd: M.Node, +gh: M.Ghost, +h: M.Host, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest)) -> H8(self, M.set_contact(nd, h), gh, x1, x2, rest):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.Node{M.Disk{t, v, l}, M.Mem{r, Some{h}, True{}, c, p, e, pa, pb, pc}}, gh, x1, x2, rest, w,
        suf_refl(l), grl_refl(nd0, gls(gh)), f8_nf(self, nd0, gh, x1, x2, rest, w))

def h8_set_quiet(+self: M.Host, nd: M.Node, +gh: M.Ghost, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest)) -> H8(self, M.set_quiet(nd), gh, x1, x2, rest):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, False{}, c, p, e, pa, pb, pc}}, gh, x1, x2, rest, w,
        suf_refl(l), grl_refl(nd0, gls(gh)), f8_nf(self, nd0, gh, x1, x2, rest, w))

def h8_fol(+self: M.Host, nd: M.Node, +gh: M.Ghost, +ld2: Maybe<&2, M.Host>, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest)) -> H8(self, M.to_follower(nd, ld2), gh, x1, x2, rest):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.to_follower(nd0, ld2), gh, x1, x2, rest, w, suf_refl(l), Unit{},
        and_i(Nat.is_le(M.head_epoch(l), t), True{},
          nf_n1(self, nd0, x1, x2, ggs(gh), gls(gh), f8_nf(self, nd0, gh, x1, x2, rest, w)), Unit{}))

# become_follower, to a term at least the node's
def h8_bf(+self: M.Host, nd: M.Node, +gh: M.Ghost, +t2: Nat, +ld2: Maybe<&2, M.Host>, ok: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +hle: S.T(Nat.is_le(M.term_of(nd), t2)))
  -> H8(self, M.become_follower(nd, t2, ld2, ok), gh, x1, x2, rest):
  match nd ok:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.become_follower(nd0, t2, ld2, True{}), gh, x1, x2, rest, w, suf_refl(l), Unit{},
        and_i(Nat.is_le(M.head_epoch(l), t2), True{},
          le_trans(M.head_epoch(l), t, t2,
            nf_n1(self, nd0, x1, x2, ggs(gh), gls(gh), f8_nf(self, nd0, gh, x1, x2, rest, w)), hle), Unit{}))
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} False{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.become_follower(nd0, t2, ld2, False{}), gh, x1, x2, rest, w, suf_refl(l), Unit{},
        and_i(Nat.is_le(M.head_epoch(l), t), True{},
          nf_n1(self, nd0, x1, x2, ggs(gh), gls(gh), f8_nf(self, nd0, gh, x1, x2, rest, w)), Unit{}))

def h8_crash(+self: M.Host, nd: M.Node, +gh: M.Ghost, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest))
  -> H8(self, M.Node{M.disk_of(nd), M.fresh_mem()}, gh, x1, x2, rest):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.Node{M.Disk{t, v, l}, M.fresh_mem()}, gh, x1, x2, rest, w, suf_refl(l), Unit{},
        and_i(Nat.is_le(M.head_epoch(l), t), True{},
          nf_n1(self, nd0, x1, x2, ggs(gh), gls(gh), f8_nf(self, nd0, gh, x1, x2, rest, w)), Unit{}))

# set_peer_of, with good progress for h when self leads
def h8_setp(+self: M.Host, nd: M.Node, +gh: M.Ghost, h: M.Host, +x: M.Peer, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +hx: S.T(S.imp(M.is_leader(M.role_of(nd)), PFq(h, x, M.term_of(nd), M.ext(M.pending_of(nd), M.log_of(nd)),
    get3(place(self, nd, x1, x2), h), ggs(gh)))))
  -> H8(self, M.set_peer_of(nd, h, x), gh, x1, x2, rest):
  match nd h:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.HA{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.set_peer_of(nd0, M.HA{}, x), gh, x1, x2, rest, w, suf_refl(l), grl_refl(nd0, gls(gh)),
        nf_setp_m(self, M.HA{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, x, x1, x2, ggs(gh), gls(gh),
          f8_nf(self, nd0, gh, x1, x2, rest, w), hx))
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.HB{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.set_peer_of(nd0, M.HB{}, x), gh, x1, x2, rest, w, suf_refl(l), grl_refl(nd0, gls(gh)),
        nf_setp_m(self, M.HB{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, x, x1, x2, ggs(gh), gls(gh),
          f8_nf(self, nd0, gh, x1, x2, rest, w), hx))
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.HC{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.set_peer_of(nd0, M.HC{}, x), gh, x1, x2, rest, w, suf_refl(l), grl_refl(nd0, gls(gh)),
        nf_setp_m(self, M.HC{}, t, v, l, r, ld, f, c, p, e, pa, pb, pc, x, x1, x2, ggs(gh), gls(gh),
          f8_nf(self, nd0, gh, x1, x2, rest, w), hx))

# Commits (advance_commit)
# - - - - - - - - - - - -

def tf_sr(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, w: S.T(TF(tb, ls))) -> S.T(SR(tb)):
  and_l(SR(tb), FWT(tb) && (RW(tb, ls) && HF(tb)), w)

def tf_fw(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, w: S.T(TF(tb, ls))) -> S.T(FWT(tb)):
  and_l(FWT(tb), RW(tb, ls) && HF(tb), and_r(SR(tb), FWT(tb) && (RW(tb, ls) && HF(tb)), w))

def tf_rw(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, w: S.T(TF(tb, ls))) -> S.T(RW(tb, ls)):
  and_l(RW(tb, ls), HF(tb), and_r(FWT(tb), RW(tb, ls) && HF(tb), and_r(SR(tb), FWT(tb) && (RW(tb, ls) && HF(tb)), w)))

def tf_hf(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, w: S.T(TF(tb, ls))) -> S.T(HF(tb)):
  and_r(RW(tb, ls), HF(tb), and_r(FWT(tb), RW(tb, ls) && HF(tb), and_r(SR(tb), FWT(tb) && (RW(tb, ls) && HF(tb)), w)))

def le_ge(+a: Nat, +b: Nat, w: S.T(Nat.is_le(a, b))) -> S.T(Nat.is_ge(b, a)):
  match a b:
    case 0n 0n:
      Unit{}
    case 0n 1n+bp:
      Unit{}
    case 1n+ap 0n:
      Empty.absurd(S.T(Nat.is_ge(0n, 1n+ap)), w)
    case 1n+ap 1n+bp:
      le_ge(ap, bp, w)

def max_one(+a: Nat, +b: Nat) -> S.T(Nat.is_eq(Nat.max(a, b), a) || Nat.is_eq(Nat.max(a, b), b)):
  match a b:
    case 0n +b0:
      or_r(Nat.is_eq(b0, 0n), Nat.is_eq(b0, b0), eq_refl(b0))
    case 1n+ap 0n:
      or_l(Nat.is_eq(1n+ap, 1n+ap), Nat.is_eq(1n+ap, 0n), eq_refl(1n+ap))
    case 1n+ap 1n+bp:
      max_one(ap, bp)

# the median of three is at most the second or the third
def mid_le(+a: Nat, +b: Nat, +c: Nat) -> S.T(Nat.is_le(M.mid(a, b, c), b) || Nat.is_le(M.mid(a, b, c), c)):
  +x = Nat.min(a, b)
  +y = Nat.min(Nat.max(a, b), c)
  +m = Nat.max(x, y)
  or_e(Nat.is_eq(m, x), Nat.is_eq(m, y), max_one(x, y), S.T(Nat.is_le(m, b) || Nat.is_le(m, c)),
    +h => or_l(Nat.is_le(m, b), Nat.is_le(m, c), le_trans(m, x, b, eq_le(m, x, h), min_le_r(a, b))),
    +h => or_r(Nat.is_le(m, b), Nat.is_le(m, c), le_trans(m, y, c, eq_le(m, y, h), min_le_r(Nat.max(a, b), c))))

# the entry at c has term t: c is in the log, and the log up to c is not
# empty with top term t
def et_upto(l: List<&2, M.Entry>, +c: Nat, +t: Nat, h: S.T(M.opt_eq(M.entry_term(l, c), Some{t})))
  -> S.T(Nat.is_le(1n, c) && (Nat.is_le(c, M.len(l)) && (nonempty(M.upto(l, c)) && Nat.is_eq(M.head_epoch(M.upto(l, c)), t)))):
  match l:
    case Nil{}:
      Empty.absurd(S.T(Nat.is_le(1n, c) && (Nat.is_le(c, 0n) && (nonempty([]) && Nat.is_eq(0n, t)))), h)
    case M.Entry{+e, +i, +k} <> +r:
      +x = {M.Entry{e, i, k} : M.Entry}
      bool_case(Nat.is_eq(1n+M.len(r), c),
        z => (S.T(M.opt_eq(M.m_epoch(Bool.pick(Maybe<&2, M.Entry>, z, Some{x}, M.entry_at(r, c))), Some{t}))
               -> S.T(Nat.is_le(1n, c) && (Nat.is_le(c, 1n+M.len(r)) && (nonempty(M.upto(x <> r, c))
                    && Nat.is_eq(M.head_epoch(M.upto(x <> r, c)), t))))),
        +y => +a => +ec = eq_sound(1n+M.len(r), c, y)
          and_i(Nat.is_le(1n, c), Nat.is_le(c, 1n+M.len(r)) && (nonempty(M.upto(x <> r, c)) && Nat.is_eq(M.head_epoch(M.upto(x <> r, c)), t)),
            tr(Nat, z => S.T(Nat.is_le(1n, z)), 1n+M.len(r), c, ec, le_zero(M.len(r))),
            and_i(Nat.is_le(c, 1n+M.len(r)), nonempty(M.upto(x <> r, c)) && Nat.is_eq(M.head_epoch(M.upto(x <> r, c)), t),
              eq_le(c, 1n+M.len(r), eq_sym(1n+M.len(r), c, y)),
              tr(Bool, z => S.T(nonempty(Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, c)))
                  && Nat.is_eq(M.head_epoch(Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, c))), t)),
                True{}, Nat.is_le(1n+M.len(r), c), t_eq(Nat.is_le(1n+M.len(r), c), eq_le(1n+M.len(r), c, y)), a))),
        +y => +a => +rc = et_upto(r, c, t, a)
          +q = nonempty(M.upto(r, c)) && Nat.is_eq(M.head_epoch(M.upto(r, c)), t)
          +r1 = and_r(Nat.is_le(1n, c), Nat.is_le(c, M.len(r)) && q, rc)
          +hc = and_l(Nat.is_le(c, M.len(r)), q, r1)
          and_i(Nat.is_le(1n, c), Nat.is_le(c, 1n+M.len(r)) && (nonempty(M.upto(x <> r, c)) && Nat.is_eq(M.head_epoch(M.upto(x <> r, c)), t)),
            and_l(Nat.is_le(1n, c), Nat.is_le(c, M.len(r)) && q, rc),
            and_i(Nat.is_le(c, 1n+M.len(r)), nonempty(M.upto(x <> r, c)) && Nat.is_eq(M.head_epoch(M.upto(x <> r, c)), t),
              le_up(c, M.len(r), hc),
              tr(Bool, z => S.T(nonempty(Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, c)))
                  && Nat.is_eq(M.head_epoch(Bool.pick(List<&2, M.Entry>, z, x <> r, M.upto(r, c))), t)),
                False{}, Nat.is_le(1n+M.len(r), c), f_eq(Nat.is_le(1n+M.len(r), c), le_nle_succ(c, M.len(r), hc)),
                and_r(Nat.is_le(c, M.len(r)), q, r1)))))(h)

# a follower whose progress is at least c holds the leader's log up to c
def pfq_hold(+q: M.Host, x: M.Peer, +t: Nat, +p: Maybe<&2, M.Entry>, +l: List<&2, M.Entry>, +ndq: M.Node,
  +gs: List<&2, M.Grant>, +c: Nat, +w: S.T(PFq(q, x, t, M.ext(p, l), ndq, gs)), +hm: S.T(Nat.is_le(c, M.match_or0(x))),
  h1: S.T(Nat.is_le(1n, c)), +hcl: S.T(Nat.is_le(c, M.len(l)))) -> S.T(HOLDSn(M.upto(l, c), q, t, ndq, gs)):
  match x:
    case M.Peer{None{}, rs}:
      Empty.absurd(S.T(HOLDSn(M.upto(l, c), q, t, ndq, gs)), le_trans(1n, c, 0n, h1, hm))
    case M.Peer{Some{+v}, rs}:
      +el = M.ext(p, l)
      +xl = M.upto(el, v)
      +pr = M.upto(l, c)
      +hx = and_r(Nat.is_le(v, M.len(el)), HOLDSn(xl, q, t, ndq, gs), w)
      +s = tr(List<&2, M.Entry>, z => S.T(suf(z, xl)), M.upto(xl, c), pr,
             trans(List<&2, M.Entry>, M.upto(xl, c), M.upto(el, c), pr, upto_upto(el, v, c, hm), upto_ext(p, l, c, hcl)),
             suf_upto(xl, c))
      and_i(suf(pr, M.log_of(ndq)), GC(gs, q, t, pr),
        suf_trans(pr, xl, M.log_of(ndq), s, and_l(suf(xl, M.log_of(ndq)), GC(gs, q, t, xl), hx)),
        gc_suf(gs, q, t, pr, xl, s, and_r(suf(xl, M.log_of(ndq)), GC(gs, q, t, xl), hx)))

def pp_o1(+self: M.Host, -r: M.Role, -ld: Maybe<&2, M.Host>, -f: Bool, -c: Nat, -p: Maybe<&2, M.Entry>, -e: M.Elect,
  +pa: M.Peer, +pb: M.Peer, +pc: M.Peer, +t: Nat, +el: List<&2, M.Entry>, +y1: M.Node, +y2: M.Node,
  +gs: List<&2, M.Grant>, +w: S.T(PP(self, pa, pb, pc, t, el, y1, y2, gs)))
  -> S.T(PFq(M.other1(self), M.peer_of(M.Mem{r, ld, f, c, p, e, pa, pb, pc}, M.other1(self)), t, el, y1, gs)):
  match self:
    case M.HA{}:
      and_l(PFq(M.HB{}, pb, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)
    case M.HB{}:
      and_l(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)
    case M.HC{}:
      and_l(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HB{}, pb, t, el, y2, gs), w)

def pp_o2(+self: M.Host, -r: M.Role, -ld: Maybe<&2, M.Host>, -f: Bool, -c: Nat, -p: Maybe<&2, M.Entry>, -e: M.Elect,
  +pa: M.Peer, +pb: M.Peer, +pc: M.Peer, +t: Nat, +el: List<&2, M.Entry>, +y1: M.Node, +y2: M.Node,
  +gs: List<&2, M.Grant>, +w: S.T(PP(self, pa, pb, pc, t, el, y1, y2, gs)))
  -> S.T(PFq(M.other2(self), M.peer_of(M.Mem{r, ld, f, c, p, e, pa, pb, pc}, M.other2(self)), t, el, y2, gs)):
  match self:
    case M.HA{}:
      and_r(PFq(M.HB{}, pb, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)
    case M.HB{}:
      and_r(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HC{}, pc, t, el, y2, gs), w)
    case M.HC{}:
      and_r(PFq(M.HA{}, pa, t, el, y1, gs), PFq(M.HB{}, pb, t, el, y2, gs), w)

# a new commit by self, counting q
def cf_new(+self: M.Host, +nd: M.Node, +y1: M.Node, +y2: M.Node, +q: M.Host, +ndq: M.Node, +t: Nat, +k: Nat,
  +pr: List<&2, M.Entry>, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  hq: {get3(place(self, nd, y1, y2), q) == ndq : M.Node}, hne: S.T(Bool.not(M.Host.eq(self, q))),
  h1: S.T(HOLDSn(pr, self, t, nd, gs)), h2: S.T(HOLDSn(pr, q, t, ndq, gs)),
  hp: S.T(nonempty(pr) && Nat.is_eq(M.head_epoch(pr), t)), ha: S.T(HA(pr, t, ls)))
  -> S.T(CF(M.Commit{t, k, pr, self, q}, place(self, nd, y1, y2), gs, ls)):
  +n3 = place(self, nd, y1, y2)
  +ea = (nonempty(pr) && Nat.is_eq(M.head_epoch(pr), t)) && HA(pr, t, ls)
  and_i(Bool.not(M.Host.eq(self, q)), HOLDSn(pr, self, t, get3(n3, self), gs) && (HOLDSn(pr, q, t, get3(n3, q), gs) && ea), hne,
    and_i(HOLDSn(pr, self, t, get3(n3, self), gs), HOLDSn(pr, q, t, get3(n3, q), gs) && ea,
      tr(M.Node, z => S.T(HOLDSn(pr, self, t, z, gs)), nd, get3(n3, self),
        sym(M.Node, get3(n3, self), nd, get3_self(self, nd, y1, y2)), h1),
      and_i(HOLDSn(pr, q, t, get3(n3, q), gs), ea,
        tr(M.Node, z => S.T(HOLDSn(pr, q, t, z, gs)), ndq, get3(n3, q), sym(M.Node, get3(n3, q), ndq, hq), h2),
        and_i(nonempty(pr) && Nat.is_eq(M.head_epoch(pr), t), HA(pr, t, ls), hp, ha))))

def f8_addc(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, +cm: M.Commit, +w: S.T(F8B(n3, gs, ls, cs, tb, net)),
  h: S.T(CF(cm, n3, gs, ls))) -> S.T(F8B(n3, gs, ls, cm <> cs, tb, net)):
  f8b_mk(n3, gs, ls, cm <> cs, tb, net, f8b_tf(n3, gs, ls, cs, tb, net, w), f8b_lfs(n3, gs, ls, cs, tb, net, w),
    f8b_gfs(n3, gs, ls, cs, tb, net, w),
    and_i(CF(cm, n3, gs, ls), CFS(cs, n3, gs, ls), h, f8b_cfs(n3, gs, ls, cs, tb, net, w)),
    f8b_nfs(n3, gs, ls, cs, tb, net, w), f8b_mfs(n3, gs, ls, cs, tb, net, w))

def h8_commit_go(+self: M.Host, nd: M.Node, gh: M.Ghost, +c: Nat, +m1: Nat, good: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  hcf: S.T(good) -> S.T(CF(M.Commit{M.term_of(nd), c, M.upto(M.log_of(nd), c), self,
    Bool.pick(M.Host, Nat.is_ge(m1, c), M.other1(self), M.other2(self))}, place(self, nd, x1, x2), ggs(gh), gls(gh))))
  -> H8Out(self, M.commit_go(self, nd, gh, c, m1, good), x1, x2, rest):
  match nd gh good:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c0, +p, +e, +pa, +pb, +pc}} M.Ghost{+gs, +ls, +cs, +tb} True{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c0, p, e, pa, pb, pc}} : M.Node}
      +cm = {M.Commit{t, c, M.upto(l, c), self, Bool.pick(M.Host, Nat.is_ge(m1, c), M.other1(self), M.other2(self))} : M.Commit}
      +gh0 = {M.Ghost{gs, ls, cs, tb} : M.Ghost}
      f8_node(self, nd0, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, Nat.max(c0, c), p, e, pa, pb, pc}},
        M.Ghost{gs, ls, cm <> cs, tb}, x1, x2, rest,
        f8_addc(place(self, nd0, x1, x2), gs, ls, cs, tb, rest, cm, w, hcf(Unit{})),
        suf_refl(l), grl_refl(nd0, ls), f8_nf(self, nd0, gh0, x1, x2, rest, w))
    case nd1 gh1 False{}:
      w

def h8_advance(+self: M.Host, nd: M.Node, +gh: M.Ghost, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +hl: S.T(M.is_leader(M.role_of(nd))), +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))),
  +hal: S.T(AL(gls(gh), ggs(gh))), +hut: S.T(S.all_up_to_date(ggs(gh))))
  -> H8Out(self, M.advance_commit(self, nd, gh), x1, x2, rest):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c0, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c0, p, e, pa, pb, pc}} : M.Node}
      +mem = {M.Mem{r, ld, f, c0, p, e, pa, pb, pc} : M.Mem}
      +m1 = M.match_or0(M.peer_of(mem, M.other1(self)))
      +m2 = M.match_or0(M.peer_of(mem, M.other2(self)))
      +c = M.mid(M.len(l), m1, m2)
      +gs = ggs(gh)
      +ls = gls(gh)
      +tb = gtb(gh)
      +el = M.ext(p, l)
      +pr = M.upto(l, c)
      +n3 = place(self, nd0, x1, x2)
      +wl = nf_lead(self, nd0, x1, x2, gs, ls, f8_nf(self, nd0, gh, x1, x2, rest, w), hl)
      +wpp = and_r(hasLRw(ls, t, el), PP(self, pa, pb, pc, t, el, x1, x2, gs),
               and_r(pend_ep(p, t), hasLRw(ls, t, el) && PP(self, pa, pb, pc, t, el, x1, x2, gs), wl))
      +wt = f8b_tf(n3, gs, ls, gcs(gh), tb, rest, w)
      +hsr = tf_sr(tb, ls, wt)
      +hfw = tf_fw(tb, ls, wt)
      +hrw = tf_rw(tb, ls, wt)
      +hlf = f8b_lfs(n3, gs, ls, gcs(gh), tb, rest, w)
      +hgf = f8b_gfs(n3, gs, ls, gcs(gh), tb, rest, w)
      +h1 = and_i(suf(pr, l), GC(gs, self, t, pr), suf_upto(l, c), gc_of_gl(gs, self, t, pr, hgl))
      h8_commit_go(self, nd0, gh, c, m1, M.opt_eq(M.entry_term(l, c), Some{t}), x1, x2, rest, w,
        +g => +et = et_upto(l, c, t, g)
          +qq = nonempty(pr) && Nat.is_eq(M.head_epoch(pr), t)
          +h1c = and_l(Nat.is_le(1n, c), Nat.is_le(c, M.len(l)) && qq, et)
          +et2 = and_r(Nat.is_le(1n, c), Nat.is_le(c, M.len(l)) && qq, et)
          +hcl = and_l(Nat.is_le(c, M.len(l)), qq, et2)
          +hp = and_r(Nat.is_le(c, M.len(l)), qq, et2)
          +hne = and_l(nonempty(pr), Nat.is_eq(M.head_epoch(pr), t), hp)
          +hep = and_r(nonempty(pr), Nat.is_eq(M.head_epoch(pr), t), hp)
          bool_case(Nat.is_ge(m1, c),
            z => S.T(CF(M.Commit{t, c, pr, self, Bool.pick(M.Host, z, M.other1(self), M.other2(self))}, n3, gs, ls)),
            +y => +h2 = pfq_hold(M.other1(self), M.peer_of(mem, M.other1(self)), t, p, l, x1, gs, c,
                     pp_o1(self, r, ld, f, c0, p, e, pa, pb, pc, t, el, x1, x2, gs, wpp), ge_le(m1, c, y), h1c, hcl)
              cf_new(self, nd0, x1, x2, M.other1(self), x1, t, c, pr, gs, ls, get3_o1(self, nd0, x1, x2), ne1(self), h1, h2, hp,
                ha_commit(ls, gs, tb, pr, t, self, M.other1(self), hal, hlf, hgl, ne1(self),
                  and_r(suf(pr, M.log_of(x1)), GC(gs, M.other1(self), t, pr), h2), hgf, hut, hsr, hfw, hrw, hne, hep)),
            +y => +hc2 = or_not_l(Nat.is_le(c, m1), Nat.is_le(c, m2), mid_le(M.len(l), m1, m2),
                       not_i(Nat.is_le(c, m1), +z => not_e(Nat.is_ge(m1, c), y, le_ge(c, m1, z))))
              +h2 = pfq_hold(M.other2(self), M.peer_of(mem, M.other2(self)), t, p, l, x2, gs, c,
                     pp_o2(self, r, ld, f, c0, p, e, pa, pb, pc, t, el, x1, x2, gs, wpp), hc2, h1c, hcl)
              cf_new(self, nd0, x1, x2, M.other2(self), x2, t, c, pr, gs, ls, get3_o2(self, nd0, x1, x2), ne2(self), h1, h2, hp,
                ha_commit(ls, gs, tb, pr, t, self, M.other2(self), hal, hlf, hgl, ne2(self),
                  and_r(suf(pr, M.log_of(x2)), GC(gs, M.other2(self), t, pr), h2), hgf, hut, hsr, hfw, hrw, hne, hep))))

# Timeout: pre-votes change only the election state, and their messages ask
# nothing of the invariant
def h8_timeout_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, busy: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest))
  -> H8Out(self, M.timeout_go(self, nd, gh, busy), x1, x2, rest):
  match busy:
    case True{}:
      w
    case False{}:
      h8_set_elect(self, nd, gh, M.PreVoting{1n+M.term_of(nd), 0n, False{}}, x1, x2, rest, w)

def h8_timeout(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest)) -> H8Out(self, M.on_timeout(self, nd, gh), x1, x2, rest):
  h8_timeout_go(self, nd, gh, M.is_leader(M.role_of(nd)) || Bool.not(M.is_idle(M.elect_of(nd))), x1, x2, rest, w)

# ConfirmOk: the pending write moves into the log (the leader's log with the
# write on top is the same list), then commit advances
def h8_confirm(+self: M.Host, nd: M.Node, +gh: M.Ghost, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))),
  +hal: S.T(AL(gls(gh), ggs(gh))), +hut: S.T(S.all_up_to_date(ggs(gh))))
  -> H8Out(self, M.on_confirm_ok(self, nd, gh), x1, x2, rest):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{M.Leader{}, +ld, +f, +c, Some{M.Entry{+xe, +xi, +xk}}, +e, +pa, +pb, +pc}}:
      +x = {M.Entry{xe, xi, xk} : M.Entry}
      +nd1 = {M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, Some{x}, e, pa, pb, pc}} : M.Node}
      +nd2 = {M.Node{M.Disk{t, v, x <> l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}} : M.Node}
      +gs = ggs(gh)
      +ls = gls(gh)
      +el = {x <> l : List<&2, M.Entry>}
      +lw = hasLRw(ls, t, el) && PP(self, pa, pb, pc, t, el, x1, x2, gs)
      +wl = nf_lead(self, nd1, x1, x2, gs, ls, f8_nf(self, nd1, gh, x1, x2, rest, w), Unit{})
      h8_advance(self, nd2, gh, x1, x2, rest,
        f8_node(self, nd1, nd2, gh, x1, x2, rest, w, suf_cons(l, x, l, suf_refl(l)),
          or_l(Nat.is_eq(t, t) && suf(el, el), noLRt(ls, t),
            and_i(Nat.is_eq(t, t), suf(el, el), eq_refl(t), suf_refl(el))),
          and_i(Nat.is_le(xe, t), lw && True{},
            eq_le(xe, t, and_l(Nat.is_eq(xe, t), lw, wl)),
            and_i(lw, True{}, and_r(Nat.is_eq(xe, t), lw, wl), Unit{}))),
        Unit{}, hgl, hal, hut)
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}}:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}}:
      w

# the other leader events
def h8_fail_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, +ok: Bool, go: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest)) -> H8Out(self, M.fail_go(nd, gh, ok, go), x1, x2, rest):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      h8_bf(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, 1n+t, None{}, ok, x1, x2, rest, w,
        le_succ(t))
    case nd0 False{}:
      w

def h8_lead_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, go: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +hl: S.T(S.imp(go, M.is_leader(M.role_of(nd)))),
  +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))), +hal: S.T(AL(gls(gh), ggs(gh))), +hut: S.T(S.all_up_to_date(ggs(gh))))
  -> H8Out(self, M.lead_go(self, nd, gh, go), x1, x2, rest):
  match go:
    case True{}:
      h8_advance(self, nd, gh, x1, x2, rest, w, hl, hgl, hal, hut)
    case False{}:
      w

def h8_stepdown_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, go: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest)) -> H8Out(self, M.stepdown_go(nd, gh, go), x1, x2, rest):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      h8_bf(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, t, None{}, True{}, x1, x2, rest, w,
        le_refl(t))
    case nd0 False{}:
      w

def h8_noanswer_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +to: M.Host, go: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest)) -> H8Out(self, M.noanswer_go(nd, gh, to, go), x1, x2, rest):
  match go:
    case True{}:
      h8_setp(self, nd, gh, to, M.Peer{None{}, M.peer_resync(M.peer_of(M.mem_of(nd), to))}, x1, x2, rest, w,
        imp_yes(M.is_leader(M.role_of(nd)), True{}, Unit{}))
    case False{}:
      w

# Sending: an append request's entries on top of its base lie below the
# leader's log with its pending write
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

def sa_a1(+l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, +prev: Nat, +k: Nat, b1: Bool, +rs: Bool, ahead: Bool,
  nr: S.T(Bool.not(mk_rs(rs, prev, mk_pid(l, p, prev, ahead)))))
  -> S.T(suf(M.app(mk_es1(l, prev, k, b1, ahead), M.upto(M.ext(p, l), prev)), M.ext(p, l))):
  match b1 ahead:
    case True{} a0:
      suf_upto(M.ext(p, l), prev)
    case False{} True{}:
      suf_upto(M.ext(p, l), prev)
    case False{} False{}:
      +hle = mka_le(l, p, prev, rs, nr)
      tr(List<&2, M.Entry>, z => S.T(suf(z, M.ext(p, l))), M.upto(l, Nat.add(prev, k)),
        M.app(M.above(M.upto(l, Nat.add(prev, k)), prev), M.upto(M.ext(p, l), prev)),
        sym(List<&2, M.Entry>, M.app(M.above(M.upto(l, Nat.add(prev, k)), prev), M.upto(M.ext(p, l), prev)),
          M.upto(l, Nat.add(prev, k)),
          mka_split(l, M.upto(M.ext(p, l), prev), prev, k, hle, upto_ext(p, l, prev, hle))),
        suf_trans(M.upto(l, Nat.add(prev, k)), l, M.ext(p, l), suf_upto(l, Nat.add(prev, k)), suf_ext(p, l)))

def sa_a3(+l: List<&2, M.Entry>, p: Maybe<&2, M.Entry>, +prev: Nat, +k: Nat, +b1: Bool, +ahead: Bool, +rs: Bool,
  +y: S.T(mk_c3(l, p, prev, mk_es1(l, prev, k, b1, ahead), mk_rs(rs, prev, mk_pid(l, p, prev, ahead)))))
  -> S.T(suf(M.app(M.ext(p, mk_es1(l, prev, k, b1, ahead)), M.upto(M.ext(p, l), prev)), M.ext(p, l))):
  match p:
    case None{}:
      +rsb = mk_rs(rs, prev, mk_pid(l, None{}, prev, ahead))
      +hc = Nat.is_eq(Nat.add(prev, M.len(mk_es1(l, prev, k, b1, ahead))), M.len(l))
      Empty.absurd(S.T(suf(M.app(mk_es1(l, prev, k, b1, ahead), M.upto(l, prev)), l)),
        and_r(Bool.not(rsb), False{}, and_l(Bool.not(rsb) && False{}, hc, y)))
    case Some{+x}:
      +es1 = mk_es1(l, prev, k, b1, ahead)
      +rsb = mk_rs(rs, prev, mk_pid(l, Some{x}, prev, ahead))
      +hc = Nat.is_eq(Nat.add(prev, M.len(es1)), M.len(l))
      +nr = and_l(Bool.not(rsb), True{}, and_l(Bool.not(rsb) && True{}, hc, y))
      tr(List<&2, M.Entry>, z => S.T(suf(x <> z, x <> l)), l, M.app(es1, M.upto(x <> l, prev)),
        sym(List<&2, M.Entry>, M.app(es1, M.upto(x <> l, prev)), l,
          mka_eq(l, x, prev, k, b1, ahead, rs, nr, and_r(Bool.not(rsb) && True{}, hc, y))),
        suf_refl(x <> l))

def sa_a(+l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, +prev: Nat, +k: Nat, +b1: Bool, +rs: Bool, +ahead: Bool,
  nr: S.T(Bool.not(mk_rs(rs, prev, mk_pid(l, p, prev, ahead)))))
  -> S.T(suf(M.app(mk_es(l, p, prev, mk_es1(l, prev, k, b1, ahead), mk_rs(rs, prev, mk_pid(l, p, prev, ahead))),
       M.upto(M.ext(p, l), prev)), M.ext(p, l))):
  +es1 = mk_es1(l, prev, k, b1, ahead)
  +rsb = mk_rs(rs, prev, mk_pid(l, p, prev, ahead))
  bool_case(mk_c3(l, p, prev, es1, rsb),
    z => S.T(suf(M.app(Bool.pick(List<&2, M.Entry>, z, M.ext(p, es1), es1), M.upto(M.ext(p, l), prev)), M.ext(p, l))),
    +y => sa_a3(l, p, prev, k, b1, ahead, rs, y),
    +y => sa_a1(l, p, prev, k, b1, rs, ahead, nr))

def lfn_suf(+y: List<&2, M.Entry>, +z: List<&2, M.Entry>, +t: Nat, nd: M.Node, +h: S.T(suf(y, z)),
  +w: S.T(LFN(z, t, nd))) -> S.T(LFN(y, t, nd)):
  match nd:
    case M.Node{M.Disk{+tn, v, +l}, M.Mem{+r, ld, f, c, +p, e, pa, pb, pc}}:
      +a = M.is_leader(r) && Nat.is_eq(tn, t)
      imp_from(a, suf(y, M.ext(p, l)), +x => suf_trans(y, z, M.ext(p, l), h, imp_e(a, suf(z, M.ext(p, l)), w, x)))

def he_ext(p: Maybe<&2, M.Entry>, +l: List<&2, M.Entry>, +t: Nat, h: S.T(Nat.is_le(M.head_epoch(l), t)),
  hp: S.T(pend_ep(p, t))) -> S.T(Nat.is_le(M.head_epoch(M.ext(p, l)), t)):
  match p:
    case None{}:
      h
    case Some{M.Entry{+e, i, k}}:
      eq_le(e, t, hp)

# an append request from h whose entries on top of its base lie below el,
# the log of h leading term t
def mf_req(+h: M.Host, +to: M.Host, +t: Nat, +prev: Nat, +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +rs: Bool,
  +base: List<&2, M.Entry>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +el: List<&2, M.Entry>,
  +hs: S.T(S.imp(Bool.not(rs), suf(M.app(es, base), el))), +hl: S.T(hasLR(ls, t)),
  +hle: S.T(Nat.is_le(M.head_epoch(el), t)), +hsr: S.T(sorted(el)), +hn: S.T(LFN(el, t, get3(n3, h))))
  -> S.T(MF(M.AppReq{h, to, t, prev, pid, es, rs, base}, n3, gs, ls)):
  +y = M.app(es, base)
  imp_from(Bool.not(rs), hasLR(ls, t) && (Nat.is_le(M.head_epoch(y), t) && LFN(y, t, get3(n3, h))),
    +a => +s = imp_e(Bool.not(rs), suf(y, el), hs, a)
      and_i(hasLR(ls, t), Nat.is_le(M.head_epoch(y), t) && LFN(y, t, get3(n3, h)), hl,
        and_i(Nat.is_le(M.head_epoch(y), t), LFN(y, t, get3(n3, h)),
          le_trans(M.head_epoch(y), M.head_epoch(el), t, suf_he(y, el, s, hsr), hle),
          lfn_suf(y, el, t, get3(n3, h), s, hn))))

def sa_peer(+self: M.Host, +to: M.Host, +t: Nat, +l: List<&2, M.Entry>, +p: Maybe<&2, M.Entry>, x: M.Peer, +k: Nat,
  +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +hl: S.T(hasLR(ls, t)),
  +hle: S.T(Nat.is_le(M.head_epoch(M.ext(p, l)), t)), +hsr: S.T(sorted(M.ext(p, l))),
  +hn: S.T(LFN(M.ext(p, l), t, get3(n3, self))))
  -> S.T(MF(M.AppReq{self, to, t, M.match_or(M.peer_match(x), M.len(l)),
       mk_pid(l, p, M.match_or(M.peer_match(x), M.len(l)), M.pend_at(p, M.len(l), M.match_or(M.peer_match(x), M.len(l)))),
       mk_es(l, p, M.match_or(M.peer_match(x), M.len(l)),
         mk_es1(l, M.match_or(M.peer_match(x), M.len(l)), k, M.is_none_nat(M.peer_match(x)) || M.peer_resync(x),
           M.pend_at(p, M.len(l), M.match_or(M.peer_match(x), M.len(l)))),
         mk_rs(M.peer_resync(x), M.match_or(M.peer_match(x), M.len(l)),
           mk_pid(l, p, M.match_or(M.peer_match(x), M.len(l)), M.pend_at(p, M.len(l), M.match_or(M.peer_match(x), M.len(l)))))),
       mk_rs(M.peer_resync(x), M.match_or(M.peer_match(x), M.len(l)),
         mk_pid(l, p, M.match_or(M.peer_match(x), M.len(l)), M.pend_at(p, M.len(l), M.match_or(M.peer_match(x), M.len(l))))),
       M.upto(M.ext(p, l), M.match_or(M.peer_match(x), M.len(l)))}, n3, gs, ls)):
  match x:
    case M.Peer{+ms, +rs}:
      +prev = M.match_or(ms, M.len(l))
      +ahead = M.pend_at(p, M.len(l), prev)
      +b1 = M.is_none_nat(ms) || rs
      +pid = mk_pid(l, p, prev, ahead)
      +rsb = mk_rs(rs, prev, pid)
      +es = mk_es(l, p, prev, mk_es1(l, prev, k, b1, ahead), rsb)
      +base = M.upto(M.ext(p, l), prev)
      mf_req(self, to, t, prev, pid, es, rsb, base, n3, gs, ls, M.ext(p, l),
        imp_from(Bool.not(rsb), suf(M.app(es, base), M.ext(p, l)), +nr => sa_a(l, p, prev, k, b1, rs, ahead, nr)),
        hl, hle, hsr, hn)

def h8_send_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, +to: M.Host, +k: Nat, go: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hl: S.T(S.imp(go, M.is_leader(M.role_of(nd)))))
  -> H8Out(self, M.send_go(self, nd, gh, to, k, go), x1, x2, rest):
  match nd go:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} True{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +gs = ggs(gh)
      +ls = gls(gh)
      +tb = gtb(gh)
      +el = M.ext(p, l)
      +n3 = place(self, nd0, x1, x2)
      +nf = f8_nf(self, nd0, gh, x1, x2, rest, w)
      +wl = nf_lead(self, nd0, x1, x2, gs, ls, nf, hl)
      +lw = hasLRw(ls, t, el) && PP(self, pa, pb, pc, t, el, x1, x2, gs)
      +whw = and_l(hasLRw(ls, t, el), PP(self, pa, pb, pc, t, el, x1, x2, gs), and_r(pend_ep(p, t), lw, wl))
      +htc = ni_lead_tc(self, nd0, tb, ls, fb_ni(self, nd0, tb, ls, x1, x2, rest, w7), hl)
      +hsr = tc_sorted(tb, el, htc, tf_sr(tb, ls, f8b_tf(n3, gs, ls, gcs(gh), tb, rest, w)))
      +hle = he_ext(p, l, t, nf_n1(self, nd0, x1, x2, gs, ls, nf), and_l(pend_ep(p, t), lw, wl))
      +hn = tr(M.Node, z => S.T(LFN(el, t, z)), nd0, get3(n3, self),
              sym(M.Node, get3(n3, self), nd0, get3_self(self, nd0, x1, x2)),
              imp_yes(M.is_leader(r) && Nat.is_eq(t, t), suf(el, el), suf_refl(el)))
      +m = M.mk_append(self, nd0, to, k)
      and_i(MF(m, n3, gs, ls) && True{}, F8B(n3, gs, ls, gcs(gh), tb, rest),
        and_i(MF(m, n3, gs, ls), True{},
          sa_peer(self, to, t, l, p, M.peer_of(M.Mem{r, ld, f, c, p, e, pa, pb, pc}, to), k, n3, gs, ls,
            hlw_hlr(ls, t, el, whw), hle, hsr, hn),
          Unit{}),
        w)
    case nd1 False{}:
      w

def h8_send(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +to: M.Host, +k: Nat, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest))
  -> H8Out(self, M.on_send(self, nd, gh, to, k), x1, x2, rest):
  h8_send_go(self, nd, gh, to, k, M.is_leader(M.role_of(nd)) && Bool.not(M.Host.eq(to, self)), x1, x2, rest, w, w7,
    imp_from(M.is_leader(M.role_of(nd)) && Bool.not(M.Host.eq(to, self)), M.is_leader(M.role_of(nd)),
      +y => and_l(M.is_leader(M.role_of(nd)), Bool.not(M.Host.eq(to, self)), y)))

# ClientWrite: the leader's new entry joins the table, and its log with the
# write on top grows by that entry
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

def lfs_tadd(ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>, +z: List<&2, M.Entry>,
  +w: S.T(LFS(ls, gs, tb))) -> S.T(LFS(ls, gs, M.tadd(tb, z))):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+c, +u, +lw} <> +r:
      +a = hl_ok(lw, u)
      +o = all_own(gs, c, u, lw)
      +x = and_l(a && (TC(tb, lw) && o), LFS(r, gs, tb), w)
      +x2 = and_r(a, TC(tb, lw) && o, x)
      and_i(a && (TC(M.tadd(tb, z), lw) && o), LFS(r, gs, M.tadd(tb, z)),
        and_i(a, TC(M.tadd(tb, z), lw) && o, and_l(a, TC(tb, lw) && o, x),
          and_i(TC(M.tadd(tb, z), lw), o, tc_add(tb, lw, z, and_l(TC(tb, lw), o, x2)), and_r(TC(tb, lw), o, x2))),
        lfs_tadd(r, gs, tb, z, and_r(a && (TC(tb, lw) && o), LFS(r, gs, tb), w)))

def f8_tadd(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, +z: List<&2, M.Entry>, +w: S.T(F8B(n3, gs, ls, cs, tb, net)),
  h: S.T(TF(M.tadd(tb, z), ls))) -> S.T(F8B(n3, gs, ls, cs, M.tadd(tb, z), net)):
  f8b_mk(n3, gs, ls, cs, M.tadd(tb, z), net, h, lfs_tadd(ls, gs, tb, z, f8b_lfs(n3, gs, ls, cs, tb, net, w)),
    gfs_add(gs, gs, tb, z, f8b_gfs(n3, gs, ls, cs, tb, net, w)), f8b_cfs(n3, gs, ls, cs, tb, net, w),
    f8b_nfs(n3, gs, ls, cs, tb, net, w), f8b_mfs(n3, gs, ls, cs, tb, net, w))

# progress below the log stays below it with a new entry on top
def pfq_ext(+q: M.Host, x: M.Peer, +t: Nat, +en: M.Entry, +l: List<&2, M.Entry>, +ndq: M.Node, +gs: List<&2, M.Grant>,
  +w: S.T(PFq(q, x, t, l, ndq, gs))) -> S.T(PFq(q, x, t, en <> l, ndq, gs)):
  match x:
    case M.Peer{None{}, rs}:
      Unit{}
    case M.Peer{Some{+v}, rs}:
      +hv = and_l(Nat.is_le(v, M.len(l)), HOLDSn(M.upto(l, v), q, t, ndq, gs), w)
      and_i(Nat.is_le(v, 1n+M.len(l)), HOLDSn(M.upto(en <> l, v), q, t, ndq, gs), le_up(v, M.len(l), hv),
        tr(List<&2, M.Entry>, z => S.T(HOLDSn(z, q, t, ndq, gs)), M.upto(l, v), M.upto(en <> l, v),
          sym(List<&2, M.Entry>, M.upto(en <> l, v), M.upto(l, v), upto_ext(Some{en}, l, v, hv)),
          and_r(Nat.is_le(v, M.len(l)), HOLDSn(M.upto(l, v), q, t, ndq, gs), w)))

def pp_ext(+h: M.Host, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer, +t: Nat, +en: M.Entry, +l: List<&2, M.Entry>,
  +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>, +w: S.T(PP(h, pa, pb, pc, t, l, y1, y2, gs)))
  -> S.T(PP(h, pa, pb, pc, t, en <> l, y1, y2, gs)):
  match h:
    case M.HA{}:
      and_i(PFq(M.HB{}, pb, t, en <> l, y1, gs), PFq(M.HC{}, pc, t, en <> l, y2, gs),
        pfq_ext(M.HB{}, pb, t, en, l, y1, gs, and_l(PFq(M.HB{}, pb, t, l, y1, gs), PFq(M.HC{}, pc, t, l, y2, gs), w)),
        pfq_ext(M.HC{}, pc, t, en, l, y2, gs, and_r(PFq(M.HB{}, pb, t, l, y1, gs), PFq(M.HC{}, pc, t, l, y2, gs), w)))
    case M.HB{}:
      and_i(PFq(M.HA{}, pa, t, en <> l, y1, gs), PFq(M.HC{}, pc, t, en <> l, y2, gs),
        pfq_ext(M.HA{}, pa, t, en, l, y1, gs, and_l(PFq(M.HA{}, pa, t, l, y1, gs), PFq(M.HC{}, pc, t, l, y2, gs), w)),
        pfq_ext(M.HC{}, pc, t, en, l, y2, gs, and_r(PFq(M.HA{}, pa, t, l, y1, gs), PFq(M.HC{}, pc, t, l, y2, gs), w)))
    case M.HC{}:
      and_i(PFq(M.HA{}, pa, t, en <> l, y1, gs), PFq(M.HB{}, pb, t, en <> l, y2, gs),
        pfq_ext(M.HA{}, pa, t, en, l, y1, gs, and_l(PFq(M.HA{}, pa, t, l, y1, gs), PFq(M.HB{}, pb, t, l, y2, gs), w)),
        pfq_ext(M.HB{}, pb, t, en, l, y2, gs, and_r(PFq(M.HA{}, pa, t, l, y1, gs), PFq(M.HB{}, pb, t, l, y2, gs), w)))

def h8_write_new(+self: M.Host, +t: Nat, +v: M.Vote, +l: List<&2, M.Entry>, +ld: Maybe<&2, M.Host>, +f: Bool,
  +c: Nat, +e: M.Elect, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer,
  +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>, +tb: List<&2, List<&2, M.Entry>>,
  +req: Nat, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}}, M.Ghost{gs, ls, cs, tb},
    x1, x2, rest),
  +w7: FN(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}}, M.Ghost{gs, ls, cs, tb},
    x1, x2, rest), +hnr: S.T(Bool.not(M.has_req(l, req))))
  -> H8Out(self, M.write_go(M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}},
       M.Ghost{gs, ls, cs, tb}, req, True{}), x1, x2, rest):
  +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}} : M.Node}
  +gh0 = {M.Ghost{gs, ls, cs, tb} : M.Ghost}
  +en = {M.Entry{t, M.tlen(tb), M.Write{req}} : M.Entry}
  +z = {en <> l : List<&2, M.Entry>}
  +nd2 = {M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, Some{en}, e, pa, pb, pc}} : M.Node}
  +gh2 = {M.Ghost{gs, ls, cs, M.tadd(tb, z)} : M.Ghost}
  +n3 = place(self, nd0, x1, x2)
  +wt = f8b_tf(n3, gs, ls, cs, tb, rest, w)
  +nf = f8_nf(self, nd0, gh0, x1, x2, rest, w)
  +hn1 = nf_n1(self, nd0, x1, x2, gs, ls, nf)
  +wl = nf_lead(self, nd0, x1, x2, gs, ls, nf, Unit{})
  +whw = and_l(hasLRw(ls, t, l), PP(self, pa, pb, pc, t, l, x1, x2, gs), wl)
  +wpp = and_r(hasLRw(ls, t, l), PP(self, pa, pb, pc, t, l, x1, x2, gs), wl)
  +hsz = suf_cons(l, en, l, suf_refl(l))
  +hwz = hlw_suf(ls, t, l, z, whw, hsz)
  +wni = fb_ni(self, nd0, tb, ls, x1, x2, rest, w7)
  +wtc = and_l(TC(tb, l), LI(self, t, l, None{}, tb, ls) && True{}, wni)
  +wli = and_l(LI(self, t, l, None{}, tb, ls), True{}, and_r(TC(tb, l), LI(self, t, l, None{}, tb, ls) && True{}, wni))
  +wch = and_l(CHt(tb, t, l), hasLRh(ls, self, t), and_r(TC(tb, l), CHt(tb, t, l) && hasLRh(ls, self, t), wli))
  +hsr = tf_sr(tb, ls, wt)
  +tz = M.tadd(tb, z)
  +htf = and_i(SR(tz), FWT(tz) && (RW(tz, ls) && HF(tz)),
    sr_add(tb, z, hsr, and_i(Nat.is_le(M.head_epoch(l), t), sorted(l), hn1, tc_sorted(tb, l, wtc, hsr))),
    and_i(FWT(tz), RW(tz, ls) && HF(tz), fw_add(tb, en, l, tf_fw(tb, ls, wt), wch),
      and_i(RW(tz, ls), HF(tz), rw_add(tb, ls, z, tf_rw(tb, ls, wt), hwz), hf_add(tb, z, tf_hf(tb, ls, wt), hnr))))
  +lz = hasLRw(ls, t, z) && PP(self, pa, pb, pc, t, z, x1, x2, gs)
  f8_node(self, nd0, nd2, gh2, x1, x2, rest, f8_tadd(n3, gs, ls, cs, tb, rest, z, w, htf), suf_refl(l),
    or_l(Nat.is_eq(t, t) && suf(l, z), noLRt(ls, t), and_i(Nat.is_eq(t, t), suf(l, z), eq_refl(t), hsz)),
    and_i(Nat.is_le(M.head_epoch(l), t), (Nat.is_eq(t, t) && lz) && True{}, hn1,
      and_i(Nat.is_eq(t, t) && lz, True{},
        and_i(Nat.is_eq(t, t), lz, eq_refl(t),
          and_i(hasLRw(ls, t, z), PP(self, pa, pb, pc, t, z, x1, x2, gs), hwz,
            pp_ext(self, pa, pb, pc, t, en, l, x1, x2, gs, wpp))),
        Unit{})))

def h8_write(+self: M.Host, nd: M.Node, gh: M.Ghost, +req: Nat, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest))
  -> H8Out(self, M.on_write(nd, gh, req), x1, x2, rest):
  match nd gh:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{M.Leader{}, +ld, +f, +c, None{}, +e, +pa, +pb, +pc}} M.Ghost{+gs, +ls, +cs, +tb}:
      bool_case(M.has_req(l, req),
        z => H8Out(self, M.write_go(M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, None{}, e, pa, pb, pc}},
               M.Ghost{gs, ls, cs, tb}, req, Bool.not(z)), x1, x2, rest),
        +y => w,
        +y => h8_write_new(self, t, v, l, ld, f, c, e, pa, pb, pc, gs, ls, cs, tb, req, x1, x2, rest, w, w7, y))
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, Some{x}, e, pa, pb, pc}} gh0:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}} gh0:
      w
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}} gh0:
      w

# Campaign: a follower becomes a candidate in a new term and votes for itself
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# the term stored, the vote not: a follower in a higher term
def h8_term_fol(+self: M.Host, nd: M.Node, +gh: M.Ghost, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), hf: S.T(M.is_follower(M.role_of(nd))))
  -> H8(self, M.set_term(nd, 1n+M.term_of(nd), True{}), gh, x1, x2, rest):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{M.Follower{}, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      f8_node(self, nd0, M.Node{M.Disk{1n+t, v, l}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}}, gh, x1, x2, rest, w,
        suf_refl(l), Unit{},
        and_i(Nat.is_le(M.head_epoch(l), 1n+t), True{},
          le_up(M.head_epoch(l), t, nf_n1(self, nd0, x1, x2, ggs(gh), gls(gh), f8_nf(self, nd0, gh, x1, x2, rest, w))),
          Unit{}))
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}}:
      Empty.absurd(H8(self, M.set_term(M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}}, 1n+t, True{}),
        gh, x1, x2, rest), hf)
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, p, e, pa, pb, pc}}:
      Empty.absurd(H8(self, M.set_term(M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, p, e, pa, pb, pc}}, 1n+t, True{}),
        gh, x1, x2, rest), hf)

def hoc_head(+c: M.Host, +u: Nat, +vl: List<&2, M.Entry>, +cl: List<&2, M.Entry>, +gs: List<&2, M.Grant>)
  -> S.T(has_ownc(M.Grant{c, u, c, vl, cl} <> gs, c, u, cl)):
  +c0 = M.Host.eq(c, c) && (Nat.is_eq(u, u) && M.Host.eq(c, c))
  or_l(c0 && leq(cl, cl), has_ownc(gs, c, u, cl),
    and_i(c0, leq(cl, cl),
      and_i(M.Host.eq(c, c), Nat.is_eq(u, u) && M.Host.eq(c, c), heq_refl(c),
        and_i(Nat.is_eq(u, u), M.Host.eq(c, c), eq_refl(u), heq_refl(c))),
      leq_refl(cl)))

# a vote by another laptop than h is not h's own vote
def aok_nv(+gv: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>, +h: M.Host, +t: Nat, +l: List<&2, M.Entry>,
  +hne: S.T(Bool.not(M.Host.eq(gv, h)))) -> S.T(AOK(gv, gu, gc, gcl, h, t, l)):
  imp_from(M.Host.eq(gv, h) && (Nat.is_eq(gu, t) && M.Host.eq(gc, h)), leq(gcl, l),
    +a => Empty.absurd(S.T(leq(gcl, l)),
      not_e(M.Host.eq(gv, h), hne, and_l(M.Host.eq(gv, h), Nat.is_eq(gu, t) && M.Host.eq(gc, h), a))))

# a vote by self: only self's own node can be its candidate
def nc3_vote(+self: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>, +nd: M.Node, +x1: M.Node, +x2: M.Node,
  +h: S.T(NC(self, gu, gc, gcl, self, nd))) -> S.T(NC3(self, gu, gc, gcl, place(self, nd, x1, x2))):
  match self:
    case M.HA{}:
      and_i(NC(M.HA{}, gu, gc, gcl, M.HA{}, nd), NC(M.HA{}, gu, gc, gcl, M.HB{}, x1) && NC(M.HA{}, gu, gc, gcl, M.HC{}, x2), h,
        and_i(NC(M.HA{}, gu, gc, gcl, M.HB{}, x1), NC(M.HA{}, gu, gc, gcl, M.HC{}, x2),
          imp_yes(M.is_candidate(M.role_of(x1)), AOK(M.HA{}, gu, gc, gcl, M.HB{}, M.term_of(x1), M.log_of(x1)),
            aok_nv(M.HA{}, gu, gc, gcl, M.HB{}, M.term_of(x1), M.log_of(x1), Unit{})),
          imp_yes(M.is_candidate(M.role_of(x2)), AOK(M.HA{}, gu, gc, gcl, M.HC{}, M.term_of(x2), M.log_of(x2)),
            aok_nv(M.HA{}, gu, gc, gcl, M.HC{}, M.term_of(x2), M.log_of(x2), Unit{}))))
    case M.HB{}:
      and_i(NC(M.HB{}, gu, gc, gcl, M.HA{}, x1), NC(M.HB{}, gu, gc, gcl, M.HB{}, nd) && NC(M.HB{}, gu, gc, gcl, M.HC{}, x2),
        imp_yes(M.is_candidate(M.role_of(x1)), AOK(M.HB{}, gu, gc, gcl, M.HA{}, M.term_of(x1), M.log_of(x1)),
          aok_nv(M.HB{}, gu, gc, gcl, M.HA{}, M.term_of(x1), M.log_of(x1), Unit{})),
        and_i(NC(M.HB{}, gu, gc, gcl, M.HB{}, nd), NC(M.HB{}, gu, gc, gcl, M.HC{}, x2), h,
          imp_yes(M.is_candidate(M.role_of(x2)), AOK(M.HB{}, gu, gc, gcl, M.HC{}, M.term_of(x2), M.log_of(x2)),
            aok_nv(M.HB{}, gu, gc, gcl, M.HC{}, M.term_of(x2), M.log_of(x2), Unit{}))))
    case M.HC{}:
      and_i(NC(M.HC{}, gu, gc, gcl, M.HA{}, x1), NC(M.HC{}, gu, gc, gcl, M.HB{}, x2) && NC(M.HC{}, gu, gc, gcl, M.HC{}, nd),
        imp_yes(M.is_candidate(M.role_of(x1)), AOK(M.HC{}, gu, gc, gcl, M.HA{}, M.term_of(x1), M.log_of(x1)),
          aok_nv(M.HC{}, gu, gc, gcl, M.HA{}, M.term_of(x1), M.log_of(x1), Unit{})),
        and_i(NC(M.HC{}, gu, gc, gcl, M.HB{}, x2), NC(M.HC{}, gu, gc, gcl, M.HC{}, nd),
          imp_yes(M.is_candidate(M.role_of(x2)), AOK(M.HC{}, gu, gc, gcl, M.HB{}, M.term_of(x2), M.log_of(x2)),
            aok_nv(M.HC{}, gu, gc, gcl, M.HB{}, M.term_of(x2), M.log_of(x2), Unit{})),
          h))

def h8_cv_yes(+self: M.Host, nd: M.Node, gh: M.Ghost, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hal: S.T(AL(gls(gh), ggs(gh))), +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))))
  -> H8Out(self, M.campaign_vote(self, M.set_term(nd, 1n+M.term_of(nd), True{}), gh, True{}), x1, x2, rest):
  match nd gh:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.Ghost{+gs, +ls, +cs, +tb}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +gh0 = {M.Ghost{gs, ls, cs, tb} : M.Ghost}
      +ndc = {M.Node{M.Disk{1n+t, M.Voted{1n+t, self}, l},
               M.Mem{M.Candidate{}, None{}, f, c, None{}, M.Voting{1n+t, []}, pa, pb, pc}} : M.Node}
      +n3c = place(self, ndc, x1, x2)
      +w1 = f8_node(self, nd0, ndc, gh0, x1, x2, rest, w, suf_refl(l), Unit{},
              and_i(Nat.is_le(M.head_epoch(l), 1n+t), all_own(gs, self, 1n+t, l),
                le_up(M.head_epoch(l), t, nf_n1(self, nd0, x1, x2, gs, ls, f8_nf(self, nd0, gh0, x1, x2, rest, w))),
                ao_of_gl(gs, self, t, 1n+t, l, hgl, lt_succ(t))))
      +hoc = hoc_head(self, 1n+t, l, l, gs)
      +g = {M.Grant{self, 1n+t, self, l, l} : M.Grant}
      +ho = has_ownc(g <> gs, self, 1n+t, l)
      and_i(MFS(M.vote_reqs(self, False{}, 1n+t, l), n3c, g <> gs, ls), F8B(n3c, g <> gs, ls, cs, tb, rest),
        and_i(ho, ho && True{}, hoc, and_i(ho, True{}, hoc, Unit{})),
        f8_addg(n3c, gs, ls, cs, tb, rest, self, 1n+t, self, l, l, w1, gok3_self(self, ndc, x1, x2),
          nc3_vote(self, 1n+t, self, l, ndc, x1, x2,
            imp_yes(M.Host.eq(self, self) && (Nat.is_eq(1n+t, 1n+t) && M.Host.eq(self, self)), leq(l, l), leq_refl(l))),
          laok_new(ls, gs, self, t, l, hal, hgl),
          and_i(ho, TC(tb, l), hoc, ni_tc(self, nd0, tb, ls, fb_ni(self, nd0, tb, ls, x1, x2, rest, w7)))))

def h8_campaign_vote(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_vote: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hal: S.T(AL(gls(gh), ggs(gh))), +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))), hf: S.T(M.is_follower(M.role_of(nd))))
  -> H8Out(self, M.campaign_vote(self, M.set_term(nd, 1n+M.term_of(nd), True{}), gh, ok_vote), x1, x2, rest):
  match ok_vote:
    case True{}:
      h8_cv_yes(self, nd, gh, x1, x2, rest, w, w7, hal, hgl)
    case False{}:
      h8_term_fol(self, nd, gh, x1, x2, rest, w, hf)

def h8_campaign_store(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hal: S.T(AL(gls(gh), ggs(gh))), +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))), hf: S.T(M.is_follower(M.role_of(nd))))
  -> H8Out(self, M.campaign_store(self, nd, gh, ok_term, ok_vote), x1, x2, rest):
  match ok_term:
    case True{}:
      h8_campaign_vote(self, nd, gh, ok_vote, x1, x2, rest, w, w7, hal, hgl, hf)
    case False{}:
      w

def h8_campaign_run(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool, go: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest), +hal: S.T(AL(gls(gh), ggs(gh))), +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))),
  hg: S.T(S.imp(go, M.is_follower(M.role_of(nd)))))
  -> H8Out(self, M.campaign_run(self, nd, gh, ok_term, ok_vote, go), x1, x2, rest):
  match go:
    case True{}:
      h8_campaign_store(self, nd, gh, ok_term, ok_vote, x1, x2, rest, w, w7, hal, hgl, hg)
    case False{}:
      w

def h8_campaign_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest), +hal: S.T(AL(gls(gh), ggs(gh))), +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))))
  -> H8Out(self, M.campaign_go(self, nd, gh, ok_term, ok_vote, e), x1, x2, rest):
  match nd e:
    case M.Node{M.Disk{+t0, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e0, +pa, +pb, +pc}} M.PreVoting{t, +g, +leads}:
      +nd0 = {M.Node{M.Disk{t0, v, l}, M.Mem{r, ld, f, c, p, e0, pa, pb, pc}} : M.Node}
      +mem = {M.Mem{r, ld, f, c, p, e0, pa, pb, pc} : M.Mem}
      +go = (M.is_follower(r) && Bool.not(M.alive(mem))) && (Bool.not(leads) && Nat.is_ge(1n+g, 2n))
      h8_campaign_run(self, M.set_elect(nd0, M.Idle{}), gh, ok_term, ok_vote, go, x1, x2, rest,
        h8_set_elect(self, nd0, gh, M.Idle{}, x1, x2, rest, w),
        f_set_elect(self, nd0, gh, M.Idle{}, x1, x2, rest, w7), hal, hgl,
        imp_from(go, M.is_follower(r),
          +y => and_l(M.is_follower(r), Bool.not(M.alive(mem)),
            and_l(M.is_follower(r) && Bool.not(M.alive(mem)), Bool.not(leads) && Nat.is_ge(1n+g, 2n), y))))
    case nd1 M.Idle{}:
      w
    case nd1 M.Voting{t, vs}:
      w

def h8_campaign(+self: M.Host, +nd: M.Node, +gh: M.Ghost, ok_term: Bool, ok_vote: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest), +hal: S.T(AL(gls(gh), ggs(gh))), +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))))
  -> H8Out(self, M.on_campaign(self, nd, gh, ok_term, ok_vote), x1, x2, rest):
  h8_campaign_go(self, nd, gh, ok_term, ok_vote, M.elect_of(nd), x1, x2, rest, w, w7, hal, hgl)

# EndVote: a win. Every earlier commit lies below the winner's log (the
# election argument, elect_find), so the new win keeps every commit.
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

def le_ne_lt(+a: Nat, +b: Nat, h: S.T(Nat.is_le(a, b)), n: S.T(Bool.not(Nat.is_eq(a, b)))) -> S.T(Nat.is_lt(a, b)):
  match a b:
    case 0n 0n:
      Empty.absurd(S.T(Nat.is_lt(0n, 0n)), n)
    case 0n 1n+bp:
      Unit{}
    case 1n+ap 0n:
      Empty.absurd(S.T(Nat.is_lt(1n+ap, 0n)), h)
    case 1n+ap 1n+bp:
      le_ne_lt(ap, bp, h, n)

# a record in a table with no record of term t is not of term t
def noep_get(tb: List<&2, List<&2, M.Entry>>, i: Nat, +t: Nat, +x: M.Entry, +r: List<&2, M.Entry>,
  +w: S.T(NOEP(tb, t)), h: S.T(leq(x <> r, tget(tb, i)))) -> S.T(Bool.not(Nat.is_eq(M.head_epoch(x <> r), t))):
  match tb i:
    case Nil{} j:
      Empty.absurd(S.T(Bool.not(Nat.is_eq(M.head_epoch(x <> r), t))), h)
    case +y <> +rr 0n:
      tr(List<&2, M.Entry>, k => S.T(Bool.not(Nat.is_eq(M.head_epoch(k), t))), y, x <> r,
        sym(List<&2, M.Entry>, x <> r, y, leq_sound(x <> r, y, h)),
        and_l(Bool.not(Nat.is_eq(M.head_epoch(y), t)), NOEP(rr, t), w))
    case +y <> +rr 1n+j:
      noep_get(rr, j, t, x, r, and_r(Bool.not(Nat.is_eq(M.head_epoch(y), t)), NOEP(rr, t), w), h)

# so a log of records with top term at most t has its top term below t
def hl_noep(+tb: List<&2, List<&2, M.Entry>>, l: List<&2, M.Entry>, +t: Nat, htc: S.T(TC(tb, l)),
  +hnp: S.T(NOEP(tb, t)), hle: S.T(Nat.is_le(M.head_epoch(l), t))) -> S.T(hl_ok(l, t)):
  match l:
    case Nil{}:
      Unit{}
    case M.Entry{+e, +i, +k} <> +r:
      +x = {M.Entry{e, i, k} : M.Entry}
      le_ne_lt(e, t, hle, noep_get(tb, i, t, x, r, hnp, and_l(leq(x <> r, tget(tb, i)), TC(tb, r), htc)))

def pp_new(+self: M.Host, +t: Nat, +el: List<&2, M.Entry>, +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>)
  -> S.T(PP(self, M.new_peer(), M.new_peer(), M.new_peer(), t, el, y1, y2, gs)):
  match self:
    case M.HA{}:
      Unit{}
    case M.HB{}:
      Unit{}
    case M.HC{}:
      Unit{}

# a commit stays good under a new win of term t with log l: if the commit's
# term is below t, one of its two laptops voted for the winner, so the
# winner's log holds the commit
def cf_win(+c: M.Commit, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +tb: List<&2, List<&2, M.Entry>>,
  +self: M.Host, +t: Nat, +l: List<&2, M.Entry>, +w: S.T(CF(c, n3, gs, ls)), +hg: S.T(HG(gs, self, t)),
  +hao: S.T(all_own(gs, self, t, l)), +hgf: S.T(GFS(gs, gs, tb)), +hut: S.T(S.all_up_to_date(gs)),
  +hsr: S.T(SR(tb)), +hfw: S.T(FWT(tb)), +hrw: S.T(RW(tb, ls)), +htc: S.T(TC(tb, l)))
  -> S.T(CF(c, n3, gs, M.LeaderRec{self, t, l} <> ls)):
  match c:
    case M.Commit{+tc, k, +p, +q1, +q2}:
      +lr = {M.LeaderRec{self, t, l} : M.LeaderRec}
      +h1 = HOLDSn(p, q1, tc, get3(n3, q1), gs)
      +h2 = HOLDSn(p, q2, tc, get3(n3, q2), gs)
      +pe = nonempty(p) && Nat.is_eq(M.head_epoch(p), tc)
      +hq = and_l(Bool.not(M.Host.eq(q1, q2)), h1 && (h2 && (pe && HA(p, tc, ls))), w)
      +r1 = and_r(Bool.not(M.Host.eq(q1, q2)), h1 && (h2 && (pe && HA(p, tc, ls))), w)
      +hh1 = and_l(h1, h2 && (pe && HA(p, tc, ls)), r1)
      +r2 = and_r(h1, h2 && (pe && HA(p, tc, ls)), r1)
      +hh2 = and_l(h2, pe && HA(p, tc, ls), r2)
      +r3 = and_r(h2, pe && HA(p, tc, ls), r2)
      +hpe = and_l(pe, HA(p, tc, ls), r3)
      +hha = and_r(pe, HA(p, tc, ls), r3)
      +hne = and_l(nonempty(p), Nat.is_eq(M.head_epoch(p), tc), hpe)
      +hep = and_r(nonempty(p), Nat.is_eq(M.head_epoch(p), tc), hpe)
      +n = M.head_epoch(l)
      +hab = ha_hab(p, tc, n, ls, hha)
      +hwn = le_refl(n)
      and_i(Bool.not(M.Host.eq(q1, q2)), h1 && (h2 && (pe && HA(p, tc, lr <> ls))), hq,
        and_i(h1, h2 && (pe && HA(p, tc, lr <> ls)), hh1,
          and_i(h2, pe && HA(p, tc, lr <> ls), hh2,
            and_i(pe, HA(p, tc, lr <> ls), hpe,
              and_i(S.imp(Nat.is_lt(tc, t), suf(p, l)), HA(p, tc, ls),
                imp_from(Nat.is_lt(tc, t), suf(p, l),
                  +lt => or_e(has_grant(gs, q1, t, self), has_grant(gs, q2, t, self), voter2(gs, self, t, q1, q2, hg, hq),
                    S.T(suf(p, l)),
                    +y => elect_find(gs, gs, tb, ls, q1, t, self, p, tc, n, l, y,
                      and_r(suf(p, M.log_of(get3(n3, q1))), GC(gs, q1, tc, p), hh1), hgf, hut, hao, lt, hsr, hfw, hrw,
                      hne, hep, htc, hab, hwn),
                    +y => elect_find(gs, gs, tb, ls, q2, t, self, p, tc, n, l, y,
                      and_r(suf(p, M.log_of(get3(n3, q2))), GC(gs, q2, tc, p), hh2), hgf, hut, hao, lt, hsr, hfw, hrw,
                      hne, hep, htc, hab, hwn))),
                hha)))))

def cfs_win(cs: List<&2, M.Commit>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +tb: List<&2, List<&2, M.Entry>>, +self: M.Host, +t: Nat, +l: List<&2, M.Entry>, +w: S.T(CFS(cs, n3, gs, ls)),
  +hg: S.T(HG(gs, self, t)), +hao: S.T(all_own(gs, self, t, l)), +hgf: S.T(GFS(gs, gs, tb)),
  +hut: S.T(S.all_up_to_date(gs)), +hsr: S.T(SR(tb)), +hfw: S.T(FWT(tb)), +hrw: S.T(RW(tb, ls)), +htc: S.T(TC(tb, l)))
  -> S.T(CFS(cs, n3, gs, M.LeaderRec{self, t, l} <> ls)):
  match cs:
    case Nil{}:
      Unit{}
    case +c <> +r:
      +lr = {M.LeaderRec{self, t, l} : M.LeaderRec}
      and_i(CF(c, n3, gs, lr <> ls), CFS(r, n3, gs, lr <> ls),
        cf_win(c, n3, gs, ls, tb, self, t, l, and_l(CF(c, n3, gs, ls), CFS(r, n3, gs, ls), w), hg, hao, hgf, hut, hsr,
          hfw, hrw, htc),
        cfs_win(r, n3, gs, ls, tb, self, t, l, and_r(CF(c, n3, gs, ls), CFS(r, n3, gs, ls), w), hg, hao, hgf, hut, hsr,
          hfw, hrw, htc))

# a new win leaves each laptop's facts and each message's facts true
def nf_lr(+h: M.Host, nd: M.Node, +y1: M.Node, +y2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +lr: M.LeaderRec, +w: S.T(NF(h, nd, y1, y2, gs, ls))) -> S.T(NF(h, nd, y1, y2, gs, lr <> ls)):
  match nd:
    case M.Node{M.Disk{+t, v, +l}, M.Mem{+r, ld, f, c, +p, e, +pa, +pb, +pc}}:
      +el = M.ext(p, l)
      +pp = PP(h, pa, pb, pc, t, el, y1, y2, gs)
      +la = pend_ep(p, t) && (hasLRw(ls, t, el) && pp)
      +lb = pend_ep(p, t) && (hasLRw(lr <> ls, t, el) && pp)
      +ca = S.imp(M.is_candidate(r), all_own(gs, h, t, l))
      +wr = and_r(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && ca, w)
      and_i(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), lb) && ca,
        and_l(Nat.is_le(M.head_epoch(l), t), S.imp(M.is_leader(r), la) && ca, w),
        and_i(S.imp(M.is_leader(r), lb), ca,
          imp_from(M.is_leader(r), lb,
            +y => +x = imp_e(M.is_leader(r), la, and_l(S.imp(M.is_leader(r), la), ca, wr), y)
              +x2 = and_r(pend_ep(p, t), hasLRw(ls, t, el) && pp, x)
              and_i(pend_ep(p, t), hasLRw(lr <> ls, t, el) && pp, and_l(pend_ep(p, t), hasLRw(ls, t, el) && pp, x),
                and_i(hasLRw(lr <> ls, t, el), pp, hlw_lead(lr, ls, t, el, and_l(hasLRw(ls, t, el), pp, x2)),
                  and_r(hasLRw(ls, t, el), pp, x2)))),
          and_r(S.imp(M.is_leader(r), la), ca, wr)))

def rq_lr(+f: M.Host, +h: M.Host, +asked: Nat, +ok: Bool, +hseq: Nat, +hid: Maybe<&2, Nat>, +n3: N3,
  +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +lr: M.LeaderRec, +w: S.T(RQ(f, h, asked, ok, hseq, hid, n3, gs, ls)))
  -> S.T(RQ(f, h, asked, ok, hseq, hid, n3, gs, lr <> ls)):
  +z = M.upto(M.log_of(get3(n3, f)), hseq)
  +hl = Nat.is_le(hseq, M.len(M.log_of(get3(n3, f))))
  +i = M.opt_eq(M.head_id(z), hid)
  +g = GC(gs, f, asked, z)
  +o = LFN(z, asked, get3(n3, h))
  +x = and_r(hl, RZ(z, f, h, asked, ok, hid, n3, gs, ls), w)
  +x2 = and_r(i, g && S.imp(ok, hasLR(ls, asked) && o), x)
  +x3 = and_r(g, S.imp(ok, hasLR(ls, asked) && o), x2)
  and_i(hl, RZ(z, f, h, asked, ok, hid, n3, gs, lr <> ls), and_l(hl, RZ(z, f, h, asked, ok, hid, n3, gs, ls), w),
    and_i(i, g && S.imp(ok, hasLR(lr <> ls, asked) && o), and_l(i, g && S.imp(ok, hasLR(ls, asked) && o), x),
      and_i(g, S.imp(ok, hasLR(lr <> ls, asked) && o), and_l(g, S.imp(ok, hasLR(ls, asked) && o), x2),
        imp_from(ok, hasLR(lr <> ls, asked) && o,
          +a => +y = imp_e(ok, hasLR(ls, asked) && o, x3, a)
            and_i(hasLR(lr <> ls, asked), o, hlr_lead(lr, ls, asked, and_l(hasLR(ls, asked), o, y)),
              and_r(hasLR(ls, asked), o, y))))))

def mf_lr(m: M.Msg, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +lr: M.LeaderRec,
  +w: S.T(MF(m, n3, gs, ls))) -> S.T(MF(m, n3, gs, lr <> ls)):
  match m:
    case M.VoteReq{+c, to, +pre, +T, +clog}:
      w
    case M.VoteRep{from, to, pre, asked, t, granted, ldr}:
      w
    case M.AppReq{+h, to, +t, prev, pid, +es, +resync, +base}:
      +y = M.app(es, base)
      +b = Nat.is_le(M.head_epoch(y), t) && LFN(y, t, get3(n3, h))
      imp_from(Bool.not(resync), hasLR(lr <> ls, t) && b,
        +a => +x = imp_e(Bool.not(resync), hasLR(ls, t) && b, w, a)
          and_i(hasLR(lr <> ls, t), b, hlr_lead(lr, ls, t, and_l(hasLR(ls, t), b, x)), and_r(hasLR(ls, t), b, x)))
    case M.AppRep{+f, +h, +asked, rt, +ok, +r, +hseq, +hid}:
      imp_from(ok || M.is_behind(r), RQ(f, h, asked, ok, hseq, hid, n3, gs, lr <> ls),
        +a => rq_lr(f, h, asked, ok, hseq, hid, n3, gs, ls, lr,
          imp_e(ok || M.is_behind(r), RQ(f, h, asked, ok, hseq, hid, n3, gs, ls), w, a)))

def mfs_lr(ms: List<&2, M.Msg>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +lr: M.LeaderRec,
  +w: S.T(MFS(ms, n3, gs, ls))) -> S.T(MFS(ms, n3, gs, lr <> ls)):
  match ms:
    case Nil{}:
      Unit{}
    case +m <> +r:
      and_i(MF(m, n3, gs, lr <> ls), MFS(r, n3, gs, lr <> ls),
        mf_lr(m, n3, gs, ls, lr, and_l(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w)),
        mfs_lr(r, n3, gs, ls, lr, and_r(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w)))

# a change to self's node whose log grew, together with a new win: the change
# is checked against the history before the win (GRL), the rest after it
def f8_win(+self: M.Host, +nd: M.Node, +nd2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +lr: M.LeaderRec, +cs: List<&2, M.Commit>, +tb: List<&2, List<&2, M.Entry>>, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: S.T(F8B(place(self, nd, x1, x2), gs, ls, cs, tb, rest)),
  +hs: S.T(suf(M.log_of(nd), M.log_of(nd2))), +hg: S.T(GRL(nd, nd2, ls)),
  +hn: S.T(NF(self, nd2, x1, x2, gs, lr <> ls)), +htf: S.T(TF(tb, lr <> ls)), +hlf: S.T(LF(lr, gs, tb)),
  hcw: S.T(CFS(cs, place(self, nd2, x1, x2), gs, ls)) -> S.T(CFS(cs, place(self, nd2, x1, x2), gs, lr <> ls)))
  -> S.T(F8B(place(self, nd2, x1, x2), gs, lr <> ls, cs, tb, rest)):
  match self:
    case M.HA{}:
      +g1 = g1_mk(nd, nd2, ls, hs, hg)
      +r1 = g1_refl(x1, ls)
      +r2 = g1_refl(x2, ls)
      +s1 = suf_refl(M.log_of(x1))
      +s2 = suf_refl(M.log_of(x2))
      +n3 = {N3{nd, x1, x2} : N3}
      +n3b = {N3{nd2, x1, x2} : N3}
      +g3 = and_i(G1(nd, nd2, ls), G1(x1, x1, ls) && G1(x2, x2, ls), g1, and_i(G1(x1, x1, ls), G1(x2, x2, ls), r1, r2))
      +nf = f8b_nfs(n3, gs, ls, cs, tb, rest, w)
      +nr = and_r(NF(M.HA{}, nd, x1, x2, gs, ls), NF(M.HB{}, x1, nd, x2, gs, ls) && NF(M.HC{}, x2, nd, x1, gs, ls), nf)
      +ll = {lr <> ls : List<&2, M.LeaderRec>}
      f8b_mk(n3b, gs, ll, cs, tb, rest, htf,
        and_i(LF(lr, gs, tb), LFS(ls, gs, tb), hlf, f8b_lfs(n3, gs, ls, cs, tb, rest, w)),
        f8b_gfs(n3, gs, ls, cs, tb, rest, w),
        hcw(cfs_grow(cs, n3, n3b, gs, ls, g3, f8b_cfs(n3, gs, ls, cs, tb, rest, w))),
        and_i(NF(M.HA{}, nd2, x1, x2, gs, ll), NF(M.HB{}, x1, nd2, x2, gs, ll) && NF(M.HC{}, x2, nd2, x1, gs, ll), hn,
          and_i(NF(M.HB{}, x1, nd2, x2, gs, ll), NF(M.HC{}, x2, nd2, x1, gs, ll),
            nf_lr(M.HB{}, x1, nd2, x2, gs, ls, lr, nf_grow(M.HB{}, x1, nd, x2, nd2, x2, gs, ls, hs, s2,
              and_l(NF(M.HB{}, x1, nd, x2, gs, ls), NF(M.HC{}, x2, nd, x1, gs, ls), nr))),
            nf_lr(M.HC{}, x2, nd2, x1, gs, ls, lr, nf_grow(M.HC{}, x2, nd, x1, nd2, x1, gs, ls, hs, s1,
              and_r(NF(M.HB{}, x1, nd, x2, gs, ls), NF(M.HC{}, x2, nd, x1, gs, ls), nr))))),
        mfs_lr(rest, n3b, gs, ls, lr, mfs_grow(rest, n3, n3b, gs, ls, g3, f8b_mfs(n3, gs, ls, cs, tb, rest, w))))
    case M.HB{}:
      +g1 = g1_mk(nd, nd2, ls, hs, hg)
      +r1 = g1_refl(x1, ls)
      +r2 = g1_refl(x2, ls)
      +s1 = suf_refl(M.log_of(x1))
      +s2 = suf_refl(M.log_of(x2))
      +n3 = {N3{x1, nd, x2} : N3}
      +n3b = {N3{x1, nd2, x2} : N3}
      +g3 = and_i(G1(x1, x1, ls), G1(nd, nd2, ls) && G1(x2, x2, ls), r1, and_i(G1(nd, nd2, ls), G1(x2, x2, ls), g1, r2))
      +nf = f8b_nfs(n3, gs, ls, cs, tb, rest, w)
      +nr = and_r(NF(M.HA{}, x1, nd, x2, gs, ls), NF(M.HB{}, nd, x1, x2, gs, ls) && NF(M.HC{}, x2, x1, nd, gs, ls), nf)
      +ll = {lr <> ls : List<&2, M.LeaderRec>}
      f8b_mk(n3b, gs, ll, cs, tb, rest, htf,
        and_i(LF(lr, gs, tb), LFS(ls, gs, tb), hlf, f8b_lfs(n3, gs, ls, cs, tb, rest, w)),
        f8b_gfs(n3, gs, ls, cs, tb, rest, w),
        hcw(cfs_grow(cs, n3, n3b, gs, ls, g3, f8b_cfs(n3, gs, ls, cs, tb, rest, w))),
        and_i(NF(M.HA{}, x1, nd2, x2, gs, ll), NF(M.HB{}, nd2, x1, x2, gs, ll) && NF(M.HC{}, x2, x1, nd2, gs, ll),
          nf_lr(M.HA{}, x1, nd2, x2, gs, ls, lr, nf_grow(M.HA{}, x1, nd, x2, nd2, x2, gs, ls, hs, s2,
            and_l(NF(M.HA{}, x1, nd, x2, gs, ls), NF(M.HB{}, nd, x1, x2, gs, ls) && NF(M.HC{}, x2, x1, nd, gs, ls), nf))),
          and_i(NF(M.HB{}, nd2, x1, x2, gs, ll), NF(M.HC{}, x2, x1, nd2, gs, ll), hn,
            nf_lr(M.HC{}, x2, x1, nd2, gs, ls, lr, nf_grow(M.HC{}, x2, x1, nd, x1, nd2, gs, ls, s1, hs,
              and_r(NF(M.HB{}, nd, x1, x2, gs, ls), NF(M.HC{}, x2, x1, nd, gs, ls), nr))))),
        mfs_lr(rest, n3b, gs, ls, lr, mfs_grow(rest, n3, n3b, gs, ls, g3, f8b_mfs(n3, gs, ls, cs, tb, rest, w))))
    case M.HC{}:
      +g1 = g1_mk(nd, nd2, ls, hs, hg)
      +r1 = g1_refl(x1, ls)
      +r2 = g1_refl(x2, ls)
      +s1 = suf_refl(M.log_of(x1))
      +s2 = suf_refl(M.log_of(x2))
      +n3 = {N3{x1, x2, nd} : N3}
      +n3b = {N3{x1, x2, nd2} : N3}
      +g3 = and_i(G1(x1, x1, ls), G1(x2, x2, ls) && G1(nd, nd2, ls), r1, and_i(G1(x2, x2, ls), G1(nd, nd2, ls), r2, g1))
      +nf = f8b_nfs(n3, gs, ls, cs, tb, rest, w)
      +nr = and_r(NF(M.HA{}, x1, x2, nd, gs, ls), NF(M.HB{}, x2, x1, nd, gs, ls) && NF(M.HC{}, nd, x1, x2, gs, ls), nf)
      +ll = {lr <> ls : List<&2, M.LeaderRec>}
      f8b_mk(n3b, gs, ll, cs, tb, rest, htf,
        and_i(LF(lr, gs, tb), LFS(ls, gs, tb), hlf, f8b_lfs(n3, gs, ls, cs, tb, rest, w)),
        f8b_gfs(n3, gs, ls, cs, tb, rest, w),
        hcw(cfs_grow(cs, n3, n3b, gs, ls, g3, f8b_cfs(n3, gs, ls, cs, tb, rest, w))),
        and_i(NF(M.HA{}, x1, x2, nd2, gs, ll), NF(M.HB{}, x2, x1, nd2, gs, ll) && NF(M.HC{}, nd2, x1, x2, gs, ll),
          nf_lr(M.HA{}, x1, x2, nd2, gs, ls, lr, nf_grow(M.HA{}, x1, x2, nd, x2, nd2, gs, ls, s2, hs,
            and_l(NF(M.HA{}, x1, x2, nd, gs, ls), NF(M.HB{}, x2, x1, nd, gs, ls) && NF(M.HC{}, nd, x1, x2, gs, ls), nf))),
          and_i(NF(M.HB{}, x2, x1, nd2, gs, ll), NF(M.HC{}, nd2, x1, x2, gs, ll),
            nf_lr(M.HB{}, x2, x1, nd2, gs, ls, lr, nf_grow(M.HB{}, x2, x1, nd, x1, nd2, gs, ls, s1, hs,
              and_l(NF(M.HB{}, x2, x1, nd, gs, ls), NF(M.HC{}, nd, x1, x2, gs, ls), nr))),
            hn)),
        mfs_lr(rest, n3b, gs, ls, lr, mfs_grow(rest, n3, n3b, gs, ls, g3, f8b_mfs(n3, gs, ls, cs, tb, rest, w))))

# to_leader: a candidate that won term t (no win of t before, and a vote from
# a majority) leads, with or without its first entry stored
def h8_win(+self: M.Host, +t: Nat, +v: M.Vote, +l: List<&2, M.Entry>, +r: M.Role, +ld: Maybe<&2, M.Host>, +f: Bool,
  +c: Nat, +p: Maybe<&2, M.Entry>, +e: M.Elect, +pa: M.Peer, +pb: M.Peer, +pc: M.Peer,
  +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>, +tb: List<&2, List<&2, M.Entry>>,
  +ok: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, M.Ghost{gs, ls, cs, tb}, x1, x2, rest),
  +w7: FN(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, M.Ghost{gs, ls, cs, tb}, x1, x2, rest),
  +hnl: S.T(noLRt(ls, t)), +hhg: S.T(HG(gs, self, t)), +hcd: S.T(M.is_candidate(r)), +hut: S.T(S.all_up_to_date(gs)))
  -> H8Out(self, M.to_leader(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, M.Ghost{gs, ls, cs, tb}, ok),
       x1, x2, rest):
  +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
  +gh0 = {M.Ghost{gs, ls, cs, tb} : M.Ghost}
  +n3 = place(self, nd0, x1, x2)
  +nf = f8_nf(self, nd0, gh0, x1, x2, rest, w)
  +hn1 = nf_n1(self, nd0, x1, x2, gs, ls, nf)
  +hao = imp_e(M.is_candidate(r), all_own(gs, self, t, l), nf_cand(self, nd0, x1, x2, gs, ls, nf), hcd)
  +wt = f8b_tf(n3, gs, ls, cs, tb, rest, w)
  +hsr = tf_sr(tb, ls, wt)
  +hfw = tf_fw(tb, ls, wt)
  +hrw = tf_rw(tb, ls, wt)
  +hgf = f8b_gfs(n3, gs, ls, cs, tb, rest, w)
  +noep = ex1_noep(tb, ls, t, and_r(TU(tb), EX1(tb, ls), fb_tb(self, nd0, tb, ls, x1, x2, rest, w7)), hnl)
  +htc = ni_tc(self, nd0, tb, ls, fb_ni(self, nd0, tb, ls, x1, x2, rest, w7))
  +lr = {M.LeaderRec{self, t, l} : M.LeaderRec}
  +hlf = and_i(hl_ok(l, t), TC(tb, l) && all_own(gs, self, t, l), hl_noep(tb, l, t, htc, noep, hn1),
           and_i(TC(tb, l), all_own(gs, self, t, l), htc, hao))
  +hrw2 = rw_lead(tb, lr, ls, hrw)
  +hhf = tf_hf(tb, ls, wt)
  +htf = and_i(SR(tb), FWT(tb) && (RW(tb, lr <> ls) && HF(tb)), hsr,
           and_i(FWT(tb), RW(tb, lr <> ls) && HF(tb), hfw, and_i(RW(tb, lr <> ls), HF(tb), hrw2, hhf)))
  +np = M.new_peer()
  +mem = {M.Mem{M.Leader{}, Some{self}, True{}, 0n, None{}, e, np, np, np} : M.Mem}
  bool_case(ok, z => H8Out(self, M.to_leader(self, nd0, gh0, z), x1, x2, rest),
    +y => +en = {M.Entry{t, M.tlen(tb), M.NewLeader{}} : M.Entry}
      +z = {en <> l : List<&2, M.Entry>}
      +ndl = {M.Node{M.Disk{t, v, z}, mem} : M.Node}
      +n3l = place(self, ndl, x1, x2)
      +hsz = suf_cons(l, en, l, suf_refl(l))
      +hwz = or_l(Nat.is_eq(t, t) && suf(l, z), hasLRw(ls, t, z), and_i(Nat.is_eq(t, t), suf(l, z), eq_refl(t), hsz))
      +lz = hasLRw(lr <> ls, t, z) && PP(self, np, np, np, t, z, x1, x2, gs)
      +ww = f8_win(self, nd0, ndl, gs, ls, lr, cs, tb, x1, x2, rest, w, hsz,
              or_r((M.is_leader(r) && Nat.is_eq(t, t)) && suf(M.ext(p, l), z), noLRt(ls, t), hnl),
              and_i(Nat.is_le(t, t), lz && True{}, le_refl(t),
                and_i(lz, True{}, and_i(hasLRw(lr <> ls, t, z), PP(self, np, np, np, t, z, x1, x2, gs), hwz,
                  pp_new(self, t, z, x1, x2, gs)), Unit{})),
              htf, hlf, +q => cfs_win(cs, n3l, gs, ls, tb, self, t, l, q, hhg, hao, hgf, hut, hsr, hfw, hrw, htc))
      f8_tadd(n3l, gs, lr <> ls, cs, tb, rest, z, ww,
        and_i(SR(M.tadd(tb, z)), FWT(M.tadd(tb, z)) && (RW(M.tadd(tb, z), lr <> ls) && HF(M.tadd(tb, z))),
          sr_add(tb, z, hsr, and_i(Nat.is_le(M.head_epoch(l), t), sorted(l), hn1, tc_sorted(tb, l, htc, hsr))),
          and_i(FWT(M.tadd(tb, z)), RW(M.tadd(tb, z), lr <> ls) && HF(M.tadd(tb, z)),
            fw_add(tb, en, l, hfw, cht_none(tb, t, l, noep)),
            and_i(RW(M.tadd(tb, z), lr <> ls), HF(M.tadd(tb, z)), rw_add(tb, lr <> ls, z, hrw2, hwz),
              hf_add(tb, z, hhf, Unit{}))))),
    +y => +ndl = {M.Node{M.Disk{t, v, l}, mem} : M.Node}
      +n3l = place(self, ndl, x1, x2)
      +hwl = or_l(Nat.is_eq(t, t) && suf(l, l), hasLRw(ls, t, l), and_i(Nat.is_eq(t, t), suf(l, l), eq_refl(t), suf_refl(l)))
      +lz = hasLRw(lr <> ls, t, l) && PP(self, np, np, np, t, l, x1, x2, gs)
      f8_win(self, nd0, ndl, gs, ls, lr, cs, tb, x1, x2, rest, w, suf_refl(l),
        or_r((M.is_leader(r) && Nat.is_eq(t, t)) && suf(M.ext(p, l), l), noLRt(ls, t), hnl),
        and_i(Nat.is_le(M.head_epoch(l), t), lz && True{}, hn1,
          and_i(lz, True{}, and_i(hasLRw(lr <> ls, t, l), PP(self, np, np, np, t, l, x1, x2, gs), hwl,
            pp_new(self, t, l, x1, x2, gs)), Unit{})),
        htf, hlf, +q => cfs_win(cs, n3l, gs, ls, tb, self, t, l, q, hhg, hao, hgf, hut, hsr, hfw, hrw, htc)))

def h8_endvote_won(+self: M.Host, nd: M.Node, gh: M.Ghost, +ok: Bool, won: Bool, cand: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest),
  +hw: S.T(S.imp(won, noLRt(gls(gh), M.term_of(nd)) && (HG(ggs(gh), self, M.term_of(nd)) && M.is_candidate(M.role_of(nd))))),
  +hut: S.T(S.all_up_to_date(ggs(gh))))
  -> H8Out(self, M.endvote_won(self, nd, gh, ok, won, cand), x1, x2, rest):
  match nd gh won cand:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.Ghost{+gs, +ls, +cs, +tb} True{} c0:
      +hb = and_r(noLRt(ls, t), HG(gs, self, t) && M.is_candidate(r), hw)
      h8_win(self, t, v, l, r, ld, f, c, p, e, pa, pb, pc, gs, ls, cs, tb, ok, x1, x2, rest, w, w7,
        and_l(noLRt(ls, t), HG(gs, self, t) && M.is_candidate(r), hw),
        and_l(HG(gs, self, t), M.is_candidate(r), hb), and_r(HG(gs, self, t), M.is_candidate(r), hb), hut)
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} +gh0 False{} True{}:
      h8_fol(self, M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh0, None{}, x1, x2, rest, w)
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} gh0 False{} False{}:
      w

def h8_endvote_go(+self: M.Host, nd: M.Node, +gh: M.Ghost, +ok: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest), +hb: S.T(BN(self, e, ggs(gh))), +hal: S.T(AL(gls(gh), ggs(gh))),
  +hpw: S.T(PW(ggs(gh))), +hut: S.T(S.all_up_to_date(ggs(gh))))
  -> H8Out(self, M.endvote_go(self, nd, gh, ok, e), x1, x2, rest):
  match nd e:
    case M.Node{M.Disk{+t0, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e0, +pa, +pb, +pc}} M.Voting{+t, +vs}:
      +nd0 = {M.Node{M.Disk{t0, v, l}, M.Mem{r, ld, f, c, p, e0, pa, pb, pc}} : M.Node}
      +tb = gtb(gh)
      +ls = gls(gh)
      +gs = ggs(gh)
      +hcand = and_r(S.imp(M.is_leader(r), LI(self, t0, l, p, tb, ls)), S.imp(M.is_candidate(r), noLR(ls, self, t0)),
                 and_r(TC(tb, l), S.imp(M.is_leader(r), LI(self, t0, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, self, t0)),
                   fb_ni(self, nd0, tb, ls, x1, x2, rest, w7)))
      +won = (M.is_candidate(r) && Nat.is_eq(t0, t)) && Nat.is_ge(1n+M.hlen(vs), 2n)
      h8_endvote_won(self, M.set_elect(nd0, M.Idle{}), gh, ok, won, M.is_candidate(r) && Nat.is_eq(t0, t), x1, x2, rest,
        h8_set_elect(self, nd0, gh, M.Idle{}, x1, x2, rest, w),
        f_set_elect(self, nd0, gh, M.Idle{}, x1, x2, rest, w7),
        imp_from(won, noLRt(ls, t0) && (HG(gs, self, t0) && M.is_candidate(r)),
          +y => +hg = imp_e(won, HG(gs, self, t0), won_at(self, r, t0, t, vs, gs, hb), y)
            +hc = and_l(M.is_candidate(r), Nat.is_eq(t0, t),
                    and_l(M.is_candidate(r) && Nat.is_eq(t0, t), Nat.is_ge(1n+M.hlen(vs), 2n), y))
            and_i(noLRt(ls, t0), HG(gs, self, t0) && M.is_candidate(r),
              nolrt_of(ls, gs, self, t0, hal, hg, hpw, imp_e(M.is_candidate(r), noLR(ls, self, t0), hcand, hc)),
              and_i(HG(gs, self, t0), M.is_candidate(r), hg, hc))),
        hut)
    case nd1 M.Idle{}:
      w
    case nd1 M.PreVoting{t, g, leads}:
      w

# Votes (handle_vote): a stored vote joins the history. The candidate's own
# vote in that term named the same log (the request's fact), so the new vote
# agrees with every own-vote fact.
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

def aok_own(+gs: List<&2, M.Grant>, +gv: M.Host, +gu: Nat, +gc: M.Host, +gcl: List<&2, M.Entry>, +h: M.Host, +t: Nat,
  +l: List<&2, M.Entry>, +hoc: S.T(has_ownc(gs, gc, gu, gcl)), +hao: S.T(all_own(gs, h, t, l)))
  -> S.T(AOK(gv, gu, gc, gcl, h, t, l)):
  imp_from(M.Host.eq(gv, h) && (Nat.is_eq(gu, t) && M.Host.eq(gc, h)), leq(gcl, l),
    +a => +a2 = and_r(M.Host.eq(gv, h), Nat.is_eq(gu, t) && M.Host.eq(gc, h), a)
      +eu = eq_sound(gu, t, and_l(Nat.is_eq(gu, t), M.Host.eq(gc, h), a2))
      +ec = heq_sound(gc, h, and_r(Nat.is_eq(gu, t), M.Host.eq(gc, h), a2))
      +h2 = tr(Nat, k => S.T(has_ownc(gs, h, k, gcl)), gu, t, eu, tr(M.Host, k => S.T(has_ownc(gs, k, gu, gcl)), gc, h, ec, hoc))
      tr(List<&2, M.Entry>, k => S.T(leq(gcl, k)), gcl, l, own_eq(gs, h, t, gcl, l, h2, hao), leq_refl(gcl)))

def laok_own(ls: List<&2, M.LeaderRec>, +gs: List<&2, M.Grant>, +tb: List<&2, List<&2, M.Entry>>, +gv: M.Host, +gu: Nat,
  +gc: M.Host, +gcl: List<&2, M.Entry>, +w: S.T(LFS(ls, gs, tb)), +hoc: S.T(has_ownc(gs, gc, gu, gcl)))
  -> S.T(LAOK(ls, gv, gu, gc, gcl)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+c, +u, +lw} <> +r:
      +a = hl_ok(lw, u)
      +o = all_own(gs, c, u, lw)
      +x = and_l(a && (TC(tb, lw) && o), LFS(r, gs, tb), w)
      and_i(AOK(gv, gu, gc, gcl, c, u, lw), LAOK(r, gv, gu, gc, gcl),
        aok_own(gs, gv, gu, gc, gcl, c, u, lw, hoc, and_r(TC(tb, lw), o, and_r(a, TC(tb, lw) && o, x))),
        laok_own(r, gs, tb, gv, gu, gc, gcl, and_r(a && (TC(tb, lw) && o), LFS(r, gs, tb), w), hoc))

def h8_vote_store(+self: M.Host, nd: M.Node, gh: M.Ghost, +from: M.Host, +asked: Nat,
  +clog: List<&2, M.Entry>, stored: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hoc: S.T(has_ownc(ggs(gh), from, asked, clog)))
  -> H8Out(self, M.vote_store(self, nd, gh, from, asked, clog, stored), x1, x2, rest):
  match nd gh stored:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.Ghost{+gs, +ls, +cs, +tb} True{}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +gh0 = {M.Ghost{gs, ls, cs, tb} : M.Ghost}
      +ndv = {M.Node{M.Disk{t, M.Voted{asked, from}, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +nf = f8_nf(self, nd0, gh0, x1, x2, rest, w)
      +g = {M.Grant{self, asked, from, l, clog} : M.Grant}
      f8_addg(place(self, ndv, x1, x2), gs, ls, cs, tb, rest, self, asked, from, l, clog,
        f8_node(self, nd0, ndv, gh0, x1, x2, rest, w, suf_refl(l), grl_refl(nd0, ls), nf),
        gok3_self(self, ndv, x1, x2),
        nc3_vote(self, asked, from, clog, ndv, x1, x2,
          imp_from(M.is_candidate(r), AOK(self, asked, from, clog, self, t, l),
            +y => aok_own(gs, self, asked, from, clog, self, t, l, hoc,
              imp_e(M.is_candidate(r), all_own(gs, self, t, l), nf_cand(self, nd0, x1, x2, gs, ls, nf), y)))),
        laok_own(ls, gs, tb, self, asked, from, clog, f8b_lfs(place(self, nd0, x1, x2), gs, ls, cs, tb, rest, w), hoc),
        and_i(has_ownc(g <> gs, from, asked, clog), TC(tb, l), hoc_add(g, gs, from, asked, clog, hoc),
          ni_tc(self, nd0, tb, ls, fb_ni(self, nd0, tb, ls, x1, x2, rest, w7))))
    case nd1 gh1 False{}:
      w

def h8_vote_check(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat, +clog: List<&2, M.Entry>,
  +ok2: Bool, can: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest), +hoc: S.T(has_ownc(ggs(gh), from, asked, clog)))
  -> H8Out(self, M.vote_check(self, nd, gh, from, asked, clog, ok2, can), x1, x2, rest):
  match can:
    case True{}:
      h8_vote_store(self, nd, gh, from, asked, clog, ok2 && Nat.is_eq(M.term_of(nd), asked), x1, x2, rest, w, w7, hoc)
    case False{}:
      w

def h8_vote_stale(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat, +clog: List<&2, M.Entry>,
  +ok1: Bool, +ok2: Bool, +utd: Bool, stale: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hoc: S.T(has_ownc(ggs(gh), from, asked, clog)))
  -> H8Out(self, M.vote_stale(self, nd, gh, from, asked, clog, ok1, ok2, utd, stale), x1, x2, rest):
  match stale:
    case True{}:
      w
    case False{}:
      +up = Nat.is_gt(asked, M.term_of(nd))
      +nd1 = Bool.pick(M.Node, up, M.become_follower(nd, asked, None{}, ok1), nd)
      h8_vote_check(self, nd1, gh, from, asked, clog, ok2,
        utd && M.vote_free(M.voted_for(M.vote_of(nd1), asked), from), x1, x2, rest,
        pick_case(M.Node, z => H8(self, z, gh, x1, x2, rest), up, M.become_follower(nd, asked, None{}, ok1), nd,
          +hc => h8_bf(self, nd, gh, asked, None{}, ok1, x1, x2, rest, w, gt_le(asked, M.term_of(nd), hc)),
          +hn => w),
        pick_case(M.Node, z => FN(self, z, gh, x1, x2, rest), up, M.become_follower(nd, asked, None{}, ok1), nd,
          +hc => f_bf(self, nd, gh, asked, None{}, ok1, x1, x2, rest, w7),
          +hn => w7),
        hoc)

def h8_vote_pre(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hm: S.T(S.imp(Bool.not(pre), has_ownc(ggs(gh), from, asked, clog))))
  -> H8Out(self, M.vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2), x1, x2, rest):
  match pre:
    case True{}:
      w
    case False{}:
      h8_vote_stale(self, nd, gh, from, asked, clog, ok1, ok2,
        M.up_to_date(M.head_epoch(clog), M.len(clog), M.log_of(nd)), Nat.is_lt(asked, M.term_of(nd)),
        x1, x2, rest, w, w7, hm)

def h8_vote_alive(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, live: Bool, ld: Maybe<&2, M.Host>,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest), +hm: S.T(S.imp(Bool.not(pre), has_ownc(ggs(gh), from, asked, clog))))
  -> H8Out(self, M.vote_alive(self, nd, gh, from, pre, asked, clog, ok1, ok2, live, ld), x1, x2, rest):
  match live ld:
    case True{} Some{l}:
      w
    case True{} None{}:
      h8_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, x1, x2, rest, w, w7, hm)
    case False{} ld0:
      h8_vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2, x1, x2, rest, w, w7, hm)

def h8_vote(+self: M.Host, nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, M.Entry>, +ok1: Bool, +ok2: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hm: S.T(S.imp(Bool.not(pre), has_ownc(ggs(gh), from, asked, clog))))
  -> H8Out(self, M.handle_vote(self, nd, gh, from, pre, asked, clog, ok1, ok2), x1, x2, rest):
  match nd:
    case M.Node{+d, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      h8_vote_alive(self, M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}, gh, from, pre, asked, clog, ok1, ok2,
        M.alive(M.Mem{r, ld, f, c, p, e, pa, pb, pc}), ld, x1, x2, rest, w, w7, hm)

# answers to (pre-)votes: a higher term makes a follower, else only the
# election state changes
def h8_prerep_count(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, higher: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +hh: S.T(S.imp(higher, Nat.is_le(M.term_of(nd), rterm))))
  -> H8Out(self, M.prerep_count(nd, gh, rterm, granted, ok1, t, g, leads, higher), x1, x2, rest):
  match higher:
    case True{}:
      h8_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w, hh)
    case False{}:
      h8_set_elect(self, nd, gh, M.PreVoting{t, Bool.pick(Nat, granted, 1n+g, g), leads}, x1, x2, rest, w)

def h8_prerep_leads(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool, +ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, someone: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +hs: S.T(S.imp(someone, Nat.is_le(M.term_of(nd), rterm))))
  -> H8Out(self, M.prerep_leads(nd, gh, rterm, granted, ok1, t, g, leads, someone), x1, x2, rest):
  match someone:
    case True{}:
      h8_set_elect(self, M.become_follower(nd, rterm, None{}, ok1), gh, M.PreVoting{t, g, True{}}, x1, x2, rest,
        h8_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w, hs))
    case False{}:
      h8_prerep_count(self, nd, gh, rterm, granted, ok1, t, g, leads, Nat.is_gt(rterm, M.term_of(nd)), x1, x2, rest, w,
        imp_from(Nat.is_gt(rterm, M.term_of(nd)), Nat.is_le(M.term_of(nd), rterm), +y => gt_le(rterm, M.term_of(nd), y)))

def h8_prerep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +g: Nat, +leads: Bool, mine: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest))
  -> H8Out(self, M.prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, mine), x1, x2, rest):
  match mine:
    case True{}:
      +so = M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd))
      h8_prerep_leads(self, nd, gh, rterm, granted, ok1, t, g, leads, so, x1, x2, rest, w,
        imp_from(so, Nat.is_le(M.term_of(nd), rterm),
          +y => ge_le(rterm, M.term_of(nd), and_r(M.leads_other(self, ldr), Nat.is_ge(rterm, M.term_of(nd)), y))))
    case False{}:
      w

def h8_voterep_count(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, higher: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +hh: S.T(S.imp(higher, Nat.is_le(M.term_of(nd), rterm))))
  -> H8Out(self, M.voterep_count(nd, gh, from, rterm, granted, ok1, t, vs, higher), x1, x2, rest):
  match higher:
    case True{}:
      h8_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w, hh)
    case False{}:
      h8_set_elect(self, nd, gh, M.Voting{t, Bool.pick(List<&2, M.Host>, granted, from <> vs, vs)}, x1, x2, rest, w)

def h8_voterep_leads(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, someone: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>,
  +w: H8(self, nd, gh, x1, x2, rest), +hs: S.T(S.imp(someone, Nat.is_le(M.term_of(nd), rterm))))
  -> H8Out(self, M.voterep_leads(nd, gh, from, rterm, granted, ok1, t, vs, someone), x1, x2, rest):
  match someone:
    case True{}:
      h8_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w, hs)
    case False{}:
      h8_voterep_count(self, nd, gh, from, rterm, granted, ok1, t, vs, Nat.is_gt(rterm, M.term_of(nd)), x1, x2, rest, w,
        imp_from(Nat.is_gt(rterm, M.term_of(nd)), Nat.is_le(M.term_of(nd), rterm), +y => gt_le(rterm, M.term_of(nd), y)))

def h8_voterep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +rterm: Nat, +granted: Bool,
  +ldr: Maybe<&2, M.Host>, +ok1: Bool, +t: Nat, +vs: List<&2, M.Host>, mine: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest))
  -> H8Out(self, M.voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs, mine), x1, x2, rest):
  match mine:
    case True{}:
      +so = M.leads_other(self, ldr) && Nat.is_ge(rterm, M.term_of(nd))
      h8_voterep_leads(self, nd, gh, from, rterm, granted, ok1, t, vs, so, x1, x2, rest, w,
        imp_from(so, Nat.is_le(M.term_of(nd), rterm),
          +y => ge_le(rterm, M.term_of(nd), and_r(M.leads_other(self, ldr), Nat.is_ge(rterm, M.term_of(nd)), y))))
    case False{}:
      w

def h8_vote_rep_go(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +pre: Bool, +asked: Nat,
  +rterm: Nat, +granted: Bool, +ldr: Maybe<&2, M.Host>, +ok1: Bool, e: M.Elect,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest))
  -> H8Out(self, M.on_vote_rep_go(self, nd, gh, from, pre, asked, rterm, granted, ldr, ok1, e), x1, x2, rest):
  match e:
    case M.Idle{}:
      w
    case M.PreVoting{+t, +g, +leads}:
      h8_prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t, g, leads, pre && Nat.is_eq(asked, t), x1, x2, rest, w)
    case M.Voting{+t, +vs}:
      h8_voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t, vs,
        Bool.not(pre) && Nat.is_eq(asked, t), x1, x2, rest, w)

# The follower's append handler
# - - - - - - - - - - - - - - -

# a record of term t in a table with CHt lies below the top of el
def cht_get(tb: List<&2, List<&2, M.Entry>>, i: Nat, +t: Nat, +el: List<&2, M.Entry>, +x: M.Entry, +r: List<&2, M.Entry>,
  +w: S.T(CHt(tb, t, el)), h: S.T(leq(x <> r, tget(tb, i))), hq: S.T(Nat.is_eq(M.head_epoch(x <> r), t)))
  -> S.T(suf(x <> r, el)):
  match tb i:
    case Nil{} j:
      Empty.absurd(S.T(suf(x <> r, el)), h)
    case +y <> +rr 0n:
      +ey = leq_sound(x <> r, y, h)
      tr(List<&2, M.Entry>, k => S.T(suf(k, el)), y, x <> r, sym(List<&2, M.Entry>, x <> r, y, ey),
        imp_e(Nat.is_eq(M.head_epoch(y), t), suf(y, el),
          and_l(S.imp(Nat.is_eq(M.head_epoch(y), t), suf(y, el)), CHt(rr, t, el), w),
          tr(List<&2, M.Entry>, k => S.T(Nat.is_eq(M.head_epoch(k), t)), x <> r, y, ey, hq)))
    case +y <> +rr 1n+j:
      cht_get(rr, j, t, el, x, r, and_r(S.imp(Nat.is_eq(M.head_epoch(y), t), suf(y, el)), CHt(rr, t, el), w), h, hq)

# so a non-empty log of records with top term t lies below el
def cht_rec(+tb: List<&2, List<&2, M.Entry>>, +t: Nat, +el: List<&2, M.Entry>, xs: List<&2, M.Entry>,
  +w: S.T(CHt(tb, t, el)), htc: S.T(TC(tb, xs)), hq: S.T(Nat.is_eq(M.head_epoch(xs), t)),
  hn: S.T(Nat.is_le(1n, M.len(xs)))) -> S.T(suf(xs, el)):
  match xs:
    case Nil{}:
      Empty.absurd(S.T(suf([], el)), hn)
    case M.Entry{+e, +i, +k} <> +r:
      +x = {M.Entry{e, i, k} : M.Entry}
      cht_get(tb, i, t, el, x, r, w, and_l(leq(x <> r, tget(tb, i)), TC(tb, r), htc), hq)

# and lies below the log of whoever leads term t
def lfn_rec(+q: M.Host, nd: M.Node, +tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>,
  +xs: List<&2, M.Entry>, +t: Nat, +htc: S.T(TC(tb, xs)), +hq: S.T(Nat.is_eq(M.head_epoch(xs), t)),
  +hn: S.T(Nat.is_le(1n, M.len(xs))), w: S.T(NI(q, nd, tb, ls))) -> S.T(LFN(xs, t, nd)):
  match nd:
    case M.Node{M.Disk{+tn, v, +l}, M.Mem{+r, ld, f, c, +p, e, pa, pb, pc}}:
      +el = M.ext(p, l)
      +wl = and_l(S.imp(M.is_leader(r), LI(q, tn, l, p, tb, ls)), S.imp(M.is_candidate(r), noLR(ls, q, tn)),
              and_r(TC(tb, l), S.imp(M.is_leader(r), LI(q, tn, l, p, tb, ls)) && S.imp(M.is_candidate(r), noLR(ls, q, tn)), w))
      imp_from(M.is_leader(r) && Nat.is_eq(tn, t), suf(xs, el),
        +a => +li = imp_e(M.is_leader(r), LI(q, tn, l, p, tb, ls), wl, and_l(M.is_leader(r), Nat.is_eq(tn, t), a))
          +ch = and_l(CHt(tb, tn, el), hasLRh(ls, q, tn), and_r(TC(tb, el), CHt(tb, tn, el) && hasLRh(ls, q, tn), li))
          cht_rec(tb, t, el, xs,
            tr(Nat, z => S.T(CHt(tb, z, el)), tn, t, eq_sound(tn, t, and_r(M.is_leader(r), Nat.is_eq(tn, t), a)), ch),
            htc, hq, hn))

# nothing is fresh once the follower's log reaches past the sent entries
def fresh_nil(es: List<&2, M.Entry>, +prev: Nat, +head: Nat, +h: S.T(Nat.is_gt(head, Nat.add(prev, M.len(es)))))
  -> {M.fresh(es, prev, head) == [] : List<&2, M.Entry>}:
  match es:
    case Nil{}:
      {==}
    case +x <> +r:
      +s = {1n+Nat.add(prev, M.len(r)) : Nat}
      +h2 = tr(Nat, z => S.T(Nat.is_gt(head, z)), Nat.add(prev, 1n+M.len(r)), s, add_succ(prev, M.len(r)), h)
      bool_case(Nat.is_gt(s, head),
        z => {Bool.pick(List<&2, M.Entry>, z, x <> M.fresh(r, prev, head), []) == [] : List<&2, M.Entry>},
        +y => Empty.absurd({x <> M.fresh(r, prev, head) == [] : List<&2, M.Entry>},
                not_e(Nat.is_le(s, head), gt_nle(s, head, y), gt_le(head, s, h2))),
        +y => {==})

# an append's result r on the follower's log xs, for a leader nd of term t:
# xs lies below the new log, the new log's top term is at most t, and an
# accepted new log lies below nd's log while nd leads t
def AFLF(r: M.AppRes, +xs: List<&2, M.Entry>, +t: Nat, nd: M.Node) -> Bool:
  match r:
    case M.AppRes{o, rr, +l}:
      suf(xs, l) && (Nat.is_le(M.head_epoch(l), t) && S.imp(o, LFN(l, t, nd)))

def aflf_keep(+xs: List<&2, M.Entry>, +t: Nat, -nd: M.Node, -r: M.Reason, hx: S.T(Nat.is_le(M.head_epoch(xs), t)))
  -> S.T(AFLF(M.AppRes{False{}, r, xs}, xs, t, nd)):
  and_i(suf(xs, xs), Nat.is_le(M.head_epoch(xs), t) && True{}, suf_refl(xs),
    and_i(Nat.is_le(M.head_epoch(xs), t), True{}, hx, Unit{}))

def g8_ids(+xs: List<&2, M.Entry>, +t: Nat, -nd: M.Node, +prev: Nat, +es: List<&2, M.Entry>, ok: Bool, good: Bool,
  +hx: S.T(Nat.is_le(M.head_epoch(xs), t)),
  hs: S.T(S.imp(good, AFLF(M.AppRes{True{}, M.NoReason{}, M.app(M.fresh(es, prev, M.len(xs)), xs)}, xs, t, nd))))
  -> S.T(AFLF(M.afl_ids(xs, prev, es, ok, good), xs, t, nd)):
  match ok good:
    case True{} True{}:
      hs
    case True{} False{}:
      aflf_keep(xs, t, nd, M.Diverged{}, hx)
    case False{} True{}:
      aflf_keep(xs, t, nd, M.Diverged{}, hx)
    case False{} False{}:
      aflf_keep(xs, t, nd, M.Diverged{}, hx)

# the sent entries reach past the follower's head: its new log is the
# leader's list
def g8_short(+tb: List<&2, List<&2, M.Entry>>, +nd: M.Node, +xs: List<&2, M.Entry>, +their: Nat, +prev: Nat,
  +base: List<&2, M.Entry>, +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +htc: S.T(TC(tb, xs)),
  +hlen: S.T(Nat.is_eq(M.len(base), prev)),
  +hp: S.T(Bool.not(Nat.is_gt(prev, 0n) && Bool.not(M.opt_eq(M.entry_id(xs, prev), pid)))),
  +hpb: S.T(M.opt_eq(M.head_id(base), pid)), +ht: S.T(TC(tb, M.app(es, base))),
  +hme: S.T(Nat.is_le(M.head_epoch(M.app(es, base)), their)), +hmf: S.T(LFN(M.app(es, base), their, nd)),
  +hid: S.T(M.ids_ok(es, prev, xs)), +y: S.T(Bool.not(Nat.is_gt(M.len(xs), Nat.add(prev, M.len(es))))))
  -> S.T(suf(xs, M.app(M.fresh(es, prev, M.len(xs)), xs))
       && (Nat.is_le(M.head_epoch(M.app(M.fresh(es, prev, M.len(xs)), xs)), their)
         && LFN(M.app(M.fresh(es, prev, M.len(xs)), xs), their, nd))):
  +a2 = M.app(M.fresh(es, prev, M.len(xs)), xs)
  +ab = M.app(es, base)
  and_i(suf(xs, a2), Nat.is_le(M.head_epoch(a2), their) && LFN(a2, their, nd), suf_app(M.fresh(es, prev, M.len(xs)), xs),
    tr(List<&2, M.Entry>, k => S.T(Nat.is_le(M.head_epoch(k), their) && LFN(k, their, nd)), ab, a2,
      sym(List<&2, M.Entry>, a2, ab, e_fresh(tb, xs, prev, base, pid, es, htc, hlen, hp, hpb, hid, ht,
        ngt_le(M.len(xs), Nat.add(prev, M.len(es)), y))),
      and_i(Nat.is_le(M.head_epoch(ab), their), LFN(ab, their, nd), hme, hmf)))

# the follower's log reaches past the sent entries with this term's entry
# there: it keeps its log, whose top is of this term, so it is a record of
# this term and lies below the leader's log
def g8_long(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, +q: M.Host, +nd: M.Node,
  +xs: List<&2, M.Entry>, +term: Nat, +their: Nat, +prev: Nat, +es: List<&2, M.Entry>,
  +htc: S.T(TC(tb, xs)), +hsr: S.T(sorted(xs)), +hx: S.T(Nat.is_le(M.head_epoch(xs), their)), +e: {term == their : Nat},
  +hni: S.T(NI(q, nd, tb, ls)), +y: S.T(Nat.is_gt(M.len(xs), Nat.add(prev, M.len(es)))),
  +a: S.T(M.opt_eq(M.entry_term(xs, 1n+Nat.add(prev, M.len(es))), Some{term})))
  -> S.T(suf(xs, M.app(M.fresh(es, prev, M.len(xs)), xs))
       && (Nat.is_le(M.head_epoch(M.app(M.fresh(es, prev, M.len(xs)), xs)), their)
         && LFN(M.app(M.fresh(es, prev, M.len(xs)), xs), their, nd))):
  +c = {1n+Nat.add(prev, M.len(es)) : Nat}
  +a1 = tr(Nat, k => S.T(M.opt_eq(M.entry_term(xs, c), Some{k})), term, their, e, a)
  +u = et_upto(xs, c, their, a1)
  +ub = Nat.is_le(c, M.len(xs)) && (nonempty(M.upto(xs, c)) && Nat.is_eq(M.head_epoch(M.upto(xs, c)), their))
  +u1 = and_l(Nat.is_le(1n, c), ub, u)
  +u2 = and_r(Nat.is_le(1n, c), ub, u)
  +u3 = and_l(Nat.is_le(c, M.len(xs)), nonempty(M.upto(xs, c)) && Nat.is_eq(M.head_epoch(M.upto(xs, c)), their), u2)
  +u4 = and_r(nonempty(M.upto(xs, c)), Nat.is_eq(M.head_epoch(M.upto(xs, c)), their),
          and_r(Nat.is_le(c, M.len(xs)), nonempty(M.upto(xs, c)) && Nat.is_eq(M.head_epoch(M.upto(xs, c)), their), u2))
  +lo = tr(Nat, k => S.T(Nat.is_le(k, M.head_epoch(xs))), M.head_epoch(M.upto(xs, c)), their,
          eq_sound(M.head_epoch(M.upto(xs, c)), their, u4), suf_he(M.upto(xs, c), xs, suf_upto(xs, c), hsr))
  +hq = le_anti(M.head_epoch(xs), their, hx, lo)
  +body = and_i(suf(xs, xs), Nat.is_le(M.head_epoch(xs), their) && LFN(xs, their, nd), suf_refl(xs),
            and_i(Nat.is_le(M.head_epoch(xs), their), LFN(xs, their, nd), hx,
              lfn_rec(q, nd, tb, ls, xs, their, htc, hq, le_trans(1n, c, M.len(xs), u1, u3), hni)))
  tr(List<&2, M.Entry>,
    k => S.T(suf(xs, M.app(k, xs)) && (Nat.is_le(M.head_epoch(M.app(k, xs)), their) && LFN(M.app(k, xs), their, nd))),
    [], M.fresh(es, prev, M.len(xs)),
    sym(List<&2, M.Entry>, M.fresh(es, prev, M.len(xs)), [], fresh_nil(es, prev, M.len(xs), y)), body)

def g8_tail(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, +q: M.Host, +nd: M.Node,
  +xs: List<&2, M.Entry>, +term: Nat, +their: Nat, +prev: Nat, +base: List<&2, M.Entry>, +pid: Maybe<&2, Nat>,
  +es: List<&2, M.Entry>, +ok: Bool, +htc: S.T(TC(tb, xs)), +hsr: S.T(sorted(xs)),
  +hx: S.T(Nat.is_le(M.head_epoch(xs), their)), +e: {term == their : Nat},
  +hlen: S.T(Nat.is_eq(M.len(base), prev)),
  +hp: S.T(Bool.not(Nat.is_gt(prev, 0n) && Bool.not(M.opt_eq(M.entry_id(xs, prev), pid)))),
  +hpb: S.T(M.opt_eq(M.head_id(base), pid)), +ht: S.T(TC(tb, M.app(es, base))),
  +hme: S.T(Nat.is_le(M.head_epoch(M.app(es, base)), their)), +hmf: S.T(LFN(M.app(es, base), their, nd)),
  +hni: S.T(NI(q, nd, tb, ls)))
  -> S.T(AFLF(M.afl_tail(xs, prev, es, ok,
       Nat.is_gt(M.len(xs), Nat.add(prev, M.len(es)))
         && Bool.not(M.opt_eq(M.entry_term(xs, 1n+Nat.add(prev, M.len(es))), Some{term}))), xs, their, nd)):
  +cv = Nat.add(prev, M.len(es))
  +et = M.opt_eq(M.entry_term(xs, 1n+cv), Some{term})
  +a2 = M.app(M.fresh(es, prev, M.len(xs)), xs)
  +st = suf(xs, a2) && (Nat.is_le(M.head_epoch(a2), their) && LFN(a2, their, nd))
  bool_case(Nat.is_gt(M.len(xs), cv), z => S.T(AFLF(M.afl_tail(xs, prev, es, ok, z && Bool.not(et)), xs, their, nd)),
    +y => bool_case(et, z => S.T(AFLF(M.afl_tail(xs, prev, es, ok, Bool.not(z)), xs, their, nd)),
            +a => g8_ids(xs, their, nd, prev, es, ok, M.ids_ok(es, prev, xs), hx,
                    imp_yes(M.ids_ok(es, prev, xs), st,
                      g8_long(tb, ls, q, nd, xs, term, their, prev, es, htc, hsr, hx, e, hni, y, a))),
            +a => aflf_keep(xs, their, nd, M.Diverged{}, hx)),
    +y => g8_ids(xs, their, nd, prev, es, ok, M.ids_ok(es, prev, xs), hx,
            imp_from(M.ids_ok(es, prev, xs), st,
              +hid => g8_short(tb, nd, xs, their, prev, base, pid, es, htc, hlen, hp, hpb, ht, hme, hmf, hid, y))))

def g8_afl(+tb: List<&2, List<&2, M.Entry>>, +ls: List<&2, M.LeaderRec>, +q: M.Host, +nd: M.Node,
  +xs: List<&2, M.Entry>, +term: Nat, +their: Nat, +prev: Nat, +base: List<&2, M.Entry>, +pid: Maybe<&2, Nat>,
  +es: List<&2, M.Entry>, +ok: Bool, +htc: S.T(TC(tb, xs)), +hsr: S.T(sorted(xs)),
  +hx: S.T(Nat.is_le(M.head_epoch(xs), their)), +e: {term == their : Nat},
  +hlen: S.T(Nat.is_eq(M.len(base), prev)), +hpb: S.T(M.opt_eq(M.head_id(base), pid)),
  +ht: S.T(TC(tb, M.app(es, base))), +hme: S.T(Nat.is_le(M.head_epoch(M.app(es, base)), their)),
  +hmf: S.T(LFN(M.app(es, base), their, nd)), +hni: S.T(NI(q, nd, tb, ls)))
  -> S.T(AFLF(M.append_from_leader(xs, term, prev, pid, es, ok), xs, their, nd)):
  bool_case(Nat.is_gt(prev, M.len(xs)), z => S.T(AFLF(M.afl_behind(xs, term, prev, pid, es, ok, z), xs, their, nd)),
    +y => aflf_keep(xs, their, nd, M.Behind{}, hx),
    +y => bool_case(Nat.is_gt(prev, 0n) && Bool.not(M.opt_eq(M.entry_id(xs, prev), pid)),
            z => S.T(AFLF(M.afl_prev(xs, term, prev, es, ok, z), xs, their, nd)),
            +b => aflf_keep(xs, their, nd, M.Diverged{}, hx),
            +b => g8_tail(tb, ls, q, nd, xs, term, their, prev, base, pid, es, ok, htc, hsr, hx, e, hlen, b, hpb, ht,
                    hme, hmf, hni)))

# a change to self's node only
def g3_place(+self: M.Host, +nd: M.Node, +nd2: M.Node, +x1: M.Node, +x2: M.Node, +ls: List<&2, M.LeaderRec>,
  +w: S.T(G1(nd, nd2, ls))) -> S.T(G3(place(self, nd, x1, x2), place(self, nd2, x1, x2), ls)):
  match self:
    case M.HA{}:
      and_i(G1(nd, nd2, ls), G1(x1, x1, ls) && G1(x2, x2, ls), w,
        and_i(G1(x1, x1, ls), G1(x2, x2, ls), g1_refl(x1, ls), g1_refl(x2, ls)))
    case M.HB{}:
      and_i(G1(x1, x1, ls), G1(nd, nd2, ls) && G1(x2, x2, ls), g1_refl(x1, ls),
        and_i(G1(nd, nd2, ls), G1(x2, x2, ls), w, g1_refl(x2, ls)))
    case M.HC{}:
      and_i(G1(x1, x1, ls), G1(x2, x2, ls) && G1(nd, nd2, ls), g1_refl(x1, ls),
        and_i(G1(x2, x2, ls), G1(nd, nd2, ls), g1_refl(x2, ls), w))

def g1_bf(nd: M.Node, -t2: Nat, -ld: Maybe<&2, M.Host>, ok: Bool, +ls: List<&2, M.LeaderRec>)
  -> S.T(G1(nd, M.become_follower(nd, t2, ld, ok), ls)):
  match nd ok:
    case M.Node{M.Disk{t, v, +l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} True{}:
      and_i(suf(l, l), True{}, suf_refl(l), Unit{})
    case M.Node{M.Disk{t, v, +l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} False{}:
      and_i(suf(l, l), True{}, suf_refl(l), Unit{})

def g1_sc(nd: M.Node, -h: M.Host, +ls: List<&2, M.LeaderRec>) -> S.T(G1(nd, M.set_contact(nd, h), ls)):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      and_i(suf(l, l), GRL(nd0, M.set_contact(nd0, h), ls), suf_refl(l), grl_refl(nd0, ls))

def sc_term(nd: M.Node, -h: M.Host) -> {M.term_of(M.set_contact(nd, h)) == M.term_of(nd) : Nat}:
  match nd:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}}:
      {==}

def bf_term_le(nd: M.Node, +t2: Nat, -ld: Maybe<&2, M.Host>, ok: Bool, h: S.T(Nat.is_le(M.term_of(nd), t2)))
  -> S.T(Nat.is_le(M.term_of(M.become_follower(nd, t2, ld, ok)), t2)):
  match nd ok:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} True{}:
      le_refl(t2)
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld0, f, c, p, e, pa, pb, pc}} False{}:
      h

# the follower stores the result and answers: an accepted or behind answer
# names its new log, whose prefix lies below the leader's log
def h8_append_done(+self: M.Host, nd: M.Node, +gh: M.Ghost, +from: M.Host, +their: Nat, res: M.AppRes,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  hf: S.T(M.is_follower(M.role_of(nd))),
  +haf: S.T(AFLF(res, M.log_of(nd), their, get3(place(self, nd, x1, x2), from))),
  +hlr: S.T(hasLR(gls(gh), their)), +hgl: S.T(GL(ggs(gh), self, their)),
  +hge: S.T(Nat.is_le(their, M.term_of(nd))))
  -> H8Out(self, M.append_done(self, nd, gh, from, their, res), x1, x2, rest):
  match nd res:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{M.Follower{}, +ld, +f, +c, +p, +e, +pa, +pb, +pc}} M.AppRes{+rok, +rr, +xs}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +nd2 = {M.Node{M.Disk{t, v, xs}, M.Mem{M.Follower{}, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +n3 = place(self, nd0, x1, x2)
      +n3b = place(self, nd2, x1, x2)
      +ndf = get3(n3, from)
      +hb = Nat.is_le(M.head_epoch(xs), their) && S.imp(rok, LFN(xs, their, ndf))
      +hs = and_l(suf(l, xs), hb, haf)
      +hr = and_r(suf(l, xs), hb, haf)
      +hh = and_l(Nat.is_le(M.head_epoch(xs), their), S.imp(rok, LFN(xs, their, ndf)), hr)
      +hl = and_r(Nat.is_le(M.head_epoch(xs), their), S.imp(rok, LFN(xs, their, ndf)), hr)
      +g1 = g1_mk(nd0, nd2, ls, hs, Unit{})
      +ok3 = S.imp(rok, hasLR(ls, their) && LFN(xs, their, ndf))
      +z0 = and_i(M.opt_eq(M.head_id(xs), M.head_id(xs)), GC(gs, self, their, xs) && ok3, opt_refl(M.head_id(xs)),
              and_i(GC(gs, self, their, xs), ok3, gc_of_gl(gs, self, their, xs, hgl),
                imp_from(rok, hasLR(ls, their) && LFN(xs, their, ndf),
                  +y => and_i(hasLR(ls, their), LFN(xs, their, ndf), hlr, imp_e(rok, LFN(xs, their, ndf), hl, y)))))
      +z1 = rz_grow(xs, self, from, their, rok, M.head_id(xs), n3, n3b, gs, ls, g3_place(self, nd0, nd2, x1, x2, ls, g1), z0)
      +rq = tr(M.Node, k => S.T(Nat.is_le(M.len(xs), M.len(M.log_of(k)))
                 && RZ(M.upto(M.log_of(k), M.len(xs)), self, from, their, rok, M.head_id(xs), n3b, gs, ls)),
              nd2, get3(n3b, self), sym(M.Node, get3(n3b, self), nd2, get3_self(self, nd2, x1, x2)),
              and_i(Nat.is_le(M.len(xs), M.len(xs)), RZ(M.upto(xs, M.len(xs)), self, from, their, rok, M.head_id(xs), n3b, gs, ls),
                le_refl(M.len(xs)),
                tr(List<&2, M.Entry>, k => S.T(RZ(k, self, from, their, rok, M.head_id(xs), n3b, gs, ls)), xs, M.upto(xs, M.len(xs)),
                  sym(List<&2, M.Entry>, M.upto(xs, M.len(xs)), xs, upto_all(xs, M.len(xs), le_refl(M.len(xs)))), z1)))
      +m = {M.AppRep{self, from, their, t, rok, rr, M.len(xs), M.head_id(xs)} : M.Msg}
      and_i(MF(m, n3b, gs, ls) && True{}, F8B(n3b, gs, ls, gcs(gh), gtb(gh), rest),
        and_i(MF(m, n3b, gs, ls), True{},
          imp_yes(rok || M.is_behind(rr), RQ(self, from, their, rok, M.len(xs), M.head_id(xs), n3b, gs, ls), rq), Unit{}),
        f8_node(self, nd0, nd2, gh, x1, x2, rest, w, hs, Unit{},
          and_i(Nat.is_le(M.head_epoch(xs), t), True{}, le_trans(M.head_epoch(xs), their, t, hh, hge), Unit{})))
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}} M.AppRes{rok, rr, xs}:
      Empty.absurd(H8Out(self, M.append_done(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Candidate{}, ld, f, c, p, e, pa, pb, pc}},
        gh, from, their, M.AppRes{rok, rr, xs}), x1, x2, rest), hf)
    case M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, p, e, pa, pb, pc}} M.AppRes{rok, rr, xs}:
      Empty.absurd(H8Out(self, M.append_done(self, M.Node{M.Disk{t, v, l}, M.Mem{M.Leader{}, ld, f, c, p, e, pa, pb, pc}},
        gh, from, their, M.AppRes{rok, rr, xs}), x1, x2, rest), hf)

def h8_append_resync(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +base: List<&2, M.Entry>, +ok2: Bool, resync: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest), hf: S.T(M.is_follower(M.role_of(nd))),
  +hm8: S.T(MF(M.AppReq{from, self, their, prev, pid, es, resync, base}, place(self, nd, x1, x2), ggs(gh), gls(gh))),
  +hm7: S.T(mok(gtb(gh), M.AppReq{from, self, their, prev, pid, es, resync, base})),
  +hgl: S.T(GL(ggs(gh), self, their)), +hle: S.T(Nat.is_le(M.term_of(nd), their)),
  +hge: S.T(Nat.is_le(their, M.term_of(nd))))
  -> H8Out(self, M.append_resync(self, nd, gh, from, their, prev, pid, es, ok2, resync), x1, x2, rest):
  match resync:
    case True{}:
      w
    case False{}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +tb = gtb(gh)
      +ab = M.app(es, base)
      +ndf = get3(place(self, nd, x1, x2), from)
      +xs = M.log_of(nd)
      +h8b = and_r(hasLR(ls, their), Nat.is_le(M.head_epoch(ab), their) && LFN(ab, their, ndf), hm8)
      +h7b = and_r(TC(tb, ab), Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid), hm7)
      +htc = ni_tc(self, nd, tb, ls, fb_ni(self, nd, tb, ls, x1, x2, rest, w7))
      h8_append_done(self, nd, gh, from, their, M.append_from_leader(xs, M.term_of(nd), prev, pid, es, ok2), x1, x2, rest,
        w, hf,
        g8_afl(tb, ls, from, ndf, xs, M.term_of(nd), their, prev, base, pid, es, ok2, htc,
          tc_sorted(tb, xs, htc, tf_sr(tb, ls, f8b_tf(place(self, nd, x1, x2), gs, ls, gcs(gh), tb, rest, w))),
          le_trans(M.head_epoch(xs), M.term_of(nd), their, nf_n1(self, nd, x1, x2, gs, ls, f8_nf(self, nd, gh, x1, x2, rest, w)), hle),
          eq_sound(M.term_of(nd), their, le_anti(M.term_of(nd), their, hle, hge)),
          and_l(Nat.is_eq(M.len(base), prev), M.opt_eq(M.head_id(base), pid), h7b),
          and_r(Nat.is_eq(M.len(base), prev), M.opt_eq(M.head_id(base), pid), h7b),
          and_l(TC(tb, ab), Nat.is_eq(M.len(base), prev) && M.opt_eq(M.head_id(base), pid), hm7),
          and_l(Nat.is_le(M.head_epoch(ab), their), LFN(ab, their, ndf), h8b),
          and_r(Nat.is_le(M.head_epoch(ab), their), LFN(ab, their, ndf), h8b),
          ni3(self, nd, tb, ls, x1, x2, rest, from, w7)),
        and_l(hasLR(ls, their), Nat.is_le(M.head_epoch(ab), their) && LFN(ab, their, ndf), hm8),
        hgl, hge)

def h8_append_stored(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +base: List<&2, M.Entry>, +resync: Bool, +ok2: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest), +hf: S.T(M.is_follower(M.role_of(nd))),
  +hm8: S.T(MF(M.AppReq{from, self, their, prev, pid, es, resync, base}, place(self, nd, x1, x2), ggs(gh), gls(gh))),
  +hm7: S.T(mok(gtb(gh), M.AppReq{from, self, their, prev, pid, es, resync, base})),
  +hgl: S.T(GL(ggs(gh), self, their)), +hle: S.T(Nat.is_le(M.term_of(nd), their)))
  -> H8Out(self, M.append_stored(self, nd, gh, from, their, prev, pid, es, resync, ok2, Nat.is_lt(M.term_of(nd), their)),
       x1, x2, rest):
  +nd1 = M.set_contact(nd, from)
  +m = {M.AppReq{from, self, their, prev, pid, es, resync, base} : M.Msg}
  +et = sym(Nat, M.term_of(nd1), M.term_of(nd), sc_term(nd, from))
  bool_case(Nat.is_lt(M.term_of(nd), their),
    z => H8Out(self, M.append_stored(self, nd, gh, from, their, prev, pid, es, resync, ok2, z), x1, x2, rest),
    +y => w,
    +y => h8_append_resync(self, nd1, gh, from, their, prev, pid, es, base, ok2, resync, x1, x2, rest,
            h8_set_contact(self, nd, gh, from, x1, x2, rest, w), f_set_contact(self, nd, gh, from, x1, x2, rest, w7),
            fol_sc(nd, from, hf),
            mf_grow(m, place(self, nd, x1, x2), place(self, nd1, x1, x2), ggs(gh), gls(gh),
              g3_place(self, nd, nd1, x1, x2, gls(gh), g1_sc(nd, from, gls(gh))), hm8),
            hm7, hgl,
            tr(Nat, k => S.T(Nat.is_le(k, their)), M.term_of(nd), M.term_of(nd1), et, hle),
            tr(Nat, k => S.T(Nat.is_le(their, k)), M.term_of(nd), M.term_of(nd1), et, nlt_le(M.term_of(nd), their, y))))

# on_append: a message's facts, with the receiver's votes all up to its term
def h8_append(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, M.Entry>, +base: List<&2, M.Entry>, +resync: Bool, +ok1: Bool, +ok2: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest),
  +hm8: S.T(MF(M.AppReq{from, self, their, prev, pid, es, resync, base}, place(self, nd, x1, x2), ggs(gh), gls(gh))),
  +hm7: S.T(mok(gtb(gh), M.AppReq{from, self, their, prev, pid, es, resync, base})),
  +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))))
  -> H8Out(self, M.on_append(self, nd, gh, from, their, prev, pid, es, resync, ok1, ok2), x1, x2, rest):
  +m = {M.AppReq{from, self, their, prev, pid, es, resync, base} : M.Msg}
  bool_case(Nat.is_lt(their, M.term_of(nd)),
    z => H8Out(self, M.append_stale(self, nd, gh, from, their, prev, pid, es, resync, ok1, ok2, z), x1, x2, rest),
    +y => w,
    +y => +hle = nlt_le(their, M.term_of(nd), y)
      +nf = Bool.not(M.is_follower(M.role_of(nd)))
      +nl = Bool.not(M.leader_is(M.leader_of(nd), from))
      +need = (nf || nl) || Nat.is_gt(their, M.term_of(nd))
      +bf = M.become_follower(nd, their, Some{from}, ok1)
      +nd1 = Bool.pick(M.Node, need, bf, nd)
      h8_append_stored(self, nd1, gh, from, their, prev, pid, es, base, resync, ok2, x1, x2, rest,
        pick_case(M.Node, z => H8(self, z, gh, x1, x2, rest), need, bf, nd,
          +a => h8_bf(self, nd, gh, their, Some{from}, ok1, x1, x2, rest, w, hle), +a => w),
        pick_case(M.Node, z => FN(self, z, gh, x1, x2, rest), need, bf, nd,
          +a => f_bf(self, nd, gh, their, Some{from}, ok1, x1, x2, rest, w7), +a => w7),
        pick_case(M.Node, z => S.T(M.is_follower(M.role_of(z))), need, bf, nd,
          +a => bf_fol(nd, their, Some{from}, ok1),
          +a => not_not(M.is_follower(M.role_of(nd)),
            nor_l(nf, nl, nor_l(nf || nl, Nat.is_gt(their, M.term_of(nd)), a)))),
        pick_case(M.Node, z => S.T(MF(m, place(self, z, x1, x2), ggs(gh), gls(gh))), need, bf, nd,
          +a => mf_grow(m, place(self, nd, x1, x2), place(self, bf, x1, x2), ggs(gh), gls(gh),
                  g3_place(self, nd, bf, x1, x2, gls(gh), g1_bf(nd, their, Some{from}, ok1, gls(gh))), hm8),
          +a => hm8),
        hm7,
        gl_up(ggs(gh), self, M.term_of(nd), their, hgl, hle),
        pick_case(M.Node, z => S.T(Nat.is_le(M.term_of(z), their)), need, bf, nd,
          +a => bf_term_le(nd, their, Some{from}, ok1, hle), +a => hle)))

# The leader reads an append's answer
# - - - - - - - - - - - - - - - - - -

# two logs of records with the same top id are the same list
def hid_none(a: List<&2, M.Entry>, h: S.T(M.opt_eq(M.head_id(a), None{}))) -> {a == [] : List<&2, M.Entry>}:
  match a:
    case Nil{}:
      {==}
    case M.Entry{e, i, k} <> r:
      Empty.absurd({M.Entry{e, i, k} <> r == [] : List<&2, M.Entry>}, h)

def hid_some(+tb: List<&2, List<&2, M.Entry>>, a: List<&2, M.Entry>, +j: Nat, ht: S.T(TC(tb, a)),
  h: S.T(M.opt_eq(M.head_id(a), Some{j}))) -> {a == tget(tb, j) : List<&2, M.Entry>}:
  match a:
    case Nil{}:
      Empty.absurd({[] == tget(tb, j) : List<&2, M.Entry>}, h)
    case M.Entry{+e, +i, +k} <> +r:
      +x = {M.Entry{e, i, k} : M.Entry}
      tr(Nat, u => {x <> r == tget(tb, u) : List<&2, M.Entry>}, i, j, eq_sound(i, j, h),
        leq_sound(x <> r, tget(tb, i), and_l(leq(x <> r, tget(tb, i)), TC(tb, r), ht)))

def tc_hid(+tb: List<&2, List<&2, M.Entry>>, +a: List<&2, M.Entry>, +b: List<&2, M.Entry>, hid: Maybe<&2, Nat>,
  ha: S.T(TC(tb, a)), hb: S.T(TC(tb, b)), hqa: S.T(M.opt_eq(M.head_id(a), hid)), hqb: S.T(M.opt_eq(M.head_id(b), hid)))
  -> {a == b : List<&2, M.Entry>}:
  match hid:
    case None{}:
      trans(List<&2, M.Entry>, a, [], b, hid_none(a, hqa), sym(List<&2, M.Entry>, b, [], hid_none(b, hqb)))
    case Some{+j}:
      trans(List<&2, M.Entry>, a, tget(tb, j), b, hid_some(tb, a, j, ha, hqa),
        sym(List<&2, M.Entry>, b, tget(tb, j), hid_some(tb, b, j, hb, hqb)))

def le_ext(p: Maybe<&2, M.Entry>, +l: List<&2, M.Entry>) -> S.T(Nat.is_le(M.len(l), M.len(M.ext(p, l)))):
  match p:
    case None{}:
      le_refl(M.len(l))
    case Some{e}:
      le_succ(M.len(l))

def setp_lead(nd: M.Node, h: M.Host, -x: M.Peer, hl: S.T(M.is_leader(M.role_of(nd))))
  -> S.T(M.is_leader(M.role_of(M.set_peer_of(nd, h, x)))):
  match nd h:
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HA{}:
      hl
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HB{}:
      hl
    case M.Node{d, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HC{}:
      hl

def setp_term(nd: M.Node, h: M.Host, -x: M.Peer) -> {M.term_of(M.set_peer_of(nd, h, x)) == M.term_of(nd) : Nat}:
  match nd h:
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HA{}:
      {==}
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HB{}:
      {==}
    case M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} M.HC{}:
      {==}

# progress hseq for q is good when the leader's log up to hseq is q's log
# up to hseq, whose votes above the term hold it
def pfq_eq(+q: M.Host, +t: Nat, +el: List<&2, M.Entry>, +ndq: M.Node, +gs: List<&2, M.Grant>, +hseq: Nat, -rs: Bool,
  +asked: Nat, +hz: {M.upto(el, hseq) == M.upto(M.log_of(ndq), hseq) : List<&2, M.Entry>},
  hle: S.T(Nat.is_le(hseq, M.len(el))), hgc: S.T(GC(gs, q, asked, M.upto(M.log_of(ndq), hseq))), he: {asked == t : Nat})
  -> S.T(PFq(q, M.Peer{Some{hseq}, rs}, t, el, ndq, gs)):
  +z = M.upto(M.log_of(ndq), hseq)
  and_i(Nat.is_le(hseq, M.len(el)), HOLDSn(M.upto(el, hseq), q, t, ndq, gs), hle,
    tr(List<&2, M.Entry>, k => S.T(HOLDSn(k, q, t, ndq, gs)), z, M.upto(el, hseq),
      sym(List<&2, M.Entry>, M.upto(el, hseq), z, hz),
      and_i(suf(z, M.log_of(ndq)), GC(gs, q, t, z), suf_upto(M.log_of(ndq), hseq),
        tr(Nat, u => S.T(GC(gs, q, u, z)), asked, t, he, hgc))))

# an accepted answer: its prefix lies below the leader's log
def pfq_ok(+self: M.Host, nd: M.Node, +from: M.Host, +asked: Nat, +hseq: Nat, +hid: Maybe<&2, Nat>, -rs: Bool,
  +x1: M.Node, +x2: M.Node, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +hq: S.T(RQ(from, self, asked, True{}, hseq, hid, place(self, nd, x1, x2), gs, ls)),
  +hmine: S.T(M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked)))
  -> S.T(PFq(from, M.Peer{Some{hseq}, rs}, M.term_of(nd), M.ext(M.pending_of(nd), M.log_of(nd)),
       get3(place(self, nd, x1, x2), from), gs)):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +n3 = place(self, nd0, x1, x2)
      +lf = M.log_of(get3(n3, from))
      +z = M.upto(lf, hseq)
      +el = M.ext(p, l)
      +lz = hasLR(ls, asked) && LFN(z, asked, get3(n3, self))
      +h1 = and_l(Nat.is_le(hseq, M.len(lf)), RZ(z, from, self, asked, True{}, hid, n3, gs, ls), hq)
      +h2 = and_r(Nat.is_le(hseq, M.len(lf)), RZ(z, from, self, asked, True{}, hid, n3, gs, ls), hq)
      +h3 = and_r(M.opt_eq(M.head_id(z), hid), GC(gs, from, asked, z) && lz, h2)
      +hgc = and_l(GC(gs, from, asked, z), lz, h3)
      +hlf = and_r(hasLR(ls, asked), LFN(z, asked, get3(n3, self)), and_r(GC(gs, from, asked, z), lz, h3))
      +hlf0 = tr(M.Node, k => S.T(LFN(z, asked, k)), get3(n3, self), nd0, get3_self(self, nd0, x1, x2), hlf)
      +hs = imp_e(M.is_leader(r) && Nat.is_eq(t, asked), suf(z, el), hlf0, hmine)
      +hlz = eq_sound(M.len(z), hseq, len_upto(lf, hseq, h1))
      +hz = tr(Nat, u => {M.upto(el, u) == z : List<&2, M.Entry>}, M.len(z), hseq, hlz, suf_upto_eq(z, el, hs))
      +hle = tr(Nat, u => S.T(Nat.is_le(u, M.len(el))), M.len(z), hseq, hlz, suf_len(z, el, hs))
      pfq_eq(from, t, el, get3(n3, from), gs, hseq, rs, asked, hz, hle, hgc,
        eq_sound(asked, t, eq_sym(t, asked, and_r(M.is_leader(r), Nat.is_eq(t, asked), hmine))))

# a behind answer the leader can continue from: the two logs have the same
# id at hseq, so the same list up to it
def pfq_cont(+self: M.Host, nd: M.Node, +from: M.Host, +asked: Nat, +hseq: Nat, +hid: Maybe<&2, Nat>, -rs: Bool,
  +x1: M.Node, +x2: M.Node, +tb: List<&2, List<&2, M.Entry>>, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +hq: S.T(RQ(from, self, asked, False{}, hseq, hid, place(self, nd, x1, x2), gs, ls)),
  +hmine: S.T(M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked)),
  +hcc: S.T(M.can_continue(M.log_of(nd), hseq, hid)), +htl: S.T(TC(tb, M.log_of(nd))),
  +htf: S.T(TC(tb, M.log_of(get3(place(self, nd, x1, x2), from)))))
  -> S.T(PFq(from, M.Peer{Some{hseq}, rs}, M.term_of(nd), M.ext(M.pending_of(nd), M.log_of(nd)),
       get3(place(self, nd, x1, x2), from), gs)):
  match nd:
    case M.Node{M.Disk{+t, +v, +l}, M.Mem{+r, +ld, +f, +c, +p, +e, +pa, +pb, +pc}}:
      +nd0 = {M.Node{M.Disk{t, v, l}, M.Mem{r, ld, f, c, p, e, pa, pb, pc}} : M.Node}
      +n3 = place(self, nd0, x1, x2)
      +lf = M.log_of(get3(n3, from))
      +z = M.upto(lf, hseq)
      +el = M.ext(p, l)
      +h2 = and_r(Nat.is_le(hseq, M.len(lf)), RZ(z, from, self, asked, False{}, hid, n3, gs, ls), hq)
      +hqz = and_l(M.opt_eq(M.head_id(z), hid), GC(gs, from, asked, z) && True{}, h2)
      +hgc = and_l(GC(gs, from, asked, z), True{}, and_r(M.opt_eq(M.head_id(z), hid), GC(gs, from, asked, z) && True{}, h2))
      +c2 = Nat.is_eq(hseq, 0n) || M.opt_eq(M.entry_id(l, hseq), hid)
      +hcl = ngt_le(hseq, M.len(l), and_l(Bool.not(Nat.is_gt(hseq, M.len(l))), c2, hcc))
      +hsame = or_e(Nat.is_eq(hseq, 0n), M.opt_eq(M.entry_id(l, hseq), hid), and_r(Bool.not(Nat.is_gt(hseq, M.len(l))), c2, hcc),
                 {M.upto(l, hseq) == z : List<&2, M.Entry>},
                 +y => tr(Nat, u => {M.upto(l, u) == M.upto(lf, u) : List<&2, M.Entry>}, 0n, hseq,
                         sym(Nat, hseq, 0n, eq_sound(hseq, 0n, y)),
                         trans(List<&2, M.Entry>, M.upto(l, 0n), [], M.upto(lf, 0n), upto_zero(l),
                           sym(List<&2, M.Entry>, M.upto(lf, 0n), [], upto_zero(lf)))),
                 +y => tc_hid(tb, M.upto(l, hseq), z, hid, tc_upto(tb, l, hseq, htl), tc_upto(tb, lf, hseq, htf),
                         tr(Maybe<&2, Nat>, k => S.T(M.opt_eq(k, hid)), M.entry_id(l, hseq), M.head_id(M.upto(l, hseq)),
                           eid_upto(l, hseq, hcl), y), hqz))
      pfq_eq(from, t, el, get3(n3, from), gs, hseq, rs, asked,
        trans(List<&2, M.Entry>, M.upto(el, hseq), M.upto(l, hseq), z, upto_ext(p, l, hseq, hcl), hsame),
        le_trans(hseq, M.len(l), M.len(el), hcl, le_ext(p, l)), hgc,
        eq_sound(asked, t, eq_sym(t, asked, and_r(M.is_leader(r), Nat.is_eq(t, asked), hmine))))

def h8_rep_cont(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +hseq: Nat, +r: M.Reason, cont: Bool,
  +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  hc: S.T(S.imp(cont, S.imp(M.is_leader(M.role_of(nd)),
    PFq(from, M.Peer{Some{hseq}, M.peer_resync(M.peer_of(M.mem_of(nd), from))}, M.term_of(nd),
      M.ext(M.pending_of(nd), M.log_of(nd)), get3(place(self, nd, x1, x2), from), ggs(gh))))))
  -> H8Out(self, M.rep_cont(nd, gh, from, hseq, r, cont), x1, x2, rest):
  match cont:
    case True{}:
      h8_setp(self, nd, gh, from, M.Peer{Some{hseq}, M.peer_resync(M.peer_of(M.mem_of(nd), from))}, x1, x2, rest, w, hc)
    case False{}:
      h8_setp(self, nd, gh, from, M.Peer{None{}, M.is_behind(r) || M.is_diverged(r)}, x1, x2, rest, w,
        imp_yes(M.is_leader(M.role_of(nd)), True{}, Unit{}))

def h8_rep_ok(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat, +hseq: Nat, +r: M.Reason,
  +hid: Maybe<&2, Nat>, ok: Bool, +x1: M.Node, +x2: M.Node, +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest),
  +w7: FN(self, nd, gh, x1, x2, rest),
  +hm: S.T(S.imp(ok || M.is_behind(r), RQ(from, self, asked, ok, hseq, hid, place(self, nd, x1, x2), ggs(gh), gls(gh)))),
  +hmine: S.T(M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked)),
  +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))), +hal: S.T(AL(gls(gh), ggs(gh))), +hut: S.T(S.all_up_to_date(ggs(gh))))
  -> H8Out(self, M.rep_ok(self, nd, gh, from, hseq, r, hid, ok), x1, x2, rest):
  match ok:
    case True{}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +n3 = place(self, nd, x1, x2)
      +el = M.ext(M.pending_of(nd), M.log_of(nd))
      +hl = and_l(M.is_leader(M.role_of(nd)), Nat.is_eq(M.term_of(nd), asked), hmine)
      +x = {M.Peer{Some{hseq}, False{}} : M.Peer}
      +nd1 = M.set_peer_of(nd, from, x)
      h8_advance(self, nd1, gh, x1, x2, rest,
        h8_setp(self, nd, gh, from, x, x1, x2, rest, w,
          imp_yes(M.is_leader(M.role_of(nd)), PFq(from, x, M.term_of(nd), el, get3(n3, from), gs),
            pfq_ok(self, nd, from, asked, hseq, hid, False{}, x1, x2, gs, ls, hm, hmine))),
        setp_lead(nd, from, x, hl),
        tr(Nat, k => S.T(GL(gs, self, k)), M.term_of(nd), M.term_of(nd1),
          sym(Nat, M.term_of(nd1), M.term_of(nd), setp_term(nd, from, x)), hgl),
        hal, hut)
    case False{}:
      +gs = ggs(gh)
      +ls = gls(gh)
      +tb = gtb(gh)
      +n3 = place(self, nd, x1, x2)
      +el = M.ext(M.pending_of(nd), M.log_of(nd))
      +cc = M.can_continue(M.log_of(nd), hseq, hid)
      +cont = M.is_behind(r) && cc
      +rs = M.peer_resync(M.peer_of(M.mem_of(nd), from))
      +pf = PFq(from, M.Peer{Some{hseq}, rs}, M.term_of(nd), el, get3(n3, from), gs)
      h8_rep_cont(self, nd, gh, from, hseq, r, cont, x1, x2, rest, w,
        imp_from(cont, S.imp(M.is_leader(M.role_of(nd)), pf),
          +y => imp_yes(M.is_leader(M.role_of(nd)), pf,
            pfq_cont(self, nd, from, asked, hseq, hid, rs, x1, x2, tb, gs, ls,
              imp_e(M.is_behind(r), RQ(from, self, asked, False{}, hseq, hid, n3, gs, ls), hm, and_l(M.is_behind(r), cc, y)),
              hmine, and_r(M.is_behind(r), cc, y),
              ni_tc(self, nd, tb, ls, fb_ni(self, nd, tb, ls, x1, x2, rest, w7)),
              ni_tc(from, get3(n3, from), tb, ls, ni3(self, nd, tb, ls, x1, x2, rest, from, w7))))))

def h8_rep_higher(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, higher: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hm: S.T(S.imp(ok || M.is_behind(r), RQ(from, self, asked, ok, hseq, hid, place(self, nd, x1, x2), ggs(gh), gls(gh)))),
  +hmine: S.T(M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked)),
  +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))), +hal: S.T(AL(gls(gh), ggs(gh))), +hut: S.T(S.all_up_to_date(ggs(gh))),
  hh: S.T(S.imp(higher, Nat.is_le(M.term_of(nd), rterm))))
  -> H8Out(self, M.rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, higher), x1, x2, rest):
  match higher:
    case True{}:
      h8_bf(self, nd, gh, rterm, None{}, ok1, x1, x2, rest, w, hh)
    case False{}:
      h8_rep_ok(self, nd, gh, from, asked, hseq, r, hid, ok, x1, x2, rest, w, w7, hm, hmine, hgl, hal, hut)

def h8_rep_mine(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, mine: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hm: S.T(S.imp(ok || M.is_behind(r), RQ(from, self, asked, ok, hseq, hid, place(self, nd, x1, x2), ggs(gh), gls(gh)))),
  +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))), +hal: S.T(AL(gls(gh), ggs(gh))), +hut: S.T(S.all_up_to_date(ggs(gh))),
  hmn: S.T(S.imp(mine, M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked))))
  -> H8Out(self, M.rep_mine(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, mine), x1, x2, rest):
  match mine:
    case False{}:
      w
    case True{}:
      h8_rep_higher(self, nd, gh, from, asked, rterm, ok, r, hseq, hid, ok1, Nat.is_gt(rterm, M.term_of(nd)), x1, x2, rest,
        w, w7, hm, hmn, hgl, hal, hut,
        imp_from(Nat.is_gt(rterm, M.term_of(nd)), Nat.is_le(M.term_of(nd), rterm), +y => gt_le(rterm, M.term_of(nd), y)))

def h8_app_rep(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +from: M.Host, +asked: Nat, +rterm: Nat, +ok: Bool,
  +r: M.Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, +ok1: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hm: S.T(MF(M.AppRep{from, self, asked, rterm, ok, r, hseq, hid}, place(self, nd, x1, x2), ggs(gh), gls(gh))),
  +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))), +hal: S.T(AL(gls(gh), ggs(gh))), +hut: S.T(S.all_up_to_date(ggs(gh))))
  -> H8Out(self, M.on_app_rep(self, nd, gh, from, asked, rterm, ok, r, hseq, hid, ok1), x1, x2, rest):
  +mine = M.is_leader(M.role_of(nd)) && Nat.is_eq(M.term_of(nd), asked)
  h8_rep_mine(self, nd, gh, from, asked, rterm, ok, r, hseq, hid, ok1, mine, x1, x2, rest, w, w7, hm, hgl, hal, hut,
    imp_from(mine, mine, +y => y))

# One laptop's step
# - - - - - - - - -

def h8_handle(+self: M.Host, +nd: M.Node, +gh: M.Ghost, +inp: M.Inp, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(self, nd, gh, x1, x2, rest), +w7: FN(self, nd, gh, x1, x2, rest),
  +hgl: S.T(GL(ggs(gh), self, M.term_of(nd))), +hal: S.T(AL(gls(gh), ggs(gh))), +hpw: S.T(PW(ggs(gh))),
  +hb: S.T(BN(self, M.elect_of(nd), ggs(gh))), +hut: S.T(S.all_up_to_date(ggs(gh))))
  -> H8Out(self, M.handle(self, nd, gh, inp), x1, x2, rest):
  match inp:
    case M.Timeout{}:
      h8_timeout(self, nd, gh, x1, x2, rest, w)
    case M.Campaign{+ok_term, +ok_vote}:
      h8_campaign(self, nd, gh, ok_term, ok_vote, x1, x2, rest, w, w7, hal, hgl)
    case M.EndVote{+ok}:
      h8_endvote_go(self, nd, gh, ok, M.elect_of(nd), x1, x2, rest, w, w7, hb, hal, hpw, hut)
    case M.Send{+to, +k}:
      h8_send(self, nd, gh, to, k, x1, x2, rest, w, w7)
    case M.ClientWrite{+req}:
      h8_write(self, nd, gh, req, x1, x2, rest, w, w7)
    case M.ConfirmOk{}:
      h8_confirm(self, nd, gh, x1, x2, rest, w, hgl, hal, hut)
    case M.ConfirmFail{+ok}:
      h8_fail_go(self, nd, gh, ok, M.is_leader(M.role_of(nd)) && Bool.not(M.is_none_entry(M.pending_of(nd))),
        x1, x2, rest, w)
    case M.Advance{}:
      h8_lead_go(self, nd, gh, M.is_leader(M.role_of(nd)), x1, x2, rest, w,
        imp_from(M.is_leader(M.role_of(nd)), M.is_leader(M.role_of(nd)), +y => y), hgl, hal, hut)
    case M.StepDown{}:
      h8_stepdown_go(self, nd, gh, M.is_leader(M.role_of(nd)), x1, x2, rest, w)
    case M.NoAnswer{+to}:
      h8_noanswer_go(self, nd, gh, to, M.is_leader(M.role_of(nd)), x1, x2, rest, w)
    case M.Expire{}:
      h8_set_quiet(self, nd, gh, x1, x2, rest, w)
    case M.Crash{}:
      h8_crash(self, nd, gh, x1, x2, rest, w)

# a message, handled by the laptop it is sent to
def h8_recv(m: M.Msg, +nd: M.Node, +gh: M.Ghost, +ok1: Bool, +ok2: Bool, +x1: M.Node, +x2: M.Node,
  +rest: List<&2, M.Msg>, +w: H8(M.msg_to(m), nd, gh, x1, x2, rest), +w7: FN(M.msg_to(m), nd, gh, x1, x2, rest),
  +hm8: S.T(MF(m, place(M.msg_to(m), nd, x1, x2), ggs(gh), gls(gh))), +hm7: S.T(mok(gtb(gh), m)),
  +hgl: S.T(GL(ggs(gh), M.msg_to(m), M.term_of(nd))), +hal: S.T(AL(gls(gh), ggs(gh))),
  +hut: S.T(S.all_up_to_date(ggs(gh))))
  -> H8Out(M.msg_to(m), M.recv(M.msg_to(m), nd, gh, m, ok1, ok2), x1, x2, rest):
  match m:
    case M.VoteReq{+from, +to, +pre, +t, +clog}:
      h8_vote(to, nd, gh, from, pre, t, clog, ok1, ok2, x1, x2, rest, w, w7, hm8)
    case M.VoteRep{+from, +to, +pre, +asked, +t, +granted, +ldr}:
      h8_vote_rep_go(to, nd, gh, from, pre, asked, t, granted, ldr, ok1, M.elect_of(nd), x1, x2, rest, w)
    case M.AppReq{+from, +to, +t, +prev, +pid, +es, +resync, +base}:
      h8_append(to, nd, gh, from, t, prev, pid, es, base, resync, ok1, ok2, x1, x2, rest, w, w7, hm8, hm7, hgl)
    case M.AppRep{+from, +to, +asked, +t, +ok, +r, +hseq, +hid}:
      h8_app_rep(to, nd, gh, from, asked, t, ok, r, hseq, hid, ok1, x1, x2, rest, w, w7, hm8, hgl, hal, hut)

# Law 8 over whole states
# -----------------------

def INV8(s: M.St) -> Bool:
  M.St{+a, +b, +c, net, M.Ghost{+gs, +ls, cs, +tb}} = s
  F8B(N3{a, b, c}, gs, ls, cs, tb, net)

def n3_of(s: M.St) -> N3:
  M.St{a, b, c, net, gh} = s
  N3{a, b, c}

# the same invariant with another network
def f8_net(+n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>, +cs: List<&2, M.Commit>,
  +tb: List<&2, List<&2, M.Entry>>, +net: List<&2, M.Msg>, +rest: List<&2, M.Msg>, +w: S.T(F8B(n3, gs, ls, cs, tb, net)),
  h: S.T(MFS(rest, n3, gs, ls))) -> S.T(F8B(n3, gs, ls, cs, tb, rest)):
  f8b_mk(n3, gs, ls, cs, tb, rest, f8b_tf(n3, gs, ls, cs, tb, net, w), f8b_lfs(n3, gs, ls, cs, tb, net, w),
    f8b_gfs(n3, gs, ls, cs, tb, net, w), f8b_cfs(n3, gs, ls, cs, tb, net, w), f8b_nfs(n3, gs, ls, cs, tb, net, w), h)

# the state invariant, seen from the laptop that acts, with the network rest
def f8_j(+s: M.St, +n: M.Host, +rest: List<&2, M.Msg>, +w: S.T(INV8(s)),
  h: S.T(MFS(rest, n3_of(s), ggs(M.gh_of(s)), gls(M.gh_of(s)))))
  -> H8(n, M.get(s, n), M.gh_of(s), M.get(s, M.other1(n)), M.get(s, M.other2(n)), rest):
  match s n:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}} M.HA{}:
      f8_net(N3{a, b, c}, gs, ls, cs, tb, net, rest, w, h)
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}} M.HB{}:
      f8_net(N3{a, b, c}, gs, ls, cs, tb, net, rest, w, h)
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}} M.HC{}:
      f8_net(N3{a, b, c}, gs, ls, cs, tb, net, rest, w, h)

def place_get(+s: M.St, +n: M.Host)
  -> {place(n, M.get(s, n), M.get(s, M.other1(n)), M.get(s, M.other2(n))) == n3_of(s) : N3}:
  match s n:
    case M.St{a, b, c, net, gh} M.HA{}:
      {==}
    case M.St{a, b, c, net, gh} M.HB{}:
      {==}
    case M.St{a, b, c, net, gh} M.HC{}:
      {==}

def mfs_app(ms: List<&2, M.Msg>, +rest: List<&2, M.Msg>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +w1: S.T(MFS(ms, n3, gs, ls)), w2: S.T(MFS(rest, n3, gs, ls))) -> S.T(MFS(M.mapp(ms, rest), n3, gs, ls)):
  match ms:
    case Nil{}:
      w2
    case +m <> +r:
      and_i(MF(m, n3, gs, ls), MFS(M.mapp(r, rest), n3, gs, ls), and_l(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w1),
        mfs_app(r, rest, n3, gs, ls, and_r(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w1), w2))

# and back, once the laptop's step is done: its messages join the network
def f8_inv(+s: M.St, +n: M.Host, o: M.Out, +rest: List<&2, M.Msg>,
  +w: H8Out(n, o, M.get(s, M.other1(n)), M.get(s, M.other2(n)), rest)) -> S.T(INV8(M.run(s, n, o, rest))):
  match s n o:
    case M.St{a, +b, +c, net, gh0} M.HA{} M.Out{+nd, +msgs, M.Ghost{+gs, +ls, +cs, +tb}}:
      +n3 = {N3{nd, b, c} : N3}
      +wf = and_r(MFS(msgs, n3, gs, ls), F8B(n3, gs, ls, cs, tb, rest), w)
      f8_net(n3, gs, ls, cs, tb, rest, M.mapp(msgs, rest), wf,
        mfs_app(msgs, rest, n3, gs, ls, and_l(MFS(msgs, n3, gs, ls), F8B(n3, gs, ls, cs, tb, rest), w),
          f8b_mfs(n3, gs, ls, cs, tb, rest, wf)))
    case M.St{+a, b, +c, net, gh0} M.HB{} M.Out{+nd, +msgs, M.Ghost{+gs, +ls, +cs, +tb}}:
      +n3 = {N3{a, nd, c} : N3}
      +wf = and_r(MFS(msgs, n3, gs, ls), F8B(n3, gs, ls, cs, tb, rest), w)
      f8_net(n3, gs, ls, cs, tb, rest, M.mapp(msgs, rest), wf,
        mfs_app(msgs, rest, n3, gs, ls, and_l(MFS(msgs, n3, gs, ls), F8B(n3, gs, ls, cs, tb, rest), w),
          f8b_mfs(n3, gs, ls, cs, tb, rest, wf)))
    case M.St{+a, +b, c, net, gh0} M.HC{} M.Out{+nd, +msgs, M.Ghost{+gs, +ls, +cs, +tb}}:
      +n3 = {N3{a, b, nd} : N3}
      +wf = and_r(MFS(msgs, n3, gs, ls), F8B(n3, gs, ls, cs, tb, rest), w)
      f8_net(n3, gs, ls, cs, tb, rest, M.mapp(msgs, rest), wf,
        mfs_app(msgs, rest, n3, gs, ls, and_l(MFS(msgs, n3, gs, ls), F8B(n3, gs, ls, cs, tb, rest), w),
          f8b_mfs(n3, gs, ls, cs, tb, rest, wf)))

# the network: removing, picking out or copying a message keeps MFS
def mfs_remove(ms: List<&2, M.Msg>, i: Nat, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +w: S.T(MFS(ms, n3, gs, ls))) -> S.T(MFS(M.remove(ms, i), n3, gs, ls)):
  match ms i:
    case Nil{} j:
      Unit{}
    case +m <> +r 0n:
      and_r(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w)
    case +m <> +r 1n+j:
      and_i(MF(m, n3, gs, ls), MFS(M.remove(r, j), n3, gs, ls), and_l(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w),
        mfs_remove(r, j, n3, gs, ls, and_r(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w)))

def mmaybe8(m: Maybe<&2, M.Msg>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>) -> Bool:
  match m:
    case None{}:
      True{}
    case Some{x}:
      MF(x, n3, gs, ls)

def mfs_nth(ms: List<&2, M.Msg>, i: Nat, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  w: S.T(MFS(ms, n3, gs, ls))) -> S.T(mmaybe8(M.nth(ms, i), n3, gs, ls)):
  match ms i:
    case Nil{} j:
      Unit{}
    case +m <> +r 0n:
      and_l(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w)
    case +m <> +r 1n+j:
      mfs_nth(r, j, n3, gs, ls, and_r(MF(m, n3, gs, ls), MFS(r, n3, gs, ls), w))

def mfs_dup(+ms: List<&2, M.Msg>, m: Maybe<&2, M.Msg>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  hm: S.T(mmaybe8(m, n3, gs, ls)), w: S.T(MFS(ms, n3, gs, ls))) -> S.T(MFS(M.dup_go(ms, m), n3, gs, ls)):
  match m:
    case None{}:
      w
    case Some{+x}:
      and_i(MF(x, n3, gs, ls), MFS(ms, n3, gs, ls), hm, w)

def mfs_net(+s: M.St, w: S.T(INV8(s))) -> S.T(MFS(M.net_of(s), n3_of(s), ggs(M.gh_of(s)), gls(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}}:
      f8b_mfs(N3{a, b, c}, gs, ls, cs, tb, net, w)

def mfs_rm8(+s: M.St, +i: Nat, w: S.T(INV8(s)))
  -> S.T(MFS(M.remove(M.net_of(s), i), n3_of(s), ggs(M.gh_of(s)), gls(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}}:
      mfs_remove(net, i, N3{a, b, c}, gs, ls, f8b_mfs(N3{a, b, c}, gs, ls, cs, tb, net, w))

def mfs_nth8(+s: M.St, +i: Nat, w: S.T(INV8(s)))
  -> S.T(mmaybe8(M.nth(M.net_of(s), i), n3_of(s), ggs(M.gh_of(s)), gls(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}}:
      mfs_nth(net, i, N3{a, b, c}, gs, ls, f8b_mfs(N3{a, b, c}, gs, ls, cs, tb, net, w))

def mfs_dup8(+s: M.St, +i: Nat, w: S.T(INV8(s)))
  -> S.T(MFS(M.dup(M.net_of(s), i), n3_of(s), ggs(M.gh_of(s)), gls(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}}:
      +wn = f8b_mfs(N3{a, b, c}, gs, ls, cs, tb, net, w)
      mfs_dup(net, M.nth(net, i), N3{a, b, c}, gs, ls, mfs_nth(net, i, N3{a, b, c}, gs, ls, wn), wn)

def inv_utd2(+s: M.St, w: S.T(INV(s))) -> S.T(S.all_up_to_date(ggs(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}}:
      inv_utd(M.St{a, b, c, net, M.Ghost{gs, ls, cs, tb}}, w)

def f8_deliver(+s: M.St, +i: Nat, +ok1: Bool, +ok2: Bool, m: Maybe<&2, M.Msg>,
  hm8: S.T(mmaybe8(m, n3_of(s), ggs(M.gh_of(s)), gls(M.gh_of(s)))), hm7: S.T(mmaybe(m, gtb(M.gh_of(s)))),
  +w2: S.T(INV(s)), +w6: S.T(INV6(s)), +w7: S.T(INV7(s)), +w: S.T(INV8(s)))
  -> S.T(INV8(M.deliver(s, i, ok1, ok2, m))):
  match m:
    case None{}:
      w
    case Some{+x}:
      +n = M.msg_to(x)
      +nd = M.get(s, n)
      +gh = M.gh_of(s)
      +rest = M.remove(M.net_of(s), i)
      f8_inv(s, n, M.recv(n, nd, gh, x, ok1, ok2), rest,
        h8_recv(x, nd, gh, ok1, ok2, M.get(s, M.other1(n)), M.get(s, M.other2(n)), rest,
          f8_j(s, n, rest, w, mfs_rm8(s, i, w)), f7_j(s, n, rest, w7, mn_rm7(s, i, w7)),
          tr(N3, k => S.T(MF(x, k, ggs(gh), gls(gh))), n3_of(s), place(n, nd, M.get(s, M.other1(n)), M.get(s, M.other2(n))),
            sym(N3, place(n, nd, M.get(s, M.other1(n)), M.get(s, M.other2(n))), n3_of(s), place_get(s, n)), hm8),
          hm7,
          gl_of_vi(ggs(gh), n, M.term_of(nd), M.vote_of(nd), inv_vi(s, n, w2)),
          inv6_al(s, w6), inv_utd2(s, w2)))

def f8_setnet(+s: M.St, +l: List<&2, M.Msg>, +w: S.T(INV8(s)), h: S.T(MFS(l, n3_of(s), ggs(M.gh_of(s)), gls(M.gh_of(s)))))
  -> S.T(INV8(M.set_net(s, l))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}}:
      f8_net(N3{a, b, c}, gs, ls, cs, tb, net, l, w, h)

def f8_step(+s: M.St, ev: M.Ev, +w2: S.T(INV(s)), +w6: S.T(INV6(s)), +w7: S.T(INV7(s)), +w: S.T(INV8(s)))
  -> S.T(INV8(M.step(s, ev))):
  match ev:
    case M.Act{+n, +inp}:
      +nd = M.get(s, n)
      +gh = M.gh_of(s)
      f8_inv(s, n, M.handle(n, nd, gh, inp), M.net_of(s),
        h8_handle(n, nd, gh, inp, M.get(s, M.other1(n)), M.get(s, M.other2(n)), M.net_of(s),
          f8_j(s, n, M.net_of(s), w, mfs_net(s, w)), f7_j(s, n, M.net_of(s), w7, mn_net(s, w7)),
          gl_of_vi(ggs(gh), n, M.term_of(nd), M.vote_of(nd), inv_vi(s, n, w2)),
          inv6_al(s, w6), inv_pw2(s, w2), inv_bn(s, n, w6), inv_utd2(s, w2)))
    case M.Deliver{+i, +ok1, +ok2}:
      f8_deliver(s, i, ok1, ok2, M.nth(M.net_of(s), i), mfs_nth8(s, i, w), mn_nth7(s, i, w7), w2, w6, w7, w)
    case M.Drop{+i}:
      f8_setnet(s, M.remove(M.net_of(s), i), w, mfs_rm8(s, i, w))
    case M.Dup{+i}:
      f8_setnet(s, M.dup(M.net_of(s), i), w, mfs_dup8(s, i, w))

# laws 2, 6, 7 and 8 together, so one trace gives all four
def INV2678(+s: M.St) -> Bool:
  INV267(s) && INV8(s)

def inv2678_reach(-s: M.St, r: M.Reach<s>) -> S.T(INV2678(s)):
  match r:
    case M.RInit{e}:
      %e : S.T(INV2678(_))
      Unit{}
    case M.RStep{+p, r0, +ev, e}:
      %e : S.T(INV2678(_))
      +w = inv2678_reach(p, r0)
      +w267 = and_l(INV267(p), INV8(p), w)
      +w26 = and_l(INV26(p), INV7(p), w267)
      +wj = and_l(INV(p), INV6(p), w26)
      +we = and_r(INV(p), INV6(p), w26)
      +w7 = and_r(INV26(p), INV7(p), w267)
      +sp = M.step(p, ev)
      and_i(INV267(sp), INV8(sp),
        and_i(INV26(sp), INV7(sp), and_i(INV(sp), INV6(sp), j_step(p, ev, wj), e6_step(p, ev, we)), f7_step(p, ev, wj, we, w7)),
        f8_step(p, ev, wj, we, w7, and_r(INV267(p), INV8(p), w)))

# From the invariant to the law: a prefix below a log is a prefix of it
def prefix_of_suf(+p: List<&2, M.Entry>, +w: List<&2, M.Entry>, +h: S.T(suf(p, w))) -> S.T(S.is_prefix(p, w)):
  and_i(Nat.is_le(M.len(p), M.len(w)), S.same_log(p, M.upto(w, M.len(p))), suf_len(p, w, h),
    tr(List<&2, M.Entry>, k => S.T(S.same_log(p, k)), p, M.upto(w, M.len(p)),
      sym(List<&2, M.Entry>, M.upto(w, M.len(p)), p, suf_upto_eq(p, w, h)), same_log_refl(p)))

def ha_all(+t: Nat, +k: Nat, +p: List<&2, M.Entry>, +q1: M.Host, +q2: M.Host, ls: List<&2, M.LeaderRec>,
  +h: S.T(HA(p, t, ls))) -> S.T(S.holds_all(M.Commit{t, k, p, q1, q2}, ls)):
  match ls:
    case Nil{}:
      Unit{}
    case M.LeaderRec{+lh, +u, +w} <> +r:
      +c = {M.Commit{t, k, p, q1, q2} : M.Commit}
      +lr = {M.LeaderRec{lh, u, w} : M.LeaderRec}
      and_i(S.holds_commit(c, lr), S.holds_all(c, r),
        imp_from(Nat.is_lt(t, u), S.is_prefix(p, w),
          +y => prefix_of_suf(p, w, imp_e(Nat.is_lt(t, u), suf(p, w), and_l(S.imp(Nat.is_lt(t, u), suf(p, w)), HA(p, t, r), h), y))),
        ha_all(t, k, p, q1, q2, r, and_r(S.imp(Nat.is_lt(t, u), suf(p, w)), HA(p, t, r), h)))

def cfs_lhc(cs: List<&2, M.Commit>, +n3: N3, +gs: List<&2, M.Grant>, +ls: List<&2, M.LeaderRec>,
  +w: S.T(CFS(cs, n3, gs, ls))) -> S.T(S.leaders_hold_commits(cs, ls)):
  match cs:
    case Nil{}:
      Unit{}
    case M.Commit{+t, +k, +p, +q1, +q2} <> +r:
      +c = {M.Commit{t, k, p, q1, q2} : M.Commit}
      +e = (nonempty(p) && Nat.is_eq(M.head_epoch(p), t)) && HA(p, t, ls)
      +w0 = and_l(CF(c, n3, gs, ls), CFS(r, n3, gs, ls), w)
      +w1 = and_r(Bool.not(M.Host.eq(q1, q2)), HOLDSn(p, q1, t, get3(n3, q1), gs) && (HOLDSn(p, q2, t, get3(n3, q2), gs) && e), w0)
      +w2 = and_r(HOLDSn(p, q1, t, get3(n3, q1), gs), HOLDSn(p, q2, t, get3(n3, q2), gs) && e, w1)
      +w3 = and_r(HOLDSn(p, q2, t, get3(n3, q2), gs), e, w2)
      and_i(S.holds_all(c, ls), S.leaders_hold_commits(r, ls),
        ha_all(t, k, p, q1, q2, ls, and_r(nonempty(p) && Nat.is_eq(M.head_epoch(p), t), HA(p, t, ls), w3)),
        cfs_lhc(r, n3, gs, ls, and_r(CF(c, n3, gs, ls), CFS(r, n3, gs, ls), w)))

def l8_final(+s: M.St, +w: S.T(INV2678(s))) -> S.T(S.leaders_hold_commits(S.commits(s), S.leaders(s))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}}:
      +st = {M.St{a, b, c, net, M.Ghost{gs, ls, cs, tb}} : M.St}
      cfs_lhc(cs, N3{a, b, c}, gs, ls, f8b_cfs(N3{a, b, c}, gs, ls, cs, tb, net, and_r(INV267(st), INV8(st), w)))

# Law 9: no lap is counted twice
# ==============================
# Every record in the table has a top entry whose request id is in no entry
# below it: a leader writes only after checking its log for the id, and a new
# leader's empty entry has no id (HF, kept with the law 8 invariant). By law
# 7 every log is a chain of records, so no log has two writes with one id.

def hf_get(tb: List<&2, List<&2, M.Entry>>, i: Nat, +w: S.T(HF(tb))) -> S.T(HFe(tget(tb, i))):
  match tb i:
    case Nil{} j:
      Unit{}
    case +x <> +r 0n:
      and_l(HFe(x), HF(r), w)
    case +x <> +r 1n+j:
      hf_get(r, j, and_r(HFe(x), HF(r), w))

def ru_tc(+tb: List<&2, List<&2, M.Entry>>, l: List<&2, M.Entry>, +w: S.T(HF(tb)), +ht: S.T(TC(tb, l)))
  -> S.T(S.reqs_unique(l)):
  match l:
    case Nil{}:
      Unit{}
    case M.Entry{+e, +i, +k} <> +r:
      +x = {M.Entry{e, i, k} : M.Entry}
      and_i(S.req_fresh(k, r), S.reqs_unique(r),
        tr(List<&2, M.Entry>, z => S.T(HFe(z)), tget(tb, i), x <> r,
          sym(List<&2, M.Entry>, x <> r, tget(tb, i),
            leq_sound(x <> r, tget(tb, i), and_l(leq(x <> r, tget(tb, i)), TC(tb, r), ht))),
          hf_get(tb, i, w)),
        ru_tc(tb, r, w, and_r(leq(x <> r, tget(tb, i)), TC(tb, r), ht)))

def inv8_hf(+s: M.St, w: S.T(INV8(s))) -> S.T(HF(gtb(M.gh_of(s)))):
  match s:
    case M.St{+a, +b, +c, +net, M.Ghost{+gs, +ls, +cs, +tb}}:
      tf_hf(tb, ls, f8b_tf(N3{a, b, c}, gs, ls, cs, tb, net, w))

def l9_final(+s: M.St, +h: M.Host, +w: S.T(INV2678(s))) -> S.T(S.reqs_unique(M.log_of(M.get(s, h)))):
  +w8 = and_r(INV267(s), INV8(s), w)
  +w7 = and_r(INV26(s), INV7(s), and_l(INV267(s), INV8(s), w))
  ru_tc(gtb(M.gh_of(s)), M.log_of(M.get(s, h)), inv8_hf(s, w8), inv7_tc(s, h, w7))
