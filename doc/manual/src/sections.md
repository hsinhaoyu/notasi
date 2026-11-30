# Sections

A piece is often built from a few gong cycles for the whole ensemble,
played in turn: A twice, then B. A **section** writes one such span
once, with every part that plays in it, and the piece lists the
sections it plays after its title:

```scheme
{{#include ../../../examples/manual/sections.nts}}
```

![Section A twice, then B](figures/sections.png)

- `(section A …)` holds `part` forms, written as anywhere else. Every
  part of a section lasts as long as the others, and with a colotomy
  that is whole gong cycles.
- After the title and settings, `(x2 A) B` is the piece: A twice, then
  B. `(x2 …)` and `(rep 2 …)` repeat, as in a part.
- The piece's parts are all the parts of its sections, matched by
  name. A part that a section doesn't have rests through it: here the
  jublag is silent in B. A note still sounding at the end of a section
  stops where the part falls silent.
- Each section starts afresh: a note with no length written is one
  pulse, whatever came before. `_` at a section's start holds the
  part's last note from the section before.
- With sections, a pickup is taken from the end: `:pickup (from-end 1)`
  plays the last pulse of the last section in front of the first. Here
  that is the end of B, so the jublag, silent in B, is silent in the
  pickup too.

## The rules

- A piece with sections has all its parts in sections: no `part` at
  the top level.
- A part keeps one instrument in every section.
- The piece's body holds only section names, `(xN …)` and `(rep N …)`.
- A pickup with sections is `:pickup (from-end P)`, or none.

Nothing on the drawing says where a section starts: the score shows
the whole piece, every cycle written out.

The full rules are in the
[notation reference](https://github.com/hsinhaoyu/notasi/blob/dev/doc/design/01-notation.md).
