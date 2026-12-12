# Checking 2-SAT and Horn-SAT

A case has a nonnegative variable count `n` and a list `clauses` of signed
integer lists. Variables start at 1. The generator appends a `proof` object.
The checker reads all three fields and either prints the certified result
or exits with an error. For example, the same input works with either
`--case twosat` or `--case horn` on both commands.

```sh
printf '%s\n' '{"n":2,"clauses":[[1],[-1,2],[-2]]}' |
  python3 -I -B scripts/generate_tractable.py --case twosat |
  python3 -I -B scripts/verify_tractable.py --case twosat
```

When checking an external proof, compare its formula to the intended input.
The checker proves the claim for the formula in its input record.

The generator exports `solve_two(n, clauses)` and `solve_horn(n, clauses)`.
The independent checker exports `check_two(n, clauses, proof)` and
`check_horn(n, clauses, proof)`. They return True for SAT and False for UNSAT.
An invalid certificate raises `Invalid`. A model is a vector of integer bits
in variable order. The checker evaluates every original clause.

## Why the 2-SAT witnesses suffice

The Aspvall–Plass–Tarjan criterion says a 2-CNF is satisfiable precisely
when each variable and its negation belong to distinct strongly connected
components. A clause $a \lor b$ adds the implications $-a \to b$ and
$-b \to a$. A unit $a$ adds $-a \to a$. An empty clause expands to
contradictory units on a fresh variable numbered $n+1$.

* If $v$ and $-v$ share a component, breadth-first searches produce the
  paths `forward` and `backward` for the indicated positive `variable` $v$.
  Whichever literal is true implies its complement. The checker reconstructs
  legal edges and checks both paths, including endpoints. The closed walk
  can have even length. The contradiction comes from opposite literals.
* Otherwise take a topological rank $r$ of the components, increasing along
  intercomponent edges. Set literal $a$ true iff $r(a)>r(-a)$. Complementary
  literals get opposite values. For any edge $a \to b$ its contrapositive is
  present too. If $a$ is true then
  $r(-b)\le r(-a)<r(a)\le r(b)$, so $b$ is true. Both implications hold
  for each clause, hence the resulting `model` satisfies the formula.

The generator finds ranks by two iterative depth-first traversals
(Kosaraju's algorithm). Construction and certificate checking take linear
time and space in the variable and clause counts under the usual
constant-time dictionary assumption. Neither branches on truth values.

## What pairwise projections lose

Both 3-CNFs come with an exhaustive UNSAT check, a model for each
single-clause deletion and a satisfiable `twin` with the same list of
scopes up to order. Deletion witnesses prove inclusion minimality.

* The cube uses all eight sign patterns on three variables. Each clause
  excludes exactly one assignment. The twin replaces the final clause with
  a second copy of the first. Every individual clause in either formula
  permits all four assignments on each pair. Eight is the minimum clause
  count for UNSAT with three distinct variables per clause, since each
  clause excludes only one eighth of the assignment space.
* The tetrahedron has six edge variables. Each of its four vertex
  constraints fixes the parity of three incident edges using four clauses.
  One charge is odd, so summing the equations modulo two gives $0=1$.
  The twin has only even charges. The checker groups clauses by scope here.
  Even each complete vertex constraint admits all four values on every pair.

Thus each partial assignment on at most two variables has support in
each local constraint separately. A decision rule that keeps only these
unary and binary projections receives identical information for a SAT and
an UNSAT instance. This argument concerns local projections. It makes no
claim about algorithms that retain ternary clauses or derive additional
information by combining constraints.

## Horn completeness and the least model

Read a Horn clause as a rule $B \to h$ where $B$ contains the variables
appearing negatively. A missing positive head means $h=\bot$. An empty
body makes the rule immediately available. Repeated literals count once.

Start with every variable unmarked. Fire a rule when all its premises are
marked. Either mark a new head or report a headless conflict. The generator
tracks the remaining premises of each rule and queues ready rules. Each
body occurrence is processed at most once.

Every model contains the marked set by induction on firings. If a
headless rule fires, no such model exists. At a fixed point without
conflict, every rule with true premises has a true head. Setting exactly
the marks to true therefore gives a model contained in every model. This
proves both uniqueness of the least model and completeness of monotone
unit propagation for Horn refutation.

The `steps` list gives zero-based reason clause indices. Each clause must
reduce to a fresh positive unit after earlier marks. A final `conflict`
index must reduce to the empty clause. A final `model` must equal the
marked bits and satisfy the formula. These checks are linear in the input
and trail sizes. The extra truth tables below are finite cross-checks.

The non-Horn clause $x_1 \lor x_2$ has models $(1,0),(0,1),(1,1)$.
The first two are incomparable and minimal, so there is no least model.

## Checked corpus

| Family | SAT | UNSAT | Additional checks |
| --- | ---: | ---: | --- |
| 2-CNF | 99 | 164 | 8,678 witness edges. Truth tables for all but two 4,096-variable chains |
| Horn | 68 | 77 | 232 positive firings. All 275,890 assignments, including 65,903 models |
| 3-CNF | | 2 | 24 single-clause deletion witnesses and two SAT twins |
| Non-Horn | 1 | | Exact enumeration of minimal models |

The JSONL files add a unique `name` to each record. Both suites cover
every subset of the canonical nonempty, nontautological clauses on two
variables, with repetitions removed. This gives 256 binary formulas and
128 Horn formulas. The Horn suite reaches 16 variables. The checker also
requires rejection of 27 corruptions.
