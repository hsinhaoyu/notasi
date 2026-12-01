// The keys of each pitched instrument in the gong-kebyar template, after
// the layout of Lisa Gold's figure 2.7 (Music in Bali, 2005, p. 40): one
// column per key, lowest on the left, one row per instrument. Each key an
// instrument has is filled with its pitch's colour in the default palette
// (pastel1) and labelled with its key number.
//
// Not a score, so it is drawn with Typst alone: `make images` compiles it
// into examples/manual/images/gong-kebyar-keys.png. tests/manual.scm
// checks that `instruments` matches templates/gong-kebyar.nts and that
// `palette` is pastel1's first five colours, so change them together.

#set page(width: auto, height: auto, margin: 6pt, fill: white)
// The font: `make images` passes the first of notasi's sans-serif fonts
// that is installed, as for a score (ADR 0045).
#set text(font: sys.inputs.at("font", default: "DejaVu Sans"), size: 8pt)

// The pitches of selisir, in scale order, and the octaves the instruments
// cover between them.
#let pitches = ("i", "o", "e", "u", "a")
#let octaves = (1, 2, 3, 4, 5)

// Colours by pitch, in scale order: ding, dong, deng, dung, dang.
#let palette = ("#fbb4ae", "#b3cde3", "#ccebc5", "#decbe4", "#fed9a6")

// Each row: the names shown, then the instrument's keys, lowest first.
// The chart sorts the rows by their lowest key, the lowest at the bottom.
#let instruments = (
  ("trompong", "a1 i2 o2 e2 u2 a2 i3 o3 e3 u3"),
  ("reyong", "e2 u2 a2 i3 o3 e3 u3 a3 i4 o4 e4 u4"),
  ("ugal", "o1 e1 u1 a1 i2 o2 e2 u2 a2 i3"),
  ("pemade", "o2 e2 u2 a2 i3 o3 e3 u3 a3 i4"),
  ("kantilan", "o3 e3 u3 a3 i4 o4 e4 u4 a4 i5"),
  ("jegogan", "i1 o1 e1 u1 a1"),
  ("jublag, calung", "i2 o2 e2 u2 a2"),
  ("panyacah", "i3 o3 e3 u3 a3"),
)

// Every key from i1 to i5: the columns.
#let columns = (
  octaves.map(o => pitches.map(p => p + str(o))).flatten().slice(0, 21))

// The rows, highest lowest key first, so the lowest is drawn at the bottom.
#let rows = instruments.sorted(
  key: ((name, keys)) => -columns.position(k => k == keys.split(" ").at(0)))

#let line-colour = luma(170)
#let octave-colour = luma(90)

#let cell(body, fill: none) = box(width: 100%, height: 100%, fill: fill,
  align(center + horizon, body))

#grid(
  columns: (auto,) + (2.4em,) * columns.len(),
  rows: (2.4em,) * (instruments.len() + 1),
  // Thin lines between keys, heavier ones between octaves (before each i)
  // and around the chart.
  stroke: (x, y) => (
    left: if x == 0 { none }
          else if x == 1 or calc.rem(x - 1, 5) == 0 { 0.8pt + octave-colour }
          else { 0.4pt + line-colour },
    right: if x == columns.len() { 0.8pt + octave-colour } else { none },
    top: if x == 0 { none }
         else if y <= 1 { 0.8pt + octave-colour }
         else { 0.4pt + line-colour },
    bottom: if x > 0 and y == instruments.len() { 0.8pt + octave-colour }
            else { none },
  ),
  // The header: the keys' names.
  [],
  ..columns.map(k => cell(k)),
  // One row per instrument.
  ..rows.map(((name, keys)) => {
    let keys = keys.split(" ")
    (box(height: 100%, inset: (right: 6pt),
         align(right + horizon, text(name))),)
    columns.map(k => {
      let n = keys.position(x => x == k)
      if n == none { cell([]) }
      else {
        cell(fill: rgb(palette.at(pitches.position(p => p == k.at(0)))),
             str(n + 1))
      }
    })
  }).flatten(),
)
