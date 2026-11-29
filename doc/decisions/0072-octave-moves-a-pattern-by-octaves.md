# 0072 `(octave N PATTERN)` moves a pattern by octaves, and may play it on another instrument with the same scale

Status: accepted (2026-11-29)

Context: The same figure is often played in several registers: the kantilan plays the pemade's kotekan an octave up, and in a full reyong two more players double the polos and sangsih an octave above. A pattern belongs to its instrument and can't be used on another (ADR 0029), so each register needs its own copy. ADR 0029 left `:octave` for later. `:step 5` moves a figure by five pitches, which is an octave only on a five-tone scale.

Decision: `(octave N SOURCE)` is a part token. SOURCE is exactly one pattern use, `@NAME` or `(@ NAME :key value ...)`. The pattern is resolved on its own instrument first, so key numbers mean what they mean there, and then N, a whole number that may be negative or 0, is added to every note's octave number. Inside `octave` the pattern may be played on another instrument if it has the same scale; this is the one exception to ADR 0029, and outside `octave` a pattern is still used only on its own instrument. `(octave 0 @NAME)` plays a pattern unshifted on another instrument. The notes are checked against the range of the instrument they land on, where they are used. Each use is recorded as other pattern uses are. `octave` is a reserved list head.

Consequences: A figure played in several registers is written once. A pattern of strokes, a different scale, a SOURCE that isn't one pattern use, and a note outside the instrument's range are errors. Sharing a pattern between instruments without `octave` (`:scale`), and copying a part with changes, stay in the backlog.

Supersedes: 0029 (only "used only on it", for uses inside `octave`)
