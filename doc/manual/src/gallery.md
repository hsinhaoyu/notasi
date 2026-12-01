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

![One row per player, with key numbers, without colour](gallery/gambangan-excerpt_two-players-parts.png)

The figures above show only the notes of two players. The last figure shows the whole range of the _reyong_. The third and fourth players often play the same parts as the first and second, an octave higher, and notasi's `octave` form makes these easy to write, as `(octave 1 @polos)`:

![Four players on every kettle of the reyong](gallery/gambangan-excerpt_four-players.png)

## Multiple instruments: Baris

[[source code](https://github.com/hsinhaoyu/notasi/blob/dev/examples/gallery/baris.nts)]

This example is one complete gong cycle of the music for _Baris_, a warrior dance, after Michael Tenzer's _Balinese Gamelan Music_ (3rd edition, 2011).

We first look at the two _kendang_ (drums). They are not pitched instruments, so their sounds are written as syllables: _pak_ and _dug_ on the _kendang lanang_, _kap_ and _dag_ on the _kendang wadon_. _Pak_ and _kap_ are played with the left hand, and _dug_ and _dag_ with a mallet in the right hand. In the figure below, each drum has a row for each hand, showing the strokes' names only. The _kempli_ keeps the beat:

![The two kendang, a row for each hand, with the kempli](gallery/baris_kendang-parts.png)

Below is a compact view, with each drum on one row. The left hand's strokes are outlined in blue, and the right hand's in orange:

![Each kendang on one row, the hands outlined in blue and orange](gallery/baris_kendang-compact.png)

The next figure adds the gong (outlined in red) and the _kempur_ (outlined in green), on one row:

![The kendang with the gong and kempur, each outlined in its own colour](gallery/baris_kendang-gong.png)

Now the whole ensemble:

![The whole ensemble, a row for each key or stroke](gallery/baris_ensemble.png)

When each instrument's notes, which never overlap, are drawn on a single row, it is easier to see that the pitched instruments tend to play the same pitch when the gong sounds:

![The whole ensemble, each instrument on one row](gallery/baris_ensemble-compact.png)

Each instrument can be drawn in its own way. The next figure shows the _reyong_'s notes on several rows, while every other instrument is drawn on one row. It also adds an annotation row under the _reyong_, which can hold annotations, such as the syllables sung for the _reyong_'s repeated figure:

![Each instrument on one row with its pitch names, and the reyong's figures named](gallery/baris_collapsed.png)

## Jaya Semara

[[source code](https://github.com/hsinhaoyu/notasi/blob/dev/examples/gallery/jaya-semara.nts)]

This example is one gong cycle of the _pangecet_ (the closing portion of the piece) of _Jaya Semara_, composed by I Wayan Beratha in 1964, after Lisa Gold's _Music in Bali_ (2005). The cycle is 16 pulses long, and its melody, which is 8 pulses long, is played twice.

The first figure shows the melody once, on two instruments:

- The _pokok_ is the core melody, played here by the _jublag_: _ding_, _dang_, _deng_ and _dong_, each held for two pulses. The row under the _jublag_ gives each note's number: 1 6 3 2.
- Above it, the two players of the _gangsa pemade_ play _norot_ (the "following" _kotekan_). For each note of the _pokok_, the two parts together play a two-pulse figure that keeps returning to that note, decorated with the key above it. Each figure reaches its note a pulse before the _jublag_ plays it.
- The row under the _gangsa_ names each figure by the number of the _pokok_ note it goes with, so it also reads 1 6 3 2.

The numbers are the ones Gold uses for the five pitches: _ding_ 1, _dong_ 2, _deng_ 3, _dung_ 5 and _dang_ 6. There is no 4 because the five pitches are taken from a scale of seven, and each number is the pitch's place in that scale. So the numbers are not key numbers: _dang_ is 6, though it is the _jublag_'s fifth key.

![The norot kotekan against the pokok](gallery/jaya-semara_kotekan.png)

Next, the whole cycle for the whole ensemble. The _gangsa kantilan_ plays the _pemade_'s _norot_ an octave higher. The _ugal_ plays the _pokok_, with _dang_ an octave lower, and the _panyacah_ fills in between its notes. The _jegogan_ plays every other note of the _pokok_. At the bottom, the gong, the _kempur_ (P) and the _klentong_ (T) mark the cycle, and the _kempli_ (K) keeps the beat:

![The full score](gallery/jaya-semara_full.png)

Finally, the same cycle with each part on a single row:

![Each part on one row, with its pitch names](gallery/jaya-semara_collapsed.png)
