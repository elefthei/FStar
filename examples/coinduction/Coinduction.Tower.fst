module Coinduction.Tower

(** Coinduction via the final chain, after Pous's [tower.v]: the greatest
    fixpoint of a monotone [b] is the least element of the chain of [b], the
    closure of the top element under [b] and arbitrary meets. Tower induction
    proves properties of all chain elements; with the companion [t] it gives
    coinduction up-to. *)

open Coinduction.Lattice

(* [introduce] and [eliminate] steer quantifiers and connectives by hand. *)

let inf_closed (#x: Type) {| lattice x |} (p: x -> prop) : prop =
  forall (s: x -> prop). (forall y. s y ==> p y) ==> p (inf s)

let b_closed (#x: Type) {| lattice x |} (b: x -> x) (p: x -> prop) : prop =
  forall y. p y ==> p (b y)

(** The chain of [b]: the least set closed under [b] and arbitrary meets,
    as an impredicative intersection. *)
let chain (#x: Type) {| lattice x |} (b: x -> x) (y: x) : prop =
  forall (p: x -> prop). inf_closed p /\ b_closed b p ==> p y

let chain_b (#x: Type) {| lattice x |} (b: x -> x) (y: x)
  : Lemma (requires chain b y) (ensures chain b (b y))
  = ()

let chain_inf (#x: Type) {| lattice x |} (b: x -> x) (s: x -> prop)
  : Lemma (requires forall y. s y ==> chain b y) (ensures chain b (inf s))
  = introduce forall (p: x -> prop). inf_closed p /\ b_closed b p ==> p (inf s)
    with introduce _ ==> _
    with eliminate forall (s': x -> prop). (forall y. s' y ==> p y) ==> p (inf s') with s

(** Tower induction. *)
let tower (#x: Type) {| lattice x |} (b: x -> x) (p: x -> prop)
  : Lemma (requires inf_closed p /\ (forall y. chain b y /\ p y ==> p (b y)))
          (ensures forall y. chain b y ==> p y)
  = let q (y: x) : prop = chain b y /\ p y in
    introduce forall (s: x -> prop). (forall y. s y ==> q y) ==> q (inf s)
    with introduce _ ==> _
    with chain_inf b s;
    introduce forall y. q y ==> q (b y) with introduce _ ==> _ with chain_b b y;
    introduce forall y. chain b y ==> p y
    with introduce _ ==> _
    with eliminate forall (p': x -> prop). inf_closed p' /\ b_closed b p' ==> p' y with q

(** The greatest fixpoint, defined as the least element of the chain. *)
let gfp (#x: Type) {| lattice x |} (b: x -> x) : x = inf (chain b)

let gfp_chain (#x: Type) {| lattice x |} (b: x -> x)
  : Lemma (chain b (gfp b))
  = chain_inf b (chain b)

let gfp_le_chain (#x: Type) {| lattice x |} (b: x -> x) (y: x)
  : Lemma (requires chain b y) (ensures leq (gfp b) y)
  = inf_lb (chain b) y

let inf_closed_le (#x: Type) {| lattice x |} (f: mon x)
  : Lemma (inf_closed (fun y -> leq (f y) y))
  = introduce forall (s: x -> prop). (forall y. s y ==> leq (f y) y) ==> leq (f (inf s)) (inf s)
    with introduce _ ==> _
    with begin
      introduce forall z. s z ==> leq (f (inf s)) z
      with introduce _ ==> _
      with (inf_lb s z; leq_trans (f (inf s)) (f z) z);
      inf_glb s (f (inf s))
    end

(** Elements of the chain are pre-fixpoints. *)
let b_chain (#x: Type) {| lattice x |} (b: mon x) (y: x)
  : Lemma (requires chain b y) (ensures leq (b y) y)
  = inf_closed_le b;
    tower b (fun y -> leq (b y) y)

let gfp_pfp (#x: Type) {| lattice x |} (b: mon x)
  : Lemma (leq (gfp b) (b (gfp b)))
  = gfp_chain b; chain_b b (gfp b); gfp_le_chain b (b (gfp b))

let gfp_fp (#x: Type) {| lattice x |} (b: mon x)
  : Lemma (leq (b (gfp b)) (gfp b))
  = gfp_chain b; b_chain b (gfp b)

let inf_closed_ge (#x: Type) {| lattice x |} (y: x)
  : Lemma (inf_closed (fun z -> leq y z))
  = introduce forall (s: x -> prop). (forall z. s z ==> leq y z) ==> leq y (inf s)
    with introduce _ ==> _ with inf_glb s y

(** Coinduction: to show [y <= gfp b], show [y <= b r] for every chain element
    [r] with [y <= r]. *)
let coinduction (#x: Type) {| lattice x |} (b: x -> x) (y: x)
  : Lemma (requires forall r. chain b r /\ leq y r ==> leq y (b r))
          (ensures leq y (gfp b))
  = inf_closed_ge y;
    tower b (fun z -> leq y z);
    gfp_chain b

(** [gfp b] is the greatest post-fixpoint. *)
let leq_gfp (#x: Type) {| lattice x |} (b: mon x) (y: x)
  : Lemma (requires leq y (b y)) (ensures leq y (gfp b))
  = introduce forall r. chain b r /\ leq y r ==> leq y (b r)
    with introduce _ ==> _ with leq_trans y (b y) (b r);
    coinduction b y

(** [f] is compatible with [b]. *)
let compat (#x: Type) {| lattice x |} (b f: x -> x) : prop =
  forall y. leq (f (b y)) (b (f y))

(** Chain elements are closed under compatible functions: the soundness of
    up-to techniques. *)
let compat_chain (#x: Type) {| lattice x |} (b: mon x) (f: mon x) (y: x)
  : Lemma (requires compat b f /\ chain b y) (ensures leq (f y) y)
  = inf_closed_le f;
    introduce forall z. chain b z /\ leq (f z) z ==> leq (f (b z)) (b z)
    with introduce _ ==> _ with leq_trans (f (b z)) (b (f z)) (b z);
    tower b (fun z -> leq (f z) z)

(** The companion: the least chain element above [y]. *)
let t (#x: Type) {| lattice x |} (b: x -> x) (y: x) : x = inf (fun r -> chain b r /\ leq y r)

let bt (#x: Type) {| lattice x |} (b: x -> x) (y: x) : x = b (t b y)

let t_ext (#x: Type) {| lattice x |} (b: x -> x) (y: x) : Lemma (leq y (t b y)) =
  inf_glb (fun r -> chain b r /\ leq y r) y

let t_chain (#x: Type) {| lattice x |} (b: x -> x) (y: x) : Lemma (chain b (t b y)) =
  chain_inf b (fun r -> chain b r /\ leq y r)

let t_le_chain (#x: Type) {| lattice x |} (b: x -> x) (y r: x)
  : Lemma (requires chain b r /\ leq y r) (ensures leq (t b y) r)
  = inf_lb (fun r -> chain b r /\ leq y r) r

let t_mono (#x: Type) {| lattice x |} (b: x -> x) : Lemma (monotone (t b)) =
  introduce forall y z. leq y z ==> leq (t b y) (t b z)
  with introduce _ ==> _
  with begin
    introduce forall r. chain b r /\ leq z r ==> leq (t b y) r
    with introduce _ ==> _ with (leq_trans y z r; t_le_chain b y r);
    inf_glb (fun r -> chain b r /\ leq z r) (t b y)
  end

let t_idem (#x: Type) {| lattice x |} (b: x -> x) (y: x) : Lemma (leq (t b (t b y)) (t b y)) =
  t_chain b y; leq_refl (t b y); t_le_chain b (t b y) (t b y)

let bt_t (#x: Type) {| lattice x |} (b: mon x) (y: x) : Lemma (leq (bt b y) (t b y)) =
  t_chain b y; b_chain b (t b y)

let gfp_t (#x: Type) {| lattice x |} (b: x -> x) (y: x) : Lemma (leq (gfp b) (t b y)) =
  t_chain b y; gfp_le_chain b (t b y)

(** Compatible functions are below the companion. *)
let compat_t (#x: Type) {| lattice x |} (b: mon x) (f: mon x) (y: x)
  : Lemma (requires compat b f) (ensures leq (f y) (t b y))
  = introduce forall r. chain b r /\ leq y r ==> leq (f y) r
    with introduce _ ==> _ with (compat_chain b f r; leq_trans (f y) (f r) r);
    inf_glb (fun r -> chain b r /\ leq y r) (f y)

(** Coinduction up to the companion. *)
let coinduction_t (#x: Type) {| lattice x |} (b: mon x) (y: x)
  : Lemma (requires leq y (bt b y)) (ensures leq y (gfp b))
  = introduce forall r. chain b r /\ leq y r ==> leq y (b r)
    with introduce _ ==> _
    with (t_le_chain b y r; leq_trans y (b (t b y)) (b r));
    coinduction b y
