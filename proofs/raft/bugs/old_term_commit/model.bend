# COPY of ../../model.bend with one old bug put back: a leader commits an
# entry of an earlier term once a majority holds it. Search for "OLD BUG" to
# find the change. The rest of the file is the same as the real model.
#
# The Raft rules of Apolloon, as a Bend model.
#
# This file models the consensus code in native/src/cluster/raft.rs,
# raft_replication.rs and log.rs for a fixed group of three laptops. Every
# function names the Rust it follows. LAWS.bend states what must hold;
# PROOF.bend proves it. README.md lists what is modeled and what is assumed.
#
# Shape of the model:
# - three laptops (Host), each a Node: Disk (what survives a restart) and
#   Mem (what a restart forgets);
# - the network, a bag of messages: any message can be delivered, dropped,
#   duplicated, or left waiting, in any order;
# - one step is one event (Ev): a laptop acting on its own (a timer, a write,
#   a crash), or the network delivering, dropping or duplicating a message;
# - every disk write the Rust code can fail at carries a flag in the event
#   (True: the write went through, False: the disk refused it);
# - ghost history (Ghost) that the code never reads: every vote ever given,
#   every leader per term, every commit, and every log entry ever made.
#
# Logs are lists with the newest entry first. An entry's seq is its place
# counted from the oldest (1, 2, ...), so the head's seq is the length.

import Base

# Types
# =====

type Host is Data:
  HA{}
  HB{}
  HC{}

type Role is Data:
  Follower{}
  Candidate{}
  Leader{}

# setting "cluster_voted_for": one slot "term:host"
type Vote is Data:
  NoVote{}
  Voted{term: Nat, host: Host}

# a client write carries its request id (forwarded_writes); a new leader's
# first entry ("cluster.newLeader") carries none
type EKind is Data:
  NewLeader{}
  Write{req: Nat}

# replication_log row: epoch (the term it was made in), id, and what it does
type Entry is Data:
  Entry{epoch: Nat, id: Nat, kind: EKind}

# raft::Progress: what the leader knows about one follower
type Peer is Data:
  Peer{mseq: Maybe<&2, Nat>, resync: Bool}

# run_election's progress: idle, asking for pre-votes, or asking for votes
type Elect is Data:
  Idle{}
  PreVoting{term: Nat, granted: Nat, leads: Bool}
  Voting{term: Nat, voters: List<&2, Host>}

# what survives a restart: settings cluster_epoch and cluster_voted_for, and
# the replication log
type Disk is Data:
  Disk{term: Nat, vote: Vote, log: List<&2, Entry>}

# raft::State, the part that matters here; pa, pb, pc are the leader's
# Progress for each laptop (its own is unused)
type Mem is Data:
  Mem{role: Role, leader: Maybe<&2, Host>, fresh: Bool, committed: Nat,
      pending: Maybe<&2, Entry>, elect: Elect, pa: Peer, pb: Peer, pc: Peer}

type Node is Data:
  Node{disk: Disk, mem: Mem}

# the reasons handle_append gives for a refusal
type Reason is Data:
  NoReason{}
  Behind{}
  Diverged{}
  StaleTerm{}
  TermNotStored{}
  Resyncing{}

# The messages. Fields marked ghost are never read by the code being
# modeled: VoteReq.clog is the candidate's log, of which the voter reads only
# the head (lastSeq, lastTerm); AppReq.base is the leader's log up to
# prevSeq, of which the follower reads only prevSeq and prevId.
type Msg is Data:
  VoteReq{from: Host, to: Host, pre: Bool, term: Nat, clog: List<&2, Entry>}
  VoteRep{from: Host, to: Host, pre: Bool, asked: Nat, term: Nat, granted: Bool,
          leader: Maybe<&2, Host>}
  AppReq{from: Host, to: Host, term: Nat, prev_seq: Nat, prev_id: Maybe<&2, Nat>,
         entries: List<&2, Entry>, resync: Bool, base: List<&2, Entry>}
  AppRep{from: Host, to: Host, asked: Nat, term: Nat, ok: Bool, reason: Reason,
         head_seq: Nat, head_id: Maybe<&2, Nat>}

# Ghost history
# - Grant: a vote given (also a candidate's vote for itself), with the voter's
#   log and the candidate's log the decision was made on;
# - LeaderRec: a laptop that won an election, with its log at that moment;
# - Commit: an advance of the commit index: the committed prefix of the
#   leader's log, its term, and the two laptops the leader counted;
# - table: every entry ever made, as the log it was made on top of (newest
#   first, the entry itself at the head); entry ids are places in this list.
type Grant is Data:
  Grant{voter: Host, term: Nat, cand: Host, vlog: List<&2, Entry>, clog: List<&2, Entry>}

type LeaderRec is Data:
  LeaderRec{host: Host, term: Nat, wlog: List<&2, Entry>}

type Commit is Data:
  Commit{term: Nat, seq: Nat, prefix: List<&2, Entry>, q1: Host, q2: Host}

type Ghost is Data:
  Ghost{grants: List<&2, Grant>, leaders: List<&2, LeaderRec>,
        commits: List<&2, Commit>, table: List<&2, List<&2, Entry>>}

type St is Data:
  St{a: Node, b: Node, c: Node, net: List<&2, Msg>, gh: Ghost}

# What a laptop does on its own. Flags are disk writes: True went through.
type Inp is Data:
  Timeout{}                                # tick: election timer ran out
  Campaign{ok_term: Bool, ok_vote: Bool}   # run_election after the pre-votes
  EndVote{ok_entry: Bool}                  # run_election after the votes
  Send{to: Host, k: Nat}                   # replicate_to: one append round
  ClientWrite{req: Nat}                    # a write is prepared (confirm)
  ConfirmOk{}                              # the leader stores its write
  ConfirmFail{ok_term: Bool}               # commit timeout: step down, term+1
  Advance{}                                # advance_commit
  StepDown{}                               # tick: no majority for too long
  NoAnswer{to: Host}                         # an append got no answer
  Expire{}                                 # the leader went quiet too long
  Crash{}                                  # power off, then on again

type Ev is Data:
  Act{n: Host, inp: Inp}
  Deliver{i: Nat, ok1: Bool, ok2: Bool}
  Drop{i: Nat}
  Dup{i: Nat}

# What a laptop's handler returns: its new state, the messages it sends, and
# the ghost history after it.
type Out is Data:
  Out{node: Node, msgs: List<&2, Msg>, gh: Ghost}

# Small helpers
# =============

def Host.eq(a: Host, b: Host) -> Bool:
  match a b:
    case HA{} HA{}:
      True{}
    case HB{} HB{}:
      True{}
    case HC{} HC{}:
      True{}
    case x y:
      False{}

