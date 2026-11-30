# Design idea: the manual's structure

Status: agreed in discussion (2026-11-30). Not the design until
promoted.

## The problem

The manual has two levels (mdBook's part titles and pages), and its
pages are a mix of teaching and rules. A user can't tell where to
start, or where to look something up. Several pages send the reader
to `doc/design/01-notation.md` for "the full rules", which is written
for developers.

## Settled

- **Three levels: chapter → page → sub-page.** Each chapter has a
  short landing page saying what it is for; pages nest under it, and
  sub-pages under them (Reference needs the third level). The sidebar
  folds (`[output.html.fold]` in `book.toml`).
- **"Chapter", not "part" or "section".** Both are notasi terms (a
  musician's part; `section`, from iteration 7), so the manual's own
  structure can't use them (glossary, ADR 0051).
- **Four chapters**, after the introduction:
  1. Gallery ([the gallery](2026-11-30-gallery.md))
  2. Tutorial ([the tutorial](2026-11-30-tutorial.md))
  3. Reference
  4. Writing in Emacs
- **Reference** holds the full rules a user needs: notation (one page
  or sub-page per form), score settings, the `notasi` command and its
  options, the templates that ship with notasi, and error messages.
  `errors.md` (582 lines) is split into sub-pages by topic, keeping
  "one idea per page" (`STYLE.md`).
- **Writing in Emacs**: the existing six pages, moved as they are.
- **No links to the design docs.** The manual is for users (ADR
  0070), and the design docs mean nothing to them. Five pages link to
  `01-notation.md` now (gong-cycles, patterns, pulses-and-durations,
  scales-and-strokes, scores); those rules move into Reference. This
  reverses the rule "Link to the full rules in the notation reference"
  in `STYLE.md`.
- Today's per-feature pages move into Reference, or are folded into
  the tutorial.

## Open

- Whether Reference pages are written from the design docs' rules in
  one go, or a page at a time as the skeleton is filled.
