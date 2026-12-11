module Coinduction.Rel

(** The tower specialised to binary relations, after Pous's [rel.v]:
    unfolding [gfp], coinduction with an explicit candidate relation, and
    chain elements inheriting reflexivity, symmetry and transitivity. *)

open Coinduction.Lattice
open Coinduction.Tower

let gfp_unfold (#a: Type u#a) (#c: Type u#c) (b: mon (rel a c)) (x: a) (y: c)
  : Lemma (gfp #(a -> c -> prop) b x y <==> b (gfp #(a -> c -> prop) b) x y)
  = gfp_pfp b; gfp_fp b

(** [gfp b] is contained in every chain element. *)
let gfp_in_chain (#a: Type u#a) (#c: Type u#c) (b: mon (rel a c)) (r: rel a c) (x: a) (y: c)
  : Lemma (requires chain b r /\ gfp #(a -> c -> prop) b x y) (ensures r x y)
  = gfp_le_chain b r

(** One step on a chain element: [b r <= r]. *)
let chain_step (#a: Type u#a) (#c: Type u#c) (b: mon (rel a c)) (r: rel a c) (x: a) (y: c)
  : Lemma (requires chain b r /\ b r x y) (ensures r x y)
  = b_chain b r

(** Coinduction: every pair in [p] is in [gfp b] if, for every chain element
    [r] containing [p], [b r] contains [p]. *)
let coinduction_rel (#a: Type u#a) (#c: Type u#c) (b: mon (rel a c)) (p: rel a c)
  : Lemma (requires forall (r: rel a c). chain b r /\ (forall x y. p x y ==> r x y) ==>
                                         (forall x y. p x y ==> b r x y))
          (ensures forall x y. p x y ==> gfp #(a -> c -> prop) b x y)
  = coinduction b p

let inf_closed_refl (#a: Type u#a) : Lemma (inf_closed #(rel a a) (fun r -> forall x. r x x)) =
  introduce forall (s: rel a a -> prop). (forall r. s r ==> (forall x. r x x)) ==>
                                         (forall x. inf #(a -> a -> prop) s x x)
  with introduce _ ==> _
  with introduce forall x. inf #(a -> a -> prop) s x x
  with rel_inf_def s x x

let inf_closed_sym (#a: Type u#a)
  : Lemma (inf_closed #(rel a a) (fun r -> forall x y. r x y ==> r y x)) =
  introduce forall (s: rel a a -> prop). (forall r. s r ==> (forall x y. r x y ==> r y x)) ==>
                                         (forall x y. inf #(a -> a -> prop) s x y ==> inf #(a -> a -> prop) s y x)
  with introduce _ ==> _
  with introduce forall x y. inf #(a -> a -> prop) s x y ==> inf #(a -> a -> prop) s y x
  with (rel_inf_def s x y; rel_inf_def s y x)

let inf_closed_trans (#a: Type u#a)
  : Lemma (inf_closed #(rel a a) (fun r -> forall x y z. r x y /\ r y z ==> r x z)) =
  let i = inf #(a -> a -> prop) in
  introduce forall (s: rel a a -> prop). (forall r. s r ==> (forall x y z. r x y /\ r y z ==> r x z)) ==>
                                         (forall x y z. i s x y /\ i s y z ==> i s x z)
  with introduce _ ==> _
  with introduce forall x y z. i s x y /\ i s y z ==> i s x z
  with (rel_inf_def s x y; rel_inf_def s y z; rel_inf_def s x z)

let refl_chain (#a: Type u#a) (b: mon (rel a a))
  : Lemma (requires forall (r: rel a a). chain b r /\ (forall x. r x x) ==> (forall x. b r x x))
          (ensures forall (r: rel a a). chain b r ==> (forall x. r x x))
  = inf_closed_refl #a; tower b (fun r -> forall x. r x x)

let sym_chain (#a: Type u#a) (b: mon (rel a a))
  : Lemma (requires forall (r: rel a a). chain b r /\ (forall x y. r x y ==> r y x) ==>
                                         (forall x y. b r x y ==> b r y x))
          (ensures forall (r: rel a a). chain b r ==> (forall x y. r x y ==> r y x))
  = inf_closed_sym #a; tower b (fun r -> forall x y. r x y ==> r y x)

let trans_chain (#a: Type u#a) (b: mon (rel a a))
  : Lemma (requires forall (r: rel a a). chain b r /\ (forall x y z. r x y /\ r y z ==> r x z) ==>
                                         (forall x y z. b r x y /\ b r y z ==> b r x z))
          (ensures forall (r: rel a a). chain b r ==> (forall x y z. r x y /\ r y z ==> r x z))
  = inf_closed_trans #a; tower b (fun r -> forall x y z. r x y /\ r y z ==> r x z)
