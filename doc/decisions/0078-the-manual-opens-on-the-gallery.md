# 0078 The manual opens on the Gallery, and installing is a chapter of its own

Status: accepted (2026-11-30)

Context: ADR 0076 gave the manual four chapters "after its introduction", with installing at the start of the Tutorial. Building the skeleton, the introduction turned out to repeat what the chapters' landing pages say, and the Gallery shows what notasi does better than a page describing it. Installing is something every reader needs once, before anything else, whether or not they follow the tutorial.

Decision: The manual has no introduction page: its first page is the Gallery, a single page that shows the gallery's drawings one after another, with commentary, so a reader can scroll through them. Installing is a chapter of its own, "Getting started: installing notasi", between the Gallery and the Tutorial, so the manual has five chapters: Gallery, Getting started, Tutorial, Reference, Writing in Emacs. Their levels and the other rules of ADR 0076 stand.

Consequences: A reader opening the manual sees notasi's drawings first. What the introduction said about the chapters is on their landing pages. When the Gallery grows past one page's worth, it can be split again.

Supersedes: 0076 (only "after its introduction", and where installing goes)
