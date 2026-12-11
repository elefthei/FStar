module Coinduction.Lattice

(** Complete lattices, as in Pous's [lattice.v]: an order [leq] and meets
    [inf] of arbitrary subsets, a subset of [x] being a predicate [x -> prop].
    As in the Rocq library, equality of lattice elements is [leq] both ways.
    Instances: predicates and binary relations, ordered by inclusion. *)

(* F* notes. [prop] is the type of proof-irrelevant propositions; it is
   impredicative: [forall (p: x -> prop). ...] is a [prop] whatever the
   universe [u#a] of [x]. [#x] is an implicit argument. A [class] is a record
   type whose instances are found by resolution; [{| lattice x |}] is an
   instance argument. [Lemma (requires p) (ensures q)] is a proof that [p]
   implies [q], checked by SMT. *)
class lattice (x: Type u#a) = {
  leq       : x -> x -> prop;
  inf       : (x -> prop) -> x;
  leq_refl  : y:x -> Lemma (leq y y);
  leq_trans : y:x -> z:x -> w:x -> Lemma (requires leq y z /\ leq z w) (ensures leq y w);
  inf_lb    : s:(x -> prop) -> y:x -> Lemma (requires s y) (ensures leq (inf s) y);
  inf_glb   : s:(x -> prop) -> y:x ->
              Lemma (requires forall z. s z ==> leq y z) (ensures leq y (inf s));
}

let monotone (#x: Type) {| lattice x |} (f: x -> x) : prop =
  forall (y z: x). leq y z ==> leq (f y) (f z)

(** Monotone endofunctions; [t{p}] is the refinement of [t] by [p]. *)
type mon (x: Type) {| lattice x |} = f:(x -> x){monotone f}

(** Predicates. [unfold] makes the definition transparent to type inference. *)
unfold let pred (a: Type u#a) = a -> prop

let pred_leq (#a: Type) (p q: pred a) : prop = forall y. p y ==> q y
let pred_inf (#a: Type) (s: pred a -> prop) : pred a = fun y -> forall (p: pred a). s p ==> p y

let pred_inf_lb (#a: Type) (s: pred a -> prop) (p: pred a)
  : Lemma (requires s p) (ensures pred_leq (pred_inf s) p)
  = introduce forall y. pred_inf s y ==> p y
    with introduce pred_inf s y ==> p y
    with eliminate forall (q: pred a). s q ==> q y with p

instance lattice_pred (a: Type u#a) : lattice (pred a) = {
  leq       = pred_leq;
  inf       = pred_inf;
  leq_refl  = (fun _ -> ());
  leq_trans = (fun _ _ _ -> ());
  inf_lb    = pred_inf_lb;
  inf_glb   = (fun _ _ -> ());
}

(** Binary relations. *)
unfold let rel (a: Type u#a) (b: Type u#b) = a -> b -> prop

let rel_leq (#a #b: Type) (r s: rel a b) : prop = forall x y. r x y ==> s x y
let rel_inf (#a #b: Type) (t: rel a b -> prop) : rel a b =
  fun x y -> forall (r: rel a b). t r ==> r x y

let rel_inf_lb (#a #b: Type) (t: rel a b -> prop) (r: rel a b)
  : Lemma (requires t r) (ensures rel_leq (rel_inf t) r)
  = introduce forall x y. rel_inf t x y ==> r x y
    with introduce rel_inf t x y ==> r x y
    with eliminate forall (r': rel a b). t r' ==> r' x y with r

instance lattice_rel (a: Type u#a) (b: Type u#b) : lattice (rel a b) = {
  leq       = rel_leq;
  inf       = rel_inf;
  leq_refl  = (fun _ -> ());
  leq_trans = (fun _ _ _ -> ());
  inf_lb    = rel_inf_lb;
  inf_glb   = (fun _ _ -> ());
}

(** Unfolding the instance, for use in SMT proofs. *)
let rel_leq_def (#a: Type u#a) (#b: Type u#b) (r s: rel a b)
  : Lemma (leq r s <==> (forall x y. r x y ==> s x y))
  = ()

let rel_inf_def (#a: Type u#a) (#b: Type u#b) (t: rel a b -> prop) (x: a) (y: b)
  : Lemma (inf #(a -> b -> prop) t x y <==> (forall (r: rel a b). t r ==> r x y))
  = ()
