# Engineering on lab-scale Lean output

A methods note: how to turn a large, pinned Lean development published by a lab into something an existing library
can import. The working example is `openai/math` → Diaz's modulus conjecture (`carlok/diaz-modulus-lean`).

- [`note.md`](note.md): the source, with mermaid diagrams (GitHub renders them).
- [`note.pdf`](note.pdf) and [`note.tex`](note.tex): built from `note.md` by CI (pandoc, mermaid-cli, xelatex) and committed back on every change, so the three stay in sync. Edit only `note.md`. `make` builds them locally.

**Status:** draft, public since 2026-12-15. Written by Claude agents (Anthropic) under Carlo Perassi's direction.
