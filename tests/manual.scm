;;; Keeps the user manual's examples honest.  See doc/manual/STYLE.md.
;;; - Every example in examples/manual/ reads without errors.
;;; - Every {{#include ...}} in a manual page points to a file that exists.
;;; - Every example is included by at least one page.
;;; - Every mistake in examples/manual/mistakes/ (NAME.nts) fails to read,
;;;   with exactly the message in NAME.txt, and a page includes both.
;;; - Every figure a page shows (figures/NAME.png, drawn by `make images', copied by `make manual')
;;;   has an example, examples/NAME.nts, to draw it from.  A figure of
;;;   another score, figures/NAME_SCORE.png (drawn with --score SCORE),
;;;   needs examples/NAME.nts and a score SCORE in it (slice
;;;   feat/scores-range; 05, "The `notasi' command"; named NAME_SCORE
;;;   since feat/drawing-output, ADR 0040).  A page showing a figure
;;;   by the old name, figures/NAME.SCORE.png, fails: make manual no
;;;   longer draws it.
;;; - A figure that isn't a score has its own Typst file instead,
;;;   examples/NAME.typ, compiled by `make images' with Typst alone.
;;;   The one there now, gong-kebyar-keys.typ, charts the keys of the
;;;   gong-kebyar template's pitched instruments: its rows must list
;;;   every pitched instrument of the template once, with exactly its
;;;   keys, and its palette must be pastel1's colours for selisir's
;;;   pitches, so the chart can't drift from the template or the scores.
;;; - Files in a templates/ folder under examples/ or mistakes/ are
;;;   templates, not pieces: they are read through the pieces that use
;;;   them, and each must be included by a page.
;;; - The gallery (ADR 0076): every gallery/NAME.png a page shows is a
;;;   drawing in examples/gallery/images/ (copied by `make manual'),
;;;   and every link to blob/dev/examples/gallery/NAME names a file
;;;   there (ADR 0077), so a renamed file fails here rather than
;;;   leaving a broken link.  Not every gallery drawing need be shown.
;;; - No page links to a developer document: doc/design/, the ADRs
;;;   (doc/decisions/) or CONTRIBUTING.md (ADR 0076).

(use-modules (srfi srfi-1)
             (srfi srfi-64)
             (ice-9 exceptions)
             (ice-9 ftw)
             (ice-9 regex)
             (ice-9 textual-ports)
             (notasi piece)
             (notasi reader)
             (notasi style))

(define src "doc/manual/src")

;;; Mistakes are read from inside their folder, so find the repo's
;;; templates/ by an absolute path rather than through ".".
(add-to-load-path (getcwd))
(define examples-dir "examples/manual")
(define mistakes-dir "examples/manual/mistakes")

(define (slurp file)
  (call-with-input-file file get-string-all))

(define (files-under dir suffix)
  "Return every file below DIR whose name ends in SUFFIX, as paths."
  (let walk ((dir dir))
    (append-map
     (lambda (name)
       (let ((path (string-append dir "/" name)))
         (cond ((eq? 'directory (stat:type (stat path))) (walk path))
               ((string-suffix? suffix name) (list path))
               (else '()))))
     (or (scandir dir (lambda (f) (not (member f '("." ".."))))) '()))))

(define (canonical path)
  "Resolve . and .. in PATH without touching the file system."
  (string-join
   (reverse
    (fold (lambda (part acc)
            (cond ((member part '("" ".")) acc)
                  ((string=? part "..") (if (null? acc) acc (cdr acc)))
                  (else (cons part acc))))
          '()
          (string-split path #\/)))
   "/"))

(define (includes page)
  "Return the files PAGE includes, as paths relative to the repo root."
  (map (lambda (m)
         (canonical (string-append (dirname page) "/" (match:substring m 1))))
       (list-matches "\\{\\{#include ([^}:[:space:]]+)" (slurp page))))

(define (message-of-reading dir name)
  "Read the file NAME in DIR, from inside DIR so that the message names
the file as a reader would see it.  Return the error message, or #f if
the file reads without a notasi error."
  (let ((here (getcwd)))
    (dynamic-wind
      (lambda () (chdir dir))
      (lambda ()
        (guard (e ((notasi-syntax-error? e) (exception-message e)))
          (read-piece-file name)
          #f))
      (lambda () (chdir here)))))

(define (expected-message nts)
  (string-trim-right (slurp (string-append (string-drop-right nts 4) ".txt"))))

(define (template-file? f)
  (string-contains f "/templates/"))

(define (mistake-file? f)
  (string-prefix? (string-append mistakes-dir "/") f))

(define examples
  (remove (lambda (f) (or (template-file? f) (mistake-file? f)))
          (files-under examples-dir ".nts")))
(define mistakes (remove template-file? (files-under mistakes-dir ".nts")))
(define templates
  ;; files-under examples-dir already walks into mistakes/.
  (filter template-file? (files-under examples-dir ".nts")))
(define pages (files-under src ".md"))
(define figure-pattern "figures/([a-z0-9-]+)(_([a-z0-9-]+))?\\.png")
(define old-figure-pattern "figures/[a-z0-9-]+\\.[a-z0-9-]+\\.png")

(define (old-figures page)
  "The figures/NAME.SCORE.png images PAGE shows, by the name used
before ADR 0040."
  (map match:substring (list-matches old-figure-pattern (slurp page))))

(define (typst-figure m)
  "The examples/NAME.typ file a figures/NAME.png match M is compiled
from, or #f if it has none and is drawn from examples/NAME.nts."
  (and (not (match:substring m 3))
       (let ((typ (string-append examples-dir "/" (match:substring m 1)
                                 ".typ")))
         (and (file-exists? typ) typ))))

(define (figures page)
  "The files PAGE's figures/NAME.png and figures/NAME_SCORE.png images
are drawn from: examples/NAME.typ if it exists, else examples/NAME.nts."
  (map (lambda (m)
         (or (typst-figure m)
             (string-append examples-dir "/" (match:substring m 1) ".nts")))
       (list-matches figure-pattern (slurp page))))

(define (score-figures page)
  "(EXAMPLE . SCORE) for each figures/NAME_SCORE.png image PAGE shows,
SCORE a symbol."
  (filter-map (lambda (m)
                (and (match:substring m 3)
                     (cons (string-append examples-dir "/"
                                          (match:substring m 1) ".nts")
                           (string->symbol (match:substring m 3)))))
              (list-matches figure-pattern (slurp page))))

(define (has-score? example score)
  "Does EXAMPLE read, with a score SCORE in one of its pieces (ADR 0071)?"
  (guard (e (#t #f))
    (any (lambda (piece) (and (piece-score piece score) #t))
         (read-pieces-file example))))

;; A page uses a file by {{#include}}, or an example as a drawn figure.
(define included (append (append-map includes pages) (append-map figures pages)))

(test-begin "manual")

(for-each
 (lambda (f)
   (test-assert (string-append "example reads: " f)
     (every piece? (read-pieces-file f))))
 examples)

(for-each
 (lambda (f)
   (test-equal (string-append "mistake gives its message: " f)
     (expected-message f)
     (message-of-reading (dirname f) (basename f)))
   (for-each
    (lambda (shown)
      (test-assert (string-append "mistake is used by a page: " shown)
        (member shown included)))
    (list f (string-append (string-drop-right f 4) ".txt"))))
 mistakes)

(for-each
 (lambda (page)
   (for-each
    (lambda (f)
      (test-assert (string-append page " includes a file that exists: " f)
        (file-exists? f)))
    (includes page)))
 pages)

(for-each
 (lambda (f)
   (test-assert (string-append "example is used by a page: " f)
     (member f included)))
 (append examples templates (files-under examples-dir ".typ")))

(for-each
 (lambda (page)
   (for-each
    (lambda (f)
      (test-assert (string-append page " shows a figure drawn from " f)
        (file-exists? f)))
    (figures page)))
 pages)

(for-each
 (lambda (page)
   (for-each
    (lambda (f)
      (test-assert (string-append page " shows score " (symbol->string (cdr f))
                                  " of " (car f) ", which has it")
        (has-score? (car f) (cdr f))))
    (score-figures page)))
 pages)

(for-each
 (lambda (page)
   (for-each
    (lambda (f)
      (test-assert (string-append page " shows " f
                                  ", named NAME_SCORE.png since ADR 0040")
        #f))
    (old-figures page)))
 pages)

(define gallery-image-pattern "\\(gallery/([A-Za-z0-9_.-]+\\.png)\\)")
(define gallery-link-pattern
  "github\\.com/hsinhaoyu/notasi/blob/([^/]+)/examples/gallery/([A-Za-z0-9_.-]+)")
(define developer-link-pattern "doc/design/|doc/decisions/|CONTRIBUTING\\.md")

(for-each
 (lambda (page)
   (for-each
    (lambda (m)
      (let ((image (match:substring m 1)))
        (test-assert (string-append page " shows a gallery drawing that exists: "
                                    image)
          (file-exists? (string-append "examples/gallery/images/" image)))))
    (list-matches gallery-image-pattern (slurp page)))
   (for-each
    (lambda (m)
      (let ((branch (match:substring m 1))
            (file (match:substring m 2)))
        (test-equal (string-append page " links the gallery on dev (ADR 0077): "
                                   file)
          "dev" branch)
        (test-assert (string-append page " links a gallery file that exists: "
                                    file)
          (file-exists? (string-append "examples/gallery/" file)))))
    (list-matches gallery-link-pattern (slurp page)))
   (test-assert (string-append page " links no developer document (ADR 0076)")
     (not (string-match developer-link-pattern (slurp page)))))
 pages)

(define runner (test-runner-current))
;;; The chart of the gong-kebyar template's keys
;;; (examples/manual/gong-kebyar-keys.typ) against the template.

(define keys-chart (string-append examples-dir "/gong-kebyar-keys.typ"))

(define (chart-rows)
  "((NAMES . KEYS) ...) for each row of the chart: NAMES the instrument
names the row shows, KEYS its keys as written (\"o1\"), lowest first."
  (map (lambda (m)
         (cons (string-split-on (match:substring m 1) ", ")
               (string-tokenize (match:substring m 2))))
       (list-matches "\\(\"([a-z, ]+)\", \"([a-z0-9 ]+)\"\\)"
                     (slurp keys-chart))))

(define (string-split-on str sep)
  "STR split at each SEP."
  (let loop ((str str) (acc '()))
    (let ((i (string-contains str sep)))
      (if i
          (loop (substring str (+ i (string-length sep)))
                (cons (substring str 0 i) acc))
          (reverse (cons str acc))))))

(define (chart-palette)
  "The colours of the chart's palette, as written."
  (let ((m (string-match "#let palette = \\(([^)]*)\\)" (slurp keys-chart))))
    (map (lambda (c) (match:substring c 1))
         (list-matches "\"(#[0-9a-f]+)\"" (match:substring m 1)))))

(define template-piece
  (car (read-pieces-file (string-append examples-dir "/use-gong-kebyar.nts"))))

(define selisir
  (find (lambda (s) (eq? 'selisir (scale-name s)))
        (piece-scales template-piece)))

(define (written-keys instrument)
  "INSTRUMENT's keys as the chart writes them: pitch display and octave."
  (let ((pitches (scale-pitches (instrument-scale instrument))))
    (map (lambda (n)
           (string-append (pitch-display (list-ref pitches (note-pitch n)))
                          (number->string (note-octave n))))
         (vector->list (instrument-notes instrument)))))

(define pitched-instruments
  (filter (lambda (i) (scale-pitched? (instrument-scale i)))
          (piece-instruments template-piece)))

(test-equal "the keys chart has a row for each pitched instrument, once"
  (sort (map (lambda (i) (symbol->string (instrument-name i)))
             pitched-instruments)
        string<?)
  (sort (append-map car (chart-rows)) string<?))

(for-each
 (lambda (row)
   (for-each
    (lambda (name)
      (test-equal (string-append "the keys chart gives " name "'s keys")
        (written-keys (find (lambda (i)
                              (string=? name (symbol->string (instrument-name i))))
                            pitched-instruments))
        (cdr row)))
    (car row)))
 (chart-rows))

(test-equal "the keys chart colours selisir's pitches as pastel1 does"
  (list-head (palette-colors 'pastel1) (length (scale-pitches selisir)))
  (chart-palette))

(test-end "manual")

(exit (zero? (+ (test-runner-fail-count runner)
                (test-runner-xpass-count runner))))