def opt_eq(a: Maybe<&2, Nat>, b: Maybe<&2, Nat>) -> Bool:
  match a b:
    case None{} None{}:
      True{}
    case Some{x} Some{y}:
      Nat.is_eq(x, y)
    case x y:
      False{}

def is_some_host(m: Maybe<&2, Host>) -> Bool:
  match m:
    case None{}:
      False{}
    case Some{h}:
      True{}

def is_leader(r: Role) -> Bool:
  match r:
    case Leader{}:
      True{}
    case o:
      False{}

def is_follower(r: Role) -> Bool:
  match r:
    case Follower{}:
      True{}
    case o:
      False{}

def is_candidate(r: Role) -> Bool:
  match r:
    case Candidate{}:
      True{}
    case o:
      False{}

def other1(h: Host) -> Host:
  match h:
    case HA{}:
      HB{}
    case HB{}:
      HA{}
    case HC{}:
      HA{}

def other2(h: Host) -> Host:
  match h:
    case HA{}:
      HC{}
    case HB{}:
      HC{}
    case HC{}:
      HB{}

def mid(+a: Nat, +b: Nat, +c: Nat) -> Nat:
  Nat.max(Nat.min(a, b), Nat.min(Nat.max(a, b), c))

# Logs (log.rs)
# =============

def len(xs: List<&2, Entry>) -> Nat:
  match xs:
    case Nil{}:
      0n
    case h <> t:
      1n+len(t)

# head(): the newest entry's epoch (0 for an empty log)
def head_epoch(xs: List<&2, Entry>) -> Nat:
  match xs:
    case Nil{}:
      0n
    case Entry{e, i, k} <> t:
      e

def head_id(xs: List<&2, Entry>) -> Maybe<&2, Nat>:
  match xs:
    case Nil{}:
      None{}
    case Entry{e, i, k} <> t:
      Some{i}

# the entry with this seq (SELECT ... WHERE seq=?)
def entry_at(+xs: List<&2, Entry>, +s: Nat) -> Maybe<&2, Entry>:
  match xs:
    case Nil{}:
      None{}
    case h <> t:
      Bool.pick(Maybe<&2, Entry>, Nat.is_eq(1n+len(t), s), Some{h}, entry_at(t, s))

def m_id(m: Maybe<&2, Entry>) -> Maybe<&2, Nat>:
  match m:
    case None{}:
      None{}
    case Some{Entry{e, i, k}}:
      Some{i}

def m_epoch(m: Maybe<&2, Entry>) -> Maybe<&2, Nat>:
  match m:
    case None{}:
      None{}
    case Some{Entry{e, i, k}}:
      Some{e}

# entry_id and entry_term
def entry_id(+xs: List<&2, Entry>, +s: Nat) -> Maybe<&2, Nat>:
  m_id(entry_at(xs, s))

def entry_term(+xs: List<&2, Entry>, +s: Nat) -> Maybe<&2, Nat>:
  m_epoch(entry_at(xs, s))

# the log up to seq s (the newest s entries dropped from the top)
def upto(+xs: List<&2, Entry>, +s: Nat) -> List<&2, Entry>:
  match xs:
    case Nil{}:
      Nil{}
    case h <> t:
      Bool.pick(List<&2, Entry>, Nat.is_le(1n+len(t), s), h <> t, upto(t, s))

# the entries with seq above p (entries_after)
def above(+xs: List<&2, Entry>, +p: Nat) -> List<&2, Entry>:
  match xs:
    case Nil{}:
      Nil{}
    case h <> t:
      Bool.pick(List<&2, Entry>, Nat.is_gt(1n+len(t), p), h <> above(t, p), Nil{})

def is_req(+r: Nat, k: EKind) -> Bool:
  match k:
    case NewLeader{}:
      False{}
    case Write{q}:
      Nat.is_eq(q, r)

# forwarded_result: the log already holds a write with this request id
def has_req(xs: List<&2, Entry>, +r: Nat) -> Bool:
  match xs:
    case Nil{}:
      False{}
    case Entry{e, i, k} <> t:
      is_req(r, k) || has_req(t, r)

# the leader's log with the write it is sending round on top
def ext(p: Maybe<&2, Entry>, xs: List<&2, Entry>) -> List<&2, Entry>:
  match p:
    case None{}:
      xs
    case Some{e}:
      e <> xs

# Ghost table: entry ids are places in it
def tlen(t: List<&2, List<&2, Entry>>) -> Nat:
  match t:
    case Nil{}:
      0n
    case h <> r:
      1n+tlen(r)

def tadd(t: List<&2, List<&2, Entry>>, x: List<&2, Entry>) -> List<&2, List<&2, Entry>>:
  match t:
    case Nil{}:
      [x]
    case h <> r:
      h <> tadd(r, x)

# A new entry: its id is the next free place in the table, and the table
# remembers the log it was made on top of.
def fresh_id(gh: Ghost) -> Nat:
  Ghost{gs, ls, cs, tb} = gh
  tlen(tb)

def add_entry(gh: Ghost, x: List<&2, Entry>) -> Ghost:
  Ghost{gs, ls, cs, tb} = gh
  Ghost{gs, ls, cs, tadd(tb, x)}

def add_grant(gh: Ghost, g: Grant) -> Ghost:
  Ghost{gs, ls, cs, tb} = gh
  Ghost{g <> gs, ls, cs, tb}

def add_leader(gh: Ghost, l: LeaderRec) -> Ghost:
  Ghost{gs, ls, cs, tb} = gh
  Ghost{gs, l <> ls, cs, tb}

def add_commit(gh: Ghost, c: Commit) -> Ghost:
  Ghost{gs, ls, cs, tb} = gh
  Ghost{gs, ls, c <> cs, tb}

# Node accessors
# ==============

def term_of(nd: Node) -> Nat:
  Node{Disk{t, v, l}, m} = nd
  t

def vote_of(nd: Node) -> Vote:
  Node{Disk{t, v, l}, m} = nd
  v

def log_of(nd: Node) -> List<&2, Entry>:
  Node{Disk{t, v, l}, m} = nd
  l

def disk_of(nd: Node) -> Disk:
  Node{d, m} = nd
  d

def role_of(nd: Node) -> Role:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  r

def committed_of(nd: Node) -> Nat:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  c

def pending_of(nd: Node) -> Maybe<&2, Entry>:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  p

def elect_of(nd: Node) -> Elect:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  e

def mem_of(nd: Node) -> Mem:
  Node{d, m} = nd
  m

def leader_of(nd: Node) -> Maybe<&2, Host>:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  ld

def peer_match(x: Peer) -> Maybe<&2, Nat>:
  Peer{m, r} = x
  m

def peer_resync(x: Peer) -> Bool:
  Peer{m, r} = x
  r

def peer_of(m: Mem, h: Host) -> Peer:
  Mem{r, ld, f, c, p, e, pa, pb, pc} = m
  match h:
    case HA{}:
      pa
    case HB{}:
      pb
    case HC{}:
      pc

