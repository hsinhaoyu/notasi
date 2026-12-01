;;; Acceptance test of iteration 2 (milestone feat/targets): the two
;;; targets, Gold's Jaya Semara and Tenzer's Baris, read and draw; and of
;;; iteration 3 (milestone feat/examples), Baris's colour score (below).
;;;
;;; Since iteration 8 (2026-12-01), examples/gallery/baris.nts is a
;;; rewrite: its Tenzer-layout scores (full, polos-alone, sangsih-alone,
;;; kendang-composite) were retired on purpose, and the colour score is
;;; called `ensemble'.  The tests of those Tenzer-layout scores (the
;;; score list and GL shown as "G") went with them; the colour score's
;;; tests now check `ensemble'.
;;;
;;; Written from doc/iterations/02-gold-and-tenzer/README.md (the
;;; acceptance test and milestone 3's decisions), the targets in its
;;; targets/ folder (their score names), 01-notation.md (colotomy),
;;; 04-layout.md ("Golden tests") and 05-typst-backend.md (`notasi
;;; render --score`), not from the implementation.
;;;
;;; - examples/gallery/jaya-semara.nts and examples/gallery/baris.nts read, and their
;;;   scores are exactly the targets' scores, in the targets' order.
;;; - tenzer1.nts reads, with the colotomy gilak, a one-pulse pickup, and
;;;   a generated `gong' part (origin `colotomy').  It was an example in
;;;   examples/demos/ until 2026-11-28; this test now writes it into a
;;;   temporary folder, and it has no golden files.
;;; - Each of the two targets has its golden files in tests/golden/, named per
;;;   04: NAME.json for a piece with only the default score, else
;;;   NAME_SCORE.json for each score (ADR 0040, since feat/drawing-output;
;;;   NAME.SCORE.json before).  (tests/golden.scm compares them.)
;;; - run-notasi draws each score of the two targets to an SVG in a
;;;   temporary folder, with `render FILE --score NAME -o OUT', exiting 0.
;;;   Needs Typst on the PATH.
;;; Choices made where the docs are not explicit:
;;; - The drawing tests read the examples where they are (no copies):
;;;   only the output goes to the temporary folder.
;;; - An SVG is a file starting with "<svg" or "<?xml", as in
;;;   tests/command.scm.
;;;
;;;
;;; Extended for the acceptance test of iteration 3 (milestone
;;; feat/examples), written from doc/iterations/03-refining-the-examples/
;;; README.md (milestone 3's decisions), 01-notation.md (score options,
;;; `:display'), 02-piece.md (the score and group records), 04-layout.md
;;; (lanes, `display', "Golden tests") and ADR 0040, not from the
;;; implementation:
;;; - Baris has a score in colour, `ensemble' (`colour' until iteration
;;;   8); it renders and has its golden file baris_ensemble.json.
;;; - Baris's gongs (since iteration 8): its own colotomy, gilak-2-split,
;;;   plays the gong and the kempur as two parts, and the score
;;;   `kendang-gong' has a gong group holding both.
;;; - `ensemble' has Jaya Semara's look: gong-last numbering, every group
;;;   with notes rows, colour fill, no note names, keys used and grid
;;;   background; one system (no system-length, no breaks); two kendang
;;;   groups, "Kendang lanang" and "Kendang wadon", holding the parts on
;;;   the instruments kendang-lanang and kendang-wadon.  Its figure has one
;;;   system, and the gong group's lanes include "G" and "GL".
;;;   Since 2026-11-26 Baris uses gilak-2 (since iteration 8 its own
;;;   gilak-2-split), which strikes G where `gilak' strikes GL, so the
;;;   lanes include "G" and not "GL".
;;; - Jaya Semara and Baris each have a score `collapsed' (2026-11-26).
;;; Choices made where the docs are not explicit:
;;; - The gong group of a score is the group with a part on the instrument
;;;   `gong'; the gong group in the figure is the one at the same index.
;;; - A kendang group's parts are compared with the instrument's parts as
;;;   sets (the order within the group is not checked).
;;;
;;; Run from the repo root: guile --fresh-auto-compile -L . tests/targets.scm

(use-modules (srfi srfi-1)
             (srfi srfi-64)
             (ice-9 binary-ports)
             (ice-9 exceptions)
             (ice-9 ftw)
             (ice-9 match)
             (rnrs bytevectors)
             (notasi command)
             (notasi layout)
             (notasi piece)
             (notasi reader))

;;; ------------------------------------------------------------------
;;; Helpers

;;; ------------------------------------------------------------------
;;; The pieces tenzer1.nts and gilak.nts.  They were examples in
;;; examples/demos/ until 2026-11-28; the tests that use them now write
;;; them, exactly as they were, into a temporary folder.

(define demo-dir
  (mkdtemp (string-append (or (getenv "TMPDIR") "/tmp") "/notasi-demo-XXXXXX")))

(define (write-demo name text)
  "Write TEXT to NAME in demo-dir and return its path."
  (let ((path (string-append demo-dir "/" name)))
    (call-with-output-file path (lambda (port) (display text port)))
    path))

(define tenzer1-file
  (write-demo "tenzer1.nts"
   ";; Eight-pulse gong cycle with ugal melody, after a figure in Michael
;; Tenzer, Balinese Gamelan Music, 3rd edition (Tuttle Publishing,
;; 2011); the gongs come from the gilak colotomy, and the kempli is added by notasi.
;; Each note is one kempli pulse. The piece opens on the gong, a one-pulse
;; pickup, then one cycle that ends on the gong again, as the source
;; figure shows. The ugal line continues (\"etc.\") beyond this.
;;
;; The source writes the melody in syllables (nang ning nong neng).
;; These are the selisir pitches, written here in short form by vowel:
;; nang = a, ning = i, nong = o, neng = e. Drawn lowest to highest, they
;; are four adjacent ugal keys: a1 i2 o2 e2. The figure does not give
;; the register; this places them in the middle of the ugal.

(piece \"Eight-pulse gong cycle\" :colotomy gilak :pickup 1)

(use gong-kebyar)

;; The gongs come from gilak, in the template: gong lanang on pulse 4,
;; kempur on 5 and 7, and the gong (wadon) on 8, ending the cycle.

;; pulse:   8 || 1  2  3  4  5  6  7  8
(part :instrument ugal  a1 || o2 i2 e2 o2 a1 o2 i2 a1 ||)
"))

(define gilak-file
  (write-demo "gilak.nts"
   ";; Gilak: an eight-pulse cycle, gong lanang on pulse 4, kempur on 5 and
;; 7, gong on 8,
;; with a one-pulse pickup on the gong. A plain ugal melody over three
;; cycles; two scores, the whole piece and one cycle of it.

(piece \"Gilak\" :colotomy gilak :pickup 1)

(use gong-kebyar)

(part :instrument ugal  a1 || o2 i2 e2 o2 | a1 o2 i2 a1
             || e2 u2 e2 o2 | i2 o2 e2 a1
             || o2 i2 e2 o2 | a1 o2 i2 a1 ||)

;; The whole piece, a cycle per system, with the pickup on a system of
;; its own: long labels on the first system, short ones after.
(score full :breaks ((1 1) (2 1) (3 1))
  (group \"Ugal\" :short \"U.\" ugal)
  (group \"Gong\" :short \"G.\" gong))

;; The second cycle alone, Tenzer's way: the gong numbered 1, so the
;; cycle runs from its pulse 2 to its pulse 1.
(score second-cycle :from (2 2) :to (2 1) :numbering gong-first :labels short
  (group \"Ugal\" :short \"U.\" ugal)
  (group \"Gong\" :short \"G.\" gong))
"))

(define (remove-demo-dir)
  (for-each (lambda (f) (when (file-exists? f) (delete-file f)))
            (list tenzer1-file gilak-file))
  (rmdir demo-dir))


(define (example-file name)
  "Example NAME's path: examples/gallery/NAME.nts, or the piece this
test writes into demo-dir (tenzer1, an example until 2026-11-28)."
  (let ((gallery (string-append "examples/gallery/" name ".nts")))
    (if (file-exists? gallery)
        gallery
        (string-append demo-dir "/" name ".nts"))))

(define (read-example name)
  "Example NAME as a piece, or #f if reading it raises."
  (guard (e (#t #f))
    (read-piece-file (example-file name))))

(define (score-names pc)
  (map score-name (piece-scores pc)))

(define (part-named pc name)
  (find (lambda (p) (eq? (part-name p) name)) (piece-parts pc)))

(define (golden-path name) (string-append "tests/golden/" name ".json"))

(define tmp-dir
  (mkdtemp (string-append (or (getenv "TMPDIR") "/tmp") "/notasi-targets-XXXXXX")))

(define (tmp-path name) (string-append tmp-dir "/" name))

(define (remove-tree path)
  "Delete PATH: a file, or a folder and everything in it."
  (if (eq? 'directory (stat:type (lstat path)))
      (begin
        (for-each (lambda (name) (remove-tree (string-append path "/" name)))
                  (scandir path (lambda (f) (not (member f '("." ".."))))))
        (rmdir path))
      (delete-file path)))

(define (file-starts-with-bytes? path want)
  (and (file-exists? path)
       (let ((bytes (call-with-input-file path get-bytevector-all #:binary #t)))
         (and (bytevector? bytes)
              (>= (bytevector-length bytes) (bytevector-length want))
              (let ((head (make-bytevector (bytevector-length want))))
                (bytevector-copy! bytes 0 head 0 (bytevector-length want))
                (equal? head want))))))

(define (svg-file? path)
  (or (file-starts-with-bytes? path (string->utf8 "<svg"))
      (file-starts-with-bytes? path (string->utf8 "<?xml"))))

(define (run . args)
  "Call run-notasi with ARGS; return (STATUS STDOUT STDERR), STATUS being
(raised E) if it raises."
  (let ((out (open-output-string))
        (err (open-output-string)))
    (let ((status (guard (e (#t (list 'raised e)))
                    (parameterize ((current-output-port out)
                                   (current-error-port err))
                      (run-notasi args)))))
      (list status (get-output-string out) (get-output-string err)))))

;;; The targets: example name and its scores, as the targets name them.
;;; Jaya Semara's kantilan score, iteration 7's acceptance test 1 (a
;;; kantilan part written with (octave 1 @polos)), was retired in
;;; iteration 8: its `full' and `collapsed' scores print the kantilan's
;;; parts instead (checked below).
(define targets
  '(("jaya-semara" (full kotekan collapsed))
    ("baris" (kendang-parts kendang-compact kendang-gong ensemble
              ensemble-compact collapsed))))

