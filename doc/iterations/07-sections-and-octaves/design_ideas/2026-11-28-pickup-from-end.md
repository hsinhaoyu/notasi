# Design idea: the pickup taken from the end

Status: agreed in discussion (2026-11-28). Not the design until
promoted.

## The problem

Today `:pickup P` on the piece says the piece starts P pulses before
the end of a cycle, and every part writes its own pickup notes before
its first `||`. Most pieces are cyclic, so the pickup is the end of the
music: in Jaya Semara every part's pickup is its last pulse (polos
`o3 - o3 -`, sangsih `- e3 - e3`, ugal and jublag `o2`, panyacah `o3`,
jegogan `o1`). Writing it by hand repeats music and can drift out of
step with the end.

## Settled (2026-11-28)

```scheme
(piece "Jaya Semara: pangecet" :colotomy bapang-16 :pickup (from-end 1) ...)
(part :instrument jublag  (x2 @pokok))      ; whole cycles; no pickup written
```

- **`(from-end P)`:** each part's pickup is the last P pulses of its own
  music. Parts are written as whole cycles; the reader puts the pickup
  in front.
- **`:pickup P` works as now:** parts write their own pickups.
- **A note that started before the last P pulses** and is still
  sounding is cut at the pickup's start, as generated colotomy strokes
  are now.
- **With sections,** the pickup is taken from the end of the piece's
  last section. A part silent in that section has a silent pickup.
  With sections, the pickup is `(from-end P)` or none: a plain
  `:pickup 1` is an error whose message shows `(from-end 1)`.
- **P** follows today's rule: a whole number of pulses, at most one
  cycle, and only with a colotomy.
- **The piece records don't change:** `piece-pickup` and the length are
  as now, so layout and the JSON contract are untouched.

## Later

- One part with its own pickup while the others use `from-end` (a
  kendang lead-in, a solo opening), perhaps `(pickup TOKENS)` as a
  part's first token.
- A written pickup in a piece with sections, e.g. a `(pickup (part …)
  …)` form.