def set_peer(m: Mem, h: Host, x: Peer) -> Mem:
  Mem{r, ld, f, c, p, e, pa, pb, pc} = m
  match h:
    case HA{}:
      Mem{r, ld, f, c, p, e, x, pb, pc}
    case HB{}:
      Mem{r, ld, f, c, p, e, pa, x, pc}
    case HC{}:
      Mem{r, ld, f, c, p, e, pa, pb, x}

def match_or0(x: Peer) -> Nat:
  Peer{m, r} = x
  match m:
    case None{}:
      0n
    case Some{v}:
      v

# State::alive: a leader, or a known leader heard from within the timeout
def alive(m: Mem) -> Bool:
  Mem{r, ld, f, c, p, e, pa, pb, pc} = m
  is_leader(r) || (is_some_host(ld) && f)

def new_peer() -> Peer:
  Peer{None{}, False{}}

# what a restart leaves in memory (State::new)
def fresh_mem() -> Mem:
  Mem{Follower{}, None{}, False{}, 0n, None{}, Idle{}, new_peer(), new_peer(), new_peer()}

# Disk writes
# ===========

# set_term: False when the term could not be stored. (When the term is
# already t the Rust writes nothing; writing t again is the same state.)
def set_term(nd: Node, t: Nat, ok: Bool) -> Node:
  Node{Disk{+term, +vote, +log}, +mem} = nd
  Bool.pick(Node, ok, Node{Disk{t, vote, log}, mem}, Node{Disk{term, vote, log}, mem})

# record_vote: stores "term:host" in the one vote slot, unless the disk refuses
def record_vote(nd: Node, t: Nat, h: Host, ok: Bool) -> Node:
  Node{Disk{+term, +vote, +log}, +mem} = nd
  Bool.pick(Node, ok, Node{Disk{term, Voted{t, h}, log}, mem}, Node{Disk{term, vote, log}, mem})

# voted_for(term)
def voted_for(v: Vote, +t: Nat) -> Maybe<&2, Host>:
  match v:
    case NoVote{}:
      None{}
    case Voted{vt, h}:
      Bool.pick(Maybe<&2, Host>, Nat.is_eq(vt, t), Some{h}, None{})

# Roles (change_role, become_follower)
# ====================================

def fresh_after(ld: Maybe<&2, Host>, f: Bool) -> Bool:
  match ld:
    case None{}:
      f
    case Some{h}:
      True{}

# change_role(Follower, leader): always allowed. A known leader is heard from
# now; a leader stepping down forgets its followers' progress.
def to_follower(nd: Node, +ld: Maybe<&2, Host>) -> Node:
  Node{d, Mem{+r, ld0, f, c, p, e, +pa, +pb, +pc}} = nd
  Node{d, Mem{Follower{}, ld, fresh_after(ld, f), c, None{}, e,
              Bool.pick(Peer, is_leader(r), new_peer(), pa),
              Bool.pick(Peer, is_leader(r), new_peer(), pb),
              Bool.pick(Peer, is_leader(r), new_peer(), pc)}}

# become_follower: set_term (its failure ignored), then change_role
def become_follower(nd: Node, t: Nat, ld: Maybe<&2, Host>, ok: Bool) -> Node:
  to_follower(set_term(nd, t, ok), ld)

# change_role(Candidate, None), from Follower
def to_candidate(nd: Node) -> Node:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  Node{d, Mem{Candidate{}, None{}, f, c, None{}, e, pa, pb, pc}}

# change_role(Leader, None), from Candidate: leads, commits nothing yet, and
# appends an empty "cluster.newLeader" entry of its term (append_empty; its
# failure is ignored, so ok_entry False leaves the log as it was).
def to_leader(+self: Host, nd: Node, +gh: Ghost, ok_entry: Bool) -> Out:
  Node{Disk{+t, +v, +l}, Mem{r, ld, f, c, p, +e, pa, pb, pc}} = nd
  +id = fresh_id(gh)
  +gh1 = add_leader(gh, LeaderRec{self, t, l})
  +mem = {Mem{Leader{}, Some{self}, True{}, 0n, None{}, e, new_peer(), new_peer(), new_peer()} : Mem}
  Bool.pick(Out, ok_entry,
    Out{Node{Disk{t, v, Entry{t, id, NewLeader{}} <> l}, mem}, [],
        add_entry(gh1, Entry{t, id, NewLeader{}} <> l)},
    Out{Node{Disk{t, v, l}, mem}, [], gh1})

# Votes (handle_vote)
# ===================

# up_to_date = lastTerm > head.epoch || (lastTerm == head.epoch && lastSeq >= head.seq)
def up_to_date(+lt: Nat, +ls: Nat, +xs: List<&2, Entry>) -> Bool:
  Nat.is_gt(lt, head_epoch(xs)) || (Nat.is_eq(lt, head_epoch(xs)) && Nat.is_ge(ls, len(xs)))

def refuse(self: Host, from: Host, pre: Bool, asked: Nat, term: Nat) -> Msg:
  VoteRep{self, from, pre, asked, term, False{}, None{}}

# the vote counts only once it is on disk (record_vote), in the term asked
def vote_store(+self: Host, +nd: Node, gh: Ghost, +from: Host, +asked: Nat,
  +clog: List<&2, Entry>, stored: Bool) -> Out:
  match stored:
    case False{}:
      Out{nd, [refuse(self, from, False{}, asked, term_of(nd))], gh}
    case True{}:
      Out{record_vote(nd, asked, from, True{}),
          [VoteRep{self, from, False{}, asked, asked, True{}, None{}}],
          add_grant(gh, Grant{self, asked, from, log_of(nd), clog})}

def vote_check(+self: Host, +nd: Node, gh: Ghost, +from: Host, +asked: Nat,
  +clog: List<&2, Entry>, ok2: Bool, can: Bool) -> Out:
  match can:
    case False{}:
      Out{nd, [refuse(self, from, False{}, asked, term_of(nd))], gh}
    case True{}:
      vote_store(self, nd, gh, from, asked, clog, ok2 && Nat.is_eq(term_of(nd), asked))

# no vote in this term yet, or the vote went to this same candidate
def vote_free(v: Maybe<&2, Host>, +from: Host) -> Bool:
  match v:
    case None{}:
      True{}
    case Some{h}:
      Host.eq(h, from)

def vote_stale(+self: Host, +nd: Node, gh: Ghost, +from: Host, +asked: Nat,
  +clog: List<&2, Entry>, ok1: Bool, ok2: Bool, utd: Bool, stale: Bool) -> Out:
  match stale:
    case True{}:
      Out{nd, [refuse(self, from, False{}, asked, term_of(nd))], gh}
    case False{}:
      # asked > term: become_follower(asked); its set_term may fail
      +nd1 = Bool.pick(Node, Nat.is_gt(asked, term_of(nd)), become_follower(nd, asked, None{}, ok1), nd)
      vote_check(self, nd1, gh, from, asked, clog, ok2,
        utd && vote_free(voted_for(vote_of(nd1), asked), from))