(define (instrument-named pc name)
  (find (lambda (i) (eq? (instrument-name i) name)) (piece-instruments pc)))

(define (group-parts group) (map member-part (group-members group)))

(define (group-on-instrument? group name)
  (any (lambda (p) (eq? name (instrument-name (part-instrument p))))
       (group-parts group)))

(define (gong-group-index score)
  "The index of SCORE's group holding a part on the instrument gong, or #f."
  (list-index (lambda (g) (group-on-instrument? g 'gong)) (score-groups score)))

(define (group-labelled score label)
  (find (lambda (g) (equal? label (group-label g))) (score-groups score)))

(define (part-names-on pc instrument)
  "The names of PC's parts on INSTRUMENT, sorted."
  (sort (map part-name
             (filter (lambda (p) (eq? instrument (instrument-name (part-instrument p))))
                     (piece-parts pc)))
        (lambda (a b) (string<? (symbol->string a) (symbol->string b)))))

(define (group-part-names group)
  (sort (map part-name (group-parts group))
        (lambda (a b) (string<? (symbol->string a) (symbol->string b)))))

(define (ref alist key)
  (match (assq key alist) ((_ . v) v) (#f #f)))

(test-begin "targets")

;;; ------------------------------------------------------------------
;;; The two targets read, with the targets' scores

(for-each
 (match-lambda
   ((name scores)
    (let ((pc (read-example name)))
      (test-group name
        (test-assert (string-append (example-file name) " reads") (piece? pc))
        (test-equal "its scores are the target's" scores
          (and pc (score-names pc)))))))
 targets)

;;; ------------------------------------------------------------------
;;; tenzer1.nts: the gongs come from the colotomy gilak

(test-group "tenzer1"
  (let ((pc (read-example "tenzer1")))
    (test-assert "tenzer1.nts reads" (piece? pc))
    (test-equal "one colotomy, gilak"
      '(gilak)
      (and pc (map (lambda (entry) (colotomy-name (cdr entry)))
                   (piece-colotomies pc))))
    (test-equal "a one-pulse pickup" 1
      (and pc (piece-pickup pc)))
    (test-equal "a gong part, generated from the colotomy" 'colotomy
      (and pc (let ((gong (part-named pc 'gong)))
                (and gong (part-origin gong)))))
    (test-assert "the gong part plays the gong"
      (and pc (let ((gong (part-named pc 'gong)))
                (and gong (eq? 'gong (instrument-name (part-instrument gong)))))))))

;;; ------------------------------------------------------------------
;;; Golden files, named per 04 ("Golden tests")

(test-group "golden files"
  (for-each
   (match-lambda
     ((name scores)
      (for-each
       (lambda (score)
         (let ((path (golden-path (string-append name "_" (symbol->string score)))))
           (test-assert (string-append path " exists") (file-exists? path))))
       scores)))
   targets))

;;; ------------------------------------------------------------------
;;; Every score of the two targets draws: notasi render FILE --score NAME

(test-group "render --score"
  (for-each
   (match-lambda
     ((name scores)
      (for-each
       (lambda (score)
         (let* ((label (string-append name " --score " (symbol->string score)))
                (out (tmp-path (string-append name "_" (symbol->string score) ".svg")))
                (r (run "render" (example-file name)
                        "--score" (symbol->string score) "-o" out)))
           (test-equal (string-append label ": exits with status 0")
             0 (car r))
           (test-equal (string-append label ": prints nothing to stderr")
             "" (caddr r))
           (test-assert (string-append label ": writes an SVG")
             (svg-file? out))))
       scores)))
   targets))

;;; ------------------------------------------------------------------
;;; Jaya Semara's kantilan: the pemade's polos and sangsih an octave
;;; higher, printed by `full' and `collapsed' (since iteration 8)

(test-group "jaya-semara kantilan"
  (let ((pc (read-example "jaya-semara")))
    (test-assert "(jaya-semara reads)" (piece? pc))
    (when pc
      (test-equal "the kantilan's parts"
        '(kantilan-polos kantilan-sangsih)
        (part-names-on pc 'kantilan))
      (for-each
       (lambda (name)
         (let ((score (piece-score pc name)))
           (test-assert (format #f "~a prints both kantilan parts" name)
             (and score
                  (every (lambda (part)
                           (any (lambda (g) (memq part (group-part-names g)))
                                (score-groups score)))
                         '(kantilan-polos kantilan-sangsih))))))
       '(full collapsed)))))

;;; ------------------------------------------------------------------
;;; Baris's gongs: the gong and the kempur as two parts (gilak-2-split)

(test-group "baris gongs"
  (let* ((pc (read-example "baris"))
         (score (and pc (piece-score pc 'kendang-gong)))
         (i (and score (gong-group-index score)))
         (group (and i (list-ref (score-groups score) i))))
    (test-assert "(baris reads)" (piece? pc))
    (test-assert "kendang-gong has a gong group" group)
    (test-equal "kendang-gong's gong group holds the parts gong and kempur"
      '(gong kempur)
      (and group (group-part-names group)))))

;;; ------------------------------------------------------------------
;;; Baris's colour score, `ensemble': Jaya Semara's look, one system, two
;;; kendang groups

(test-group "baris ensemble"
  (let* ((pc (read-example "baris"))
         (score (and pc (piece-score pc 'ensemble))))
    (test-assert "baris has the score ensemble" score)
    (when score
      (test-equal "numbering gong-last" 'gong-last (score-numbering score))
      (test-equal "no system-length" #f (score-system-length score))
      (test-equal "no breaks" '() (score-breaks score))
      (for-each
       (lambda (g)
         (let ((label (format #f "group ~s: " (group-label g))))
           (test-equal (string-append label "rows notes") 'notes (group-rows g))
           (test-equal (string-append label "fill colour") 'colour (group-fill g))
           (test-equal (string-append label "no note label") 'none (group-note-label g))
           (test-equal (string-append label "keys used") 'used (group-keys g))
           (test-equal (string-append label "background grid") 'grid (group-background g))))
       (score-groups score))
      (for-each
       (match-lambda
         ((label instrument)
          (let ((g (group-labelled score label)))
            (test-assert (string-append "a group labelled " label) g)
            (test-assert (format #f "(baris has parts on ~a)" instrument)
              (pair? (part-names-on pc instrument)))
            (test-equal (format #f "~a holds the parts on ~a" label instrument)
              (part-names-on pc instrument)
              (and g (group-part-names g))))))
       '(("Kendang lanang" kendang-lanang)
         ("Kendang wadon" kendang-wadon)))
      (let* ((fig (guard (e (#t #f)) (layout-score pc score)))
             (systems (and fig (ref fig 'systems)))
             (i (gong-group-index score)))
        (test-assert "layout-score lays it out" fig)
        (test-equal "its figure has one system" 1
          (and (vector? systems) (vector-length systems)))
        (test-assert "(it has a gong group)" i)
        (when (and (vector? systems) (> (vector-length systems) 0) i)
          (let* ((groups (ref (vector-ref systems 0) 'groups))
                 (lanes (and (vector? groups) (< i (vector-length groups))
                             (vector->list (ref (vector-ref groups i) 'rows)))))
            (test-assert "the gong group's lanes include \"G\""
              (and lanes (member "G" lanes)))
            (test-assert "the gong group's lanes don't include \"GL\" (gilak-2-split)"
              (and lanes (not (member "GL" lanes))))))))))

(remove-tree tmp-dir)

(define runner (test-runner-current))
(test-end "targets")

(remove-demo-dir)

(exit (zero? (+ (test-runner-fail-count runner)
                (test-runner-xpass-count runner))))
