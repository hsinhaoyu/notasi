# Iteration 8: the user manual

Status: done

Closed on 2026-12-02, and released as notasi's first version, v0.1.0 (ADR 0081): versions are now numbered by release, and the old tags were deleted. The acceptance test passes (`make check` and `make manual`, in CI too), with changes agreed in review, marked below: the Gallery grew beyond Gambangan at the user's request (item 3), the error messages stay on one page with topic headings (item 6), and following the Linux steps by hand on a Linux machine moved to the backlog (item 4). Along the way, Baris and Jaya Semara were rewritten and given their own Gallery sections, and the template's label column now fits its labels in any font (ADR 0080). `/doc-audit` was run before closing; its fixes are in the closing PR.

## Goal

A manual that a user can find their way around: four chapters (five
since ADR 0078, with installing on its own), each
with one job, built in small steps.

1. **Gallery**: drawings that show what notasi is good for, with text
   that explains what each one shows.
2. **Tutorial**: a friendly introduction through a worked piece, a
   simple kotekan (Gambangan); a fuller piece (Baris) is later.
3. **Reference**: the full rules a user needs (notation, score settings,
   the `notasi` command, templates, error messages), so the manual no
   longer sends readers to the design docs.
4. **Writing in Emacs**: the existing chapter, moved.

The iteration starts small: the skeleton first, then content added in
small PRs, page by page. After it, Reference follows the code, and
Gallery and Tutorial grow when the user asks.

## Acceptance test

Agreed (2026-11-30):

1. The manual has its five chapters (ADR 0078), each with a landing page, in
   three levels (chapter, page, sub-page), with folding in the sidebar.
2. No page links to `doc/design/` or other developer documents.
3. The Gallery shows the six scores of
   `examples/gallery/gambangan-excerpt.nts` (`two-players`,
   `two-players-show-duration`, `two-players-keys`,
   `two-players-parts-color`, `two-players-parts`, `four-players`), and
   only those for now, on a single page (ADR 0078), each drawing with
   text, and a link to the file on `dev`; `tests/manual.scm` checks that the images
   and the links exist. *Changed in review:* the Gallery shows more of
   Gambangan's scores, and Baris and Jaya Semara, each with text, as
   the user asked.
4. "Getting started: installing notasi", a chapter before the
   Tutorial (ADR 0078), covers installing on macOS and on Linux, a check
   that notasi works straight after cloning, and setting up a folder
   of your own with a `notasi` command that works anywhere; a new user
   can follow it on a Mac, or a Linux machine, with nothing installed.
   *Changed in review:* CI installs and runs everything on Linux, but
   following the page by hand on a Linux machine is in the backlog.
5. The Tutorial takes the reader through Gambangan, from the first part
   to a drawn score, with its own files in `examples/manual/`. Baris is
   later.
6. Every form, score setting and command option that works now has a
   Reference page, and the error messages are split into pages by
   topic. *Changed in review:* the error messages are one page with a
   heading for each topic; splitting it is in the backlog.
7. `make check` and `make manual` pass, in CI too, and the manual is
   published from `dev` (ADR 0077).

## Design ideas

Thinking, not the design (ADRs 0023, 0024). From the discussion of
2026-11-30, in [`design_ideas/`](design_ideas/):

- [The structure](design_ideas/2026-11-30-structure.md): chapters,
  levels, names, Reference and Emacs, no links to the design docs.
- [The gallery](design_ideas/2026-11-30-gallery.md): images with
  text, and links to the `.nts` files.
- [The tutorial](design_ideas/2026-11-30-tutorial.md): two worked
  pieces.
- [Getting started](design_ideas/2026-11-30-getting-started.md):
  installing on macOS and Linux, checking it works, and a folder of your own.
- [The process](design_ideas/2026-11-30-process.md): how the manual
  is built, and kept up, without much ceremony.

## Decided

The manual isn't in `doc/design/`, so there is no promotion: ADR 0076
(the structure, and building without milestones), ADR 0077 (published
from `dev`), the outline in `doc/manual/STYLE.md` and the manual rules
in CLAUDE.md, in one PR. Settled with the user (2026-11-30), beyond
the design ideas:

- **Publishing:** the manual is deployed from `dev`, and gallery links
  point to `dev` (ADR 0077); `-dev` tags go on as before (until ADR
  0081: no more tags for iterations, and users install from `main`).
- **Gallery:** the six scores of `gambangan-excerpt.nts`, their
  captions drawn from the file's "Example 1-6" comments and shaped with
  the user. Changed while building the skeleton (2026-11-30): the
  Gallery is a single page the reader scrolls through, drawings mixed
  with commentary, and the manual has no introduction: it opens on the
  Gallery; installing is its own chapter, "Getting started: installing
  notasi", before the Tutorial (ADR 0078). Changed again on
  2026-12-01: a reader can reach the manual without the README, so it
  opens with a short introduction after all, recycled from the README's
  opening, with a link to the repository (ADR 0079).
- **Tutorial:** getting started and Gambangan in this iteration; Baris
  later. The tutorial has its own step-by-step files in
  `examples/manual/`, ending at a file that matches the gallery's
  two-player Gambangan, which its last step links to.
- **Reference:** written page by page, after the skeleton. "Your
  first piece" moved into it, as "The piece line".
- **Tutorial:** getting started (installing on a Mac and on Linux,
  checking it works, a folder of your own, running from another folder,
  templates of your own, updating) and the Gambangan steps came into
  the skeleton PR, at the user's request.

## Work

No milestones (ADR 0076): small `doc/manual-…` PRs, each read by the
user in the built manual before it is merged.

1. `doc/manual-plan`: this README, ADRs 0076 and 0077, `STYLE.md`,
   CLAUDE.md, the manual published from `dev`.
2. `doc/manual-skeleton`: the chapters with landing pages and
   folding; today's pages moved into Reference and Writing in Emacs;
   the links to the design docs removed; `make manual` copying the
   gallery's images and `tests/manual.scm` checking them and the
   gallery's links; the first gallery page; the first tutorial page.
3. Getting started: installing on macOS and Linux, checking it works,
   a folder of your own.
4. The Gambangan tutorial.
5. Reference, an area at a time: notation, score settings, the
   command, templates, error messages by topic.

Then Verify: the acceptance test, and `/doc-audit`.
