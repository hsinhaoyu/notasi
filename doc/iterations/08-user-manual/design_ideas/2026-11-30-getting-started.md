# Design idea: installing, checking it works, and a folder of your own

Status: agreed in discussion (2026-11-30). Not the design until
promoted.

## The problem

The manual has no page that takes a new user from nothing to a
working notasi. The install commands for Guile and Typst are in
"Installing for Emacs", which a user who doesn't use Emacs won't read.
After `git clone`, nothing tells the user how to check that notasi
works. And every example runs `scripts/notasi` from the notasi folder,
while a user will want to keep their own pieces somewhere else.

## What already works

No code change is needed:

- `scripts/notasi` puts its own folder on Guile's load path by its
  absolute path, so it runs from any folder.
- Templates that come with notasi (`(use gong-kebyar)`) are found the
  same way; a user's own templates are found in a `templates` folder
  next to the piece.
- Drawing happens in a temporary folder that is deleted afterwards. A
  user's folder ends up with only their `.nts` files and the PDFs.

## Settled

**macOS and Linux are both supported** (added 2026-11-30), so getting
started has full instructions for both, not a short note for Linux.
Where the steps differ, the page shows them side by side (a heading or
a short block for each); where they're the same, once.

The tutorial opens with getting started:

1. **Installing.** The install commands move here from "Installing
   for Emacs", which links back to them and keeps only the Emacs steps.
   - **macOS:** Homebrew, `brew install guile`, Typst 0.15.1 into
     `~/.local/bin` (Apple silicon and Intel), `~/.local/bin` on the
     PATH (a line in `~/.zshrc`), and `git clone`.
   - **Linux:** Guile from the distribution's packages
     (`sudo apt install guile-3.0 git` on Debian and Ubuntu), Typst
     0.15.1 into `~/.local/bin` (`typst-x86_64-unknown-linux-musl`, or
     `aarch64` for ARM), `~/.local/bin` on the PATH (a line in
     `~/.bashrc`; many distributions already add it), and
     `git clone`.
2. **Check it works.** Straight after cloning, from the notasi folder:
   - `scripts/notasi --version` prints a version;
   - `scripts/notasi render examples/gallery/gambangan-readme.nts`
     writes a PDF, and `open` (macOS) or `xdg-open` (Linux) shows it. The page shows the picture the
     user should see, so they can compare.

   If either fails, the page says what the usual causes are (Guile or
   Typst not found, the wrong Typst version).
3. **A folder of your own.** Make `notasi` a command that works
   anywhere, with a link in `~/.local/bin`:

   ```text
   ln -s "$PWD/scripts/notasi" ~/.local/bin/notasi
   ```

   then make a folder (`~/gamelan`), write a piece there, and run
   `notasi render my-piece.nts` in it. Templates of your own go in a
   `templates` folder beside the pieces.
4. **Updating:** `git pull` in the notasi folder. The link keeps
   working.

## To check before writing

- Which Linux distributions the page names. Debian and Ubuntu
  (`apt`) at least; Fedora (`dnf`) and Arch (`pacman`) if their Guile
  3.0 package names can be checked. The rest of the page works the
  same on any of them.
- That `scripts/notasi`'s first line, `#!/usr/bin/env -S guile ...`,
  works there: `env -S` needs GNU coreutils 8.30 or later (2018), so
  any current distribution is fine, but the page could say so.
- That everything works on a fresh Linux machine, as on a fresh Mac,
  following only the page.

- That the link works (on a Mac and on Linux): `scripts/notasi` finds its folder with
  `canonicalize-path`, which should follow the link back to the notasi
  folder. Try it on a Mac.
- That a fresh Mac really needs nothing else (Xcode command line tools
  for `git`, which macOS offers to install the first time `git` runs).
- Whether "Drawing a score" still says "from the notasi folder" once
  this page exists; its examples should use `notasi render`.
