# Gallery
<!-- owner: user -->

## A simple kotekan pattern

[[source code](https://github.com/hsinhaoyu/notasi/blob/dev/examples/gallery/gambangan-excerpt.nts)]

This is a short passage of an interlocking pattern (_[kotekan](https://en.wikipedia.org/wiki/Kotekan)_), played by two musicians on the _reyong_. The _reyong_ is an instrument of twelve kettles, played by four musicians. The next two figures show the parts played by the musicians at chair 1 and chair 2, each on its own. Each row is a kettle, and each colour is a pitch:

![](gallery/gambangan-excerpt_two-players-polos.png)

![](gallery/gambangan-excerpt_two-players-sangsih.png)

Put together, the two parts interlock to form one musical phrase:

![](gallery/gambangan-excerpt_two-players.png)

The figures above use a display option, `:show-duration no`, to show only when each kettle is struck. Without it, each note is drawn as long as it lasts. The figure below also uses a different colour palette:

![The same passage, each note as long as it sounds](gallery/gambangan-excerpt_two-players-show-duration.png)

In the figure below, a red border tells one player's notes from the other's (`:part-marker ((chair2 :border "#d62728"))`), and each note shows the number of the kettle played (`:note-label key-number`):

![Key numbers in each note, and one player's notes outlined](gallery/gambangan-excerpt_two-players-keys.png)

For musicians learning to play the piece, it is sometimes more convenient to show each player's notes on a single row:

![One row per player, with key numbers](gallery/gambangan-excerpt_two-players-parts-color.png)

And sometimes even the colours are a distraction (`:fill none`):

![One row per player, the notes' names without colour](gallery/gambangan-excerpt_two-players-parts.png)

The figures above show only the notes of two players. The last figure shows the whole range of the _reyong_. The third and fourth players often play the same parts as the first and second, an octave higher, and notasi's `octave` form makes these easy to write, as `(octave 1 @polos)`:

![Four players on every kettle of the reyong](gallery/gambangan-excerpt_four-players.png)

