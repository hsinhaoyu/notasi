# A score: both parts in one block, as onsets

The whole passage is two bars. To see how the two parts lock together,
draw them in one block, a row for each kettle, and each note where it is
struck. A `score` says how to draw the piece:

```scheme
{{#include ../../../examples/manual/gambangan-3.nts}}
```

- `_` at the start of the second bar holds the note before it: McPhee
  ties it across the bar line.
- `(score kotekan …)` is a way of drawing the piece, called `kotekan`.
- `(group "Reyong" :rows notes sangsih polos)` draws both parts in one
  block, labelled "Reyong", with a row for each kettle.
- `:show-duration no` draws each note as a single square where it is
  struck, which shows the pattern best. The file still keeps each
  note's length.

![The kotekan, both parts in one block](figures/gambangan-3.png)

Now one player's notes fill the other's gaps on the same rows. The
[Gallery](gallery.md) shows this passage drawn in five more ways, from
key numbers for the players to a version for four players; the
[Reference](reference.md) has every setting.
