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
