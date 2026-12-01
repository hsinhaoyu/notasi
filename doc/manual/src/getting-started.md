# Getting started: installing notasi

notasi needs two programs: **Guile 3.0**, which runs notasi, and
**Typst 0.15.1**, which draws the scores. notasi itself is a folder you
download with `git`: you get its latest release.

This manual is updated as notasi is developed, so now and then it
describes something the latest release doesn't have yet.

## Installing on a Mac

Install [Homebrew](https://brew.sh) if you don't have it, then Guile:

```text
brew install guile
```

Typst: notasi is tested with version 0.15.1 exactly, so install that
one rather than the newest. On a Mac with Apple silicon (M1 or later):

```text
curl -fsSL -o typst.tar.xz https://github.com/typst/typst/releases/download/v0.15.1/typst-aarch64-apple-darwin.tar.xz
tar -xf typst.tar.xz
mkdir -p ~/.local/bin
mv typst-aarch64-apple-darwin/typst ~/.local/bin/
```

On an Intel Mac, write `typst-x86_64-apple-darwin` instead of
`typst-aarch64-apple-darwin`, both times.

`~/.local/bin` must be on your `PATH`. Add this line to `~/.zshrc`, then
open a new Terminal window:

```text
export PATH="$HOME/.local/bin:$PATH"
```

Then download notasi into your home folder. The first time you run
`git`, macOS may offer to install its command line tools: say yes.

```text
git clone https://github.com/hsinhaoyu/notasi.git ~/notasi
```

## Installing on Linux

On Debian or Ubuntu:

```text
sudo apt install guile-3.0 git
```

On other distributions, install Guile 3.0 and git from your package
manager.

Typst 0.15.1, on a PC (x86-64):

```text
curl -fsSL -o typst.tar.xz https://github.com/typst/typst/releases/download/v0.15.1/typst-x86_64-unknown-linux-musl.tar.xz
tar -xf typst.tar.xz
mkdir -p ~/.local/bin
mv typst-x86_64-unknown-linux-musl/typst ~/.local/bin/
```

On an ARM machine (such as a Raspberry Pi), write
`typst-aarch64-unknown-linux-musl` instead, both times.

Many distributions already put `~/.local/bin` on your `PATH`. If
`typst --version` says the command isn't found, add this line to
`~/.bashrc` and open a new terminal:

```text
export PATH="$HOME/.local/bin:$PATH"
```

Then download notasi:

```text
git clone https://github.com/hsinhaoyu/notasi.git ~/notasi
```

## Check that it works

From the notasi folder:

```text
cd ~/notasi
typst --version
scripts/notasi --version
```

The first should say `typst 0.15.1`, the second `notasi` and a version
number. Then draw a score:

```text
scripts/notasi render examples/gallery/gambangan-readme.nts
```

This writes `examples/gallery/gambangan-readme.pdf`. Open it with
`open` on a Mac, or `xdg-open` on Linux:

```text
open examples/gallery/gambangan-readme.pdf
```

You should see this:

![The Gambangan kotekan, drawn by notasi](gallery/gambangan-readme_kotekan.png)

If something goes wrong:

- **`guile: No such file or directory`** (or `command not found`): Guile
  isn't installed, or isn't on your `PATH`.
- **``Typst 0.15.1 is needed to draw figures, but `typst' isn't on the
  PATH``**: Typst isn't installed, or `~/.local/bin` isn't on your
  `PATH` yet. Open a new terminal window after changing `~/.zshrc` or
  `~/.bashrc`.
- **`typst --version` shows another version**: install 0.15.1 as above;
  other versions may draw differently, or not at all.

## A folder of your own

Keep your pieces in a folder of their own, not inside the notasi folder.
First make `notasi` a command that works in any folder, with a link in
`~/.local/bin`:

```text
ln -s ~/notasi/scripts/notasi ~/.local/bin/notasi
```

Then make a folder and work there:

```text
mkdir ~/gamelan
cd ~/gamelan
```

Write a piece in it with any text editor, say `my-piece.nts` (the
[tutorial](tutorial.md) shows how), and draw it:

```text
notasi render my-piece.nts
```

The drawing, `my-piece.pdf`, is written beside the piece. notasi leaves
nothing else in your folder.

- **From another folder**: give the piece's path. The drawing is still
  written beside the piece: `notasi render ~/gamelan/my-piece.nts`
  writes `~/gamelan/my-piece.pdf`. Use `-o` to write it somewhere else
  (see [The `notasi` command](drawing.md)).
- **Without the link**: `~/notasi/scripts/notasi render my-piece.nts`
  works from any folder too.
- **Templates**: `(use gong-kebyar)` and the other templates that come
  with notasi work from any folder. Templates of your own go beside
  your pieces, for example in a `templates` folder, and are named by
  their path from the piece: `(use "templates/my-gamelan.nts")` (see
  [Using templates](templates.md)).

## Updating

To get the latest release:

```text
cd ~/notasi
git pull
```

The `notasi` command keeps working: the link points into the folder.