# (the candidate is a member: every Host is one of the three laptops)
def vote_pre(+self: Host, +nd: Node, gh: Ghost, +from: Host, pre: Bool, +asked: Nat,
  +clog: List<&2, Entry>, ok1: Bool, ok2: Bool) -> Out:
  match pre:
    case True{}:
      # a pre-vote: granted iff up to date and asked > term; changes nothing
      Out{nd, [VoteRep{self, from, True{}, asked, term_of(nd),
                       up_to_date(head_epoch(clog), len(clog), log_of(nd))
                         && Nat.is_gt(asked, term_of(nd)), None{}}], gh}
    case False{}:
      vote_stale(self, nd, gh, from, asked, clog, ok1, ok2,
        up_to_date(head_epoch(clog), len(clog), log_of(nd)), Nat.is_lt(asked, term_of(nd)))

def vote_alive(+self: Host, +nd: Node, gh: Ghost, +from: Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, Entry>, ok1: Bool, ok2: Bool, live: Bool, ld: Maybe<&2, Host>) -> Out:
  match live ld:
    case True{} Some{l}:
      Out{nd, [VoteRep{self, from, pre, asked, term_of(nd), False{}, Some{l}}], gh}
    case live ld:
      vote_pre(self, nd, gh, from, pre, asked, clog, ok1, ok2)

# handle_vote: a live leader known here answers with it and changes nothing
def handle_vote(+self: Host, nd: Node, gh: Ghost, +from: Host, +pre: Bool, +asked: Nat,
  +clog: List<&2, Entry>, ok1: Bool, ok2: Bool) -> Out:
  Node{+d, +m} = nd
  Mem{r, +ld, f, c, p, e, pa, pb, pc} = m
  vote_alive(self, Node{d, m}, gh, from, pre, asked, clog, ok1, ok2, alive(m), ld)

# Node setters
# ============

def set_elect(nd: Node, x: Elect) -> Node:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  Node{d, Mem{r, ld, f, c, p, x, pa, pb, pc}}

def set_pending(nd: Node, x: Maybe<&2, Entry>) -> Node:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  Node{d, Mem{r, ld, f, c, x, e, pa, pb, pc}}

def set_committed(nd: Node, x: Nat) -> Node:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  Node{d, Mem{r, ld, f, x, p, e, pa, pb, pc}}

def set_log(nd: Node, x: List<&2, Entry>) -> Node:
  Node{Disk{t, v, l}, m} = nd
  Node{Disk{t, v, x}, m}

def set_peer_of(nd: Node, h: Host, x: Peer) -> Node:
  Node{d, m} = nd
  Node{d, set_peer(m, h, x)}

def set_contact(nd: Node, h: Host) -> Node:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  Node{d, Mem{r, Some{h}, True{}, c, p, e, pa, pb, pc}}

def set_quiet(nd: Node) -> Node:
  Node{d, Mem{r, ld, f, c, p, e, pa, pb, pc}} = nd
  Node{d, Mem{r, ld, False{}, c, p, e, pa, pb, pc}}

def is_idle(e: Elect) -> Bool:
  match e:
    case Idle{}:
      True{}
    case o:
      False{}

def is_none_nat(m: Maybe<&2, Nat>) -> Bool:
  match m:
    case None{}:
      True{}
    case Some{x}:
      False{}

def is_none_entry(m: Maybe<&2, Entry>) -> Bool:
  match m:
    case None{}:
      True{}
    case Some{x}:
      False{}

def hlen(xs: List<&2, Host>) -> Nat:
  match xs:
    case Nil{}:
      0n
    case h <> t:
      1n+hlen(t)

def app(xs: List<&2, Entry>, ys: List<&2, Entry>) -> List<&2, Entry>:
  match xs:
    case Nil{}:
      ys
    case h <> t:
      h <> app(t, ys)

def mapp(xs: List<&2, Msg>, ys: List<&2, Msg>) -> List<&2, Msg>:
  match xs:
    case Nil{}:
      ys
    case h <> t:
      h <> mapp(t, ys)

def skip(nd: Node, gh: Ghost) -> Out:
  Out{nd, [], gh}

# Elections (tick, run_election, ask_for_votes)
# =============================================

def vote_reqs(+self: Host, +pre: Bool, +t: Nat, +clog: List<&2, Entry>) -> List<&2, Msg>:
  [VoteReq{self, other1(self), pre, t, clog}, VoteReq{self, other2(self), pre, t, clog}]

# tick: the election timer ran out and no election runs (a leader has none);
# run_election asks for pre-votes at term+1 (vote_request(true, term()+1))
def timeout_go(+self: Host, +nd: Node, gh: Ghost, busy: Bool) -> Out:
  match busy:
    case True{}:
      skip(nd, gh)
    case False{}:
      Out{set_elect(nd, PreVoting{1n+term_of(nd), 0n, False{}}),
          vote_reqs(self, True{}, 1n+term_of(nd), log_of(nd)), gh}

def on_timeout(+self: Host, +nd: Node, gh: Ghost) -> Out:
  timeout_go(self, nd, gh, is_leader(role_of(nd)) || Bool.not(is_idle(elect_of(nd))))

def campaign_vote(+self: Host, +nd: Node, gh: Ghost, ok_vote: Bool) -> Out:
  match ok_vote:
    case False{}:
      skip(nd, gh)
    case True{}:
      Out{set_elect(to_candidate(record_vote(nd, term_of(nd), self, True{})), Voting{term_of(nd), []}),
          vote_reqs(self, False{}, term_of(nd), log_of(nd)),
          add_grant(gh, Grant{self, term_of(nd), self, log_of(nd), log_of(nd)})}

# run_election, after the pre-votes: term+1 and a vote for itself, both on
# disk, or no election (set_term(term+1) can only succeed by writing)
def campaign_store(+self: Host, +nd: Node, gh: Ghost, ok_term: Bool, ok_vote: Bool) -> Out:
  match ok_term:
    case False{}:
      skip(nd, gh)
    case True{}:
      campaign_vote(self, set_term(nd, 1n+term_of(nd), True{}), gh, ok_vote)

def campaign_run(+self: Host, +nd: Node, gh: Ghost, ok_term: Bool, ok_vote: Bool, go: Bool) -> Out:
  match go:
    case False{}:
      skip(nd, gh)
    case True{}:
      campaign_store(self, nd, gh, ok_term, ok_vote)

