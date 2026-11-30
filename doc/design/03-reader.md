# 03 — Reader and validation

Status: implemented (iterations 2, 3, 5 and 7): iteration 2's milestone 1 (`feat/music`), all
five slices (see "Slices (iteration 2)"), and the **[scores]** cases
and step 12 with milestone 2 (`feat/scores`, 04 "Slices (iteration
2)"). No form or option raises `not-implemented` any more; the kind is
kept for later iterations. Tests in `tests/reader.scm`. The **[parts]**
cases (ADR 0038) since iteration 3's `feat/syntax`, tests in
`tests/syntax.scm`. The **[score-options]** cases and step 12's new
settings since `feat/drawing-header`, `feat/drawing-lines` and
`feat/drawing-rows` and `feat/drawing-output`. Iteration 7's reader,
in its five milestones (see "Iteration 7").

Everything in this document is **Implemented** unless it says
otherwise. Since slices 1 and 2: steps 1, 2, 3 to 7, step 9 for
tokens, `rep` and patterns (durations, `_`, `-`, `/`, `|`, `||`,
fragments with lead holds, pattern uses with `:step`, spans) in
`(notasi expand)`; step 8 (`check-pattern`: a pattern's notes, and the
instrument of each known pattern it uses, which is expanded only to
measure it; unknown patterns and cycles are found where it is used);
steps 10 and 11; the condition's `time` and `uses`; and every
**[syntax]**, **[durations]**, **[rep]**, **[colotomy]** and
**[patterns]** case.

Since iteration 5's `feat/collapsed-terms`: the piece information,
`:scheme by-pitch` (`by-degree` a bad value), and the error kinds
`bad-pitch`, `duplicate-pitch` and `pitch-ends-in-digit`, with
messages that say pitch. Since `feat/collapsed-labels`: `:note-label`
and the label options, `:note-names` and `:octave-numbers` unknown
keys and `:row-labels yes`/`no` bad values, and `needs-note-label`
(ADR 0054). Since `feat/collapsed-compact`: `:rows compact`, `:rows
single` a bad value, and `notes-collide` for one key only, on `notes`
and compact rows (ADRs 0055, 0060). Since `feat/collapsed-markers`:
`:part-marker`, its values checked with the group's options and its
parts after the members (ADR 0056). Since `feat/collapsed-annotation`:
the annotation row, pattern annotations and `(text ...)` (`bad-text`),
`:pattern-names` and `:pattern-level` unknown keys, and
`pattern-names-overlap` removed (ADR 0057). Iteration 5's reader is
built; see "Iteration 5". Since iteration 7's `feat/repeat-octave`:
`(xN ...)` and `(octave N ...)` in step 9, with the shift applied as
each note is struck, so a range error has the note's time and the full
chain of uses; the reserved names; and the error cases under "`xN`" and
"Octaves". Since `feat/pickup-from-end`: `:pickup (from-end P)` in a
piece without sections (step 9's pickup from the end, step 10's
from-end lengths), with `bad-pickup`, `no-colotomy` and
`incomplete-cycle` for it. Since `feat/sections`: `section` and the
piece's body (ADR 0073) in a file with one piece: steps 2 and 9's
sections, step 10's lengths, the pickup from the last section, the
body's place in the check order, and the error cases under "The body"
and "Sections", `pickup-needs-from-end`, and `part-outside-section`
for a piece with a body. Since `feat/several-pieces`: several pieces
in a file and `read-pieces-file`, `-port` and `-string` (ADR 0071),
piece names, `:piece`, default scores per piece, and the rest of the
error cases tagged **[iteration 7]**: iteration 7's reader is built.

## Responsibility

Turn a `.nts` file into a valid `piece` record, with its scores, or fail
with a clear error message. Nothing else in the system validates input.

## Modules

The reader is two modules (ADR 0035):

```
(notasi reader)  forms, templates, definitions, scores, errors
      │
      ├──▶ (notasi expand)  part tokens ─▶ timed events, pattern spans
      │          │
      ├──────────┴──▶ (notasi piece)
      │
      └──▶ (notasi style)   palette names, to check scores
```

- `(notasi expand)` turns tokens into events: durations, holds and
  rests, `rep`, patterns and their operators, and the `|` and `||`
  checks. It knows instruments and patterns, not files or forms, and
  depends only on `(notasi piece)`. Its errors carry a time and a chain
  of pattern uses; the reader adds the file and line.
- `(notasi style)` gives the reader its palette and scheme names, so an
  unknown palette is reported at its line.
- Layout still depends only on `(notasi piece)` (and `style`).

## Public interface

**Implemented**, unchanged:

```
(read-piece-file path)   → piece       ; raises on error
(read-piece-port port #:key directory)   → piece
(read-piece-string str #:key directory)  → piece   ; convenient for tests
```

Finding templates (**Implemented**):
- `(use "file.nts")` is relative to the folder of the file containing
  the `use`. For `read-piece-file` that is the piece file's folder; for
  a port or string there is no file, so `directory` is used instead
  (default: the current directory).
- `(use NAME)` searches Guile's `%load-path` for `templates/NAME.nts`.
  Running from the repo root with `-L .`, as the tests do, finds the
  repo's `templates/` folder; an installed package finds its own.
- A template's `file` (in errors) is the path it was found at: the
  `%load-path` entry joined with `templates/NAME.nts`, or the folder
  joined with the string (just the string when the folder is the
  current directory, so messages show `my-gamelan.nts`, not
  `./my-gamelan.nts`). Two `use`s reach the same template when the
  canonical paths are equal.

## Steps

1. **Read forms.** Call `read` repeatedly until EOF, with Guile's
   `r7rs-symbols` and `keywords` read options off (and restored
   afterwards), so that `|`, `||` and `:key` read as ordinary symbols.
   Guile's read errors (unbalanced parentheses, `. .`) are caught and
   re-raised as reader errors with the file and line.
2. **Dispatch** on the head symbol: `piece`, `use`, `scale`, `strokes`,
   `instrument`, `colotomy`, `pattern`, `part`, `score`. Unknown heads
   are errors; a top-level `group` gets its own error, pointing to
   `score`. A form that is an improper list is an error.
3. **Load templates** (**Implemented** rules, with more forms). For each
   `use`, read the template's forms (recursively for its own `use`
   forms, each file once) and merge its definitions:
   - Each definition remembers the file it came from.
   - A file's own definitions replace those from its templates.
   - Two templates of one file defining the same name is an error,
     unless both are the same definition from the same file, reached
     through two `use` paths.
   - A name defined twice in one file is an error.
   - These rules apply in every file: a template's own definitions
     replace those of the templates it uses, too.
   - "Defined by a template" includes what that template gets from its
     own templates. If the file itself defines the name, the two
     templates don't conflict, because the file's definition replaces
     both.
   - Using the same template twice in one file is allowed and has no
     extra effect. A template reached through two paths is loaded once.
   - Order of the merged definitions (`piece-scales`,
     `piece-instruments`, `piece-patterns`): depth-first load order. A
     template's definitions come after those of the templates it uses,
     in `use` order; the piece's own come last. A replaced definition is
     removed from its earlier place; the replacement is where its own
     file puts it. A template reached twice contributes once, at its
     first place.
   - A template may hold `scale`, `strokes`, `instrument`, `colotomy`,
     `pattern` and `use` forms.

   Errors in a template report the template's file and line.
