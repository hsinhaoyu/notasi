# Manual style guide

How to write `doc/manual/`. Read this before writing or changing a page.

## The reader

Anyone who wants clear scores of gamelan music and doesn't work on
notasi's code: a player, a student, a teacher or a researcher (ADR
0070). They may never have programmed and have never heard of Scheme. They know
words like *pokok*, *kotekan*, *polos* and *sangsih*; they don't know
words like *s-expression*, *record* or *parse*.

## Tone

Friendly, plain and short. Talk to the reader as "you". Say what to do,
show it, then show what comes out.

- Not: "The reader parses the part form and resolves each token against
  the instrument's note vector."
- But: "Each word after the instrument's name is one step: a note to
  play, or a rest."

## Rules

- **Describe only what works now.** The manual documents behaviour that is
  implemented, never planned features. When a feature lands, its page lands
  in the same PR.
- **One idea per page**, and a page should fit on a screen or two.
- **Start from something to try, end with what it produces.** Every page
  that teaches notation has at least one complete example.
- **Examples are real files.** Put each example in
  `examples/manual/NAME.nts` (at the top of the repository) and show it
  with `{{#include ../../../examples/manual/NAME.nts}}`; never paste notation
  into a page by hand. `tests/manual.scm` checks that every example reads
  without errors and that every example is used by a page.
- **Errors in musician terms.** When showing a mistake, show the error
  message notasi gives and how to fix it. A mistake is a real file too:
  `examples/manual/mistakes/NAME.nts`, with the exact message notasi
  gives for it in `examples/manual/mistakes/NAME.txt`. Show both with
  `{{#include ...}}`.
  `tests/manual.scm` checks that each mistake fails with that message, so
  when a message changes, update its `.txt` file.
- **Templates in examples.** A template an example or mistake uses goes
  in a `templates/` folder beside it (`examples/manual/templates/`,
  `examples/manual/mistakes/templates/`), and is shown with
  `{{#include ...}}` too. `tests/manual.scm` doesn't read these as pieces.
- **Drawn scores are PNG.** Show an example's first score as
  `![…](figures/NAME.png)`, or its score SCORE as
  `figures/NAME_SCORE.png`. `make images` draws them into
  `examples/manual/images/`, where they are committed (CI draws the
  committed ones; see CLAUDE.md), and `make manual` copies them.
  A figure that isn't a score, such as the chart of the gong kebyar
  template's keys, is a Typst file, `examples/manual/NAME.typ`, shown
  as `figures/NAME.png` all the same.
- **No internals.** Don't mention Guile, modules, records or the JSON
  file, except on pages about installing or running notasi.
- **No links to developer documents** (ADR 0076): never to
  `doc/design/`, the ADRs or `CONTRIBUTING.md`. A teaching page links
  to its Reference page for the full rules.
- **Gallery links** point to the piece's file on `dev` (ADR 0077):
  `https://github.com/hsinhaoyu/notasi/blob/dev/examples/gallery/NAME.nts`.
- **Chapter**, not part or section, for the manual's own divisions:
  part and section are notasi's terms (glossary).
- British spelling (colour, centre), matching the rest of the repository.
- Manual typography follows Hugo Book: system font stack, no web fonts; see `theme/custom.css`.

## Outline

Five chapters (ADRs 0076, 0078), each with a landing page saying what
it is for, after a short introduction (ADR 0079): what notasi is, the
README's opening example, a link to the repository, and the chapters. Three levels: chapter, page, sub-page; the
sidebar folds. Add a page to `src/SUMMARY.md` only when it is written.

1. **Gallery**: drawings that show what notasi can do, from
   `examples/gallery/`, on one page the reader scrolls through, each
   drawing with text, and a link to its `.nts` file. Changes only when
   the user asks.
2. **Getting started: installing notasi**: installing on macOS and
   Linux, checking it works, a folder of your own.
3. **Tutorial**: worked pieces, each built up page by page from files
   in `examples/manual/`. Changes only when the user asks.
4. **Reference**: the full rules a user needs: the notation, one page
   or sub-page per form; score settings; the `notasi` command and its
   options; the templates; error messages, one sub-page per topic.
   Follows the code: a change users can see updates its Reference page
   in the same PR.
5. **Writing in Emacs**: installing the package, the mode and the
   preview.
