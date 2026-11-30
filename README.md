# notasi
<!-- owner: user -->
notasi is a symbolic notation for Balinese gamelan music, and a program that draws it as colourful scores in which the music's structure is easy to see.

This music is full of _kotekan_: interlocking figures in which two parts fit together into one fast, continuous line. The passage below is played on the _reyong_, a row of small kettle gongs. In Western staff notation, the interlocking is lost among stems, beams and rests:

![](examples/gallery/images/gambangan-readme-piano.png)

notasi draws the same passage on a grid, with one row for each kettle of the reyong, so you can see at a glance how the two parts fit together:

![](examples/gallery/images/gambangan-readme_kotekan.png)

The score is drawn from a short text file, written in a notation that borrows from the [Scheme](https://en.wikipedia.org/wiki/Scheme_(programming_language)) programming language and from [LilyPond](https://lilypond.org/):

```
(piece "Gambangan excerpt: Reyong kotekan")
(use gong-kebyar)

(part :instrument reyong :name sangsih
  o3:1/2 e3:1/4 o3 | - e3 o3:1/2 | e3:1/4 o3:1/2 e3:1/4 | o3 e3:1/2 e3:1/4 |
  _ e3 e3 i3 | - e3 i3:1/2 | e3:1/4 i3:1/2 e3:1/4 | i3:1/2 e3:1/4 i3 |)

(part :instrument reyong :name polos
  -:1/4 a2 i3:1/2 | a2:1/4 i3:1/2 a2:1/4 | i3:1/2 a2:1/4 i3 | - i3 a2 i3 |
  _ u2 a2:1/2 | u2:1/4 a2:1/2 u2:1/4 | a2:1/2 u2:1/4 a2 | - u2 a2:1/2 |)

(score kotekan :show-duration no :caption "Source: Balinese Ceremonial Music - Gambangan, transcr. Colin McPhee (1940)"
  (group "Reyong"
    :key-numbers yes
    :row-labels pitch-name
    :row-label-octave no
    sangsih polos))
```

The same notation also works for a whole ensemble:

![](examples/gallery/images/jaya-semara_collapsed.png)

The notation is concise, so repetitions and variations are quick to write, and the drawing is flexible, so one piece can be shown in different ways for different purposes.

## Who is notasi for?
<!-- owner: user -->

notasi is for teachers and researchers who write about gamelan, and for musicians learning to play it.

notasi is still in development. Its notation may change from one version to the next, so it isn't yet ready for serious composition. For now it is best for short passages; typesetting for whole pieces is planned.

## Installing
<!-- owner: claude -->

notasi needs [GNU Guile](https://www.gnu.org/software/guile/) 3.0 and [Typst](https://typst.app/) 0.15.1, the version it is tested with. The manual's [Getting started](https://hsinhaoyu.github.io/notasi/getting-started.html) gives the commands to install them on macOS and Linux, a check that everything works, and how to set up a folder of your own with a `notasi` command that works anywhere.

Then get notasi itself:

    git clone -b dev https://github.com/hsinhaoyu/notasi.git
    cd notasi

## Drawing a score
<!-- owner: claude -->

From the `notasi` folder, draw one of the examples:

    scripts/notasi render examples/gallery/jaya-semara.nts                 # writes examples/gallery/jaya-semara.pdf
    scripts/notasi render examples/gallery/jaya-semara.nts --list          # prints the names of its scores
    scripts/notasi render examples/gallery/jaya-semara.nts --score kotekan # writes examples/gallery/jaya-semara_kotekan.pdf
    scripts/notasi render examples/gallery/jaya-semara.nts --all           # writes examples/gallery/jaya-semara_full.pdf, examples/gallery/jaya-semara_kotekan.pdf, examples/gallery/jaya-semara_collapsed.pdf
    scripts/notasi render examples/gallery/jaya-semara.nts -o jaya-semara.png # writes jaya-semara.png

The first score is drawn unless you name one; `--all` draws them all. [The `notasi` command](https://hsinhaoyu.github.io/notasi/drawing.html) in the manual has every option.

## Using notasi in Emacs
<!-- owner: claude -->

A notasi file is plain text, so you can write it in any text editor and draw it with the commands above. If you use the [Emacs](https://www.gnu.org/software/emacs/) editor, notasi also comes with an add-on for it, `notasi-mode`: it colours the notation as you type, marks mistakes on their lines, and shows the drawn score beside the text, redrawn a moment after you stop typing. The manual's chapter [Writing in Emacs](https://hsinhaoyu.github.io/notasi/emacs.html) says how to install it and use it.

## User manual
<!-- owner: claude -->

The [user manual](https://hsinhaoyu.github.io/notasi/) opens with a [gallery](https://hsinhaoyu.github.io/notasi/gallery.html) of drawings that show what notasi can do. It has a [tutorial](https://hsinhaoyu.github.io/notasi/tutorial.html) that builds up a reyong kotekan from one part to a finished score, step by step; [Getting started](https://hsinhaoyu.github.io/notasi/getting-started.html), for installing; a [reference](https://hsinhaoyu.github.io/notasi/reference.html) with every rule and setting; and [Writing in Emacs](https://hsinhaoyu.github.io/notasi/emacs.html). To work on notasi itself, see [CONTRIBUTING.md](CONTRIBUTING.md).

## Contributing examples
<!-- owner: claude -->

To share a piece, add it as a file in `examples/contrib/` and open a pull request.

By adding a file to `examples/contrib/`, you license it under CC BY 4.0 and confirm you have the right to: it's your own transcription or composition, or its source allows it.

Opening the pull request is the agreement: there is no contributor licence agreement to sign, and commits needn't be signed.

Credit yourself in the file, with the piece information keys `:contributor`, and `:transcriber` and `:source` where they apply, so the credit travels with the file. A file without them is asked about before it is merged. The tests don't read `contrib/`, so this is a review rule, not a test.

## Licence
<!-- owner: user -->

The code is under the [MIT licence](LICENSE). The [user manual](doc/manual/LICENSE) and the [examples](examples/LICENSE), with their drawings, are under CC BY 4.0. Examples transcribed from published books name their sources, which keep their rights.