4. **Split options.** For each form, take its positional arguments,
   then the `:key value` pairs (ADR 0026), then the body. `part` has no
   positional arguments, at the top level and inside a `colotomy`,
   whose parts are read by the same code (ADR 0038). A key is a
   symbol of `:` followed by a letter. Each form has its own keys; an
   unknown key, a key twice, a key with no value, or a key after the
   body has started is an error.
5. **Build scales and stroke sets.** Each pitch or stroke is a bare
   name or `(NAME :key value ...)` with `:alias`, `:display` and
   `:damped`. Fill in defaults (no aliases; `display` is the name as a
   string; `damped` `#f`) and build a table from every name and alias to
   its pitch.
6. **Resolve names** in order: scales and stroke sets → instruments →
   colotomies → patterns → parts → scores. All files are merged by now,
   so a template's instrument uses the piece's scale if the piece
   replaced it.
7. **Resolve keys and strokes** (**Implemented** rule), in instruments,
   colotomies, patterns and parts:
   - Pitched scale: split the symbol into a pitch and trailing octave
     digits (`i2` → `i`, `2`), look the pitch up by name or alias, and
     check the instrument has that key.
   - Stroke set: match the whole symbol against stroke names and
     aliases, since stroke names may end in a digit.
   - A duration suffix is split off first: `e2:1/4` is `e2` and `1/4`,
     `5:2` is key 5 and 2 pulses, `-:3` a rest of 3 pulses.
   - Always store the canonical name (`ding2`, never `i2`).
8. **Check patterns** where they are defined: resolve every token of a
   pattern's body against its `:instrument`, so a pattern is checked
   even if it is never used.
9. **Expand parts** (`(notasi expand)`). Expansion builds **fragments**:
   a list of items timed from 0, and a length in pulses. An item is an
   event (start, duration, notes), a check (time, `pulse` or `cycle`),
   or a lead hold (a leading `_`, which extends the event before the
   fragment when it is placed).
   - **Tokens to a fragment**: one pass, keeping the current duration
     (1 pulse at the start) and the current time. A note, key number or
     chord adds an event for the current duration; a duration suffix
     changes the current duration first. `_` extends the last event, or
     becomes the lead hold if there is none yet. `-` advances the time.
     `|` and `||` add checks. `/` is skipped.
   - **`rep`**: the body is expanded once into a fragment, with the
     duration in force before the `rep`, and placed N times; after the
     `rep`, the current duration is the body's last.
   - **A pattern use**: the pattern's body is expanded into a fragment,
     starting at 1 pulse; `:step N` moves each event's notes N pitches
     (or N keys) and checks them against the instrument again. After the
     use, the part's current duration is what it was before.
   - **Placing** a fragment shifts its items by the current time,
     applies its lead hold to the part's last event, and checks each
     check against the piece's time: `|` on a whole pulse, `||` on a
     cycle boundary.
   - **Spans**: each pattern use is recorded on the part as a
     `pattern-span`, with its depth and the names in force at that use.
10. **Lengths.** Every written part must have the same length as the
    first; with a colotomy, that length must be the pickup plus whole
    cycles. It is the piece's length (0 with no written parts).
11. **Generate parts**: the colotomy's parts, each laid end to end over
    the piece, and the timekeeper `kempli`, one stroke per pulse. They
    come after the written parts, with `origin` `colotomy` or
    `timekeeper` and the colotomy's location.
12. **Read scores**: check each score and its groups, fill every group
    in with its effective settings, its own, else the score's, else the
    default (ADR 0033), and turn the positions in `:from`, `:to` and
    `:breaks` into times. A file with no score gets the default score:
    every part in its own group, in part order, labelled with its name,
    location `#f`. Iteration 3 adds the settings `keys`,
    `octave-numbers?` (now `row-label-octave?`), `key-numbers?`,
    `row-labels?` (now `row-labels`), `display`,
    `background`, `cycle-label` and the
    `"Pulse"` default (02), checked as they are filled in; then, with
    the music, every note against a group's `keys` range, like
    `notes-collide`. Since `feat/collapsed-labels`: `note-label`,
    `note-label-octave?`, `row-labels` and `row-label-octave?`, in
    place of `note-names?`, `octave-numbers?` and `row-labels?`.
    `rows` `compact` since `feat/collapsed-compact`. `part-marker`
    since `feat/collapsed-markers`: a `:part-marker` entry's missing
    `:symbol` is `none`, its other missing keys `#f` (the template's
    defaults). `annotation` since `feat/collapsed-annotation`, in
    place of `pattern-names` and `pattern-level`: an annotation row's
    missing options are their defaults. Free text is collected with the
    part's events (step 9).
13. **Check the piece invariants** (02-piece.md).

## Error reporting

Errors say where and what, in musician terms:

```
jaya.nts:72: part `polos`, cycle 1, pulse 3 1/2, in pattern `polos-1`
  (line 74), used in pattern `polos` (line 82): note `u4` is not on
  instrument `pemade`
```

- Guile attaches source lines to list forms read from a port, so each
  top-level form has a line, and so does each list inside it (a pitch,
  a group, a group member, a `rep`, a pattern use). Atoms (notes,
  numbers, `:key`s) carry none: a token error is reported at its part's
  line with its time, and an option error at the line of the list that
  holds the option. Every location includes the file.
- A time is printed as a position: `cycle C, pulse P` with a colotomy
  (the pickup is cycle 0), or `pulse P` without one. A fraction is
  written as a mixed number, `4 1/2`. Inside a pattern, the message
  names every use on the way, innermost first, with each form's line.
- Every reader error is a `&notasi-syntax-error`, a subtype of `&error`,
  exported from `(notasi reader)`:

  | Field | Accessor | Value |
  |---|---|---|
  | kind | `notasi-syntax-error-kind` | a symbol naming the error case (below) |
  | file | `notasi-syntax-error-file` | string, or `#f` when read from a string or port |
  | line | `notasi-syntax-error-line` | 1-based, or `#f` when no form is to blame (e.g. `missing-piece`) |
  | part | `notasi-syntax-error-part` | part name (symbol), or `#f` |
  | time | `notasi-syntax-error-time` | exact rational in pulses, or `#f` |
  | uses | `notasi-syntax-error-uses` | the pattern uses, innermost first, as `(PATTERN . LINE)` pairs; `'()` outside patterns |

  The predicate is `notasi-syntax-error?`. The condition also carries a
  `&message` with the readable text. Tests check `kind` and the
  location fields, never the message. Inside a pattern's definition
  (step 8), `part` is `#f` and `time` is the time within the pattern.
