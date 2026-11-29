# 0071 A file may hold several pieces, which share its definitions

Status: accepted (2026-11-29)

Context: A file has exactly one `piece` form, first (01). Versions of one piece, such as Gambangan's kotekan for two reyong players and for four, have to be separate files that repeat the music, and nothing keeps the copies in step.

Decision: A file may have several `piece` forms. Its definitions (scales, stroke sets, instruments, colotomies, patterns, sections) are shared by all its pieces. A piece is named with a symbol before its title, `(piece NAME "Title" ...)`; the name may be left out when the file has one piece. A score names its piece with `:piece NAME`, which may be left out when the file has one piece. Score names stay unique in the file, so a score's file name (`NAME_SCORE`, ADR 0040) and `notasi render --score` don't change. Each piece without a score gets a default score named after it; a single unnamed piece's is `default`, as before. Part names are unique within a piece. Parts written at the top level, outside any section, are allowed only in a file with one piece that has no sections. `piece` no longer has to be the first form; `use` forms still come before any definition, part, section or score.

Consequences: Every file written so far reads as before and gives the same figures. Versions of a piece share their patterns and sections. The reader returns a list of pieces (03), and the saved piece's golden files are named per piece (02). Errors are added for a missing or repeated piece name, an unknown `:piece`, a score without `:piece` in a file with several pieces, and a top-level part where it isn't allowed.
