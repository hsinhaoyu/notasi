# 0075 With several pieces, `--save-piece FILE` writes one file per piece

Status: accepted (2026-11-30)

Context: `notasi render PIECE.nts --save-piece FILE` saves the piece to FILE (ADR 0058). A file may now hold several pieces (ADR 0071), and the saved format is one piece (02). The saved file is always the whole piece, whatever is drawn, so choosing a score can't choose which piece is saved.

Decision: For a file with one piece, `--save-piece FILE` is unchanged. For a file with several, it saves every piece, each to FILE with `_PIECE` before its extension: `--save-piece out.json` writes `out_gambangan.json` and `out_gambangan-4.json`, as `--all` names score files (ADR 0040). `--save-piece -` for a file with several pieces is an error (status 1), whose message says to save them to a file, since standard output holds one JSON value.

Consequences: Every piece of a file can be saved in one command, and a tool reading the saved pieces finds each under a predictable name. `--save-piece -` stays one piece's JSON, so what editors and other tools read from standard output (ADR 0048) doesn't change.

Supersedes: 0058 (only "saves the piece ... to FILE", for files with several pieces)
