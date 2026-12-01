# Backlog

Work that is deferred: not part of any iteration yet. Each item links to
where it is discussed. An iteration takes items from here when its goal
needs them.

## Milestones

- **Scores in Typst documents**: milestone 5 of iteration 1's build
  order, designed in [06-documents.md](../design/06-documents.md), with
  [ADR 0016](../decisions/0016-documents-load-scores-from-a-side-file.md)
  still proposed. Not part of iteration 1 or 2.

## The old "v2 features"

Item 6 of the old build order:

| Feature | Where it stands |
|---|---|
| Repeats | Covered by iteration 2: `(rep N ...)` ([notation language](02-gold-and-tenzer/design_ideas/2026-11-21-notation-language.md)) |
| Syllables | Covered by iteration 2: names instead of colours, open and damped forms (Baris; [score](02-gold-and-tenzer/design_ideas/2026-11-21-score.md)) |
| Looping parts | Partly: in iteration 2 a colotomic part shorter than its cycle repeats ([notation language](02-gold-and-tenzer/design_ideas/2026-11-21-notation-language.md), `colotomy`). Other parts don't loop. |
| Sections | Taken up by iteration 7: [sections](07-sections-and-octaves/design_ideas/2026-11-28-sections.md) |

## Later, from iteration 2

From the "Later" list and the decisions marked "later" in
[`design_ideas/2026-11-21-iteration-2.md`](02-gold-and-tenzer/design_ideas/2026-11-21-iteration-2.md).
Neither target needs them; the design leaves room for them.

### Notation ([notation language](02-gold-and-tenzer/design_ideas/2026-11-21-notation-language.md))

- `(relative ...)` octaves
- Duration scaling `(* M ...)` and chord durations
- Pattern operators `:octave` (taken up by iteration 7 as a form: [octaves](07-sections-and-octaves/design_ideas/2026-11-28-octave.md)), `:drop-first`, `:drop-last`
- Patterns with parameters; patterns written in degrees only
- Patterns written for a scale (`:scale`) and shared between instruments,
  with `:octave` to change register (iteration 7 lets `(octave N PATTERN)` play a pattern on another instrument with the same scale)
- A surface syntax: a line-based text format without parentheses, as a
  second front end (ADR 0001; formerly a planned extension in 01)
- Stroke `n` (kelenang)
- Tagged versions of the music

### Colotomy and form ([colotomy](02-gold-and-tenzer/design_ideas/2026-11-21-colotomy.md), [notation language](02-gold-and-tenzer/design_ideas/2026-11-21-notation-language.md))

- `:lines N`: lines inside long cycles
- Departing from the colotomy, changing colotomies, sections (sections are taken up by iteration 7: [sections](07-sections-and-octaves/design_ideas/2026-11-28-sections.md))
- A pickup longer than a cycle
- Longgor forms and other meters
- Another timekeeper (`:timekeeper`, e.g. the kajar) or its own pattern
- Gongs never damped (`:damped no`)

### Internal representation ([internal representation](02-gold-and-tenzer/design_ideas/2026-11-21-internal-representation.md))

- An `ending` field on events (damped, ringing)
- `rep` blocks kept as spans in the piece

### Score ([score](02-gold-and-tenzer/design_ideas/2026-11-21-score.md))

- Systems one cycle long: `:system-length (cycles 1)`
- Marking damping in the music, instead of deriving the name form from
  the grid
- Instrument pictures, "etc." at line ends, colons after labels, systems
  side by side
- A level above groups (brackets)
- More colour schemes (by part, by octave)

## Later, from iteration 3

- **Strokes drawn at their durations**, as an option against ADR 0042's
  one column ([stroke width](03-refining-the-examples/design_ideas/2026-11-23-stroke-width.md)):
  done in iteration 7, as `:show-duration` on a score, group or part
  ([showing durations](07-sections-and-octaves/design_ideas/2026-11-29-show-duration.md)).
- **Choosing the font** of a standalone figure (`:font` on a score, or
  `notasi render --font`), beyond ADR 0045's list: later, if asked for
  ([sans-serif](03-refining-the-examples/design_ideas/2026-11-23-sans-serif.md)).

## Later, from iteration 4

