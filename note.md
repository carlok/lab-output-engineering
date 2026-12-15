---
title: "Engineering on lab-scale Lean output"
subtitle: "A method, with openai/math → Diaz's modulus conjecture as the working example"
author: "Carlo Perassi, with Claude (Anthropic)"
date: "Draft, 2026-12-15"
---

> **How this was made.** The engineering described here, and this note's first draft, were done by Claude agents
> (Anthropic) working under Carlo Perassi's direction. Every proof result reported below was checked by a Lean
> build, not by reading. The mathematics in the example belongs to its authors: the theorems and proofs taken from
> `openai/math` are OpenAI's; only the porting and engineering are ours.

> **Status.** Draft. The example's milestone M1 is not closed yet (see §5). Numbers are dated.

# 1. The situation

Frontier labs now publish very large Lean developments. They tend to be:

- **monolithic**: thousands of modules behind one headline theorem;
- **pinned** to a single Lean and Mathlib release, and not maintained after publication;
- **expensive to check**: in our example a single 105-line file needed 177 GB of memory;
- **openly licensed** (Apache-2.0 in the example).

They contain proved statements that nobody has made usable. A library that wants one of them faces the whole dump at
an old toolchain. This note describes the work that turns such a dump into something a library can import, and
reports one case.

# 2. The method

We work by **mathematical milestones**, not by files. A milestone is one theorem of the dump that some existing
library needs. Each milestone goes through the same steps.

```mermaid
flowchart LR
  A["Pick a milestone<br/>(a theorem another library needs)"] --> B["Import closure<br/>(only the modules it needs)"]
  B --> C["Port to the user's toolchain<br/>(statements fixed, proofs repaired)"]
  C --> D["Engineer the hard files<br/>(kernel and memory hogs)"]
  D --> E["Bridge<br/>(lab statement ⇒ user's hypothesis)"]
  E --> F["Audit the statement<br/>(vacuity, unused hypotheses)"]
  F --> G["Publish in the user's library<br/>credited, plus cheap corollaries"]
  G --> A
```

1. **Closure.** Compute the import closure of the milestone and port only that. The dependency graph is laid out
   in layers: layer 0 imports only Mathlib, layer *k* imports layers below *k*.
2. **Port.** Move the closure to the toolchain of the library that will use it. Statements stay as the lab wrote
   them. When the new Mathlib makes a statement ill-typed, the change is *forced*, recorded one by one, and reviewed by
   a human before publication.
3. **Engineer.** Some files fail for cost, not for API drift: kernel timeouts, memory caps. These get diagnosed
   (bisection, per-declaration timing) and repaired without changing statements.
4. **Bridge.** A short file proves that the lab's statement implies the hypothesis the user's library assumes. This is
   where differences in formulation show up.
5. **Audit.** A kernel-checked statement is only as good as its formulation. Check for vacuous hypotheses and for
   conclusions weaker than they look.
6. **Publish and mine.** The bridged result goes into the user's library with exact credit. Cheap corollaries are a
   side product, not the goal.

The product is a usable library. New theorems are a by-product.

# 3. Working example: `openai/math` → Diaz's modulus conjecture

## 3.1 The two ends

- **The dump.** `openai/math` at commit `0a7d702`, Lean v4.34.1, Mathlib `d13f23b`, Apache-2.0. 5,984 modules in 41
  import layers. Among its claims: Schanuel's conjecture (layer 41, the whole tree) and a four exponentials statement
  `FourExponentials` (proved in `Proofs/JointPeriods`, layer 39, 4,805 modules in its closure).
- **The user library.** `diaz-modulus-lean`, Lean and Mathlib v4.36.0. It proves
  `Diaz.diaz_of_sfe : StrongFourExponentials → DiazModulusConjecture`. Diaz needs four exponentials, not Schanuel.

So the first milestone, **M1**, is `JointPeriods`, not the headline theorem. It saves about 1,200 modules,
including the most expensive file of the tree.

```mermaid
flowchart LR
  JP["OpenAI: Proofs/JointPeriods<br/>proves FourExponentials<br/>(4,805 modules)"] --> BR["Bridge.lean (59 lines)<br/>FourExponentials ⇒<br/>Diaz.StrongFourExponentials"]
  BR --> DZ["Diaz.diaz_of_sfe"]
  DZ --> DM["DiazModulusConjecture"]
  SCH["OpenAI: Schanuel<br/>(5,984 modules)"] -.->|"M2, not needed by Diaz"| X["…"]
```

## 3.2 The bridge came first

