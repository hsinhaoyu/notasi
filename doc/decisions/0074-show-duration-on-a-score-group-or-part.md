# 0074 `:show-duration` chooses whether a note is drawn as long as it sounds

Status: accepted (2026-11-29)

Context: Strokes are drawn one column wide, and pitched notes as long as they sound (ADR 0042). For percussive pitched instruments a score often wants only where each note starts, such as a pokok drawn as points against a kotekan, and there is no way to ask for it. Nor is there a way to draw strokes at their written durations, which ADR 0042 left in the backlog.

Decision: `:show-duration yes/no` is an option on a score, a group, and a part in a group (`(PART :label STRING :show-duration yes/no)`); a part's setting overrides its group's, and a group's its score's. `yes` draws a note from its start for as long as it sounds; `no` draws it one column wide, the score's step, where it starts. The default is `yes` for pitched notes and `no` for strokes, which is ADR 0042's drawing. The music keeps its durations either way. A note drawn with `no` adds only its start to the times that set the step, shows the label its written duration chooses, gets no dashes from `:holds dash`, and counts for its one column where notes may collide.

Consequences: Every existing figure is unchanged. The backlog item "Strokes drawn at their durations" is closed. Layout draws one-column notes for any part, not only strokes (04).

Supersedes: 0042 (only "there is no option to draw strokes at their durations")