# could_run = Follower and no live leader; then pre.granted + 1 >= majority
def campaign_go(+self: Host, +nd: Node, gh: Ghost, ok_term: Bool, ok_vote: Bool, e: Elect) -> Out:
  match e:
    case PreVoting{t, g, leads}:
      +nd0 = nd
      campaign_run(self, set_elect(nd0, Idle{}), gh, ok_term, ok_vote,
        (is_follower(role_of(nd0)) && Bool.not(alive(mem_of(nd0))))
          && (Bool.not(leads) && Nat.is_ge(1n+g, 2n)))
    case o:
      skip(nd, gh)

def on_campaign(+self: Host, +nd: Node, gh: Ghost, ok_term: Bool, ok_vote: Bool) -> Out:
  campaign_go(self, nd, gh, ok_term, ok_vote, elect_of(nd))

# run_election, after the votes: won only while still Candidate in the same
# term with votes + 1 >= majority; else a Candidate goes back to Follower
def endvote_won(+self: Host, +nd: Node, gh: Ghost, ok: Bool, won: Bool, cand: Bool) -> Out:
  match won:
    case True{}:
      to_leader(self, nd, gh, ok)
    case False{}:
      Out{Bool.pick(Node, cand, to_follower(nd, None{}), nd), [], gh}

def endvote_go(+self: Host, +nd: Node, gh: Ghost, ok: Bool, e: Elect) -> Out:
  match e:
    case Voting{t, vs}:
      +nd0 = nd
      +cand = is_candidate(role_of(nd0)) && Nat.is_eq(term_of(nd0), t)
      endvote_won(self, set_elect(nd0, Idle{}), gh, ok, cand && Nat.is_ge(1n+hlen(vs), 2n), cand)
    case o:
      skip(nd, gh)

def on_endvote(+self: Host, +nd: Node, gh: Ghost, ok: Bool) -> Out:
  endvote_go(self, nd, gh, ok, elect_of(nd))

# ask_for_votes, one answer: another laptop that leads (with a term at least
# this one's) or a higher term makes this one a follower; else a granted
# answer counts. Pre-votes are counted, votes are named.
def leads_other(+self: Host, l: Maybe<&2, Host>) -> Bool:
  match l:
    case None{}:
      False{}
    case Some{h}:
      Bool.not(Host.eq(h, self))

def prerep_count(+nd: Node, gh: Ghost, +rterm: Nat, granted: Bool, ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, higher: Bool) -> Out:
  match higher:
    case True{}:
      Out{become_follower(nd, rterm, None{}, ok1), [], gh}
    case False{}:
      Out{set_elect(nd, PreVoting{t, Bool.pick(Nat, granted, 1n+g, g), leads}), [], gh}

def prerep_leads(+nd: Node, gh: Ghost, +rterm: Nat, granted: Bool, ok1: Bool,
  +t: Nat, +g: Nat, +leads: Bool, someone: Bool) -> Out:
  match someone:
    case True{}:
      Out{set_elect(become_follower(nd, rterm, None{}, ok1), PreVoting{t, g, True{}}), [], gh}
    case False{}:
      prerep_count(nd, gh, rterm, granted, ok1, t, g, leads, Nat.is_gt(rterm, term_of(nd)))

def prerep_mine(+self: Host, +nd: Node, gh: Ghost, +rterm: Nat, granted: Bool,
  +ldr: Maybe<&2, Host>, ok1: Bool, +t: Nat, +g: Nat, +leads: Bool, mine: Bool) -> Out:
  match mine:
    case False{}:
      skip(nd, gh)
    case True{}:
      prerep_leads(nd, gh, rterm, granted, ok1, t, g, leads,
        leads_other(self, ldr) && Nat.is_ge(rterm, term_of(nd)))

def voterep_count(+nd: Node, gh: Ghost, +from: Host, +rterm: Nat, granted: Bool, ok1: Bool,
  +t: Nat, +vs: List<&2, Host>, higher: Bool) -> Out:
  match higher:
    case True{}:
      Out{become_follower(nd, rterm, None{}, ok1), [], gh}
    case False{}:
      Out{set_elect(nd, Voting{t, Bool.pick(List<&2, Host>, granted, from <> vs, vs)}), [], gh}

def voterep_leads(+nd: Node, gh: Ghost, +from: Host, +rterm: Nat, granted: Bool, ok1: Bool,
  +t: Nat, +vs: List<&2, Host>, someone: Bool) -> Out:
  match someone:
    case True{}:
      Out{become_follower(nd, rterm, None{}, ok1), [], gh}
    case False{}:
      voterep_count(nd, gh, from, rterm, granted, ok1, t, vs, Nat.is_gt(rterm, term_of(nd)))

def voterep_mine(+self: Host, +nd: Node, gh: Ghost, +from: Host, +rterm: Nat, granted: Bool,
  +ldr: Maybe<&2, Host>, ok1: Bool, +t: Nat, +vs: List<&2, Host>, mine: Bool) -> Out:
  match mine:
    case False{}:
      skip(nd, gh)
    case True{}:
      voterep_leads(nd, gh, from, rterm, granted, ok1, t, vs,
        leads_other(self, ldr) && Nat.is_ge(rterm, term_of(nd)))

# an answer counts only in the round it answers (same kind, same term)
def on_vote_rep_go(+self: Host, +nd: Node, gh: Ghost, +from: Host, +pre: Bool, +asked: Nat,
  +rterm: Nat, granted: Bool, +ldr: Maybe<&2, Host>, ok1: Bool, e: Elect) -> Out:
  match e:
    case Idle{}:
      skip(nd, gh)
    case PreVoting{t, g, leads}:
      +t0 = t
      prerep_mine(self, nd, gh, rterm, granted, ldr, ok1, t0, g, leads, pre && Nat.is_eq(asked, t0))
    case Voting{t, vs}:
      +t0 = t
      voterep_mine(self, nd, gh, from, rterm, granted, ldr, ok1, t0, vs,
        Bool.not(pre) && Nat.is_eq(asked, t0))

def on_vote_rep(+self: Host, +nd: Node, gh: Ghost, +from: Host, +pre: Bool, +asked: Nat,
  +rterm: Nat, granted: Bool, +ldr: Maybe<&2, Host>, ok1: Bool) -> Out:
  on_vote_rep_go(self, nd, gh, from, pre, asked, rterm, granted, ldr, ok1, elect_of(nd))

# Commit (advance_commit)
# =======================

# the majority's match (the middle of the leader's head and the two matches)
# counts only when the leader's own entry there is of its current term
def commit_go(+self: Host, +nd: Node, gh: Ghost, +c: Nat, +m1: Nat, good: Bool) -> Out:
  match good:
    case False{}:
      skip(nd, gh)
    case True{}:
      Out{set_committed(nd, Nat.max(committed_of(nd), c)), [],
          add_commit(gh, Commit{term_of(nd), c, upto(log_of(nd), c), self,
            Bool.pick(Host, Nat.is_ge(m1, c), other1(self), other2(self))})}

