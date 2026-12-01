# Notes, rests and holds

A **part** is the line of music one player plays. It names its
instrument with `:instrument`, then gives the music, note by note. Here two parts
play the ugal, so each also has a name, given with `:name` (see
[Several parts on one instrument](parts.md)):

```scheme
{{#include ../../../examples/manual/notes-by-name-and-number.nts}}
```

Both parts play the same melody. A note can be written two ways:

- **by name**: `a1` (dang1), using the scale's names or aliases, with
  the octave
- **by number**: `4`, the instrument's fourth note, counting from its
  lowest

For a gong or drum, a note is one of its strokes, such as `G`, or its
number.

## Rests and holds

Not every pulse strikes a new note:

```scheme
{{#include ../../../examples/manual/holds-and-rests.nts}}
```

| You write | It means |
|---|---|
| a note | Strike that note. It lasts one pulse, or the length you give it (see [Pulses and durations](pulses-and-durations.md)). |
| `_` | Hold: the note before keeps sounding for as long again. |
| `-` | Rest: silence for as long as a note. The note before is damped. |
| `/` | Nothing: a separator to make the line easier to read. It takes no time. |
| `\|` | A pulse check: it takes no time, and must fall at the start of a pulse. |
| `\|\|` | A cycle check: it takes no time, and must fall at the end of a gong cycle (see [Gong cycles](gong-cycles.md)). |

So in the example, `a1` sounds for pulses 1 to 3, pulse 4 is silent,
`i2` sounds for pulses 5 and 6, and `o2` for pulse 7.

Use `/` to mark the pulses or the halves of a phrase, so you can check
the line by eye. A note can be held across a `/`.

## Repeats

To play the same notes several times, put them in `(rep N …)`, where N
is how many times:

```scheme
{{#include ../../../examples/manual/repeats.nts}}
```

- `(rep 4 a1 o2)` plays `a1 o2` four times: eight pulses.
- `(x2 …)` is a shorter way to write `(rep 2 …)`, and works for any
  number: `(x4 a1 o2)` is `(rep 4 a1 o2)`.
- Every time is the same. The notes inside start with the length that
  was in force before the `rep`, so the reyong's figure is in quarter
  pulses both times.
- A length set inside a `rep` carries on after it, as anywhere else.
- A `rep` can hold other `rep`s, and `|` inside it is checked every
  time round.

## The rules

- `_` must follow a note (or another `_`). A part can't start with `_`,
  and a rest can't be held. (With a pickup taken from the end, a part
  may start with `_`: see [Gong cycles](gong-cycles.md#a-pickup-from-the-end).)
- **Every part lasts the same number of pulses.** Count notes, `_` and
  `-` at their lengths, and a `rep` as many times as it repeats; `/`
  and `|` take no time. If the gong only plays at the start, fill the
  rest of its line with `-`.
- A full stop `.` can't be used for a rest; write `-`.

Next: playing two notes at once, with [chords](chords.md).
