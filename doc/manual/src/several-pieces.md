# Several pieces in a file

Pieces often share their music: a short and a long version, or the
same kotekan for two players and for four. One file can hold several
pieces, which share its instruments, patterns and sections:

```scheme
{{#include ../../../examples/manual/several-pieces.nts}}
```

![The first piece, drawn by its score](figures/several-pieces_ugal.png)

![The second piece, drawn by its default score](figures/several-pieces_long.png)

- Each piece has a name before its title: `(piece short "Gilak, once"
  …)`. A file with one piece can leave the name out, as before.
- Each piece plays its own sections, in its own order, and has its own
  colotomy and pickup.
- A score says which piece it prints with `:piece`: here `ugal` prints
  `short`. A piece that no score prints gets a default score named after
  it, every part in its own group: here `long`.
- Score names are unique in the file, so `--score` needs only the
  score's name: `notasi render several-pieces.nts --score long`.

## Drawing and saving

`--list` prints every score of the file, the ones written first, then
the default scores. `--all` draws each to `FILE_SCORE`, here
`several-pieces_ugal.pdf` and `several-pieces_long.pdf`.

`--save-piece` saves each piece to its own file, its name added before
the ending: `--save-piece out.json` writes `out_short.json` and
`out_long.json` (see [Drawing a score](drawing.md)).

## The rules

- With several pieces, every piece has a name, and no two the same.
- With several pieces, every score names its piece with `:piece`, and
  all the music is in sections: no `part` at the top level.
- A piece's name can't contain `_`.

The full rules are in the
[notation reference](https://github.com/hsinhaoyu/notasi/blob/dev/doc/design/01-notation.md).