# OLD BUG PUT BACK (fixed in commit b07be7c): the majority's match counts
# whatever term the leader's entry there has. Before the fix,
# advance_commit ran `st.committed = st.committed.max(committed);` with no
# term check. The real model asks for an entry of the leader's own term.
def advance_commit(+self: Host, +nd: Node, gh: Ghost) -> Out:
  +m1 = match_or0(peer_of(mem_of(nd), other1(self)))
  +m2 = match_or0(peer_of(mem_of(nd), other2(self)))
  +c = mid(len(log_of(nd)), m1, m2)
  commit_go(self, nd, gh, c, m1, True{})

# Leader side (replicate_to, confirm, tick)
# =========================================

def match_or(m: Maybe<&2, Nat>, d: Nat) -> Nat:
  match m:
    case None{}:
      d
    case Some{v}:
      v

# the write being sent round sits right after the leader's log (seq head+1)
def pend_at(p: Maybe<&2, Entry>, +head: Nat, +prev: Nat) -> Bool:
  match p:
    case None{}:
      False{}
    case Some{e}:
      Nat.is_eq(1n+head, prev)

# One append request from replicate_to. k is how many entries fit in the
# message (entries_after takes at most MAX_ENTRIES and MAX_BATCH_BYTES).
def mk_append(+self: Host, +nd: Node, +to: Host, +k: Nat) -> Msg:
  +log = log_of(nd)
  +pend = pending_of(nd)
  +ms = peer_match(peer_of(mem_of(nd), to))
  +rs = peer_resync(peer_of(mem_of(nd), to))
  +head = len(log)
  +prev = match_or(ms, head)
  +ahead = pend_at(pend, head, prev)
  +pid = Bool.pick(Maybe<&2, Nat>, Nat.is_eq(prev, 0n), None{},
           Bool.pick(Maybe<&2, Nat>, ahead, m_id(pend), entry_id(log, prev)))
  +es1 = Bool.pick(List<&2, Entry>, (is_none_nat(ms) || rs) || ahead, [],
           above(upto(log, Nat.add(prev, k)), prev))
  +resync = rs || (Nat.is_gt(prev, 0n) && is_none_nat(pid))
  +es = Bool.pick(List<&2, Entry>,
          (Bool.not(resync) && Bool.not(is_none_entry(pend))) && Nat.is_eq(Nat.add(prev, len(es1)), head),
          ext(pend, es1), es1)
  AppReq{self, to, term_of(nd), prev, pid, es, resync, upto(ext(pend, log), prev)}

def send_go(+self: Host, +nd: Node, gh: Ghost, +to: Host, +k: Nat, go: Bool) -> Out:
  match go:
    case False{}:
      skip(nd, gh)
    case True{}:
      Out{nd, [mk_append(self, nd, to, k)], gh}

def on_send(+self: Host, +nd: Node, gh: Ghost, +to: Host, +k: Nat) -> Out:
  send_go(self, nd, gh, to, k, is_leader(role_of(nd)) && Bool.not(Host.eq(to, self)))

# a write runs only if the leader's data lacks its request id (forwarded_result);
# it waits on the write before it (self.writing), so none is pending
def write_go(+nd: Node, +gh: Ghost, +req: Nat, go: Bool) -> Out:
  match go:
    case False{}:
      skip(nd, gh)
    case True{}:
      +e = {Entry{term_of(nd), fresh_id(gh), Write{req}} : Entry}
      Out{set_pending(nd, Some{e}), [], add_entry(gh, e <> log_of(nd))}

def on_write(+nd: Node, +gh: Ghost, +req: Nat) -> Out:
  write_go(nd, gh, req, (is_leader(role_of(nd)) && is_none_entry(pending_of(nd)))
    && Bool.not(has_req(log_of(nd), req)))

# confirm / confirm_kept: the leader stores its write, then advances commit.
# (confirm stores it once a majority holds it, confirm_kept at once.)
def confirm_go(+self: Host, +nd: Node, gh: Ghost, lead: Bool, p: Maybe<&2, Entry>) -> Out:
  match lead p:
    case True{} Some{e}:
      advance_commit(self, set_pending(set_log(nd, e <> log_of(nd)), None{}), gh)
    case lead p:
      skip(nd, gh)

def on_confirm_ok(+self: Host, +nd: Node, gh: Ghost) -> Out:
  confirm_go(self, nd, gh, is_leader(role_of(nd)), pending_of(nd))

# not confirmed in time (or not stored here): term+1 and step down, no vote
def fail_go(+nd: Node, gh: Ghost, ok: Bool, go: Bool) -> Out:
  match go:
    case False{}:
      skip(nd, gh)
    case True{}:
      Out{become_follower(nd, 1n+term_of(nd), None{}, ok), [], gh}

def on_confirm_fail(+nd: Node, gh: Ghost, ok: Bool) -> Out:
  fail_go(nd, gh, ok, is_leader(role_of(nd)) && Bool.not(is_none_entry(pending_of(nd))))

def lead_go(+self: Host, +nd: Node, gh: Ghost, go: Bool) -> Out:
  match go:
    case False{}:
      skip(nd, gh)
    case True{}:
      advance_commit(self, nd, gh)

# tick: no majority heard for an election timeout: follower in the same term
def stepdown_go(+nd: Node, gh: Ghost, go: Bool) -> Out:
  match go:
    case False{}:
      skip(nd, gh)
    case True{}:
      Out{become_follower(nd, term_of(nd), None{}, True{}), [], gh}

# replicate_to: a request that got no answer forgets the follower's match
def noanswer_go(+nd: Node, gh: Ghost, +to: Host, go: Bool) -> Out:
  match go:
    case False{}:
      skip(nd, gh)
    case True{}:
      Out{set_peer_of(nd, to, Peer{None{}, peer_resync(peer_of(mem_of(nd), to))}), [], gh}

# Follower side (handle_append, append_from_leader)
# =================================================

type AppRes is Data:
  AppRes{ok: Bool, reason: Reason, log: List<&2, Entry>}

# every sent entry this log already holds has the same id here
def ids_ok(+es: List<&2, Entry>, +prev: Nat, +xs: List<&2, Entry>) -> Bool:
  match es:
    case Nil{}:
      True{}
    case Entry{e, i, k} <> t:
      +sq = {1n+Nat.add(prev, len(t)) : Nat}
      (Nat.is_gt(sq, len(xs)) || opt_eq(entry_id(xs, sq), Some{i})) && ids_ok(t, prev, xs)

# the sent entries above this log's head
def fresh(+es: List<&2, Entry>, +prev: Nat, +head: Nat) -> List<&2, Entry>:
  match es:
    case Nil{}:
      Nil{}
    case x <> t:
      Bool.pick(List<&2, Entry>, Nat.is_gt(1n+Nat.add(prev, len(t)), head), x <> fresh(t, prev, head), Nil{})

