module CTree.Bisim

(** Strong bisimulation of choice trees, as the greatest fixpoint of the
    bisimulation game [sb], with its basic laws proved by tower induction. *)

open Coinduction.Lattice
open Coinduction.Tower
open Coinduction.Rel
open CTree.Core
open CTree.Trans

(** Relations on trees. *)
let crel (e b: esig u#a) (r: Type u#r) = ctree e b r -> ctree e b r -> prop

(* Explicit universes: without this instance, resolution picks wrong ones. *)
instance lattice_crel (e b: esig u#a) (r: Type u#r) : lattice (crel e b r) =
  lattice_rel u#(max a r) u#(max a r) (ctree e b r) (ctree e b r)

(** One round of the game: each transition of one side is answered by a
    transition of the other side with the same label, into [rr]. *)
let sb_ (#e #b: esig u#a) (#r: Type u#r) (rr: crel e b r) : crel e b r =
  fun t u ->
    (forall l t'. trans l t t' ==> (exists u'. trans l u u' /\ rr t' u')) /\
    (forall l u'. trans l u u' ==> (exists t'. trans l t t' /\ rr t' u'))

let sb_mono (#e #b: esig u#a) (#r: Type u#r) : Lemma (monotone #(crel e b r) sb_) =
  introduce forall (r1 r2: crel e b r). leq r1 r2 ==> leq (sb_ r1) (sb_ r2)
  with introduce _ ==> _
  with (rel_leq_def r1 r2; rel_leq_def (sb_ r1) (sb_ r2))

let sb (#e #b: esig u#a) (#r: Type u#r) : mon (crel e b r) = sb_mono #e #b #r; sb_

(** Strong bisimulation. *)
let sbisim (#e #b: esig u#a) (#r: Type u#r) : crel e b r = gfp #(crel e b r) sb

let sbisim_unfold (#e #b: esig u#a) (#r: Type u#r) (t u: ctree e b r)
  : Lemma (sbisim t u <==> sb_ sbisim t u)
  = gfp_unfold #(ctree e b r) #(ctree e b r) sb t u

let sbisim_in_chain (#e #b: esig u#a) (#r: Type u#r) (rr: crel e b r) (t u: ctree e b r)
  : Lemma (requires chain sb rr /\ sbisim t u) (ensures rr t u)
  = gfp_in_chain #(ctree e b r) #(ctree e b r) sb rr t u

(** Chain elements are equivalence relations, by tower induction. *)
let chain_refl (#e #b: esig u#a) (#r: Type u#r) (rr: crel e b r) (t: ctree e b r)
  : Lemma (requires chain sb rr) (ensures rr t t)
  = refl_chain #(ctree e b r) sb

let chain_sym (#e #b: esig u#a) (#r: Type u#r) (rr: crel e b r) (t u: ctree e b r)
  : Lemma (requires chain sb rr /\ rr t u) (ensures rr u t)
  = sym_chain #(ctree e b r) sb

let sb_trans (#e #b: esig u#a) (#r: Type u#r) (rr: crel e b r) (x y z: ctree e b r)
  : Lemma (requires (forall x y z. rr x y /\ rr y z ==> rr x z) /\ sb rr x y /\ sb rr y z)
          (ensures sb rr x z)
  = introduce forall l x'. trans l x x' ==> (exists z'. trans l z z' /\ rr x' z')
    with introduce _ ==> _
    with eliminate exists y'. trans l y y' /\ rr x' y'
    with eliminate exists z'. trans l z z' /\ rr y' z'
    with ();
    introduce forall l z'. trans l z z' ==> (exists x'. trans l x x' /\ rr x' z')
    with introduce _ ==> _
    with eliminate exists y'. trans l y y' /\ rr y' z'
    with eliminate exists x'. trans l x x' /\ rr x' y'
    with ()

let chain_trans (#e #b: esig u#a) (#r: Type u#r) (rr: crel e b r) (x y z: ctree e b r)
  : Lemma (requires chain sb rr /\ rr x y /\ rr y z) (ensures rr x z)
  = introduce forall (rr: crel e b r) x y z.
      (forall x y z. rr x y /\ rr y z ==> rr x z) /\ sb rr x y /\ sb rr y z ==> sb rr x z
    with introduce _ ==> _ with sb_trans rr x y z;
    trans_chain #(ctree e b r) sb

let sbisim_refl (#e #b: esig u#a) (#r: Type u#r) (t: ctree e b r) : Lemma (sbisim t t) =
  gfp_chain #(crel e b r) sb; chain_refl sbisim t

let sbisim_sym (#e #b: esig u#a) (#r: Type u#r) (t u: ctree e b r)
  : Lemma (requires sbisim t u) (ensures sbisim u t)
  = gfp_chain #(crel e b r) sb; chain_sym sbisim t u

let sbisim_trans (#e #b: esig u#a) (#r: Type u#r) (t u v: ctree e b r)
  : Lemma (requires sbisim t u /\ sbisim u v) (ensures sbisim t v)
  = gfp_chain #(crel e b r) sb; chain_trans sbisim t u v

(** Up to [sbisim] on both sides, valid in any chain element. *)
let chain_upto_sbisim (#e #b: esig u#a) (#r: Type u#r) (rr: crel e b r) (t t' u' u: ctree e b r)
  : Lemma (requires chain sb rr /\ sbisim t t' /\ rr t' u' /\ sbisim u' u) (ensures rr t u)
  = sbisim_in_chain rr t t'; sbisim_in_chain rr u' u;
    chain_trans rr t t' u'; chain_trans rr t u' u

(** Trees with the same transitions are bisimilar. *)
let sbisim_same_trans (#e #b: esig u#a) (#r: Type u#r) (t u: ctree e b r)
  : Lemma (requires forall l w. trans l t w <==> trans l u w) (ensures sbisim t u)
  = introduce forall (w: ctree e b r). sbisim w w with sbisim_refl w;
    sbisim_unfold t u

let sbisim_observe (#e #b: esig u#a) (#r: Type u#r) (t u: ctree e b r)
  : Lemma (requires observe t == observe u) (ensures sbisim t u)
  = introduce forall l w. trans l t w <==> trans l u w with trans_observe l t u w;
    sbisim_same_trans t u

let guard_sbisim (#e #b: esig u#a) (#r: Type u#r) (t: ctree e b r) : Lemma (sbisim (guard t) t) =
  introduce forall l w. trans l (guard t) w <==> trans l t w with trans_guard l t w;
  sbisim_same_trans (guard t) t

let ret_bind_sbisim (#e #b: esig u#a) (#r: Type u#r) (#s: Type u#s) (v: r) (k: r -> ctree e b s)
  : Lemma (sbisim (bind (ret v) k) (k v))
  = sbisim_observe (bind (ret v) k) (k v)

(** One half of the game for [bind]. *)
let bind_sim (#e #b: esig u#a) (#r: Type u#r) (#s: Type u#s) (rr: crel e b s)
  (t u: ctree e b r) (k k': r -> ctree e b s)
  : Lemma (requires sbisim t u /\ (forall v. sbisim (k v) (k' v)) /\
                    (forall t' u'. sbisim t' u' ==> rr (bind t' k) (bind u' k')) /\
                    (forall w w'. sbisim w w' ==> rr w w'))
          (ensures forall l w. trans l (bind t k) w ==> (exists w'. trans l (bind u k') w' /\ rr w w'))
  = introduce forall l w. trans l (bind t k) w ==> (exists w'. trans l (bind u k') w' /\ rr w w')
    with introduce _ ==> _
    with begin
      trans_bind_inv k l t w;
      sbisim_unfold t u;
      eliminate
        (exists (l0: label e r) (t': ctree e b r).
           ~(Val? l0) /\ l == relabel l0 /\ trans l0 t t' /\ w == bind t' k) \/
        (exists (v: r). trans (Val v) t stuck /\ trans l (k v) w)
      with eliminate exists (l0: label e r) (t': ctree e b r).
             ~(Val? l0) /\ l == relabel l0 /\ trans l0 t t' /\ w == bind t' k
           with eliminate exists u'. trans l0 u u' /\ sbisim t' u'
           with trans_bind_l k' l0 u u'
      and eliminate exists (v: r). trans (Val v) t stuck /\ trans l (k v) w
          with eliminate exists u'. trans (Val v) u u' /\ sbisim stuck u'
          with begin
            sbisim_unfold (k v) (k' v);
            eliminate exists w'. trans l (k' v) w' /\ sbisim w w'
            with trans_bind_r k' v u u' l w'
          end
    end

let sb_bind (#e #b: esig u#a) (#r: Type u#r) (#s: Type u#s) (rr: crel e b s)
  (t u: ctree e b r) (k k': r -> ctree e b s)
  : Lemma (requires sbisim t u /\ (forall v. sbisim (k v) (k' v)) /\
                    (forall t' u'. sbisim t' u' ==> rr (bind t' k) (bind u' k')) /\
                    (forall w w'. sbisim w w' ==> rr w w'))
          (ensures sb rr (bind t k) (bind u k'))
  = bind_sim rr t u k k';
    let rr' : crel e b s = fun x y -> rr y x in
    sbisim_sym t u;
    introduce forall v. sbisim (k' v) (k v) with sbisim_sym (k v) (k' v);
    introduce forall u' t'. sbisim u' t' ==> rr' (bind u' k') (bind t' k)
    with introduce _ ==> _ with sbisim_sym u' t';
    introduce forall w' w. sbisim w' w ==> rr' w' w
    with introduce _ ==> _ with sbisim_sym w' w;
    bind_sim rr' u t k' k

(** [bind] preserves [sbisim], by coinduction with the candidate relation of
    pairs of binds. *)
let sbisim_bind (#e #b: esig u#a) (#r: Type u#r) (#s: Type u#s) (t u: ctree e b r) (k k': r -> ctree e b s)
  : Lemma (requires sbisim t u /\ (forall v. sbisim (k v) (k' v)))
          (ensures sbisim (bind t k) (bind u k'))
  = let p : crel e b s = fun x y ->
      exists t u. sbisim t u /\ x == bind t k /\ y == bind u k' in
    introduce forall (rr: crel e b s). chain sb rr /\ (forall x y. p x y ==> rr x y) ==>
                                       (forall x y. p x y ==> sb rr x y)
    with introduce _ ==> _
    with introduce forall x y. p x y ==> sb rr x y
    with introduce _ ==> _
    with eliminate exists t u. sbisim t u /\ x == bind t k /\ y == bind u k'
    with begin
      introduce forall w w'. sbisim w w' ==> rr w w'
      with introduce _ ==> _ with sbisim_in_chain rr w w';
      sb_bind rr t u k k'
    end;
    coinduction_rel #(ctree e b s) #(ctree e b s) sb p
