# One source (note.md) -> note.tex and note.pdf. Needs pandoc, mermaid-cli (mmdc), xelatex.
PANDOC_OPTS = --lua-filter build/mermaid.lua --pdf-engine=xelatex \
  -H build/style.tex -V fontsize=10.5pt \
  -V mainfont="TeX Gyre Pagella" -V sansfont="TeX Gyre Heros" -V monofont="DejaVu Sans Mono" -V monofontoptions="Scale=0.82" \
  -V geometry:"a4paper,margin=2.4cm"

all: note.pdf note.tex

note.tex: note.md build/mermaid.lua build/mermaid.json build/style.tex
	pandoc note.md $(PANDOC_OPTS) -s -o $@

note.pdf: note.md build/mermaid.lua build/mermaid.json build/style.tex
	pandoc note.md $(PANDOC_OPTS) -o $@

clean:
	rm -rf build/figures note.pdf note.tex

.PHONY: all clean