def afl_store(+xs: List<&2, Entry>, +prev: Nat, +es: List<&2, Entry>, ok: Bool) -> AppRes:
  match ok:
    case False{}:
      AppRes{False{}, Diverged{}, xs}
    case True{}:
      AppRes{True{}, NoReason{}, app(fresh(es, prev, len(xs)), xs)}

def afl_ids(+xs: List<&2, Entry>, +prev: Nat, +es: List<&2, Entry>, ok: Bool, good: Bool) -> AppRes:
  match good:
    case False{}:
      AppRes{False{}, Diverged{}, xs}
    case True{}:
      afl_store(xs, prev, es, ok)

# entries past what was sent stay only when this same leader's term made them
def afl_tail(+xs: List<&2, Entry>, +prev: Nat, +es: List<&2, Entry>, ok: Bool, bad: Bool) -> AppRes:
  match bad:
    case True{}:
      AppRes{False{}, Diverged{}, xs}
    case False{}:
      afl_ids(xs, prev, es, ok, ids_ok(es, prev, xs))

def afl_prev(+xs: List<&2, Entry>, +term: Nat, +prev: Nat, +es: List<&2, Entry>, ok: Bool, bad: Bool) -> AppRes:
  match bad:
    case True{}:
      AppRes{False{}, Diverged{}, xs}
    case False{}:
      +covered = Nat.add(prev, len(es))
      afl_tail(xs, prev, es, ok,
        Nat.is_gt(len(xs), covered) && Bool.not(opt_eq(entry_term(xs, 1n+covered), Some{term})))

def afl_behind(+xs: List<&2, Entry>, +term: Nat, +prev: Nat, +pid: Maybe<&2, Nat>,
  +es: List<&2, Entry>, ok: Bool, behind: Bool) -> AppRes:
  match behind:
    case True{}:
      AppRes{False{}, Behind{}, xs}
    case False{}:
      afl_prev(xs, term, prev, es, ok,
        Nat.is_gt(prev, 0n) && Bool.not(opt_eq(entry_id(xs, prev), pid)))

# append_from_leader; ok is the write of the fresh entries (apply)
def append_from_leader(+xs: List<&2, Entry>, +term: Nat, +prev: Nat, +pid: Maybe<&2, Nat>,
  +es: List<&2, Entry>, ok: Bool) -> AppRes:
  afl_behind(xs, term, prev, pid, es, ok, Nat.is_gt(prev, len(xs)))

def app_rep(+self: Host, +from: Host, +their: Nat, +nd: Node, ok: Bool, r: Reason) -> Msg:
  AppRep{self, from, their, term_of(nd), ok, r, len(log_of(nd)), head_id(log_of(nd))}

def append_done(+self: Host, +nd: Node, gh: Ghost, +from: Host, +their: Nat, res: AppRes) -> Out:
  AppRes{rok, rr, +xs} = res
  Out{set_log(nd, xs), [app_rep(self, from, their, set_log(nd, xs), rok, rr)], gh}

def append_apply(+self: Host, +nd: Node, gh: Ghost, +from: Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, Entry>, ok2: Bool) -> Out:
  append_done(self, nd, gh, from, their, append_from_leader(log_of(nd), term_of(nd), prev, pid, es, ok2))

def append_resync(+self: Host, +nd: Node, gh: Ghost, +from: Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, Entry>, ok2: Bool, resync: Bool) -> Out:
  match resync:
    case True{}:
      Out{nd, [app_rep(self, from, their, nd, False{}, Resyncing{})], gh}
    case False{}:
      append_apply(self, nd, gh, from, their, prev, pid, es, ok2)

# a term that could not be stored: refuse, or an earlier leader would be believed
def append_stored(+self: Host, +nd: Node, gh: Ghost, +from: Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, Entry>, +resync: Bool, ok2: Bool, notstored: Bool) -> Out:
  match notstored:
    case True{}:
      Out{nd, [app_rep(self, from, their, nd, False{}, TermNotStored{})], gh}
    case False{}:
      append_resync(self, set_contact(nd, from), gh, from, their, prev, pid, es, ok2, resync)

def leader_is(l: Maybe<&2, Host>, +h: Host) -> Bool:
  match l:
    case None{}:
      False{}
    case Some{x}:
      Host.eq(x, h)

def append_stale(+self: Host, +nd: Node, gh: Ghost, +from: Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, Entry>, +resync: Bool, ok1: Bool, ok2: Bool, stale: Bool) -> Out:
  match stale:
    case True{}:
      Out{nd, [app_rep(self, from, their, nd, False{}, StaleTerm{})], gh}
    case False{}:
      +need = (Bool.not(is_follower(role_of(nd))) || Bool.not(leader_is(leader_of(nd), from)))
                || Nat.is_gt(their, term_of(nd))
      +nd1 = Bool.pick(Node, need, become_follower(nd, their, Some{from}, ok1), nd)
      append_stored(self, nd1, gh, from, their, prev, pid, es, resync, ok2, Nat.is_lt(term_of(nd1), their))

def on_append(+self: Host, +nd: Node, gh: Ghost, +from: Host, +their: Nat, +prev: Nat,
  +pid: Maybe<&2, Nat>, +es: List<&2, Entry>, +resync: Bool, ok1: Bool, ok2: Bool) -> Out:
  append_stale(self, nd, gh, from, their, prev, pid, es, resync, ok1, ok2, Nat.is_lt(their, term_of(nd)))

# The leader reads an append's answer (replicate_to, after the post)
# ==================================================================

def is_behind(r: Reason) -> Bool:
  match r:
    case Behind{}:
      True{}
    case o:
      False{}

def is_diverged(r: Reason) -> Bool:
  match r:
    case Diverged{}:
      True{}
    case o:
      False{}

# can_continue_from (no log entries are ever deleted in the model)
def can_continue(+xs: List<&2, Entry>, +after: Nat, +aid: Maybe<&2, Nat>) -> Bool:
  Bool.not(Nat.is_gt(after, len(xs))) && (Nat.is_eq(after, 0n) || opt_eq(entry_id(xs, after), aid))

def rep_cont(+nd: Node, gh: Ghost, +from: Host, +hseq: Nat, +r: Reason, cont: Bool) -> Out:
  match cont:
    case True{}:
      Out{set_peer_of(nd, from, Peer{Some{hseq}, peer_resync(peer_of(mem_of(nd), from))}), [], gh}
    case False{}:
      Out{set_peer_of(nd, from, Peer{None{}, is_behind(r) || is_diverged(r)}), [], gh}

def rep_ok(+self: Host, +nd: Node, gh: Ghost, +from: Host, +hseq: Nat, +r: Reason,
  +hid: Maybe<&2, Nat>, ok: Bool) -> Out:
  match ok:
    case True{}:
      advance_commit(self, set_peer_of(nd, from, Peer{Some{hseq}, False{}}), gh)
    case False{}:
      rep_cont(nd, gh, from, hseq, r, is_behind(r) && can_continue(log_of(nd), hseq, hid))

