# Engineering on lab-scale Lean output

A methods note: how to turn a large, pinned Lean development published by a lab into something an existing library
can import. The working example is `openai/math` → Diaz's modulus conjecture (`carlok/diaz-modulus-lean`).

- [`note.md`](note.md): the source, with mermaid diagrams (GitHub renders them).
- `make` builds `note.tex` and `note.pdf` (pandoc, mermaid-cli, xelatex). CI builds them on each push to `note.md`.

**Status:** private draft. Written by Claude agents (Anthropic) under Carlo Perassi's direction.