- **Iteration 4's acceptance test, run by hand** on a fresh Emacs
  (Emacs 30 or later, and Emacs 29), following only the README and the
  manual: deferred when the iteration closed
  ([iteration 4, "Verification"](04-emacs-mode/README.md#verification)).

Changes to notasi itself that the Emacs package could use, not needed
for iteration 4's goal:

- **`notasi describe FILE`**: the instruments, notes, patterns and
  scores of a piece as data, for completion, Eldoc and Imenu, which
  come in a later iteration
  ([help while writing](04-emacs-mode/design_ideas/2026-11-24-editing-help.md)).
  The data part is `notasi render FILE --list --save-piece -` since
  iteration 5 (ADR 0058); completion, Eldoc and Imenu stay here.
- **A faster check** that finds mistakes without drawing (skipping
  Typst), and **a Guile process kept running** between drawings
  (`notasi serve`): not needed while a drawing takes about 0.6 s
  ([how a drawing is made](04-emacs-mode/design_ideas/2026-11-24-drawing.md),
  [live preview](04-emacs-mode/design_ideas/2026-11-24-live-preview.md)).
  The check is `notasi render FILE --list` since iteration 5, which
  reads the piece and draws nothing (05); `notasi serve` stays here.
- **Several mistakes at once**, collected by the reader instead of
  stopping at the first
  ([mistakes shown in the text](04-emacs-mode/design_ideas/2026-11-24-errors.md)).

In the Emacs package (08):

- **Completion, Eldoc and Imenu**, and where completion gets its facts
  (`notasi describe` above, or reading the forms in Emacs Lisp)
  ([help while writing](04-emacs-mode/design_ideas/2026-11-24-editing-help.md)).
- **A preview that scrolls with the cursor** in a long piece, and
  **highlighting a pattern's notes** in the picture
  ([live preview](04-emacs-mode/design_ideas/2026-11-24-live-preview.md)).
- **MELPA**, once the package has been used for a while
  ([the package](04-emacs-mode/design_ideas/2026-11-24-package.md)).
- **Screenshots of the preview** in the manual's chapter "Writing in
  Emacs", which shows only drawn figures for now
  ([documentation](04-emacs-mode/design_ideas/2026-11-24-documentation.md)).
- **Iteration 7's forms in notasi-mode**: `(xN ...)` isn't yet indented
  like `rep`, nor `octave` known as a form (iteration 7's
  `feat/repeat-octave` added them to the notation).

## Later, from iteration 5

- **Seeing what changed in a committed image**: how a reviewer compares
  an old and a new PNG in a PR
  ([the collection of examples](05-collapsed-and-gallery/design_ideas/2026-11-25-examples-collection.md)).
- **Damped forms for `pitch-name` and `key-number` note labels**: only
  `pitch-display-name` shows a pitch's `:damped` form; revisit if a
  piece needs it
  ([what a note shows](05-collapsed-and-gallery/design_ideas/2026-11-25-note-label.md), question 5).
- **More piece information**: `:arranger`, and a `:performance-year`
  apart from `:performer`, when a piece needs them
  ([information about a piece](05-collapsed-and-gallery/design_ideas/2026-11-24-piece-information.md), questions 5 and 10).
- **`bapang-32` in the template**, when a piece needs it; until then it
  is written in the piece
  ([bapang](05-collapsed-and-gallery/design_ideas/2026-11-24-bapang-and-colotomy.md), question 2).
- **`notes-collide` on `notes` rows and strokes**: on compact rows a
  stroke counts as its one drawn column, so two strokes on one key never
  collide; on `notes` rows a stroke still counts for its written length
  (a kempli `K _` then `K` a pulse later is an error there). Whether
  `notes` rows should measure drawn boxes too
  (`feat/collapsed-compact`; ADRs 0042, 0060).
- **Drawing every score from Emacs**: the package draws one score
  with `-o`; a command that runs `notasi render --all` could come later
  ([drawing every score](05-collapsed-and-gallery/design_ideas/2026-11-25-render-all-scores.md)).

## Later, from the discussion of 2026-11-27

- **Balinese musical symbols** (`U+1B61`–`U+1B6A`: dong, deng, dung,
  dang, dang surang, ding, daeng, deung, daing, dang gede). They already
  work as a pitch's `:alias` and `:display` (01: "Any text, including
  Unicode symbols"): tried on 2026-11-27 with Typst 0.15.1, in row
  labels and with `:note-label pitch-display-name`. The likely use is
  `(ding :alias i :display "᭦")`, typed as letters and drawn as
  symbols; the extra tones would serve a seven-tone pelog scale. What
  is missing:
  - **A font.** Typst's own fonts have no Balinese glyphs; without one
    the symbols are drawn wrong. Noto Sans Balinese (SIL OFL) covers
    all ten. Decide how notasi finds it (installed by the user, or
    shipped and passed with `--font-path`/`TYPST_FONT_PATHS`), and
    install it in CI before a committed image uses the symbols (07).
  - **Size.** The symbols are small marks next to the octave digit; a
    way to draw display names larger may be wanted.
  - **A demo and a manual page**, once the font question is settled.
- **The reader depends on the locale (a bug).** `notasi/reader.scm`
  opens `.nts` files with `call-with-input-file`, so Guile decodes them
  in the locale's encoding. Under `LANG=C` (common on CI machines and
  for programs started without a UTF-8 locale) a file with non-ASCII
  text is misread: the Balinese scale above fails with "`???` is used
  twice in `selisir`", and a `coding: utf-8` comment doesn't help.
  Fix: always read `.nts` files as UTF-8 (`#:encoding "UTF-8"`), with
  a test that reads a non-ASCII file under `LANG=C`.

## Later, from iteration 7

- **A part's own pickup** while the others use `:pickup (from-end P)` (a kendang lead-in, a solo opening), perhaps `(pickup TOKENS)` as a part's first token; and a written pickup in a piece with sections, e.g. a `(pickup (part …) …)` form ([pickup from the end](07-sections-and-octaves/design_ideas/2026-11-28-pickup-from-end.md)).
- **Showing sections in a score:** labels over each section, or a repeated section printed once, with each section use recorded in the piece (name, start, end) as pattern uses are ([sections](07-sections-and-octaves/design_ideas/2026-11-28-sections.md)).
- **Sections that depart from the colotomy** ([sections](07-sections-and-octaves/design_ideas/2026-11-28-sections.md)).
- **Copying a part with changes** ("the jublag, but this note differs") ([octaves](07-sections-and-octaves/design_ideas/2026-11-28-octave.md)).

## Later, from iteration 8

- **Follow "Getting started" by hand on a Linux machine** with nothing installed, as iteration 8's acceptance test item 4 asked. CI already installs Guile and Typst and runs everything on Linux; what hasn't been tried is a person following the page.
- **Split the error messages into pages by topic** (iteration 8's acceptance test item 6): today one Reference page, with a heading for each topic.
- **The Baris tutorial**, a fuller worked piece after Gambangan (iteration 8's goal).
