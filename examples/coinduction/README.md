# Coinduction and choice trees in F*

A port of Damien Pous's coinduction library (the final chain and tower
induction) and of the core of choice trees (Chappe et al., POPL'23) to F*.
Choice trees are an abstract final coalgebra given by axioms, so that a native
`codata` type can later realise them. Strong bisimulation is defined with the
tower, and its basic laws are proved by tower induction. Trees are compared up
to bisimulation only: bisimilar trees are not assumed equal.

## Modules

- `Coinduction.Lattice`: complete lattices; predicates and binary relations.
- `Coinduction.Tower`: the chain, tower induction, `gfp`, the companion `t`, compatible functions.
- `Coinduction.Rel`: the tower on relations; chain elements inherit reflexivity, symmetry, transitivity.
- `CTree.Axioms`: interfaces `esig`, one layer `node`, and the axioms.
- `CTree.Core`: constructors, `coiter`, `bind`, `iter`.
- `CTree.Trans`: labelled transitions, and those of `bind`.
- `CTree.Bisim`: strong bisimulation `sbisim`: equivalence, up to `sbisim`, `guard t ~ t`, `bind (ret v) k ~ k v`, `bind` congruence.

## Checking

```sh
for m in Coinduction.Lattice Coinduction.Tower Coinduction.Rel \
         CTree.Axioms CTree.Core CTree.Trans CTree.Bisim; do
  fstar.exe --cache_dir _cache --cache_checked_modules --include . $m.fst
done
```

## Axioms

All in `CTree.Axioms`, valid in the set-theoretic model where `ctree e b r`
is the final coalgebra of `node e b r`:

- `ctree`: the carrier.
- `observe`: the coalgebra structure.
- `mk`, `observe_mk`: one-layer construction, `observe (mk n) == n`.
- `corec`, `observe_corec`: corecursion, where a seed unfolds into a layer of
  seeds or stops at a given tree.
