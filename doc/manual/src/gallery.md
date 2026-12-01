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

## Baris

[[source code](https://github.com/hsinhaoyu/notasi/blob/dev/examples/gallery/baris.nts)]

One gong cycle of _gilak_, the music of the _Baris_ warrior dance, after Michael Tenzer's _Balinese Gamelan Music_ (3rd edition, 2011). The first three figures show only the drums. Each figure begins with the gong stroke that ends the cycle before.

The two drums, _kendang lanang_ and _kendang wadon_, each have a row for each hand, with the strokes' names only. The _kempli_ keeps the beat, and the beats are numbered as Tenzer numbers them, from the gong:

![The two kendang, a row for each hand, with the kempli](gallery/baris_kendang-parts.png)

The same drumming with each drum on one row. The left hand's strokes are outlined in blue and the right hand's in orange:

![Each kendang on one row, the hands outlined in blue and orange](gallery/baris_kendang-compact.png)

As above, with the gong (outlined in red) and the _kempur_ (outlined in green) on one row:

![The kendang with the gong and kempur, each outlined in its own colour](gallery/baris_kendang-gong.png)

The whole ensemble in colour, with a row for each key or stroke:

![The whole ensemble, a row for each key or stroke](gallery/baris_ensemble.png)

The whole ensemble again, each instrument on one row. The gongs and the _kempli_ are labelled G, P and K, and the drum strokes L and R, by the hand that plays them:

![The whole ensemble, each instrument on one row](gallery/baris_ensemble-compact.png)

Each instrument on one row, with its notes' names. The _reyong_ has a row for each kettle, with a dot on the _sangsih_'s notes, and the _polos_'s three-against-four figures are named below it. The drum hands and the gongs are outlined as above:

![Each instrument on one row with its notes' names, and the reyong's figures named](gallery/baris_collapsed.png)
