# 0079 The manual opens with a short introduction

Status: accepted (2026-12-01)

Context: ADR 0078 removed the manual's introduction, so the manual opened on the Gallery. But a reader can reach the manual without having seen the README, from a link or a search, and the Gallery doesn't say what notasi is.

Decision: The manual opens with a short introduction, before the Gallery: what notasi is, the README's opening example (the Gambangan passage on a staff and drawn by notasi, its notation, and Jaya Semara), a link to the repository on GitHub, and a list of the chapters. Its notation is included from `examples/gallery/gambangan-readme.nts`, not pasted. The five chapters and the other rules of ADRs 0076 and 0078 stand.

Consequences: The introduction repeats the README's opening, which is the user's; when one changes, the other is checked by hand, since no test compares them. The manual's first page is the introduction again.

Supersedes: 0078 (only "no introduction page")