- Checks run in this order, so a file with several problems always
  reports the same one:
  1. Read all forms (`read-error`).
  2. Each form, in file order, must be a proper list with a known head
     symbol (`improper-form`, `unknown-form`, `group-outside-score`).
  3. The `piece` form: present, first and only once (`missing-piece`,
     `piece-not-first`, `duplicate-piece`). Since `feat/several-pieces`:
     the `piece` forms, at least one, anywhere after the templates, each
     named when there are several (`missing-piece`, `unnamed-piece`,
     `duplicate-definition`); see "Iteration 7", "Check order".
  4. The `piece` form's title and options (`bad-title`, the option
     kinds).
  5. Templates, as in v1: the `use` forms of the piece file
     (`use-not-first`, `bad-form`), then each template in `use` order,
     depth-first (`template-cycle`, `template-not-found`, items 1 and 2,
     `not-in-template`, its own `use` forms, then items 6 and 7 for its
     definitions), then `template-conflict`. Items 6 and 7 then check
     the piece's own forms, and items 8 to 11 run over the merged
     definitions, in merged order.
  6. The shape and options of each form, in file order (`bad-form`, the
     option kinds).
  7. Duplicate definitions, in file order (`duplicate-definition`).
     Scales and stroke sets share one set of names; instruments,
     colotomies, patterns, parts and scores each have their own. Two
     parts on one instrument where either has no `:name` are not a
     duplicate here: check 13 reports them as `parts-need-names`.
  8. Each scale and stroke set, and each pitch or stroke in order
     (`bad-pitch`, `pitch-ends-in-digit`, `duplicate-pitch`,
     `reserved-name`).
  9. Each instrument: its scale (`undefined-scale`), then each note
     (`unknown-note`, `notes-not-ascending`, `duplicate-note`).
  10. Each colotomy: its parts' instruments (`undefined-instrument`),
      tokens (the token kinds) and lengths (`colotomy-part-length`).
  11. Each pattern: its instrument (`missing-option`,
      `undefined-instrument`), then its tokens left to right (the token
      kinds, and `wrong-instrument` for a pattern used inside it).
  12. The piece's colotomy and pickup (`undefined-colotomy`,
      `bad-pickup`, `no-colotomy`).
  13. Each part, in file order: its instrument (`undefined-instrument`),
      `parts-need-names`, then its tokens left to right, expanding
      patterns as they come (the token kinds and the pattern-use kinds).
  14. Lengths (`unequal-length`, `incomplete-cycle`).
  15. Generated parts' names (`duplicate-definition`).
  16. Each score, in file order: its options, then each group in order
      (its options, its members, its instruments), then the checks that
      need the music (`notes-collide`). After its members, whether the
      parts that `:part-marker` and `:annotation-part` name are among
      them (iteration 5). `pattern-names-overlap`, checked here before
      iteration 5, is gone.
- Which line an error reports:
  - The line of the list to blame: the form, or the list inside it
    (a pitch, a group, a member, a `rep`, a pattern use).
  - `piece-not-first`: the first form in the file (until
    `feat/several-pieces`, which removed the kind).
  - An atom on its own at the top level (e.g. `foo`), which has no
    position: the line where reading it stopped, i.e. where it ends.
  - `read-error`: the line where Guile stopped reading.
- Report the first error and stop.

## Error cases to cover (each needs a test)

Each case is tagged with the feature it belongs to, which iteration 2's
build order maps to a slice: **[v1]** for cases that are implemented and
keep their meaning, **[syntax]** (the `:key value` forms, `part`,
pitches), **[durations]**, **[rep]**, **[colotomy]**, **[patterns]** and
**[scores]**; iteration 3 adds **[parts]** (the forms of ADR 0038,
**Implemented**) and **[score-options]** (the score options of ADRs
0039–0041, `:keys` and `:display`, **Implemented**); iteration 5 adds
**[iteration 5]** (ADRs 0053–0057, **Implemented** over
`feat/collapsed`'s slices). Each case is
followed by its `kind`.

### Files and forms

- [v1] Missing or duplicate `piece` form: `missing-piece` (line `#f`),
  `duplicate-piece` (line of the second `piece` form).
- [v1] `piece` not the first form: `piece-not-first` (line of the first
  form in the file).
- [iteration 7] (ADR 0071, since `feat/several-pieces`):
  `duplicate-piece` and `piece-not-first` are removed; see "Iteration
  7".
- [v1] `piece` title not a string: `bad-title`.
- [v1] A form that is not a list, or whose head is not a known symbol
  (including the v1 form `text`): `unknown-form`.
- [syntax] A top-level `group`: `group-outside-score`, at its line. The
  message says groups are written inside a `score`.
- [v1] A lone `.` in a form (an improper list): `improper-form`; Guile
  read errors such as unbalanced parentheses or `. .`: `read-error`, at
  the line where Guile stopped.

### Options

- [syntax] A key with no value (at the end, or followed by another key),
  or a value of the wrong kind (`:pickup 1.5`, `:name "polos"`):
  `bad-option`. A wrong value for a pitch's `:alias`, `:display` or
  `:damped` is `bad-pitch` (see "Definitions").
- [iteration 5] A piece information key (`:composer` … `:remarks`)
  whose value is not a string: `bad-option`. Nothing else about it is
  checked.
- [iteration 5] A removed key (`:note-names`, `:octave-numbers`,
  `:pattern-names`, `:pattern-level`): `unknown-option`, as for any
  key the form doesn't take. A removed value (`:rows single`,
  `:row-labels yes` or `no`, `:scheme by-degree`): `bad-option`.
  Neither message mentions the old option.
- [syntax] A key the form doesn't take: `unknown-option`; a key given
  twice: `duplicate-option`.
- [syntax] A key after the body has started (e.g. after a part's first
  token): `option-after-body`.
- [syntax] A required key left out (a pattern's `:instrument`;
  [iteration 5] a group's `:annotation-part` when it has another
  `:annotation-…` option): `missing-option`.

All at the line of the list that holds the option.

### Templates (**[v1]**, unchanged)

- The same name from two templates used by one file, and not defined by
  the file itself: `template-conflict`, at the second definition in load
  order. The same definition reached through two paths is not a
  conflict.
- Template not found: `template-not-found`; a template already being
  loaded on the current chain of `use`s: `template-cycle`. Both at the
  `use` form.
- A `use` without exactly one argument, a symbol or a string:
  `bad-form`.
- A template containing a form other than `scale`, `strokes`,
  `instrument`, `colotomy`, `pattern` or `use`: `not-in-template` (the
  list of forms grows with [colotomy] and [patterns]).
