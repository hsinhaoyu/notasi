# Introduction
<!-- owner: user -->

notasi is a symbolic notation for Balinese gamelan music, and a program that draws it as colourful scores in which the music's structure is easy to see. It is open source on [GitHub](https://github.com/hsinhaoyu/notasi).

Balinese gamelan music is full of _kotekan_: interlocking figures in which two parts fit together into one fast, continuous line. The passage below is played on the _reyong_, a row of small kettle gongs. In Western staff notation, the interlocking is lost among stems, beams and rests:

![The passage on a staff](gallery/gambangan-readme-piano.png)

notasi draws the same passage on a grid, with one row for each kettle of
the reyong, so you can see at a glance how the two parts fit together:

![The passage drawn by notasi](gallery/gambangan-readme_kotekan.png)

The score is drawn from a short text file, written in a notation that
borrows from the [Scheme](https://en.wikipedia.org/wiki/Scheme_(programming_language))
programming language and from [LilyPond](https://lilypond.org/):

```scheme
{{#include ../../../examples/gallery/gambangan-readme.nts}}
```

The same notation also works for a whole ensemble:

![Jaya Semara, for the whole ensemble](gallery/jaya-semara_collapsed.png)

The notation is concise, so repetitions and variations are quick to
write, and the drawing is flexible, so one piece can be shown in
different ways for different purposes.

