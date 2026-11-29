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

To be planned once the design ideas are reviewed. It touches the
glossary (section, piece name), 01 (notation), 02 (the piece), 03
(reader steps and errors) and probably 04 (default scores). Expected
ADRs: several pieces per file (reverses "exactly one per file");
`octave` lets a pattern be used on another instrument (narrows ADR
0029's "a pattern belongs to its instrument"); and the piece's body
as its sections; `:show-duration` generalises ADR 0042 (strokes one
column wide) and closes its backlog item. `:show-duration` also
touches 04 (layout).

## Milestones

Not yet planned.
