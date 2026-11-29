# Design idea: `:show-duration yes/no`

Status: agreed in discussion (2026-11-29). Not the design until
promoted.

## The problem

For percussive instruments a score often shows only where a note
starts, not how long it sounds. The music says `o2`, a whole pulse on
the jublag, but the reader wants a point in time: in a score whose
fastest notes are quarter pulses, a box a quarter pulse wide.

ADR 0042 already does this for strokes (gong, kempli, kendang): each is
drawn one column wide, and the music keeps its durations. There is no
way to do it for a pitched part, and no way to turn it off for strokes
(in the backlog since iteration 3, "Strokes drawn at their durations").

This is about how the music is shown, not what it is, so it belongs in
the score, not the part.

## Settled (2026-11-29)

```scheme
;; a group: the pokok instruments as points in time
(group "Jublag" :show-duration no  jublag)

;; a whole score
(score pokok :show-duration no
  (group "Ugal"   ugal)
  (group "Jublag" jublag))

;; one part of a group, in the (PART :key value) form
(group "Reyong" (sangsih :show-duration no) polos)

;; the backlog case: gongs drawn at their written durations
(group "Gong, kempli" :show-duration yes  gong kempli)
```

- **`yes`:** a note's box runs from its start for as long as it
  sounds, as pitched notes are drawn now.
- **`no`:** a note's box is one column wide, the score's step, where it
  starts. The music keeps its durations.
- **Default:** `yes` for pitched notes, `no` for strokes. This keeps
  ADR 0042, so every existing figure and golden file is unchanged.
- **Levels:** score, group and part. A part's setting overrides its
  group's, and a group's its score's. The part level is new: today
  `(PART …)` in a group takes only `:label`.
- **One column, not a fixed duration** (no `:show-duration 1/4`), for
  ADR 0042's reasons: it is always the smallest cell, so a note reads
  as a point, and it is easy to predict. In a score whose fastest note
  is a pulse, the box is a pulse wide.
- **The step:** a note drawn with `no` adds only its start to the
  times the score prints, not its end, so a held note does not force
  a finer grid.
- **Labels:** chosen by the written duration, as for strokes (ADR
  0042). A one-pulse `o2` drawn one column wide shows `o2`, not the
  damped form `o'2`.
- **Holds:** `:holds dash` writes no dashes after a note drawn with
  `no`.
- **Collisions follow the drawing:** on `compact` rows notes already
  collide only where their boxes overlap (ADR 0055). On `notes` rows,
  where a note counts for its written length today, a note drawn with
  `no` counts for its one column, so the error matches the page.
- **No contract change expected:** layout already writes one-column
  events for strokes. To check when building.

## Names considered and dropped

- `:note-width written/onset`: reads as a property of the music, not
  of the drawing.
- `:box sounding/onset`, `:draw sounding/onset`: possible, but
  `yes/no` matches the score's other on/off options (`:cycle-numbers`,
  `:key-numbers`, `:note-label-octave`).
- `:durations shown/hidden`, `:onsets yes/no`: the first would call
  the gongs' default "hidden"; the second reads as which notes are
  printed.

## Notes for promotion

- 01-notation: the option in the score's "In the grid" table; `(PART
  :label STRING :show-duration yes/no)`; the rules (a value other than
  `yes` or `no` is an error).
- 04-layout: events drawn one column wide for parts with `no`, not
  only strokes; the step rule; collisions on `notes` rows.
- ADR: generalises ADR 0042 (strokes one column wide becomes the
  default of an option) and closes the backlog item "Strokes drawn at
  their durations".
- Manual, "Drawing": the option, with an example (a pokok drawn as
  onsets against the kotekan).
