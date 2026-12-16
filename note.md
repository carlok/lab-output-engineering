---
title: "Engineering on lab-scale Lean output: openai/math → Diaz"
author: "Carlo Perassi, with Claude (Anthropic)"
date: "Draft · 2026-12-15"
---

*Claude agents did the engineering and wrote this draft, under Carlo Perassi's direction. Every result below was
checked by a Lean build. Theorems and proofs taken from `openai/math` are OpenAI's; only the porting and engineering
are ours.*

# The problem

Labs now publish Lean developments of thousands of modules, pinned to one toolchain and left unmaintained. In our
example one 105-line file needs 177 GB to check. A library that wants a single theorem from such a dump has to
take all of it, at an old Mathlib.

# The method

Work by milestone: one theorem of the dump that an existing library needs.

```mermaid
flowchart LR
  A[Milestone] --> B[Import closure] --> C[Port] --> D[Engineer<br/>costly files] --> E[Bridge] --> F[Audit] --> G[Publish]
  G -.->|next| A
```

- **Closure.** Port only the modules the milestone imports.
- **Port.** Statements stay as the lab wrote them. A change forced by the new Mathlib is logged and reviewed.
- **Engineer.** Fix files that fail on cost (kernel timeouts, memory), not on API drift. Statements unchanged.
- **Bridge.** A short proof that the lab's statement gives the hypothesis the library assumes.
- **Audit.** Check the statement for vacuous hypotheses and weak conclusions.
- **Publish.** Into the user's library, with exact credit. Corollaries are a by-product.

# Example: openai/math → Diaz

**The dump.** `openai/math` at `0a7d702`: Lean v4.34.1, Apache-2.0, 5,984 modules in 41 import layers. Its headline
is Schanuel's conjecture, which needs the whole tree. Four exponentials (`FourExponentials`) is proved earlier, in
`Proofs/JointPeriods`, whose closure has 4,805 modules.

**The library.** `diaz-modulus-lean`, Lean and Mathlib v4.36.0, proves
`diaz_of_sfe : StrongFourExponentials → DiazModulusConjecture`. It needs four exponentials, not Schanuel. So the
first milestone is `JointPeriods`. That leaves out about 1,200 modules.

```mermaid
flowchart LR
  JP["JointPeriods<br/>4,805 modules"] --> BR["Bridge<br/>59 lines"] --> DZ["diaz_of_sfe"] --> DM["Diaz's modulus<br/>conjecture"]
```

## Bridge first

The bridge was written against OpenAI's statement files alone, which port in seconds. It has 59 lines and the
standard axioms. It uses the second clause of `FourExponentials`, the strong form over $\overline{\mathbb Q}$, and
four helper lemmas to match OpenAI's `span qbar (insert 1 {z | exp z ∈ qbar})` to Diaz's `LogAlgTilde`. So the
formulation risk was settled before the port finished. Once `JointPeriods` built, making it unconditional took one
line: `FourExponentials.assembled`.

## Port

Modules that build, of 5,984: 1,174 after pass 1 (12-13), 4,483 after pass 9 (12-14), 5,766 after pass 20 (12-15).

Each pass ranks failures by how many modules they block. Rule-based fixers take the mechanical ones. Agents take
the top blockers, one file each, under a written brief. A check gates every patch: build rc 0, and no new `sorry`,
axiom, `native_decide` or heartbeat option.

Most failures between v4.34 and v4.36 have one of a few causes:

| Change | Repair |
|:--|:--|
| `End`, `Aut`, `FundamentalGroup` became structures | `.asHom`, `.asIso`, `.of`, `fromPath` |
| lemmas became protected | `Matrix.one_apply`, `Polynomial.coeff_one_zero` |
| `ext` goes one level deeper into `ℤ_[p]` | `ext i j p : 3` |
| plain `import` is private under modules | `public import` |

Only the structure changes and one Mathlib rename force statement changes. Each is logged per declaration.

## Costly files

