# Design idea: `(x2 …)`, a short repeat

Status: agreed in discussion (2026-11-28). Not the design until
promoted.

## The problem

Repeating twice is very common in gamelan: 7 of the 11 `rep` forms in
the examples are `(rep 2 …)`. `(rep 2 …)` is long for something so
frequent.

## Settled (2026-11-28)

`(xN TOKEN ...)` is exactly `(rep N TOKEN ...)`, for any N ≥ 1:

```scheme
(x2 @polos)                ; @polos @polos
(x2 i3)                    ; i3 i3
(x2 o3:1/4 i3 i3 -)        ; the four tokens, twice
(x4 (x2 i3) o3)            ; i3 i3 o3, four times
```

- **The body** is ordinary part tokens, as in `rep`: notes, key
  numbers, durations, `_`, `-`, chords, patterns, `|`, `||`, other
  repeats.
- **The rules are `rep`'s:** every repetition is identical; the body
  starts with the duration in force before the form; afterwards the
  duration is the body's last. `(x2 o2:1/2)` is `o2:1/2 o2`, and a
  note after it is also half a pulse.
- **`_` at the start of the body** holds the note before the form the
  first time, and the body's last note the second time.
- **`rep` stays**, for those who prefer the long form.
- **Reserved names.** `x` followed by digits is a list head, like `rep`
  and `@`. Pitch names can't end in a digit, so only stroke names can
  clash: a stroke set that defines `x2` is an error.
- Rejected: `(rep …)` with 2 as the default (`(rep 5 6)` would be
  ambiguous with key numbers); a suffix such as `@polos*2` or `i3 x2`
  (works only for one token, and the reader would have to look back).

## To check when building

- That Guile reads `x2`, `x16` as ordinary symbols (expected, not
  checked: no Guile was available during the discussion).
