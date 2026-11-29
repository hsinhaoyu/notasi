# Iteration 7: sections and octaves

Status: deciding

## Goal

Shorter, more musical ways to write a piece:

- `(x2 …)`: a short form for the most common repeat.
- `(octave N @pattern)`: a pattern moved by whole octaves, on its own
  instrument or another with the same scale, so that figures played in
  several registers (pemade and kantilan, the four reyong players) are
  written once.
- `:pickup (from-end P)`: the pickup taken from the end of the music,
  since most pieces are cyclic.
- `section`: a span of music for the whole ensemble, written once and
  joined and repeated in the piece's body.
- Several pieces in one file, which can share patterns and sections.
- `:show-duration no` in a score: a part's notes drawn only where they
  start, one column wide, as strokes are now.

## Acceptance test

Agreed (2026-11-28):

1. `examples/gallery/jaya-semara.nts` is rewritten with `x2`,
   sections and `:pickup (from-end 1)`. The figures of its existing
   scores are byte-for-byte the same. A new score shows a kantilan
   part written with `(octave 1 @polos)`.
2. A Gambangan file has two pieces: the two-player kotekan as now
   (its figures unchanged), and a four-player piece in which two more
   reyong parts play `(octave 1 @sangsih)` and `(octave 1 @polos)`.
3. The manual shows each new form, with an example and its
   mistakes.
4. `make check` passes, in CI too.

## Design ideas

Thinking, not the design (ADRs 0023, 0024). From the discussion of
2026-11-28, in [`design_ideas/`](design_ideas/):

- [`x2`](design_ideas/2026-11-28-repeat-twice.md): `(xN …)` as a
  short form of `(rep N …)`.
- [Octaves](design_ideas/2026-11-28-octave.md): `(octave N PATTERN)`,
  on its own instrument or another with the same scale.
- [Pickup from the end](design_ideas/2026-11-28-pickup-from-end.md):
  `:pickup (from-end P)`.
- [Sections](design_ideas/2026-11-28-sections.md): `section`, the
  piece's body, and the union of parts.
- [Several pieces in a file](design_ideas/2026-11-28-several-pieces.md):
  piece names, `:piece` on scores, default scores, top-level parts.

From the discussion of 2026-11-29:

- [Showing durations](design_ideas/2026-11-29-show-duration.md):
  `:show-duration yes/no` on a score, group or part.

## Left for later

- A part with its own pickup while the others use `from-end`, and
  written pickups in a piece with sections.
- Copying a part with changes ("the jublag, but this note differs").
- Showing sections in a score (labels over each section, or a repeat
  printed once).
- Part references (using one part's music in another): dropped in
  favour of patterns.

## Promotion

In dependency order (ADR 0023), one PR per step. Each ADR lands with the first design doc it changes, so all four land with 01. 06, 07 and 08 don't change.

1. `01-notation.md` and `glossary.md` (section, piece name, the piece's body), with four new ADRs:
   - several pieces in a file, with names and `:piece` on scores (reverses "exactly one per file");
   - `(octave N PATTERN)` may use a pattern on another instrument with the same scale (narrows ADR 0029);
   - a piece's body is its sections, and its parts are their union;
   - `:show-duration` on a score, group or part (generalises ADR 0042, and closes the backlog item "Strokes drawn at their durations").

   Also in 01, with no ADR: `(xN …)` as `(rep N …)`, and `:pickup (from-end P)`.
2. `02-piece.md` and `03-reader.md`: the piece's name; what the reader returns for a file with several pieces; sections expanded into one timed line per part; the pickup taken from the end; `octave`'s resolution and range check; the new reader steps and errors (`piece-not-first` changes); saving the piece with several pieces.
3. `04-layout.md` and `05-typst-backend.md`: `:show-duration` (one-column notes for any part, the step rule, collisions on `notes` rows); default scores named after their pieces; `--save-piece` with several pieces.
4. The build order in `doc/design/README.md`, and the milestones here.

Promoted so far: `01-notation.md` and the glossary (ADRs 0071–0074), `02-piece.md`, `03-reader.md` and `04-layout.md`.

Settled (2026-11-29), the questions [several pieces in a file](design_ideas/2026-11-28-several-pieces.md) left open:

- **The reader returns a list of pieces,** each with the scores that name it (`:piece`); a file with one piece gives a list of one. The piece record keeps its shape.
- **Default scores:** a single unnamed piece's default score is `default`, as now; any other piece's is named after the piece. Single-piece files and their golden files don't change.
- **`notasi render --list` and the Emacs preview don't change:** score names are unique in the file, so `--list` prints them as now, and the contract with editors (ADR 0048) and 08 are untouched.

- **Saved pieces' golden files end in `-piece.json`,** not `.piece.json`: `NAME-piece.json` for a file with one piece (`gambangan-readme-piece.json`), and `NAME_PIECE-piece.json` for each piece otherwise (`gambangan-excerpt_gambangan-4-piece.json`). The existing golden files are renamed. Only the tests' file names change: `--save-piece FILE` writes where it is told. To settle in step 2: a score named `PIECE-piece` would get the same file name as the piece `PIECE` (probably an error), and whether ADR 0058, which names `NAME.piece.json`, needs a new ADR or only a line in another.

## Milestones

Not yet planned.