def rep_higher(+self: Host, +nd: Node, gh: Ghost, +from: Host, +rterm: Nat, ok: Bool,
  +r: Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, ok1: Bool, higher: Bool) -> Out:
  match higher:
    case True{}:
      Out{become_follower(nd, rterm, None{}, ok1), [], gh}
    case False{}:
      rep_ok(self, nd, gh, from, hseq, r, hid, ok)

# an answer to a request of an earlier leadership says nothing about this one
def rep_mine(+self: Host, +nd: Node, gh: Ghost, +from: Host, +rterm: Nat, ok: Bool,
  +r: Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, ok1: Bool, mine: Bool) -> Out:
  match mine:
    case False{}:
      skip(nd, gh)
    case True{}:
      rep_higher(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1, Nat.is_gt(rterm, term_of(nd)))

def on_app_rep(+self: Host, +nd: Node, gh: Ghost, +from: Host, +asked: Nat, +rterm: Nat,
  ok: Bool, +r: Reason, +hseq: Nat, +hid: Maybe<&2, Nat>, ok1: Bool) -> Out:
  rep_mine(self, nd, gh, from, rterm, ok, r, hseq, hid, ok1,
    is_leader(role_of(nd)) && Nat.is_eq(term_of(nd), asked))

# One laptop's step
# =================

def handle(+self: Host, +nd: Node, +gh: Ghost, inp: Inp) -> Out:
  match inp:
    case Timeout{}:
      on_timeout(self, nd, gh)
    case Campaign{ok_term, ok_vote}:
      on_campaign(self, nd, gh, ok_term, ok_vote)
    case EndVote{ok}:
      on_endvote(self, nd, gh, ok)
    case Send{to, k}:
      on_send(self, nd, gh, to, k)
    case ClientWrite{req}:
      on_write(nd, gh, req)
    case ConfirmOk{}:
      on_confirm_ok(self, nd, gh)
    case ConfirmFail{ok}:
      on_confirm_fail(nd, gh, ok)
    case Advance{}:
      lead_go(self, nd, gh, is_leader(role_of(nd)))
    case StepDown{}:
      stepdown_go(nd, gh, is_leader(role_of(nd)))
    case NoAnswer{to}:
      noanswer_go(nd, gh, to, is_leader(role_of(nd)))
    case Expire{}:
      skip(set_quiet(nd), gh)
    case Crash{}:
      skip(Node{disk_of(nd), fresh_mem()}, gh)

def recv(+self: Host, +nd: Node, +gh: Ghost, m: Msg, ok1: Bool, ok2: Bool) -> Out:
  match m:
    case VoteReq{from, to, pre, t, clog}:
      handle_vote(self, nd, gh, from, pre, t, clog, ok1, ok2)
    case VoteRep{from, to, pre, asked, t, granted, ldr}:
      on_vote_rep(self, nd, gh, from, pre, asked, t, granted, ldr, ok1)
    case AppReq{from, to, t, prev, pid, es, resync, base}:
      on_append(self, nd, gh, from, t, prev, pid, es, resync, ok1, ok2)
    case AppRep{from, to, asked, t, ok, r, hseq, hid}:
      on_app_rep(self, nd, gh, from, asked, t, ok, r, hseq, hid, ok1)

# The cluster
# ===========

def get(s: St, h: Host) -> Node:
  St{a, b, c, net, gh} = s
  match h:
    case HA{}:
      a
    case HB{}:
      b
    case HC{}:
      c

def gh_of(s: St) -> Ghost:
  St{a, b, c, net, gh} = s
  gh

def net_of(s: St) -> List<&2, Msg>:
  St{a, b, c, net, gh} = s
  net

def msg_to(m: Msg) -> Host:
  match m:
    case VoteReq{from, to, pre, t, clog}:
      to
    case VoteRep{from, to, pre, asked, t, granted, ldr}:
      to
    case AppReq{from, to, t, prev, pid, es, resync, base}:
      to
    case AppRep{from, to, asked, t, ok, r, hseq, hid}:
      to

def nth(xs: List<&2, Msg>, i: Nat) -> Maybe<&2, Msg>:
  match xs i:
    case Nil{} j:
      None{}
    case h <> t 0n:
      Some{h}
    case h <> t 1n+j:
      nth(t, j)

def remove(xs: List<&2, Msg>, i: Nat) -> List<&2, Msg>:
  match xs i:
    case Nil{} j:
      Nil{}
    case h <> t 0n:
      t
    case h <> t 1n+j:
      h <> remove(t, j)

def dup_go(+xs: List<&2, Msg>, m: Maybe<&2, Msg>) -> List<&2, Msg>:
  match m:
    case None{}:
      xs
    case Some{x}:
      x <> xs

def dup(+xs: List<&2, Msg>, i: Nat) -> List<&2, Msg>:
  dup_go(xs, nth(xs, i))

# a laptop's step: its new state replaces the old, its messages join the bag
def run(s: St, n: Host, out: Out, rest: List<&2, Msg>) -> St:
  St{a, b, c, net, gh0} = s
  match n:
    case HA{}:
      Out{nd, msgs, gh} = out
      St{nd, b, c, mapp(msgs, rest), gh}
    case HB{}:
      Out{nd, msgs, gh} = out
      St{a, nd, c, mapp(msgs, rest), gh}
    case HC{}:
      Out{nd, msgs, gh} = out
      St{a, b, nd, mapp(msgs, rest), gh}

def deliver(+s: St, i: Nat, ok1: Bool, ok2: Bool, m: Maybe<&2, Msg>) -> St:
  match m:
    case None{}:
      s
    case Some{+x}:
      run(s, msg_to(x), recv(msg_to(x), get(s, msg_to(x)), gh_of(s), x, ok1, ok2), remove(net_of(s), i))

def set_net(s: St, net: List<&2, Msg>) -> St:
  St{a, b, c, n0, gh} = s
  St{a, b, c, net, gh}

def step(+s: St, ev: Ev) -> St:
  match ev:
    case Act{+n, inp}:
      run(s, n, handle(n, get(s, n), gh_of(s), inp), net_of(s))
    case Deliver{+i, ok1, ok2}:
      deliver(s, i, ok1, ok2, nth(net_of(s), i))
    case Drop{i}:
      set_net(s, remove(net_of(s), i))
    case Dup{i}:
      set_net(s, dup(net_of(s), i))

def node0() -> Node:
  Node{Disk{0n, NoVote{}, []}, fresh_mem()}

def init() -> St:
  St{node0(), node0(), node0(), [], Ghost{[], [], [], []}}

# Reachable states: the traces from the initial state, one event at a time.
type Reach<-s: St> is Type:
  RInit{e: {init() == s : St}}
  RStep{p: St, r: Reach<p>, ev: Ev, e: {step(p, ev) == s : St}}