- `use` after a definition, part or score: `use-not-first`.

### Definitions

- [v1] Duplicate definitions within one file: `duplicate-definition`
  (line of the second), in the namespaces of check 7.
- [v1] An instrument naming a scale or stroke set that isn't defined:
  `undefined-scale`.
- [v1] A `scale`, `strokes` or `instrument` form of the wrong shape (no
  name, a name that is not a symbol, no pitches or keys, a scale or
  key that is not a name): `bad-form`.
- [syntax] A pitch or stroke that is not `NAME` or `(NAME :key value
  ...)`, `:display` or `:damped` that is not a string, an `:alias` that
  is not a name or a list of names: `bad-pitch`, at the pitch's line
  when it is a list, else its scale's.
- [v1] Duplicate pitch or stroke name or alias within a set:
  `duplicate-pitch`. Pitch name or alias ending in a digit (scales
  only): `pitch-ends-in-digit`.
- [syntax] A pitch or stroke called `rep` or `@`, by name or alias:
  `reserved-name`. [iteration 5] `text` too. [iteration 7] `octave`,
  and `x` followed by digits (`x2`), too.
- [v1] Instrument notes: `unknown-note`, `notes-not-ascending`,
  `duplicate-note`, at the instrument's line, as in v1. An instrument
  with an option (v1's `show-names`) is `bad-form`: instruments take
  none.

### Parts and tokens

All at the part's line, with `part` and `time` set.

- [parts] A `part` without `:instrument`: `missing-option`. When its
  first token names an instrument (the old form, `(part gong ...)`),
  the message shows the new one: "write `(part :instrument gong ...)`".
  `:instrument` that is not a symbol: `bad-option`. A part with no
  tokens: `bad-form`. An instrument that isn't defined:
  `undefined-instrument`.
- [syntax] Two parts on one instrument where either has no `:name`:
  `parts-need-names`, at the second part's line.
- [v1] A key number outside 1 to the number of keys:
  `note-out-of-range`; a key or stroke that isn't on the instrument
  (`·` included): `unknown-note`.
- [durations] A duration that is not an exact positive number of pulses
  (`e2:0`, `e2:-1`, `e2:x`, `e2:0.5`), or a suffix on anything but a
  note, key number or `-` (`_:2`): `bad-duration`.
- [durations] `_` at the start of a part or after `-`, or a pattern
  starting with `_` used where no note comes before it:
  `hold-without-note`.
- [v1] A chord with fewer than two notes, the same note twice, or a
  member that is not a key number or a key or stroke name: `bad-chord`.
- [v1] Anything else, e.g. a string, `#t` or `1.5`: `unknown-token`.
- [rep] A `rep` that is not `(rep N TOKEN ...)` with N an exact positive
  integer and at least one token: `bad-rep`, at the `rep`'s line.
- [durations] `|` not on a pulse boundary: `misplaced-pulse-check`.
- [colotomy] `||` not at the end of a cycle: `misplaced-cycle-check`.
- [colotomy] `||` in a piece without a colotomy: `no-colotomy`.
- [iteration 5] A `(text ...)` that is not `(text STRING)` or `(text
  STRING LENGTH)`, with LENGTH a duration greater than 0 (as a duration
  suffix is, `1/2` or `2`): `bad-text`, at the `text` list's line. In
  a pattern's body it is checked where the pattern is defined, like
  the other tokens.

### Lengths

- [v1] A written part whose length differs from the first written
  part's: `unequal-length` (its line, `part` set, `time` `#f`).
- [colotomy] With a colotomy, a length that is not the pickup plus whole
  cycles: `incomplete-cycle`, at the first written part's line.

### Colotomies

- [colotomy] A `colotomy` form of the wrong shape (no name, a LENGTH
  that is not an exact positive integer, no parts): `bad-form`. A
  part's tokens give the token kinds, with `part` set to the colotomy
  part's name.
- [parts] Inside a `colotomy`, anything but a `part` form: `bad-form`;
  for the old form `(gong gong ...)` the message shows the new one,
  "write `(part :instrument gong ...)`". A colotomy part without
  `:instrument`: `missing-option`. Two colotomy parts on one instrument
  where either has no `:name`: `parts-need-names`. Errors in a
  colotomy part's form are at the part's own line.
- [colotomy] A colotomy part whose length does not divide the cycle:
  `colotomy-part-length` (the colotomy's line, `part` set).
- [colotomy] `:colotomy` naming a colotomy that isn't defined:
  `undefined-colotomy`, at the `piece` form.
- [colotomy] `:pickup` that is not a whole number of pulses from 0 to
  one cycle (`-1`, `1/2`, `3/2`, more than a cycle): `bad-pickup` (a
  decimal such as `1.5` is not exact, so it is `bad-option`); `:pickup` without `:colotomy`: `no-colotomy`.
  Both at the `piece` form.
- [colotomy] A written part with the name of a generated part
  (`kempli`, or a colotomy part's): `duplicate-definition`, at the
  written part's line.

### Patterns

- [patterns] A `pattern` form with no name, a name that is not a symbol
  or starts with `:` or `@`, or no tokens: `bad-form`.
- [patterns] An `:instrument` that isn't defined: `undefined-instrument`.
- [iteration 5] An `:annotation` that is not a string: `bad-option`.
- [patterns] In a pattern's body, checked where it is defined: the token
  kinds above (`part` `#f`, `time` within the pattern), and a pattern
  for another instrument used inside it: `wrong-instrument`.
- [patterns] `@NAME` or `(@ NAME ...)` naming no pattern:
  `undefined-pattern`; a pattern that uses itself, directly or through
  others: `pattern-cycle`; a pattern used in a part (or pattern) on
  another instrument: `wrong-instrument`.
- [patterns] A pattern use that is not `(@ NAME :key value ...)`:
  `bad-pattern-use`, at its line. Its operators give the option kinds:
  `:step` takes an exact integer, `:short` and `:long` strings
  ([iteration 5] and `:annotation`); the
  later operators (`:octave`, `:drop-first`, `:drop-last`) are
  `unknown-option` until they are built.
- [patterns] A note moved by `:step` off the instrument's keys:
  `moved-note-out-of-range`.

All errors at a use carry the part, the time and the chain of uses.

### Scores

- [scores] A `score` form with no name or a name that is not a symbol,
  or a body item that is not a `group`: `bad-form`. A `group` whose
  label is not a string, with no parts, or a member that is not a part
  name or `(PART :label STRING)` (since `feat/show-duration`, also
  `:show-duration`; see "Iteration 7"): `bad-form`, at the group's line.
- [scores] Duplicate score names: `duplicate-definition`.
- [score-options] A score name containing `_` (ADR 0040): `bad-form`,
  at the score's line.
- [scores] Score and group options: the option kinds above; a score-only
  option on a group: `option-wrong-level`; a bad value (an unknown
  palette or scheme, a colour that is not `"#rrggbb"`, a length that is
  not a number with a Typst unit, a symbol not among the option's
  choices): `bad-option`.
- [scores] A position (`:from`, `:to`, `:breaks`) that is not
  `(CYCLE PULSE)` with a colotomy or a pulse number without one, or that
  lies outside the piece: `bad-position`; `:from` not before `:to`:
  `bad-range`.
- [scores] A group naming a part that isn't defined, written or
  generated: `undefined-part` (`part` set to the name).
- [scores] A part in two groups of one score, or twice in one group:
  `part-in-two-groups`.
- [scores] A group with parts on two different pitched instruments:
  `mixed-pitched-group` (`part` set to the first part on a second
  pitched instrument).
- [scores] A group mixing pitched and stroke instruments (ADR 0034):
  `pitched-with-strokes` (`part` set to the first part of the other
  kind).
- [scores] `:fill none` with `:note-label none`: `needs-note-label`
  (`needs-note-names` before `feat/collapsed-labels`, which also
  covered `parts` and `single` rows), its message naming
  `:note-label`. `parts` and compact rows may be colour only.
- [scores] With `:rows notes` or `compact`, two notes on one key that
  share a column without being a unison (the same key, start and
  length): `notes-collide` (`part` set to the second part, `time` set
  to the first shared column). Before `feat/collapsed-compact`, `:rows
  single` also refused any two notes in one cell. [iteration 5]
  `compact` adds a row where different keys sound together (04), so
  only one key's notes collide there (ADR 0060), measured as drawn: a
  pitched note for its length, a chord as its lowest key, and a stroke
  as its one column, so two strokes never collide. On `notes` rows a
  note counts for its written length, strokes too.
- [scores] Different pattern names overlapping in one group at the
  chosen level: `pattern-names-overlap` (`part` and `time` set).
  [iteration 5] Removed with `:pattern-names`: an annotation row takes
  one part, so its names can't clash.
- [score-options] `:cycle-label`, `:pulse-label` not a string;
  `:row-label-octave`, `:note-label-octave` or `:key-numbers` not `yes` or `no`; `:background` not one of `grid`,
  `vertical`, `horizontal`, `empty`: `bad-option`.
- [score-options] `:keys` not `used`, `all` or `(LOW HIGH)`; a LOW or
  HIGH that is not a key of the group's instrument, or LOW above HIGH;
  a range on a group of strokes: `bad-option`, at the line where it is
  written (on the score, checked against each group it applies to).
  `:keys` written on a `:rows parts` or `compact` group: `bad-option`;
  inherited from the score, it is ignored there.
- [score-options] `:key-numbers yes` written on a group of strokes, or
  on a `:rows parts` or `compact` group: `bad-option`; inherited from the score, it is ignored there (the
  group's `key-numbers?` is `#f`).
- [score-options] A note outside a group's `:keys` range:
  `outside-keys` (the group's line, `part` and `time` set). The message
  names the note and the range: "part `ugal`, cycle 2, pulse 3: `a2` is
  outside the keys shown, `a1` to `u2` (:keys)".
- [score-options] `:display` that is not a list of `(STROKE STRING)`,
  or a STROKE that is no stroke of an instrument in the group (on a
  score, in any of its groups): `bad-option`.
- [iteration 5] `:note-label` not `none`, `pitch-name`,
  `pitch-display-name` or `key-number`; `:row-labels` not `none`,
  `pitch-name` or `pitch-display-name`; `:note-label-octave` or
  `:row-label-octave` not `yes` or `no`; `:rows` not `notes`, `parts`
  or `compact`: `bad-option`.
- [iteration 5] `:part-marker` or any `:annotation-…` option on a
  score: `option-wrong-level`, at the score's line. Both are group
  options.
- [iteration 5] `:part-marker` that is not a list of `(PART :key value
  ...)`; a PART that is not a member of the group, or named in two
  entries; a key other than `:symbol`, `:symbol-size`,
  `:symbol-color`, `:border` and `:border-width`, or a key twice; a
  `:symbol` not `none`, `dot`, `ring` or `cross`; a `:symbol-size`
  that is not a number greater than 0 and at most 1; a `:symbol-color` or `:border`
  that is not `"#rrggbb"`; a `:border-width` that is not a length:
  `bad-option`, at the group's line (`part` set to PART where there is
  one). Everything inside the value is `bad-option`, as for
  `:display`.
- [iteration 5] An `:annotation-part` that is not a member of the
  group (defined or not): `bad-option` (`part` set to the name). An
  `:annotation-position` not `above` or `below`; an
  `:annotation-align` not `left`, `center` or `right`; an
  `:annotation-level` that is not an exact integer from 0; an
  `:annotation-text` not `short`, `long` or `annotation`; an
  `:annotation-label` that is not a string: `bad-option`. Another
  `:annotation-…` option on a group without `:annotation-part`:
  `missing-option`, its message naming `:annotation-part`.

## Iteration 5

**Implemented** (ADRs 0051, 0053–0057), over `feat/collapsed`'s five
slices. What the reader added and removed; the records it fills are in
02, "Iteration 5". The error cases are tagged **[iteration 5]** above.

- **Piece information**: the `piece` form takes the nine keys of 01,
  each a string, kept in `piece-info` in the order written (step 4).
- **Pattern annotations**: `pattern` takes `:annotation STRING`, and
  `(@ ...)` takes it as an operator. Each span records the annotation
  in force at its use: the use's, else the pattern's, else `#f`.
- **Free text** (step 9): `(text STRING)` and `(text STRING LENGTH)`
  are tokens that take no time and don't change the current duration.
  Each adds a free-text item to the fragment at the current time;
  `rep` and pattern uses place it like the other items, so every
  repetition and every use carries it. It makes no event, holds
  nothing, and is not a note for `_` (`_` after a text holds the note
  before it). `(notasi expand)`:
  - `expand-part` returns `(values EVENTS LENGTH SPANS TEXTS)`, TEXTS
    the part's free text sorted by start; `expand-tokens` is
    unchanged.
  - `check-pattern` checks `(text ...)` in a pattern's body.
  - A bad `(text ...)` is `bad-text`, with `expansion-error-line` set
    to the `text` list's line.
- **Scores**: the new options and values of 01 (`:note-label`,
  `:note-label-octave`, `:row-labels`, `:row-label-octave`, `:rows
  compact`, `:part-marker`, the `:annotation-…` options, `:scheme
  by-pitch`) are read and checked as in "Scores" above, and filled in
  with the score's and the defaults (step 12). `:part-marker` and the
  `:annotation-…` options are group options only.
- **Removed**, with no migration: `:note-names`, `:octave-numbers`,
  `:pattern-names` and `:pattern-level` become keys no form takes;
  `:rows single`, `:row-labels yes`/`no` and `:scheme by-degree`
  become values no option takes. `pattern-names-overlap` is removed,
  and `notes-collide` keeps only its case of one key, on `notes` and
  `compact` rows.
- **`text` is reserved**, as `rep` and `@` are: no pitch or stroke
  may be called `text`.
- **Colotomies**: the template's `bapang` becomes `bapang-8` and
  `bapang-16`, with `gegaboran` (ADR 0053). The reader doesn't change:
  `:colotomy bapang` is `undefined-colotomy`.
- **Error kinds renamed** to the glossary's terms (ADR 0051), with the
  reader's other changes. Tests check kinds, so they change with them:

  | Before | Now | Slice |
  |---|---|---|
  | `bad-degree` | `bad-pitch` | **Implemented** (`feat/collapsed-terms`) |
  | `duplicate-degree` | `duplicate-pitch` | **Implemented** (`feat/collapsed-terms`) |
  | `degree-ends-in-digit` | `pitch-ends-in-digit` | **Implemented** (`feat/collapsed-terms`) |
  | `needs-note-names` | `needs-note-label` | **Implemented** (`feat/collapsed-labels`), with its rule |

  Messages say "pitch" and "key", never "degree" or "note name".

## Slices (iteration 2)

**Implemented.** Milestone 1 of iteration 2 (`feat/music`) is built in five
slices, each its own branch and PR into `dev`, started with
`/start-milestone <branch>`. Each slice changes the records (02), the
reader, and every layer it touches, and updates the examples, golden
files and manual pages it affects, so that after each one `make check`
passes and the manual describes what the code does. Each covers the
error cases tagged with its feature, and the steps above that they need.

1. **Implemented.** `feat/music-syntax` **[syntax]**: reading with `r7rs-symbols` and
   `keywords` off; step 4 (`:key value` options) for every form;
   `(part INSTRUMENT :name NAME ...)`; pitches and strokes with
   `:alias`, `:display` and `:damped`; instruments without options;
   `·` and the top-level `group` gone. Until milestone 2, every part is
   drawn in its own group, and no note shows its name. Decided for this
   slice:
   - Time stays in integer steps until slice 2, so `piece` takes two
     transitional options, `:steps-per-pulse N` (default 4) and
     `:steps-per-system N` (default: one system), exact positive
     integers (`bad-option` otherwise). Slice 2 removes them.
   - `colotomy`, `pattern` and `score` forms are known heads that raise
     `not-implemented` at the form's line, in a piece or a template,
     until their slices build them.
   - Tests written in the v1 syntax are translated to the new syntax,
     keeping what they check; tests of what this slice removes are
     deleted or turned into the new errors.
2. **Implemented.** `feat/music-durations` **[durations]**: `(notasi expand)` (ADR 0035)
   and step 9 for tokens: times as exact rationals in pulses (02),
   duration suffixes and the current duration, `_` and `-`, `|` checks,
   `/`; the condition's `time` and `uses` fields, with positions as
   `pulse P`; `steps-per-pulse` and `steps-per-system` gone, and layout
   deriving the step (04, "The step"), with systems one per piece until
   scores. Decided for this slice:
   - `piece` gains only what this slice needs:
     `(make-piece title length scales instruments parts groups)`, with
     `length` an exact rational in pulses; `steps-per-pulse` and
     `steps-per-system` go. Later slices add their own fields, and
     milestone 2 replaces `groups` with `scores`.
   - `(notasi expand)` resolves keys and strokes (step 7 for tokens moves
     into it) and exports `(expand-tokens tokens instrument)` →
     `(EVENTS . LENGTH)`: event records with exact rational starts and
     durations, and the written length in pulses (trailing rests
     included). Its errors are `&expansion-error`, a subtype of
     `&error`, with `expansion-error?`, `expansion-error-kind`,
     `expansion-error-time` (pulses from the start of the tokens, or
     `#f`) and `expansion-error-uses` (`'()` until patterns), and a
     `&message` without a location. The reader catches it, adds the
     file, line and part, and raises `&notasi-syntax-error` with the
     same kind, `time` and `uses`.
   - `part-steps` becomes `part-end` and `events-at` takes a time
     (02, "Derived values").
   - Without a colotomy, a time T is written `pulse P` with P = T + 1,
     a fraction as a mixed number: time 3/2 is "pulse 2 1/2", e.g.
     "part `ugal', pulse 2 1/2: …". A `time` of `#f` prints no
     position.
3. **Implemented.** `feat/music-rep` **[rep]**: `rep`. Decided for this slice:
   - `&expansion-error` gains a field `line`, accessor
     `expansion-error-line`: the 1-based line of the list to blame
     (Guile's source line of a `rep`), or `#f`. The reader reports
     that line when it is set, else the part's line. `bad-rep` sets it.
   - A `rep` body may start with `_`: it holds the note before the
     `rep` the first time, and the body's last note each time after
     (a lead hold, as for patterns); with no note there it is
     `hold-without-note` at that time.
   - `rep` may be nested. A `|` in the body is checked at every
     repetition; any other mistake in the body is reported at its time
     in the first repetition.
4. **Implemented.** `feat/music-colotomy` **[colotomy]**: `colotomy` forms, `:colotomy`
   and `:pickup`, generated parts (step 11), `||` checks, lengths
   (step 10), positions as `cycle C, pulse P`, `time->position` and
   `position->time`. Decided for this slice:
   - The timekeeper `kempli` is always generated, with or without a
     colotomy. It plays the piece's instrument `kempli` when there is
     one; otherwise a built-in one (instrument `kempli`, one stroke `K`),
     which is not in `piece-instruments` or `piece-scales`. A timekeeper
     on the built-in instrument is never printed: it gets no default
     group (and, in milestone 2, the default score leaves it out and a
     score that names it is `undefined-part`). A written part called
     `kempli` is `duplicate-definition`.
   - Records: `(make-piece title length pickup colotomies scales
     instruments parts groups)`; `(make-part name instrument events
     origin location)`, `origin` one of `written`, `timekeeper`,
     `colotomy` (slice 5 adds `spans` before `location`);
     `(make-colotomy name length timekeeper parts location)`, its parts
     over one cycle, `timekeeper` the symbol `kempli`. `(time->position
     piece time)` is `(CYCLE PULSE)`, or the pulse number `TIME + 1`
     without a colotomy; `(position->time piece cycle pulse)` and
     `(position->time piece pulse)` invert it.
   - Generated parts come after the written ones, the colotomy's parts
     first, then `kempli`. A colotomy part is laid so that every cycle
     ends on the colotomy's last pulse; with a pickup it starts partway
     through cycle 0, and a stroke starting before time 0 is cut at 0.
     The timekeeper strikes `K` at every whole pulse, one pulse long,
     the last stroke cut at the piece's end.
5. **Implemented.** `feat/music-patterns` **[patterns]**: `pattern` forms, checked where
   they are defined (step 8), `@NAME` and `(@ NAME :step :short :long)`,
   spans, and errors that name the chain of uses. Decided for this slice:
   - Records as in 02: `(make-piece title length pickup colotomies
     scales instruments patterns parts groups)`; `(make-part name
     instrument events origin spans location)`; `(make-pattern name
     instrument short long location)`; `(make-pattern-span pattern short
     long start end depth)`.
   - `(notasi expand)`: `expand-tokens` keeps its interface and result,
     and gains `#:patterns`, an alist from a pattern's name to
     `(PATTERN . TOKENS)`. `(expand-part tokens instrument #:key cycle
     pickup patterns)` returns `(values EVENTS LENGTH SPANS)`;
     `expand-tokens` is it without the spans. `(check-pattern tokens
     instrument #:key patterns)` checks a pattern's body where it is
     defined (step 8), its errors at times within the pattern.
   - An error's `uses` lists `(PATTERN-NAME . LINE)` pairs, innermost
     first, LINE the line of that pattern's `pattern` form; the error's
     own line stays the part's (or the `(@ ...)` list's, for
     `bad-pattern-use`).
   - `:step N` moves a note written by name N pitches along the scale,
     which must land on a key of the instrument; a key number or a
     stroke moves N keys.

The **[scores]** cases are built in milestone 2 (04, "Slices").

## Iteration 7

**Implemented** (ADRs 0071–0074), in iteration 7's five milestones.
The notation is in 01, the records in 02, "Iteration 7". Every file
written before reads as before and gives the same piece, so its
figures don't change.

### Public interface

```
(read-pieces-file path)                   → list of piece   ; raises on error
(read-pieces-port port #:key directory)   → list of piece
(read-pieces-string str #:key directory)  → list of piece
```

- The pieces are in the order their `piece` forms are written; a file
  with one piece gives a list of one.
- `read-piece-file`, `read-piece-port` and `read-piece-string` stay, for
  a file with one piece: they return that piece, and raise
  `several-pieces` (line `#f`) for a file with more. The command line
  uses `read-pieces-file` (05).
- `(notasi expand)` (**implemented** since `feat/sections`):
  `(make-segment tokens line)` is a token for one section's music in a
  part's line, placed like a pattern use with no span, an error in it
  without a line of its own taking LINE; `(expand-section-part tokens
  instrument #:key offset cycle pickup patterns)` measures a section's
  part as it is used OFFSET pulses into the piece and returns its
  length; `expand-part` gains `#:lead-hold?`, with which a leading `_`
  is not an error and a fifth value, the length of that hold, is
  returned (for a pickup from the end).

### Steps

What changes in each step; steps 1, 3, 5 and 7 are as they are.

- **Step 8** checks an `octave` in a pattern's body: its shape, and
  its source pattern, when known, for strokes and scale (see "Step 9,
  tokens"), **implemented** since `feat/repeat-octave`.

- **Step 2** knows `section` as a head (**implemented** since
  `feat/sections`).
- **Step 4**: `piece`'s positional arguments are an optional NAME, a
  symbol, then TITLE, a string. `section`'s is its NAME.
- **Step 6** resolves names in order: scales and stroke sets →
  instruments → colotomies → patterns → sections → pieces, each with its
  parts and then its scores.
- **Steps 9 to 13 run once per piece**, in file order. Definitions are
  checked once, before the first piece. Decided for
  `feat/several-pieces` (2026-11-30): a piece with no body in a file
  with several pieces has no written parts (length 0, its generated
  parts and default score), as a one-piece file with no parts reads; and
  `part-on-two-instruments` is checked within each piece.
- **Step 9, tokens** (`(notasi expand)`), **implemented** since
  `feat/repeat-octave`:
  - `(xN TOKEN ...)` is read exactly as `(rep N TOKEN ...)`, N the
    digits after `x`.
  - `(octave N SOURCE)`: SOURCE, one pattern use, is expanded on the
    pattern's own instrument, with its operators, as any use is; then N
    is added to the octave number of every event's notes, and each note
    is looked up on the part's instrument, which must have the same
    scale. The span is recorded as for any use. A pattern of strokes, a
    different scale, and a note the instrument doesn't have are errors
    at the use.
  - Decided for `feat/repeat-octave` (2026-11-30):
    - **The step in force carries in.** Inside a moved pattern, `(@
      outer :step 1)`, an `octave` in `outer` expands its source with
      that step (plus the source's own `:step`), applied on the source
      pattern's instrument, before the shift: a moved pattern moves
      everything in it.
    - **Depth.** `octave` is not a pattern and adds no level: the
      source's span has the depth it would have if written without
      `octave`.
    - **Where a pattern is defined** (step 8), an `octave` in its body
      is checked for its shape (`bad-octave`), and its source pattern,
      when known, for strokes (`octave-of-strokes`) and scale
      (`wrong-scale`, against the pattern's instrument). The range is
      checked where the pattern is used.
    - **Lines.** `bad-octave` is reported at the `octave` list's line
      (`expansion-error-line`), as `bad-rep` is; `octave-of-strokes`,
      `wrong-scale` and `moved-note-out-of-range` at the part's line,
      as `wrong-instrument` is.
- **Step 9, sections** (**implemented** since `feat/sections`): a piece with a body builds each part as one
  line of tokens: for each section in the body, written out with its
  repeats, the tokens of the part's `part` form in that section, or a
  rest as long as the section where the section lacks the part. The line
  is expanded once, from time 0, so `_` at the start of a section holds
  the note before it, a section in which the part is silent damps it,
  and `|` and `||` are checked against the piece's time. An error's line
  is the line of the `part` form whose tokens hold it, in the first use
  of its section. Decided for `feat/sections` (2026-11-30): each
  section's tokens start afresh at one pulse, as a pattern's do, so a
  section has one length wherever it is used; `_` at its start still
  holds the note before it. A part record's location is its first
  `part` form in body order.
- **Step 9, the pickup from the end** (**implemented** since
  `feat/pickup-from-end`; with sections since `feat/sections`): with `(from-end P)`, each part is
  expanded as written, with no pickup; then its events in the last P
  pulses are copied to the front, an event that starts before the last
  P pulses cut to start there, and every event is moved P pulses later.
  `||` checks are made against the cycles of the written music, before
  the move. The piece's `pickup` is P. Decided for
  `feat/pickup-from-end` (2026-11-30): only the notes are copied; a
  part's pattern spans and free text move P pulses later with the
  written music, and the pickup has none of its own. Changed in
  `feat/sections` (2026-11-30): with P above 0, a leading `_` holds the
  note the pickup ends with (the end of the music), as a written pickup
  `o2 || _ i2 ...` does; if the music ends in silence, or P is 0, it is
  `hold-without-note`. An error in a part gives its
  position in the piece, after the move, so it matches the score.
  `(from-end 1.5)` is `bad-pickup`.
- **Step 10, lengths** (**implemented** since `feat/sections`): in each section, every part has the length of
  the section's first part; with a colotomy, whole cycles. With
  `(from-end P)`, every part is whole cycles. The piece's length is its
  pickup plus its written length.
- **Step 11** generates the colotomy's parts for each piece.
- **Step 12, scores**: each score is read for the piece its `:piece`
  names, or for the only piece. Each piece without a score gets a
  default score, named after the piece, or `default` for a single
  unnamed piece. **Implemented** since `feat/show-duration`: each
  member's `show-duration?` is filled in from the part's, else the
  group's, else the score's `:show-duration`, else the default: `#t`
  for a pitched part, `#f` for a stroke part (02). `notes-collide`
  measures a note with `show-duration?` `#f` as its one column, on
  `notes` and compact rows: as a point at its start, which meets a note
  sounding then, or one starting with it (every start lies on the
  score's columns, so the reader needn't find the step). Two such notes
  starting together on one key are a unison only if their written
  lengths are the same too (decided 2026-11-30).
- **Check order**: check 3 becomes "the `piece` forms: at least one,
  and their names" (`missing-piece`, `unnamed-piece`, a duplicate
  piece name as `duplicate-definition`); `piece-not-first` and
  `duplicate-piece` are gone. Check 7's namespaces gain sections and
  pieces. Checks 12 to 16 run for each piece in turn: its colotomy and
  pickup, its body (`bad-body`, `undefined-section`), its parts in body
  order (a section's parts in the order written), lengths, generated
  parts, then the scores that name it, in file order. Scores naming an
  unknown piece (`undefined-piece`), and a score without `:piece` in a
  file with several pieces, are found after check 7, in file order.

A section is checked where a piece uses it, against that piece's
colotomy, the first time it is reached; a section no piece uses is
checked only for its shape (check 6) and its name (check 7).
**Implemented** since `feat/sections`, for one piece: the body comes
after the colotomy and pickup (`pickup-needs-from-end` first), then
`part-outside-section`, then each section at its first use, its parts
in the order written.

### Error cases ([iteration 7])

Files and pieces:

- A `piece` whose first argument is neither a name nor a title string:
  `bad-title`. A piece name containing `_`, since it may name a default
  score (ADR 0040): `bad-form`, at the piece.
- A second `piece` form when a piece has no name: `unnamed-piece`, at
  the second `piece` form. Two pieces with one name:
  `duplicate-definition`, at the second.
- A file with several pieces given to `read-piece-file`,
  `read-piece-port` or `read-piece-string`: `several-pieces`, line
  `#f`.
- `piece` after `use` or a definition is no longer an error:
  `piece-not-first` and `duplicate-piece` are removed. `use` after a
  definition, part, section or score is `use-not-first`, as now.
- A part at the top level in a file with several pieces, or in a file
  whose piece has a body: `part-outside-section`, at the part. The
  message says to put it in a section. (**Implemented** since
  `feat/sections` for a piece with a body.)

The body (**implemented** since `feat/sections`):

- A body token that is not a section name, `(xN ...)` or `(rep N
  ...)`: `bad-body`, at the `piece`, the message naming the token. A
  section name no `section` defines: `undefined-section`. A bad `(xN
  ...)` or `rep` in the body: `bad-rep`.

Sections (**implemented** since `feat/sections`):

- A `section` with no name, a name that is not a symbol, no parts, or
  an item that is not a `part` form: `bad-form`, at the section.
  Duplicate section names: `duplicate-definition`.
- A `section` in a template: `not-in-template`.
- In one section, two parts on one instrument where either has no
  `:name`: `parts-need-names`; a part whose length differs from the
  section's first part's: `unequal-length`; with a colotomy, a section
  that is not whole cycles: `incomplete-cycle`. All at the part's line.
- One part name on different instruments in different sections:
  `part-on-two-instruments`, at the later part, the message naming both
  instruments and both sections.
- `_` at the start of a section, in a part silent in the section before
  or at the start of the piece: `hold-without-note`; with `(from-end
  P)`, P above 0, `_` at the start of the piece holds the note the
  pickup ends with, and is `hold-without-note` only when the part's
  music ends in silence.

The pickup:

- **Implemented** since `feat/pickup-from-end`: `:pickup (from-end P)`
  with P not a whole number of pulses from 0 to one cycle, or any other
  list: `bad-pickup`; without a colotomy: `no-colotomy`. At the
  `piece`.
- **Implemented** since `feat/sections`: a plain `:pickup P` (any P,
  0 too) in a piece with a body: `pickup-needs-from-end`,
  at the `piece`, the message showing `(from-end P)`.
- **Implemented** since `feat/pickup-from-end`: with `(from-end P)`, a
  part that is not whole cycles: `incomplete-cycle`, at the part.

`xN` (**implemented** since `feat/repeat-octave`):

- `(xN ...)` with N not a whole number from 1 (`x0`), or no tokens:
  `bad-rep`, at its line. `x` followed by anything but digits (`xa`) is
  not `xN`: as a list head it is `unknown-token`.
- A stroke called `x` followed by digits (`x2`), or a pitch or stroke
  called `octave`: `reserved-name`.

Octaves (**implemented** since `feat/repeat-octave`):

- An `octave` that is not `(octave N SOURCE)`, with N an exact integer
  and SOURCE one `@NAME` or `(@ NAME ...)`: `bad-octave`, at its line.
- A pattern of strokes in an `octave`: `octave-of-strokes`. A pattern
  for an instrument with a different scale from the part's:
  `wrong-scale`. A shifted note the part's instrument doesn't have:
  `moved-note-out-of-range`, as for `:step`, with the chain of uses.
  At the use, with `part` and `time` set.
- Outside `octave`, a pattern for another instrument is
  `wrong-instrument`, as now. The `(@ ...)` operator `:octave` stays
  `unknown-option`: octaves are the `octave` form.

Scores:

- `:piece` that is not a symbol: `bad-option`; naming no piece:
  `undefined-piece`; missing in a file with several pieces:
  `missing-option`, the message naming `:piece`. At the score.
- Score names are unique in the file: a second score with a name, in
  whichever piece, is `duplicate-definition`. So is a default score
  whose piece's name is a written score's name, at the `piece`.
- **Implemented** since `feat/show-duration`: `:show-duration` that is
  not `yes` or `no`, on a score, group or member: `bad-option` (a
  member's at its group's line). A member that is not a part name or `(PART
  :key value ...)` with only `:label` and `:show-duration`: `bad-form`,
  at the group, as now.

## Open questions

- Collecting several errors instead of stopping at the first.

## Not the reader's job

- Choosing the step, or deciding rows, colours or systems (layout).
