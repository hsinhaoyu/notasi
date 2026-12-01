# Decision log

This folder records design decisions as short, numbered ADRs (Architecture
Decision Records). `doc/design/` describes the design as it is now; these
records explain why it is that way.

## When to write one

- You reverse or narrow a decision documented in `doc/design/`.
- You make a choice someone might later question or "fix".

Routine changes that follow the existing design don't need one.

## Rules

- Number ADRs in order: the next one is the highest number plus one.
- An accepted ADR is never edited, except its `Status:` line.
- To change a decision, write a new ADR that says what it supersedes, and
  set the old one's status to `superseded by NNNN`. Update `doc/design/`
  in the same PR.
- Add every new ADR to the index below.

`tests/decisions.scm` checks the numbering, status lines and index.

## Template

```markdown
# NNNN Short title

Status: proposed | accepted (YYYY-MM-DD) | superseded by NNNN | deprecated

Context: What problem or situation prompted this.

Decision: What was decided.

Consequences: What follows from it, good and bad.

Supersedes: NNNN (only if it replaces an earlier decision)
```

## Index

- [0001 Notation is s-expressions](0001-notation-is-s-expressions.md)
- [0002 Time is a grid of equal steps](0002-time-is-a-grid-of-equal-steps.md)
- [0003 Notes are symbolic](0003-notes-are-symbolic.md)
- [0004 The model is the centre](0004-the-model-is-the-centre.md)
- [0005 Guile decides, Typst draws](0005-guile-decides-typst-draws.md)
- [0006 The JSON file is the contract with Typst](0006-json-is-the-contract-with-typst.md)
- [0007 Guile 3.0, standard library first](0007-guile-3-standard-library-first.md)
- [0008 The piece is the centre](0008-the-piece-is-the-centre.md)
- [0009 Count in pulses, not beats](0009-count-in-pulses-not-beats.md)
- [0010 The package is called notasi](0010-the-package-is-called-notasi.md)
- [0011 One pitched instrument per group](0011-one-pitched-instrument-per-group.md)
- [0012 part-steps checks event bounds, not part length](0012-part-steps-checks-event-bounds.md)
- [0013 The repository is called notasi](0013-the-repository-is-called-notasi.md)
- [0014 The user manual is an mdBook, written with the code](0014-the-user-manual-is-an-mdbook.md)
- [0015 notasi does not analyse pieces](0015-no-analysis.md)
- [0016 Typst documents load scores from a side file](0016-documents-load-scores-from-a-side-file.md)
- [0017 Notes are coloured by pitch](0017-notes-are-coloured-by-pitch.md)
- [0018 One notasi command with subcommands](0018-one-notasi-command.md)
- [0019 Notes are square blocks; note names are optional](0019-square-notes-optional-names.md)
- [0020 A plain white grid; notes fill their cells](0020-plain-grid-notes-fill-cells.md)
- [0021 pastel1 is the default palette](0021-pastel1-is-the-default-palette.md)
- [0022 Notation files end in .nts](0022-notation-files-end-in-nts.md)
- [0023 Work is organised in iterations](0023-work-is-organised-in-iterations.md)
- [0024 An iteration's notes are called design ideas](0024-iteration-notes-are-design-ideas.md)
- [0025 Time is measured in pulses, with durations](0025-time-is-measured-in-pulses.md)
- [0026 Options are written :key value](0026-options-are-key-value.md)
- [0027 A part names its instrument first](0027-a-part-names-its-instrument-first.md)
- [0028 _ holds, - damps, and · is dropped](0028-hold-sustains-rest-damps.md)
- [0029 Patterns belong to one instrument](0029-patterns-belong-to-one-instrument.md)
- [0030 Colotomies generate the gong and kempli parts](0030-colotomies-generate-gong-and-kempli-parts.md)
- [0031 Printing belongs to scores](0031-printing-belongs-to-scores.md)
- [0032 The palette is chosen in the score](0032-the-palette-is-chosen-in-the-score.md)
- [0033 Groups carry their effective settings](0033-groups-carry-their-effective-settings.md)
- [0034 Pitched and stroke instruments are grouped apart](0034-pitched-and-stroke-instruments-are-grouped-apart.md)
- [0035 Expansion is its own module](0035-expansion-is-its-own-module.md)
- [0036 The JSON contract is version 2](0036-json-contract-version-2.md)
- [0037 Cycle lines are heavier than pulse lines](0037-cycle-lines-are-heavier.md)
- [0038 A part names its instrument with :instrument, in a colotomy too](0038-parts-name-their-instrument-with-an-option.md)
- [0039 The cycle and pulse rows are labelled by default](0039-number-rows-are-labelled.md)
- [0040 Files drawn from a score are named NAME_SCORE](0040-score-files-are-named-with-an-underscore.md)
- [0041 The lines behind the notes are chosen by the score; notes have grey borders](0041-lines-behind-the-notes-and-grey-borders.md)
- [0042 Strokes are drawn one column wide](0042-strokes-are-drawn-one-column-wide.md)
- [0043 The JSON contract is version 3](0043-json-contract-version-3.md)
- [0044 Header numbers are centred over their pulse, and the grid is framed](0044-header-centred-grid-framed.md)
- [0045 Standalone figures use a sans-serif font found on the machine](0045-figures-use-a-sans-serif-font.md)
- [0046 Common colotomies are defined in the gong-kebyar template](0046-common-colotomies-are-in-the-template.md)
- [0047 Contract version 3 carries key numbers and empty row labels](0047-contract-3-carries-key-numbers.md)
- [0048 The notasi command line is a contract for editors](0048-the-command-line-is-a-contract-for-editors.md)
- [0049 Emacs users get notasi with its Emacs package, and install Guile and Typst by hand](0049-emacs-users-get-notasi-with-the-package.md)
- [0050 An Emacs package, notasi-mode, ships with notasi and only runs the notasi command](0050-an-emacs-package-ships-with-notasi.md)
- [0051 One glossary names things in the documents and the code](0051-one-glossary-names-things-everywhere.md)
- [0052 Examples live in four folders under examples/; the gallery's and the manual's drawings are committed](0052-examples-in-four-folders-drawings-committed.md)
- [0053 The template has bapang in two lengths, named for them, and gegaboran](0053-bapang-in-two-lengths-and-gegaboran.md)
- [0054 `:note-label` chooses what a note shows, and the pitch column is set apart](0054-note-label-replaces-note-names.md)
- [0055 Compact rows replace `:rows single`, adding a row where keys sound together](0055-compact-rows-replace-single.md)
- [0056 Notes are coloured by pitch (`by-pitch`); parts in one group are told apart by marks, when asked](0056-coloured-by-pitch-parts-marked-when-asked.md)
- [0057 An annotation row shows one part's pattern names, annotations and free text; `:pattern-names` is removed](0057-annotation-row-replaces-pattern-names.md)
- [0058 The piece can be saved as JSON or an s-expression, with `notasi render --save-piece`](0058-the-piece-can-be-saved.md)
- [0059 The JSON contract is version 4: rows, the annotation row and part markers](0059-json-contract-version-4.md)
- [0060 One key's notes may not overlap on compact rows](0060-one-keys-notes-may-not-overlap-on-compact-rows.md)
- [0061 `notasi render --all` draws every score of a file; `--format`, `--ppi`, `--one-file` and `--list`](0061-render-draws-every-score-with-all.md)
- [0062 The README is for users, and its sections have owners](0062-the-readme-is-for-users-and-its-sections-have-owners.md)
- [0063 The code is MIT; the manual and examples are CC BY 4.0](0063-code-is-mit-the-manual-and-examples-are-cc-by.md)
- [0064 The gallery may hold LilyPond files, whose images are drawn by hand](0064-the-gallery-may-hold-lilypond-files-drawn-by-hand.md)
- [0065 Examples name their own published sources; examples/LICENSE names only the books](0065-examples-name-their-own-published-sources.md)
- [0066 The README's Emacs section points to the manual; the configuration is tested there](0066-the-readme-points-to-the-manual-for-emacs.md)
- [0067 The README has no "Why notasi" or "What it can do" sections](0067-the-readme-has-no-why-or-features-sections.md)
- [0068 No `/readme-sync` skill, and no README step in `/doc-audit`](0068-no-readme-sync-skill-or-readme-audit.md)
- [0069 The rule for contributing examples is in the README](0069-the-contribution-rule-is-in-the-readme.md)
- [0070 The README and the manual are for users, not only musicians](0070-the-readme-and-manual-are-for-users-not-only-musicians.md)
- [0071 A file may hold several pieces, which share its definitions](0071-a-file-may-hold-several-pieces.md)
- [0072 `(octave N PATTERN)` moves a pattern by octaves, and may play it on another instrument with the same scale](0072-octave-moves-a-pattern-by-octaves.md)
- [0073 A piece's body is its sections, and its parts are their union](0073-a-pieces-body-is-its-sections.md)
- [0074 `:show-duration` chooses whether a note is drawn as long as it sounds](0074-show-duration-on-a-score-group-or-part.md)
- [0075 With several pieces, `--save-piece FILE` writes one file per piece](0075-save-piece-writes-one-file-per-piece.md)
- [0076 The manual has four chapters: Gallery, Tutorial, Reference, Writing in Emacs](0076-the-manual-has-four-chapters.md)
- [0077 The manual is published from `dev`](0077-the-manual-is-published-from-dev.md)
- [0078 The manual opens on the Gallery, and installing is a chapter of its own](0078-the-manual-opens-on-the-gallery.md)
- [0079 The manual opens with a short introduction](0079-the-manual-has-a-short-introduction.md)
- [0080 The template widens the label column to fit its labels](0080-the-template-widens-the-label-column.md)
- [0081 Versions are numbered by release, starting at v0.1.0](0081-versions-are-numbered-by-release.md)
