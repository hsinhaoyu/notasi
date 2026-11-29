# Design idea: several pieces in a file

Status: agreed in discussion (2026-11-28). Not the design until
promoted.

## The problem

Today a file has exactly one `piece` form, first. Versions of one piece
(Gambangan with two reyong players, and with four) have to be separate
files that repeat the music.

## Settled (2026-11-28)

```scheme
(pattern sangsih :instrument reyong  o3:1/4 - e3 o3 | ...)
(pattern polos   :instrument reyong  -:1/4 a2 i3 - | ...)

(section kotekan
  (part :instrument reyong :name sangsih  @sangsih)
  (part :instrument reyong :name polos    @polos))

(section kotekan-4
  (part :instrument reyong :name sangsih       @sangsih)
  (part :instrument reyong :name polos         @polos)
  (part :instrument reyong :name sangsih-high  (octave 1 @sangsih))
  (part :instrument reyong :name polos-high    (octave 1 @polos)))

(piece gambangan   "Gambangan: kotekan, two players"   kotekan)
(piece gambangan-4 "Gambangan: kotekan, four players"  kotekan-4)

(score full  :piece gambangan    ...)
(score four  :piece gambangan-4  ...)
```

- **A file may have several pieces,** in this iteration (reverses
  "exactly one per file": a new ADR).
- **Definitions are shared** at file level: scales, instruments,
  colotomies, patterns, sections.
- **Every part a section has is written in it:** nothing is inherited
  from another section, so what you read is what is there.
- **A piece's name** is a symbol before its title:
  `(piece NAME "Title" …)`. It is optional when the file has one piece,
  so existing files keep working with their file names. Errors: a
  second piece when a piece has no name; two pieces with one name.
- **A score names its piece** with `:piece NAME`, which may be left out
  when the file has one piece. Errors: an unknown piece; no `:piece` in
  a file with several pieces.
- **Score names are unique in the file,** so `notasi render --score`,
  golden files (`NAME_SCORE.json`), the manual's figures and the Emacs
  preview are unchanged.
- **Default scores:** each piece without a score gets its own, named
  after the piece. A single unnamed piece keeps today's default.
- **Part names are unique within a piece.**
- **Top-level parts** (written outside any section) are allowed only in
  a file with one piece, and only when that piece has no sections. That
  is today's form, so existing files keep working. Anywhere else they
  are an error saying to put the part in a section.

## Open, to settle at promotion

- The saved piece's file name with several pieces (one per piece,
  e.g. `NAME_PIECE.piece.json`), and its golden tests.
- How today's default score is named, so the per-piece rule keeps
  single-piece files unchanged.
- `notasi render --list` and the Emacs score at point with several
  pieces.