- **`PPOmegaAction`, 177 GB.** The cost comes from the statement of one lemma, not its proof. The kernel unfolds two
  `abbrev`s and compares a term of about 184k nodes; the elaborator does the same check in 3 s. It is on
  the Diaz path, with 17 modules above it. It builds unchanged on a rented 256 GB machine: 52 min, 167 GB
  peak. A second copy of the build running beside it was enough to get it killed for memory.
- **`PPProjective`, 116 GB.** Same family; 21 min on the same machine, unchanged.
- **`MixedLog`, kernel timeout.** Two slow defeq checks, the second hidden behind the first. Each is cheap when the
  sheaf theory is a variable and slow when it is concrete de Rham. The fix proves the conversion once over an
  abstract theory, then instantiates it. Three private lemmas; 394 s.
- **`Purity`, missing instance.** An import added by the port was private under v4.36 modules. One line.

## Second kernels

The bridge module was exported with `lean4export` (10 GB, 952,366 declarations: Mathlib, Diaz and the OpenAI
closure) and replayed on a rented machine (about $10).

| Checker | Verdict |
|---|---|
| con-leche `--verified` | accepted, 24 min |
| con-ron `--verified` | accepted, 2 h 55 min |
| lean4lean | no verdict: recursion limit at `EngineScales.assemblyStep`, a large `scl` arithmetic proof of OpenAI's |
| Lean `--paranoid` replay | no verdict: out of memory after 2 h 35 min in 256 GB |

At first the con-leche and con-ron binaries shipped with the v4.36.0 toolchain rejected one proof line in
`IsSlice.homeo`. They type a `have` by its value, and that loses a structure-eta step. Writing
`(comm p _).trans rfl` was enough for both. We reported it on
[con-leche#25](https://github.com/leanprover/con-leche/issues/25) without naming the version. The maintainer could
not reproduce it, and con-leche master (`61dd3ab`) does accept the original. The lesson: name the checker's version
in a report, and try its master first.

# Status

- **M1, four exponentials → Diaz: closed (12-15).** All 4,806 modules on the `JointPeriods` path build on v4.36.
  `diazModulusConjecture : DiazModulusConjecture` holds with no hypothesis and the standard axioms
  (`propext`, `Classical.choice`, `Quot.sound`). The statement files and `JointPeriods` itself are OpenAI's text,
  unchanged; 441 files below them carry patches. Some intermediate statements changed spelling only, because
  Mathlib v4.36 made `End` and `Aut` structures (`f` → `f.asHom`) and renamed a few notions; none changes meaning.
  Heavy builds cost about $7 of rented time. Code: [openai-math-v436-four-exp](https://github.com/carlok/openai-math-v436-four-exp),
  which builds with `lake build` from a fresh clone (16 December 2026). In the Diaz library:
  [After four exponentials](https://github.com/carlok/diaz-modulus-lean/blob/master/docs/after-four-exponentials.md).
- **M2, Schanuel: closed (12-16).** The other 1,178 modules build on v4.36 too, so all 5,984 do. It took
  three agent rounds plus one hand fix, 116 more patched files, about an afternoon, and no rented machine: only
  the two heavy files of M1 needed one. The new statement changes are spellings again, mostly a loop that must now
  be written `γ.toPath` because `FundamentalGroup` became an `End` structure. A generated file then took the 45
  theorems of the Diaz library that assumed Schanuel's conjecture and proved each without the hypothesis from
  OpenAI's `schanuel`, standard axioms only. Checked so far: module-by-module builds with return code 0 and the
  axiom prints, then on a rented machine ($14) a fresh-clone `lake build` of the whole tree (return code 0, 30,260
  jobs) and con-leche `--verified` on the export of the bridge (995,468 declarations, accepted). con-ron gave no
  verdict: the machine stopped while it was still running, after at least 2 h 36 min.
  Same repository; in the Diaz library: [After Schanuel](https://github.com/carlok/diaz-modulus-lean/blob/master/docs/after-schanuel.md).

Related: Sutherland checked the Schanuel claim independently on a 192-core machine.
`Guilhermefds/gieseking-transcendence` cut a 3,274-module closure for one theorem and derived that Gieseking's
constant is transcendental, the same closure-then-reuse idea.
