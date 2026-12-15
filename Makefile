# One source (note.md) -> note.tex and note.pdf. Needs pandoc, mermaid-cli (mmdc), xelatex.
PANDOC_OPTS = --lua-filter build/mermaid.lua --pdf-engine=xelatex \
  -V mainfont="Latin Modern Roman" -V monofont="DejaVu Sans Mono" -V monofontoptions="Scale=0.85" -V geometry:margin=2.5cm -V colorlinks=true

all: note.pdf note.tex

note.tex: note.md build/mermaid.lua
	pandoc note.md $(PANDOC_OPTS) -s -o $@

note.pdf: note.md build/mermaid.lua
	pandoc note.md $(PANDOC_OPTS) -o $@

clean:
	rm -rf build/figures note.pdf note.tex

.PHONY: all clean
