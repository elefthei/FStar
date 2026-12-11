module CTree.Axioms

(** Choice trees (Chappe et al., POPL'23) as an abstract final coalgebra.
    A tree is observed one layer at a time with [observe], and built with
    [mk] (one layer) or [corec] (corecursion). These are the only axioms of the
    development; each holds in the set-theoretic model where [ctree e b r] is
    the final coalgebra of [node e b r]. *)

(** An interface: operations [op], each with a type of answers [ans]. Visible
    events and internal branchings are both described by interfaces, so a
    branching may range over any type, e.g. all heap locations.
    [noeq] declares a type without decidable equality (it contains functions). *)
noeq type esig = {
  op  : Type u#a;
  ans : op -> Type u#a;
}

(** One layer of a tree with events [e], branchings [b], results [r] and
    subtrees [x]. [Guard] and [Br] are internal: they are not transitions of
    their own. [Step] is a visible internal step. *)
noeq type node (e: esig u#a) (b: esig u#a) (r: Type u#r) (x: Type u#x) =
  | Ret   : v:r -> node e b r x
  | Stuck : node e b r x
  | Step  : t:x -> node e b r x
  | Guard : t:x -> node e b r x
  | Vis   : c:e.op -> k:(e.ans c -> x) -> node e b r x
  | Br    : c:b.op -> k:(b.ans c -> x) -> node e b r x

let map_node (#e #b: esig) (#r #x #y: Type) (g: x -> y) (n: node e b r x) : node e b r y =
  match n with
  | Ret v -> Ret v
  | Stuck -> Stuck
  | Step t -> Step (g t)
  | Guard t -> Guard (g t)
  | Vis c k -> Vis c (fun a -> g (k a))
  | Br c k -> Br c (fun a -> g (k a))

(* [assume val] declares a constant without a definition: an axiom. *)

(** The carrier of the final coalgebra of [node e b r]. *)
assume val ctree (e: esig u#a) (b: esig u#a) (r: Type u#r) : Type u#(max a r)

(** The coalgebra structure. *)
assume val observe (#e #b: esig u#a) (#r: Type u#r) (t: ctree e b r) : node e b r (ctree e b r)

(** One-layer construction, a right inverse of [observe]; in the model
    [observe] is a bijection (Lambek's lemma) and [mk] its inverse. *)
assume val mk (#e #b: esig u#a) (#r: Type u#r) (n: node e b r (ctree e b r)) : ctree e b r

(* [SMTPat] gives the pattern on which the SMT solver instantiates a lemma. *)
assume val observe_mk (#e #b: esig u#a) (#r: Type u#r) (n: node e b r (ctree e b r))
  : Lemma (observe (mk n) == n) [SMTPat (observe (mk n))]

(** Corecursion: a seed either unfolds into a layer of new seeds or stops at a
    given tree. In the model, [corec f x = h (inl x)] for [h] the unique
    morphism from the coalgebra on [s + ctree] given by [f] on the left and
    [observe] on the right; [h (inr t) = t] by finality. *)
assume val corec (#e #b: esig u#a) (#r: Type u#r) (#s: Type u#s)
  (f: s -> either (node e b r s) (ctree e b r)) (x: s) : ctree e b r

assume val observe_corec (#e #b: esig u#a) (#r: Type u#r) (#s: Type u#s)
  (f: s -> either (node e b r s) (ctree e b r)) (x: s)
  : Lemma (observe (corec f x) ==
           (match f x with
            | Inl n -> map_node (corec f) n
            | Inr t -> observe t))
    [SMTPat (observe (corec f x))]
