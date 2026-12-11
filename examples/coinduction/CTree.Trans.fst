module CTree.Trans

(** The labelled transition system of choice trees. A transition descends
    through finitely many [Br] and [Guard] nodes to a [Step] (label [Tau]),
    a [Vis] (label [Obs]) or a [Ret] (label [Val], to [stuck]). *)

open CTree.Core

noeq type label (e: esig u#a) (r: Type u#r) =
  | Tau : label e r
  | Obs : c:e.op -> a:e.ans c -> label e r
  | Val : v:r -> label e r

(* Indices are kept as variables and the shape of [t] is a premise, so that
   matching on a derivation needs no unification modulo [observe].
   [squash p] is the type of proofs of [p], with no computational content. *)
noeq type trans_ (#e #b: esig u#a) (#r: Type u#r)
  : label e r -> ctree e b r -> ctree e b r -> Type u#(max a r) =
  | TrBr    : #l:label e r -> #t:ctree e b r -> #t':ctree e b r ->
              c:b.op -> k:(b.ans c -> ctree e b r) -> x:b.ans c ->
              squash (observe t == Br c k) -> trans_ l (k x) t' -> trans_ l t t'
  | TrGuard : #l:label e r -> #t:ctree e b r -> #t':ctree e b r ->
              u:ctree e b r -> squash (observe t == Guard u) -> trans_ l u t' -> trans_ l t t'
  | TrStep  : #t:ctree e b r -> #t':ctree e b r ->
              squash (observe t == Step t') -> trans_ Tau t t'
  | TrVis   : #t:ctree e b r -> c:e.op -> k:(e.ans c -> ctree e b r) -> x:e.ans c ->
              squash (observe t == Vis c k) -> trans_ (Obs c x) t (k x)
  | TrRet   : #t:ctree e b r -> v:r ->
              squash (observe t == Ret v) -> trans_ (Val v) t stuck

(** [trans l t t']: [t] steps to [t'] with label [l]. The [exists] truncates
    the derivation to a [prop]. *)
let trans (#e #b: esig) (#r: Type) (l: label e r) (t t': ctree e b r) : prop =
  exists (d: trans_ l t t'). True

(** One-step characterisation of [trans] by the observed layer. *)
let trans_node (#e #b: esig) (#r: Type) (l: label e r) (n: node e b r (ctree e b r))
  (t': ctree e b r) : prop =
  match n with
  | Ret v -> l == Val v /\ t' == stuck
  | Stuck -> False
  | Step u -> l == Tau /\ t' == u
  | Guard u -> trans l u t'
  | Vis c k -> exists x. l == Obs c x /\ t' == k x
  | Br c k -> exists x. trans l (k x) t'

let trans_inv_ (#e #b: esig) (#r: Type) (#l: label e r) (#t #t': ctree e b r) (d: trans_ l t t')
  : Lemma (trans_node l (observe t) t')
  = match d with
    | TrBr c k x _ d' -> introduce exists x. trans l (k x) t' with x and
                          introduce exists (d: trans_ l (k x) t'). True with d' and ()
    | TrGuard u _ d' -> introduce exists (d: trans_ l u t'). True with d' and ()
    | _ -> ()

let trans_unfold (#e #b: esig) (#r: Type) (l: label e r) (t t': ctree e b r)
  : Lemma (trans l t t' <==> trans_node l (observe t) t')
  = introduce trans l t t' ==> trans_node l (observe t) t'
    with eliminate exists (d: trans_ l t t'). True
         with trans_inv_ d;
    introduce trans_node l (observe t) t' ==> trans l t t'
    with begin match observe t with
    | Ret v -> introduce exists (d: trans_ l t t'). True with (TrRet #e #b #r #t v ()) and ()
    | Stuck -> ()
    | Step u -> introduce exists (d: trans_ l t t'). True with (TrStep #e #b #r #t #t' ()) and ()
    | Guard u ->
      eliminate exists (d: trans_ l u t'). True
      with introduce exists (d: trans_ l t t'). True with (TrGuard u () d) and ()
    | Vis c k ->
      eliminate exists x. l == Obs c x /\ t' == k x
      with introduce exists (d: trans_ l t t'). True with (TrVis #e #b #r #t c k x ()) and ()
    | Br c k ->
      eliminate exists x. trans l (k x) t'
      with eliminate exists (d: trans_ l (k x) t'). True
           with introduce exists (d: trans_ l t t'). True with (TrBr c k x () d) and ()
    end

let trans_observe (#e #b: esig) (#r: Type) (l: label e r) (t u w: ctree e b r)
  : Lemma (requires observe t == observe u) (ensures trans l t w <==> trans l u w)
  = trans_unfold l t w; trans_unfold l u w

(** Rules. *)
let trans_step (#e #b: esig) (#r: Type) (t: ctree e b r) : Lemma (trans Tau (step t) t) =
  trans_unfold Tau (step t) t

let trans_guard (#e #b: esig) (#r: Type) (l: label e r) (t w: ctree e b r)
  : Lemma (trans l (guard t) w <==> trans l t w)
  = trans_unfold l (guard t) w

let trans_ret (#e #b: esig) (#r: Type) (v: r) : Lemma (trans #e #b (Val v) (ret v) stuck) =
  trans_unfold #e #b (Val v) (ret v) stuck

(** Labels of [t] as labels of [bind t k]; [Val] labels do not occur. *)
let relabel (#e: esig) (#r #s: Type) (l: label e r) : label e s =
  match l with
  | Tau -> Tau
  | Obs c a -> Obs c a
  | Val _ -> Tau

let rec trans_bind_l_ (#e #b: esig) (#r #s: Type) (k: r -> ctree e b s)
  (#l: label e r) (#t #t': ctree e b r) (d: trans_ l t t')
  : Lemma (requires ~(Val? l)) (ensures trans (relabel l) (bind t k) (bind t' k)) (decreases d)
  = trans_unfold (relabel l) (bind t k) (bind t' k);
    match d with
    | TrBr c h x _ d' -> trans_bind_l_ k d'
    | TrGuard u _ d' -> trans_bind_l_ k d'
    | _ -> ()

(** A non-[Val] transition of [t] is one of [bind t k]. *)
let trans_bind_l (#e #b: esig) (#r #s: Type) (k: r -> ctree e b s)
  (l: label e r) (t t': ctree e b r)
  : Lemma (requires trans l t t' /\ ~(Val? l)) (ensures trans (relabel l) (bind t k) (bind t' k))
  = eliminate exists (d: trans_ l t t'). True with trans_bind_l_ k d

let rec trans_bind_r_ (#e #b: esig) (#r #s: Type) (k: r -> ctree e b s)
  (#lv: label e r) (#t #t': ctree e b r) (d: trans_ lv t t') (l: label e s) (w: ctree e b s)
  : Lemma (requires Val? lv /\ trans l (k (Val?.v lv)) w) (ensures trans l (bind t k) w)
          (decreases d)
  = trans_unfold l (bind t k) w;
    match d with
    | TrBr c h x _ d' -> trans_bind_r_ k d' l w
    | TrGuard u _ d' -> trans_bind_r_ k d' l w
    | TrRet v _ -> trans_unfold l (k v) w
    | _ -> ()

(** After [t] returns [v], [bind t k] continues with the transitions of [k v]. *)
let trans_bind_r (#e #b: esig) (#r #s: Type) (k: r -> ctree e b s)
  (v: r) (t t': ctree e b r) (l: label e s) (w: ctree e b s)
  : Lemma (requires trans (Val v) t t' /\ trans l (k v) w) (ensures trans l (bind t k) w)
  = eliminate exists (d: trans_ (Val v) t t'). True with trans_bind_r_ k d l w

(** The two ways [bind t k] can step. *)
let bind_inv (#e #b: esig) (#r #s: Type) (k: r -> ctree e b s)
  (l: label e s) (t: ctree e b r) (w: ctree e b s) : prop =
  (exists (l0: label e r) (t': ctree e b r).
     ~(Val? l0) /\ l == relabel l0 /\ trans l0 t t' /\ w == bind t' k) \/
  (exists (v: r). trans (Val v) t stuck /\ trans l (k v) w)

let rec trans_bind_inv_ (#e #b: esig) (#r #s: Type) (k: r -> ctree e b s)
  (#l: label e s) (#x #w: ctree e b s) (d: trans_ l x w) (t: ctree e b r)
  : Lemma (requires observe x == observe (bind t k)) (ensures bind_inv k l t w) (decreases d)
  = introduce exists (d: trans_ l x w). True with d and ();
    trans_unfold l x w;
    match observe t with
    | Ret v ->
      trans_unfold (Val v) t stuck; trans_unfold l (k v) w
    | Stuck -> ()
    | Step u ->
      trans_unfold Tau t u
    | Vis c h ->
      eliminate exists a. l == Obs c a /\ w == bind (h a) k
      with trans_unfold (Obs c a) t (h a)
    | Guard u ->
      let TrGuard u' _ d' = d in
      trans_bind_inv_ k d' u;
      introduce forall l0 t'. trans l0 u t' ==> trans l0 t t'
      with trans_unfold l0 t t'
    | Br c h ->
      let TrBr _ _ a _ d' = d in
      trans_bind_inv_ k d' (h a);
      introduce forall l0 t'. trans l0 (h a) t' ==> trans l0 t t'
      with trans_unfold l0 t t'

let trans_bind_inv (#e #b: esig) (#r #s: Type) (k: r -> ctree e b s)
  (l: label e s) (t: ctree e b r) (w: ctree e b s)
  : Lemma (requires trans l (bind t k) w) (ensures bind_inv k l t w)
  = eliminate exists (d: trans_ l (bind t k) w). True with trans_bind_inv_ k d t
