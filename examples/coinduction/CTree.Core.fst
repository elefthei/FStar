module CTree.Core

(** Constructors, coiteration, [bind] and [iter] on choice trees, all
    defined from the axioms of [CTree.Axioms]. Their laws are stated on
    [observe]: trees are compared up to bisimulation, never up to [==]. *)

(* [include] re-exports [CTree.Axioms]. *)
include CTree.Axioms

let ret (#e #b: esig) (#r: Type) (v: r) : ctree e b r = mk (Ret v)
let stuck (#e #b: esig) (#r: Type) : ctree e b r = mk Stuck
let step (#e #b: esig) (#r: Type) (t: ctree e b r) : ctree e b r = mk (Step t)
let guard (#e #b: esig) (#r: Type) (t: ctree e b r) : ctree e b r = mk (Guard t)
let vis (#e #b: esig) (#r: Type) (c: e.op) (k: e.ans c -> ctree e b r) : ctree e b r = mk (Vis c k)
let br (#e #b: esig) (#r: Type) (c: b.op) (k: b.ans c -> ctree e b r) : ctree e b r = mk (Br c k)

(** Branching followed by a visible step in each branch. *)
let brS (#e #b: esig) (#r: Type) (c: b.op) (k: b.ans c -> ctree e b r) : ctree e b r =
  br c (fun a -> step (k a))

let coiter_step (#e #b: esig) (#r #s: Type) (f: s -> node e b r s) (x: s)
  : either (node e b r s) (ctree e b r)
  = Inl (f x)

(** Coiteration, the plain [unfold] of the final coalgebra. It is [unfold]
    (inlined), so that [coiter f] and [corec (coiter_step f)] are the same
    function for the SMT solver, which has no function extensionality. *)
unfold let coiter (#e #b: esig) (#r #s: Type) (f: s -> node e b r s) : s -> ctree e b r =
  corec (coiter_step f)

let observe_coiter (#e #b: esig) (#r #s: Type) (f: s -> node e b r s) (x: s)
  : Lemma (observe (coiter f x) == map_node (coiter f) (f x))
  = ()

let bind_step (#e #b: esig) (#r #s: Type) (k: r -> ctree e b s) (t: ctree e b r)
  : either (node e b s (ctree e b r)) (ctree e b s)
  = match observe t with
    | Ret v -> Inr (k v)
    | Stuck -> Inl Stuck
    | Step u -> Inl (Step u)
    | Guard u -> Inl (Guard u)
    | Vis c h -> Inl (Vis c h)
    | Br c h -> Inl (Br c h)

(** Sequential composition. On [Ret v] it continues as [k v] itself. *)
let bind (#e #b: esig) (#r #s: Type) (t: ctree e b r) (k: r -> ctree e b s) : ctree e b s =
  corec (bind_step k) t

let iter_step (#e #b: esig) (#i #r: Type) (body: i -> ctree e b (either i r))
  (t: ctree e b (either i r))
  : either (node e b r (ctree e b (either i r))) (ctree e b r)
  = match observe t with
    | Ret (Inl j) -> Inl (Guard (body j))
    | Ret (Inr v) -> Inl (Ret v)
    | Stuck -> Inl Stuck
    | Step u -> Inl (Step u)
    | Guard u -> Inl (Guard u)
    | Vis c h -> Inl (Vis c h)
    | Br c h -> Inl (Br c h)

(** Iteration: run [body j]; on [Inl j'] loop again behind a [Guard], on
    [Inr v] return [v]. *)
let iter (#e #b: esig) (#i #r: Type) (body: i -> ctree e b (either i r)) (j: i) : ctree e b r =
  corec (iter_step body) (body j)

let observe_bind_ret (#e #b: esig) (#r #s: Type) (t: ctree e b r) (k: r -> ctree e b s) (v: r)
  : Lemma (requires observe t == Ret v) (ensures observe (bind t k) == observe (k v))
  = ()

let observe_ret_bind (#e #b: esig) (#r #s: Type) (v: r) (k: r -> ctree e b s)
  : Lemma (observe (bind (ret v) k) == observe (k v))
  = ()

let observe_iter_loop (#e #b: esig) (#i #r: Type) (body: i -> ctree e b (either i r)) (j j': i)
  : Lemma (requires observe (body j) == Ret (Inl j'))
          (ensures observe (iter body j) == Guard (iter body j'))
  = ()

let observe_iter_done (#e #b: esig) (#i #r: Type) (body: i -> ctree e b (either i r)) (j: i) (v: r)
  : Lemma (requires observe (body j) == Ret (Inr v)) (ensures observe (iter body j) == Ret v)
  = ()
