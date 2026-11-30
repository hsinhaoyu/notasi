# Colours

Each note is coloured by its pitch: every ding one colour, every dong
another, the same in every octave and on every instrument, so a melody's
shape shows across the parts that play it. Gongs, drums and the kempli
are light grey, since their strokes have no pitch. The text in a note
is black or white, whichever reads better on its colour.

## Choosing a palette

`:palette NAME`, on a score or a group, picks a set of colours. notasi
has eight, shown here on the five pitches of the gong kebyar's scale:

```scheme
{{#include ../../../examples/manual/palettes.nts}}
```

![The eight palettes](figures/palettes_palettes.png)

`pastel1` is the default. The colours go to the pitches in the order of
the scale: the first to ding, the second to dong, and so on. A scale
with more pitches than the palette has colours starts the palette again.

## Colours of your own

Instead of a name, `:palette` takes a list of colours, written as
`"#rrggbb"`, one for each pitch in the order of the scale. `:colors`
sets the colour of single pitches, whatever the palette says:

```scheme
{{#include ../../../examples/manual/own-colours.nts}}
```

![Five colours of your own, and dong in black](figures/own-colours_own.png)

- `:palette` and `:colors` can go on the score, for every group, or on
  a group, for that group only.
- `:colors` names a pitch without its octave (`dong`), so it colours
  that pitch in every octave.
- `:fill none` leaves the colour out altogether and writes only the
  notes' names (see [Scores](scores.md)).
