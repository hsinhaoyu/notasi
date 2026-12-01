GUILE ?= guile
GUILE_FLAGS = --fresh-auto-compile -L .

TESTS = $(wildcard tests/*.scm)

.PHONY: check check-emacs clean golden images lilypond manual manual-figures manual-serve

check:
	@status=0; \
	for t in $(TESTS); do \
	  echo "== $$t"; \
	  $(GUILE) $(GUILE_FLAGS) $$t || status=1; \
	done; \
	exit $$status

# The Emacs package (editors/emacs/, 08): its ERT tests, byte-compiling
# with warnings as errors, checkdoc and package-lint.  Not part of
# `make check`, which doesn't need Emacs.  EMACS is `emacs`, or the
# macOS app when `emacs` isn't on the PATH.  package-lint is installed
# from MELPA into build/emacs-packages/ the first time.
EMACS ?= $(or $(shell command -v emacs 2>/dev/null),$(wildcard /Applications/Emacs.app/Contents/MacOS/Emacs),emacs)
EMACS_BATCH = $(EMACS) -Q --batch
EMACS_DIR = editors/emacs

check-emacs:
	$(EMACS_BATCH) -L $(EMACS_DIR) -l ert -l $(EMACS_DIR)/notasi-mode-tests.el \
	  -f ert-run-tests-batch-and-exit
	@mkdir -p build/emacs
	cp $(EMACS_DIR)/notasi-mode.el build/emacs/
	$(EMACS_BATCH) -L build/emacs --eval '(setq byte-compile-error-on-warn t)' \
	  -f batch-byte-compile build/emacs/notasi-mode.el
	$(EMACS_BATCH) -l $(EMACS_DIR)/check.el -f notasi-check-checkdoc \
	  $(EMACS_DIR)/notasi-mode.el
	$(EMACS_BATCH) -l $(EMACS_DIR)/check.el -f notasi-check-package-lint \
	  $(EMACS_DIR)/notasi-mode.el

# Rewrite tests/golden/ from examples/ after an intended output change.
golden:
	$(GUILE) $(GUILE_FLAGS) tests/golden.scm --update

# The committed drawings (07, ADR 0052): every score of every gallery
# file into examples/gallery/images/, and each image a manual page links
# (figures/NAME.png for the example's first score, figures/NAME_SCORE.png
# for its score SCORE) into examples/manual/images/; a figure with its
# own examples/manual/NAME.typ is compiled from that.  Each folder is
# emptied first.  Needs Guile and Typst.  The committed images are the
# ones CI draws on Linux; images drawn elsewhere are for looking only.
# The images of the gallery's LilyPond files (NAME.ly, ADR 0064) are
# left alone: `make lilypond' draws them.
IMAGES_PPI = 144
# A figure that isn't a score, such as a chart of the template's keys,
# is a Typst file of its own, examples/manual/NAME.typ, compiled with
# Typst alone.  It gets the font a score would (notasi's sans-serif
# fonts, ADR 0045), as --input font.
TYPST ?= typst
FIGURE_FONT = $(shell for f in Helvetica Arial "DejaVu Sans" "Liberation Sans"; do \
  $(TYPST) fonts 2>/dev/null | grep -qx "$$f" && { echo "$$f"; break; }; done)
NOTASI = scripts/notasi
MANUAL_SRC = doc/manual/src
MANUAL_EXAMPLES = examples/manual

images:
	@mkdir -p examples/gallery/images $(MANUAL_EXAMPLES)/images
	@for p in examples/gallery/images/*.png; do \
	  [ -f examples/gallery/$$(basename $$p .png).ly ] || rm -f $$p; \
	done
	@rm -f $(MANUAL_EXAMPLES)/images/*.png
	@for f in examples/gallery/*.nts; do \
	  $(NOTASI) render $$f --all --format png --ppi $(IMAGES_PPI) \
	    -o examples/gallery/images/ >/dev/null || exit 1; \
	done
	@for f in $$(grep -oh 'figures/[a-z0-9_-]*\.png' $(MANUAL_SRC)/*.md | sed 's|figures/||; s|\.png$$||' | sort -u); do \
	  if [ -f $(MANUAL_EXAMPLES)/$$f.typ ]; then \
	    $(TYPST) compile --input font="$(FIGURE_FONT)" --ppi $(IMAGES_PPI) \
	      $(MANUAL_EXAMPLES)/$$f.typ $(MANUAL_EXAMPLES)/images/$$f.png || exit 1; \
	    continue; \
	  fi; \
	  n=$${f%%_*}; s=$${f#$$n}; s=$${s#_}; \
	  $(NOTASI) render $(MANUAL_EXAMPLES)/$$n.nts $${s:+--score $$s} \
	    --ppi $(IMAGES_PPI) -o $(MANUAL_EXAMPLES)/images/$$f.png >/dev/null || exit 1; \
	done

# The gallery's LilyPond files (ADR 0064): each examples/gallery/NAME.ly
# into examples/gallery/images/NAME.png, cropped to the music.  Needs
# LilyPond.  Run by hand and committed as drawn; CI doesn't run it.
LILYPOND ?= lilypond
LILYPOND_DPI = 200

lilypond:
	@mkdir -p build/lilypond examples/gallery/images
	@for f in examples/gallery/*.ly; do \
	  n=$$(basename $$f .ly); \
	  $(LILYPOND) -dcrop -dno-print-pages --png -dresolution=$(LILYPOND_DPI) \
	    -o build/lilypond/$$n $$f || exit 1; \
	  cp build/lilypond/$$n.cropped.png examples/gallery/images/$$n.png; \
	done

clean:
	rm -f *.log tests/*.log
	rm -rf doc/manual/book doc/manual/src/figures doc/manual/src/gallery

# The user manual (doc/manual/), built with mdBook into doc/manual/book/.
# Copy the committed images its pages show from examples/manual/images/
# into figures/, and the gallery's from examples/gallery/images/ into
# gallery/ (both generated, not committed), then build the book: mdBook
# alone, nothing is drawn (07, ADRs 0052, 0076).
manual-figures:
	@mkdir -p $(MANUAL_SRC)/figures $(MANUAL_SRC)/gallery
	@cp $(MANUAL_EXAMPLES)/images/*.png $(MANUAL_SRC)/figures/
	@cp examples/gallery/images/*.png $(MANUAL_SRC)/gallery/

manual: manual-figures
	mdbook build doc/manual

manual-serve: manual-figures
	mdbook serve doc/manual --open