The bridge was written before the port finished, against OpenAI's *statement* files only (`MixedTate/FourSpec`,
`MixedTate/Four`), which sit at layers 1–2 and port in seconds. It is 59 lines, uses only the second clause of
`FourExponentials` (the strong form over $\overline{\mathbb{Q}}$), and its axioms are `propext`, `Classical.choice`
and `Quot.sound`. It proves the conditional `FourExponentials → DiazModulusConjecture`. Writing it first settled the
formulation question early: OpenAI uses `span qbar (insert 1 {z | exp z ∈ qbar})` where Diaz uses `LogAlgTilde`, and
four helper lemmas close the gap.

The bridge becomes unconditional when the closure of `JointPeriods` builds.

## 3.3 Port progress

| Pass | Date | Modules ok (of 5,984) | Share |
|---|---|---|---|
| 1 | 2026-12-13 | 1,174 | 20% |
| 4 | 2026-12-14 | 3,363 | 56% |
| 9 | 2026-12-14 | 4,483 | 75% |
| 18 | 2026-12-15 | 5,729 | 95.7% |
| 19 | 2026-12-15 | 5,743 | 96.0% |

The loop: a build pass ranks failures by how many modules they block; rule-based fixers handle the mechanical cases;
agents take the top blockers one file each, under a written brief; a human-run check (no new `sorry`, axiom,
`native_decide` or heartbeat option; compile rc 0) gates every patch.

```mermaid
flowchart LR
  P["Build pass"] --> R["Rank failures<br/>by modules blocked"]
  R --> F["Rule fixers<br/>(mechanical)"]
  R --> AG["Agents<br/>(one file each, brief)"]
  F --> CK["Check: rc 0, no new sorry/axiom,<br/>statement unchanged or logged"]
  AG --> CK
  CK --> P
```

## 3.4 What breaks between v4.34 and v4.36

Most failures are API drift with a short list of causes:

| Change in Lean/Mathlib | Repair |
|---|---|
| `End`, `Aut`, `FundamentalGroup` became structures | `.asHom`, `.asIso`, `.of`, `fromPath` |
| protected lemmas | `Matrix.one_apply`, `Polynomial.coeff_one_zero`, … |
| new `Matrix.vec` clashes with local `vec` | qualify the local name |
| `ext` descends one level further into `ℤ_[p]` | cap it: `ext i j p : 3` |
| module system: plain `import` is private | `public import` when the content appears in public statements |
| `IsLattice` renamed `IsFullLattice` | rename (forced statement change, meaning unchanged) |

The structure changes are the only source of forced statement changes; they are logged per declaration for review.

## 3.5 Engineering the hard files

Three cases, each a different kind of cost.

- **`PPOmegaAction` (177 GB, 6,116 s).** Bisection showed the cost is the kernel's check of one *statement*: the
  definitional equality `LogSeries p ≡ (Ωc p).rg`. The kernel unfolds two `abbrev`s first and compares a term of
  about 184k unshared nodes. The elaborator does the same check in about 3 s. Proposed repair (untested): turn those
  `abbrev`s into `@[reducible] def`, which changes only the kernel's unfolding order. Not on M1's path.
- **`Geo/Deligne/MixedLog` (kernel timeout).** The original fails at 375 s with a kernel deterministic timeout. Timing
  each declaration separately found *two* slow checks, the second hidden behind the first. Both are a defeq between
  two presentations of the same complex. It is cheap when the sheaf theory is a variable and expensive when it is the
  concrete de Rham theory. Repair: prove the conversion once over an abstract theory, then instantiate. Three private
  lemmas, statements unchanged, 394 s.
- **`Deep/Frob/Purity` (instance not found).** A missing import added by the port was private under v4.36's module
  system; the fix is `public import`. One line.

# 4. Credit, licence, wording

- OpenAI's files keep their attribution and `LICENSE-OpenAI`; each modified file carries a line saying what was
  changed and by whom.
- Every result is labelled "OpenAI's", "OpenAI's, simplified", or "ours".
- A corollary of a lab theorem inherits the lab's formulation; the audit step is what keeps corollaries honest.
- No Mathlib pull requests are opened by agents.

# 5. Status and open items

- **M1** (four exponentials → Diaz): bridge done and conditional; port of the closure at about 96% of the tree; open:
  the remaining failing and blocked modules on the `JointPeriods` path, and three heavy files.
- **M2** (Schanuel): the remaining ~1,200 modules, including `PPOmegaAction`.
- **Forced statement changes**: listed per declaration in the port log (count TODO), for review before publication.
- **Audit**: a vacuity sweep over OpenAI's challenge statements has run; its results feed the bridge review.

# 6. Related work

- Sutherland's independent check of the Schanuel claim used a 192-core machine.
- `Guilhermefds/gieseking-transcendence` extracted a 3,274-module closure of `openai/math` for one theorem and derived
  the transcendence of Gieseking's constant from it: the same closure-then-reuse idea, applied by someone else.
