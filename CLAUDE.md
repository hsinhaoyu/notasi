# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

GNU Guile 3.0 project for notating and visualizing Balinese gamelan music. `(notasi piece)`, `(notasi reader)`, `(notasi expand)`, `(notasi json-writer)`, `(notasi style)` and `(notasi layout)` are implemented (iteration 8, the user manual, is done, and notasi's first release is v0.1.0 (ADR 0081)), `(notasi typst)` writes figure files and draws them with Typst (`render-piece`), `(notasi export-piece)` saves the piece as JSON or an s-expression, and `scripts/notasi render` draws a piece from the command line (and saves it with `--save-piece`); `editors/emacs/notasi-mode.el` is the Emacs package (08): the major mode, the preview, and its chapter in the manual; the rest of the Typst backend and the later milestones are built in the order given under "Build order" in `doc/design/README.md`.

## Commands

- Run all tests: `make check` (exits non-zero if any test file fails)
- Run one test file: `guile --fresh-auto-compile -L . tests/<name>.scm`
- Remove SRFI-64 logs: `make clean`
- Check the Emacs package (tests, byte-compiling, checkdoc, package-lint; needs Emacs, not part of `make check`): `make check-emacs`
- Redraw the committed drawings (every gallery score into `examples/gallery/images/`, each figure the manual shows into `examples/manual/images/`): `make images` (needs Typst). The committed images are the ones CI draws on Linux: when CI's image check fails, download its `images` artifact and commit those files; images drawn on macOS are for looking only.
- Draw the gallery's LilyPond files (`examples/gallery/NAME.ly` into `images/NAME.png`, ADR 0064): `make lilypond` (needs LilyPond). Run it by hand after changing a `.ly` file and commit the image; CI doesn't draw these.

Typst is pinned to **0.15.1** (05, "Version pinning"); CI installs exactly that version. `tests/template.scm` needs `typst` on the PATH.

Always run from the repo root with `-L .` so `(notasi ...)` modules resolve.

`--fresh-auto-compile` is deliberate: Guile caches compiled `.go` files in `~/.cache/guile/ccache` and checks freshness only by mtime. If a file is edited within the same second as the last compile, Guile loads the stale copy and tests give wrong results. `--no-auto-compile` does not fix this, because a cached `.go` that looks current is still loaded.

## Architecture

Modules live in `notasi/` under the `(notasi <name>)` namespace. The intended pipeline is:

`reader` (text notation, with `expand` turning each part's tokens into timed events) → `piece` (core records: instruments, notes, parts, colotomies, patterns) → `layout` (visual structure) → `typst` (Typst source output). There is no analysis module (ADR 0015).

The notation that `reader` parses is specified in `doc/design/01-notation.md`.

Repository layout (entries marked *planned* don't exist yet):

```
notasi/             Guile modules: piece, reader, expand, style, layout, json-writer, export-piece, typst, command
typst/              Typst template notasi.typ; the package's typst.toml (planned, 06)
scripts/            the notasi command: notasi render, with --all and --list (typst, update, watch planned, 06)
editors/emacs/      notasi-mode, the Emacs package (08), its ERT tests and check.el
examples/           pieces (.nts), in four folders (07, ADR 0052): gallery/ and its
                    images/ (committed), demos/, contrib/ (not tested), and manual/
                    (the manual's examples, templates/, mistakes/, images/);
                    gallery/ also holds LilyPond files (.ly, ADR 0064)
templates/          shared definitions (.nts) loaded with (use NAME)
tests/              SRFI-64 test files: one per module, plus golden, syntax,
                    targets, manual, examples, iterations, decisions, readme,
                    licences
tests/golden/       expected JSON figures, one per score of each example, and each
                    example's saved piece, NAME-piece.json, or NAME_PIECE-piece.json
                    for each piece of a file with several (make golden)
doc/prototypes/     hand-made mockup of the target output (score.typ, piece.json)
doc/manual/         user manual, for users (mdBook; style in STYLE.md)
doc/design/         design documents (the current design)
doc/iterations/     one folder per iteration: README (goal, acceptance test,
                    status, milestones), design_ideas/ (thinking), targets/;
                    backlog.md
doc/references/     reference material useful beyond one iteration
doc/decisions/      decision log (ADRs)
```

## Design documents

`doc/design/` describes the current design; `doc/decisions/` holds numbered decision records (ADRs) explaining why. Read the relevant design doc before working on a module. Design ideas under `doc/iterations/*/design_ideas/` are thinking, never the design: never treat them as a spec or build from them. The one exception is the promotion step (`/promote-design`), which reads them when the user asks for it.

- Use the terms in `doc/design/glossary.md` (ADR 0051) in docs, the manual, code (procedures, record fields, JSON keys), error messages and commit messages, and never the words in its "Not" column for the same thing. When a milestone touches code that still uses an older name the glossary lists, rename it there. A new term, or a changed one, goes into the glossary in the same PR.
- Any change to behaviour, notation, the piece records or the JSON contract updates `doc/design/` in the same PR. Keep each doc's `Status:` line and its Implemented / Planned / Open questions labels accurate.
- Reversing or narrowing a documented decision requires a new ADR in `doc/decisions/` (format and rules in its README), and the old ADR's status becomes `superseded by NNNN`. `tests/decisions.scm` checks the format.
- Never edit an accepted ADR except its `Status:` line.
- The README is for users (ADR 0062): each section has an owner, marked `<!-- owner: user -->` or `<!-- owner: claude -->` on the line after its heading. Keep `owner: claude` sections in step with the code; never edit an `owner: user` section: suggest changes as review comments on the PR. A `<!-- todo: ... -->` brief asks you to write that text and remove the brief. Developer material goes in `CONTRIBUTING.md`, not the README.
- `gh pr create --body` replaces `.github/pull_request_template.md`, so copy its docs checkboxes into every PR description and tick each only if those docs were updated or aren't needed.

## Iterations

Work is organised in iterations (ADRs 0023, 0024). An iteration is a goal plus an acceptance test, in `doc/iterations/NN-name/README.md`, worked through in five phases:

1. **Explore**: discussion, written as dated design ideas in the iteration's `design_ideas/`.
2. **Decide**: the design ideas are promoted into `doc/design/` and ADRs with `/promote-design`, one PR per design doc, in dependency order (01; 02 and 03; 04 and 05; 06 and the build order). Each ADR lands with the first design doc it changes.
3. **Build**: milestones and slices, with `/start-milestone`.
4. **Verify**: the acceptance test, and `/doc-audit`.
5. **Close**: the iteration's `Status:` becomes `done`. Releasing is separate (see "Versions").

An iteration's `Status:` is `deciding` (phases 1–2), `building` (3–4) or `done`. `tests/iterations.scm` checks it. While it is `deciding`, no milestone starts: promotion must be complete first, so no one builds from a half-updated design. Promotion is the only step that reads design ideas. `/promote-design` has `disable-model-invocation`, so the user runs it.

Versions are numbered by release, not by iteration (ADR 0081): v0.1.0 was the first, at the end of iteration 8; v0.1.x are fixes and v0.2.0 the next release with new features, made with `/release` when the user decides. Iterations close without a tag. `notasi-version` in `notasi/command.scm` and the Emacs package's `Version:` are the last release's.

Deferred work is in `doc/iterations/backlog.md`.

Iteration 8 (the user manual) was the exception (ADR 0076): no design-doc promotion and no `/start-milestone` milestones, but small `doc/manual-…` PRs, a page or a few at a time; Claude drafts, the user reads the built manual (`mdbook serve`, or CI's), then it is merged. Manual edits since work the same way.

## User manual

`doc/manual/` is the user manual, for users rather than developers (ADR 0070), built with mdBook (ADR 0014). Claude writes it, as part of the work rather than at the end:

- The manual has five chapters (ADRs 0076, 0078): Gallery, Getting started (installing), Tutorial, Reference, Writing in Emacs. It never links to `doc/design/` or other developer documents.
- **Reference follows the code.** Any change a user can see (notation, error messages, commands, output) updates its Reference page, and the error-message page for any new mistake, in the same PR. Behaviour that isn't implemented yet is never documented there.
- **Gallery and Tutorial change only when the user asks.** "Add X to the gallery" is one PR: the `.nts` file, its golden files and images, and the page. Gallery pages link to the piece's file on `dev` (ADR 0077).
- Read `doc/manual/STYLE.md` before writing a page. It sets the reader, the tone and the outline.
- Examples are files in `examples/manual/`, shown with `{{#include ../../../examples/manual/NAME.nts}}`. `tests/manual.scm` (under `make check`) checks that each one reads and is used by a page.
- Mistakes shown on a page are files in `examples/manual/mistakes/`: `NAME.nts` and the exact error message in `NAME.txt`. `tests/manual.scm` checks that each fails with that message, so a changed error message means updating its `.txt`.
- A page can show a drawn score as `![…](figures/NAME.png)`, or another score of the example as `figures/NAME_SCORE.png`. `make images` draws it into `examples/manual/images/`, where it is committed (the CI-drawn copy; see "Commands"), and `make manual` copies it into `figures/`, which is generated. `tests/manual.scm` checks each figure has its example, and `tests/examples.scm` that each has its image. A figure that isn't a score (the chart of the gong-kebyar template's keys) is a Typst file of its own, `examples/manual/NAME.typ`, which `make images` compiles with Typst alone; `tests/manual.scm` checks that chart's keys and colours against the template and the pastel1 palette.
- `make manual` builds it (needs only `mdbook`); CI builds it on every PR and deploys it to GitHub Pages when `dev` changes (ADR 0077). `/doc-audit` checks Reference against the code.

## Git workflow

- `main` holds only what users need. It only receives release commits made by `/release`: `dev`'s files minus the dev-only paths listed in `.claude/skills/release/SKILL.md` (Claude Code files, design docs, ADRs, iterations, references, prototypes), one squash-merged commit per release, tagged there (ADR 0023).
- `dev` is the integration branch and holds everything. Feature branches are squash-merged into it.
- Never merge `dev` into `main` or `main` into `dev`: they don't share history.
- Never commit directly to `main` or `dev`. Work on a branch from an up-to-date `dev`, named `feat/…`, `fix/…`, `chore/…` or `doc/…`.
- Commit when the user asks; push and open a PR only when the user asks. Use `/ship` to open a PR.
- Every PR targets `dev` and needs green CI before merging.
- After a PR is merged, `/cleanup-branches` deletes its branch.
- Each milestone of an iteration has a GitHub milestone, `Iteration N · <milestone branch>` (e.g. `Iteration 2 · feat/music`): `/start-milestone` creates it, `/ship` puts every slice, fix and `/doc-audit` sync PR of that milestone in it, and `/release` closes it. Promotion, governance and housekeeping PRs get none.

## Working on a milestone

Milestones come from the current iteration: the one whose README's status is `building`, listed under "Milestones" there. A large milestone is split into slices, listed under "Slices" in its design doc; each slice is its own branch and PR. Start each milestone or slice with `/start-milestone <branch>`, which creates the branch, has a subagent write tests from the design doc before any code exists (so tests aren't shaped by the implementation), pauses for the user to review the tests, and plans the implementation for approval. It never builds beyond the slice's scope. The user runs `/doc-audit` at the end of each milestone to find drift between the docs and the code; it has `disable-model-invocation`, so Claude can't call it and should remind the user instead.

A PostToolUse hook (`.claude/hooks/guild-compile.sh`) compiles every edited `.scm` file with `guild`, catching unbalanced parentheses and unbound variables immediately.

## Scheme style

Write idiomatic Guile 3, not another language translated into Scheme:

- Data: immutable `define-record-type` (SRFI-9) records for domain objects; association lists or vectors only for small, simple data.
- Control flow: `match` from `(ice-9 match)` for destructuring and dispatch over cond/car/cdr chains; named `let`, `fold`, and SRFI-1 procedures over manual loops; tail recursion over mutation. Avoid `set!` unless state is truly local.
- Procedures: `define*` with `#:key` arguments for optional settings, `parameterize` for configuration passed through context (e.g. layout settings), and docstrings on exported procedures.
- Errors: Guile 3 exceptions (`raise-exception`, `make-exception` with `&error`/`&message`/`&irritants`; `guard` or `with-exception-handler` to catch them). Do not fail by returning `#f`.
- Modules: export explicitly with `#:export`, so a module's public surface is its export list.
- Macros: use one when a procedure can't do the job: a new binding form, control over evaluation (delay, short-circuit), a declarative mini-language (likely for instrument/notation definitions), or compile-time checks. Prefer `syntax-rules`; use `syntax-case` only for what it alone can do (e.g. building identifiers, checking syntax at expansion). Don't write a macro just to save a little typing or where a higher-order procedure works.

## Keeping README.md and CONTRIBUTING.md current

README.md is for users, not developers (ADR 0070); CONTRIBUTING.md, for developers, holds "Architecture", "Layout" and "Running tests" (ADR 0062). `tests/readme.scm` runs under `make check` and fails when they are out of sync with the code: a module file in `notasi/` that CONTRIBUTING.md doesn't mention, a `notasi/*.scm` path in it that doesn't exist, a `make <target>` in either file that the Makefile lacks, or a missing `editors/emacs/` layout entry or README Emacs section. When you add, rename, or remove a module or Makefile target, update CONTRIBUTING.md in the same change; when you change a user-facing workflow, update the README's `owner: claude` sections. When you add, rename or remove a module, or change how data moves between modules or which component runs which, update CONTRIBUTING.md's "Architecture" diagram and the list under it in the same PR; no test checks them, and GitHub shows in the PR whether the Mermaid diagram still draws. If either needs a new kind of fact that could go stale (e.g. a CLI command), extend `tests/readme.scm` to check it.

## Tests

Tests use SRFI-64. Each `tests/*.scm` file is a standalone script that `make check` picks up automatically; CI runs the same command. A test file must exit non-zero on failure: save `(test-runner-current)` before `test-end`, then `(exit (zero? (+ fail-count xpass-count)))`. See `tests/smoke.scm`.

What to test:
- Unit tests, one file per module: reader token handling and every error case listed in `doc/design/03-reader.md`, piece derived functions, layout decisions (rows, system splitting, colours), JSON serialiser escaping.
- Golden tests: for each score of each file in `examples/gallery/` and `examples/demos/`, the generated JSON is compared with `tests/golden/` (`NAME.json` for a file with only the default score, `NAME_SCORE.json` otherwise), and each file's saved piece with `tests/golden/NAME-piece.json`, or `NAME_PIECE-piece.json` for each piece of a file with several (ADRs 0058, 0071). When an output change is intended, regenerate them with `make golden` and review the diff in the PR.
- Typst template test: `tests/template.scm` compiles every golden figure with `typst/notasi.typ` and fails on an error or a warning. Changes to the template are also checked by eye with `make images`, and show in the PR as changed images.
