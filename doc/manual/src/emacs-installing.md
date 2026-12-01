# Installing for Emacs

If you write in Emacs, notasi can draw your score in a window beside the
text, and redraw it as you write. This chapter shows how. It assumes you
know Emacs already.

You need three things: Emacs 29.1 or later, Guile 3.0 (which runs
notasi), and Typst 0.15.1 (which draws the scores). notasi itself comes
with the Emacs package.

## Guile and Typst

Install Guile and Typst as [Getting started](getting-started.md) shows,
for a Mac or for Linux. You don't need to download notasi with `git`:
the package does that.

`~/.local/bin` must be on your `PATH` for Emacs too. Check with:

```text
typst --version
```

It should say `typst 0.15.1`.

## The package

Add this to your Emacs configuration (usually `~/.emacs.d/init.el`). In
Emacs 30 or later:

```elisp
(use-package notasi-mode
  :vc (:url "https://github.com/hsinhaoyu/notasi"
       :lisp-dir "editors/emacs" :branch "main"))
```

In Emacs 29:

```elisp
(unless (package-installed-p 'notasi-mode)
  (package-vc-install
   '(notasi-mode :url "https://github.com/hsinhaoyu/notasi"
                 :lisp-dir "editors/emacs" :branch "main")))
```

The first time Emacs starts with it, it downloads notasi from GitHub,
with its examples, and installs the package. Nothing else is needed:
the package finds notasi in what it downloaded.

To update later, run `M-x package-vc-upgrade RET notasi-mode RET`.

Next: [your first score in Emacs](emacs-first-score.md).
