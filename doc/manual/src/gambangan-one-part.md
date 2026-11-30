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

Next: [two parts that interlock](gambangan-two-parts.md).
