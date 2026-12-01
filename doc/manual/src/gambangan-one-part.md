# Writing a part: notes and their lengths

Make a file `gambangan.nts` with this in it:

```scheme
{{#include ../../../examples/manual/gambangan-1.nts}}
```

- `(piece "…")` gives the piece its title.
- `(use gong-kebyar)` brings in the instruments of the gamelan gong
  kebyar, the reyong among them, and their scale.
- `(part :instrument reyong :name sangsih …)` is one player's part,
  called `sangsih`, on the reyong. After the name comes the music.
- Each note is a pitch and an octave: `o3` is dong in octave 3, `e3`
  deng. After the colon, how long it lasts in pulses: `o3:1/2` is half
  a pulse, McPhee's eighth note. A note without a length lasts as long
  as the one before it.
- `-` is a rest. `|` marks the end of a pulse: notasi checks that it
  falls there, so a miscounted note is caught.
- A semicolon starts a comment, for you, not for notasi.

Draw it:

```text
notasi render gambangan.nts
```

![The sangsih's first bar](figures/gambangan-1.png)

Each kettle the part plays has a row, and each note is a box as long as
it sounds. notasi adds the kempli, the steady beat, by itself.

## Where the pitch names come from

The pitch names aren't built into notasi: `(use gong-kebyar)` brings
them in, with the instruments. It is a **template**, a file of scales
and instruments any piece can load. Its scale, selisir, names the five
pitches `i o e u a` (ding, dong, deng, dung, dang), and each instrument
has the keys shown below. Each column is one key, lowest on the left,
and a heavier line starts each octave:

![The keys of each instrument in the gong kebyar template](figures/gong-kebyar-keys.png)

So the reyong's twelve kettles run from `e2` to `u4`. A note the
instrument doesn't have is
[an error](errors.md#note-not-on-the-instrument). To see everything the template
holds, or to write one for your own gamelan, see
[Templates](templates.md).

## By key number

You can also write a note as its key: the number of the kettle on the
instrument, counted from 1 at the lowest. The reyong's lowest kettle is
`e2`, so `o3` is key 5 and `e3` key 6. This is the same bar, and draws
the same score:

```scheme
{{#include ../../../examples/manual/gambangan-1-keys.nts}}
```

Lengths work the same way: `5:1/2` is key 5 for half a pulse. Names and
numbers can be mixed in one part. Write whichever you read more easily:
names follow the scale, numbers follow the instrument.

Next: [two parts that interlock](gambangan-two-parts.md).
