;;; Tests for (notasi command) and scripts/notasi: the `notasi render'
;;; command.
;;;
;;; Written from doc/design/05-typst-backend.md ("The `notasi' command",
;;; and "The entry file and running Typst" for render-piece) and ADR
;;; 0018, not from the implementation.
;;;
;;; Choices where the spec leaves room (also noted at the tests):
;;; - run-notasi is looked up at run time (resolve-interface), so while
;;;   (notasi command) doesn't exist every test fails instead of the
;;;   file stopping.  Its stdout and stderr are captured with string
;;;   ports; the result of a call is (STATUS STDOUT STDERR).
;;; - "Prints the path it wrote, on one line": stdout is exactly OUT as
;;;   given (or the default) followed by one newline.
;;; - A notation mistake: stderr is exactly the reader's message (the
;;;   exception-message read-piece-file raises for the same path)
;;;   followed by one newline, like the manual's mistakes/*.txt files.
;;; - Every message is one or more whole lines: "notasi: " starts
;;;   stderr for other problems and usage errors.
;;; - A missing PIECE.nts is "a file that can't be read" (status 1,
;;;   "notasi: "), not a notation mistake; its message names the file.
;;; - Usage errors also name what is wrong where there is a name to
;;;   give (the unknown subcommand, the unknown option).
;;; - The default OUT is only tested on files in a temporary folder, so
;;;   the tests never write into examples/.
;;; - "typst not on the PATH": PATH is the current PATH minus every
;;;   folder holding a `typst', as in tests/typst.scm.
;;; - --score (slice feat/scores-range; 05, "The `notasi' command"):
;;;   tested on a copy of examples/demos/gilak.nts.  That the right score is
;;;   drawn is checked by drawing SVGs: --score full and no --score give
;;;   the same bytes, --score second-cycle different ones.  --score may
;;;   come before or after PIECE.nts and -o.  `--score' as the last
;;;   argument is the "without a value" usage error; its message is
;;;   not checked to name --score.  An unknown score's message names it.
;;; - Default OUT with --score (slice feat/drawing-output; 05, "The
;;;   `notasi' command"; ADR 0040): PIECE_NAME.pdf in the piece's
;;;   folder; without --score, PIECE.pdf.  Tested on a copy of gilak in
;;;   its own folder, so the files there are only this test's: the old
;;;   name PIECE.NAME.pdf must not be written, and an unknown score
;;;   writes no PIECE_NAME.pdf.
;;; - scripts/notasi is run by its absolute path from inside the
;;;   temporary folder, with a relative PIECE.nts and OUT, so it must
;;;   find the project (and the gong-kebyar template) from its own
;;;   location, not from `.'.

(use-modules (srfi srfi-1)
             (srfi srfi-64)
             (ice-9 binary-ports)
             (ice-9 exceptions)
             (ice-9 ftw)
             (ice-9 popen)
             (ice-9 textual-ports)
             (rnrs bytevectors)
             (notasi reader))

;;; ------------------------------------------------------------------
;;; Helpers

(define repo-dir (getcwd))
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


(define example-path tenzer1-file)
(define script-path (string-append repo-dir "/scripts/notasi"))
(define usage-text "notasi render PIECE.nts")

(define tmp-dir
  (mkdtemp (string-append (or (getenv "TMPDIR") "/tmp") "/notasi-cmd-XXXXXX")))

(define (tmp-path name)
  (string-append tmp-dir "/" name))

(define (read-bytes path)
  (call-with-input-file path get-bytevector-all #:binary #t))

(define (write-text path text)
  (call-with-output-file path (lambda (port) (put-string port text))
    #:encoding "UTF-8"))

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
       (let ((bytes (read-bytes path)))
         (and (bytevector? bytes)
              (>= (bytevector-length bytes) (bytevector-length want))
              (let ((head (make-bytevector (bytevector-length want))))
                (bytevector-copy! bytes 0 head 0 (bytevector-length want))
                (equal? head want))))))

(define (pdf-file? path)
  (file-starts-with-bytes? path (string->utf8 "%PDF")))

(define (png-file? path)
  (file-starts-with-bytes? path #vu8(#x89 #x50 #x4e #x47 #x0d #x0a #x1a #x0a)))

(define (svg-file? path)
  (or (file-starts-with-bytes? path (string->utf8 "<svg"))
      (file-starts-with-bytes? path (string->utf8 "<?xml"))))

;;; run-notasi, or #f while (notasi command) doesn't exist.
(define run-notasi
  (let ((iface (false-if-exception (resolve-interface '(notasi command)))))
    (and iface
         (module-variable iface 'run-notasi)
         (module-ref iface 'run-notasi))))

(define (run . args)
  "Call run-notasi with ARGS and return (STATUS STDOUT STDERR).  STATUS
is 'missing if run-notasi doesn't exist, or (raised E) if it raises."
  (if (not run-notasi)
      (list 'missing "" "")
      (let ((out (open-output-string))
            (err (open-output-string)))
        (let ((status (guard (e (#t (list 'raised e)))
                        (parameterize ((current-output-port out)
                                       (current-error-port err))
                          (run-notasi args)))))
          (list status (get-output-string out) (get-output-string err))))))

(define (status-of r) (car r))
(define (stdout-of r) (cadr r))
(define (stderr-of r) (caddr r))

(define (call-with-env name value thunk)
  "Call THUNK with the environment variable NAME set to VALUE, then
restore it, even if THUNK raises."
  (let ((old (getenv name)))
    (dynamic-wind
      (lambda () (setenv name value))
      thunk
      (lambda () (if old (setenv name old) (unsetenv name))))))

(define (path-without-typst)
  "The current PATH without the folders that hold a `typst'."
  (string-join
   (filter (lambda (dir)
             (not (file-exists? (string-append
                                 (if (string-null? dir) "." dir)
                                 "/typst"))))
           (string-split (or (getenv "PATH") "") #\:))
   ":"))

(define (typst-on-path? path)
  (any (lambda (dir)
         (let ((file (string-append (if (string-null? dir) "." dir) "/typst")))
           (and (file-exists? file) (access? file X_OK))))
       (string-split path #\:)))

(define (starts-with-notasi? text)
  (string-prefix? "notasi: " text))

(define (usage-error-checks name r . also)
  "The checks every usage error shares: status 2, nothing on stdout,
stderr starting with \"notasi: \" and containing the usage line, and
each string in ALSO."
  (test-equal (string-append name ": exits with status 2")
    2 (status-of r))
  (test-equal (string-append name ": prints nothing to stdout")
    "" (stdout-of r))
  (test-assert (string-append name ": stderr starts with \"notasi: \"")
    (starts-with-notasi? (stderr-of r)))
  (test-assert (string-append name ": stderr has the usage line")
    (string-contains (stderr-of r) usage-text))
  (for-each
   (lambda (text)
     (test-assert (string-append name ": stderr names " text)
       (string-contains (stderr-of r) text)))
   also))

;;; The piece, copied next to its outputs (it uses gong-kebyar, which is
;;; found along %load-path, so the copy reads the same).
(define piece (tmp-path "tenzer1.nts"))
(copy-file example-path piece)

(test-begin "command")

(test-assert "(notasi command) exports run-notasi"
  (procedure? run-notasi))

;;; ------------------------------------------------------------------
;;; render: success

(test-group "render, default OUT"
  (let ((out (tmp-path "tenzer1.pdf"))
        (r (run "render" piece)))
    (test-equal "exits with status 0" 0 (status-of r))
    (test-equal "prints the default OUT (PIECE's folder and name, .pdf) and a newline"
      (string-append out "\n") (stdout-of r))
    (test-equal "prints nothing to stderr" "" (stderr-of r))
    (test-assert "writes a PDF there" (pdf-file? out))))

;;; (NAME ARGS OUT CHECK): the option's spelling and place, and the
;;; format from OUT's extension.
(for-each
 (lambda (spec)
   (let* ((name (car spec))
          (out (caddr spec))
          (ok? (cadddr spec))
          (r (apply run (cadr spec))))
     (test-group name
       (test-equal "exits with status 0" 0 (status-of r))
       (test-equal "prints OUT as given and a newline"
         (string-append out "\n") (stdout-of r))
       (test-equal "prints nothing to stderr" "" (stderr-of r))
       (test-assert "writes the file in OUT's format" (ok? out)))))
 (let ((a (tmp-path "a.png"))
       (b (tmp-path "b.svg"))
       (c (tmp-path "c.pdf"))
       (d (tmp-path "d.png")))
   `(("-o before PIECE, .png" ("render" "-o" ,a ,piece) ,a ,png-file?)
     ("--output after PIECE, .svg" ("render" ,piece "--output" ,b) ,b ,svg-file?)
     ("-o after PIECE, .pdf" ("render" ,piece "-o" ,c) ,c ,pdf-file?)
     ("--output before PIECE, .png" ("render" "--output" ,d ,piece) ,d ,png-file?))))

;;; ------------------------------------------------------------------
;;; --score NAME (slice feat/scores-range): gilak has scores full and
;;; second-cycle.

(define gilak (tmp-path "gilak.nts"))
(copy-file gilak-file gilak)

(define (same-bytes? a b)
  (and (file-exists? a) (file-exists? b)
       (equal? (read-bytes a) (read-bytes b))))

(test-group "render --score, default OUT"
  (for-each
   (lambda (args)
     (let* ((score (car args))
            (out (tmp-path (string-append "gilak_" score ".pdf")))   ; ADR 0040
            (r (apply run (cdr args))))
       (test-equal (string-append score ": exits with status 0") 0 (status-of r))
       (test-equal (string-append score ": prints PIECE_NAME.pdf and a newline")
         (string-append out "\n") (stdout-of r))
       (test-equal (string-append score ": prints nothing to stderr") "" (stderr-of r))
       (test-assert (string-append score ": writes a PDF there") (pdf-file? out))))
   `(("second-cycle" "render" ,gilak "--score" "second-cycle")
     ("full" "render" "--score" "full" ,gilak)))
  (let ((r (run "render" gilak)))
    (test-equal "without --score: PIECE.pdf" (string-append (tmp-path "gilak.pdf") "\n")
      (stdout-of r))))

(test-group "render --score with -o"
  (let ((full (tmp-path "full.svg"))
        (second (tmp-path "second.svg"))
        (first (tmp-path "first.svg")))
    (let ((r (run "render" gilak "--score" "second-cycle" "-o" second)))
      (test-equal "exits with status 0" 0 (status-of r))
      (test-equal "prints OUT as given" (string-append second "\n") (stdout-of r))
      (test-assert "writes an SVG" (svg-file? second)))
    (run "render" "-o" full "--score" "full" gilak)
    (run "render" gilak "-o" first)
    (test-assert "--score full: an SVG" (svg-file? full))
    (test-assert "the two scores draw different pictures"
      (and (svg-file? full) (svg-file? second)
           (not (same-bytes? full second))))
    (test-assert "without --score, the first score (full) is drawn"
      (same-bytes? full first))))

;;; ------------------------------------------------------------------
;;; Default OUT with --score: PIECE_NAME.pdf (slice feat/drawing-output,
;;; ADR 0040)

(define named-dir (tmp-path "named"))
(mkdir named-dir)
(define (named-path name) (string-append named-dir "/" name))
(define named-gilak (named-path "gilak.nts"))
(copy-file gilak-file named-gilak)

(test-group "render --score, default OUT PIECE_NAME.pdf"
  (for-each
   (lambda (args)
     (let* ((score (car args))
            (out (named-path (string-append "gilak_" score ".pdf")))
            (r (apply run (cdr args))))
       (test-equal (string-append score ": exits with status 0") 0 (status-of r))
       (test-equal (string-append score ": prints PIECE_NAME.pdf, in the piece's folder, and a newline")
         (string-append out "\n") (stdout-of r))
       (test-equal (string-append score ": prints nothing to stderr") "" (stderr-of r))
       (test-assert (string-append score ": writes a PDF there") (pdf-file? out))
       (test-assert (string-append score ": doesn't write PIECE.NAME.pdf")
         (not (file-exists? (named-path (string-append "gilak." score ".pdf")))))))
   `(("second-cycle" "render" ,named-gilak "--score" "second-cycle")
     ("full" "render" "--score" "full" ,named-gilak)))
  (let* ((out (named-path "gilak.pdf"))
         (r (run "render" named-gilak)))
    (test-equal "without --score: exits with status 0" 0 (status-of r))
    (test-equal "without --score: prints PIECE.pdf" (string-append out "\n")
      (stdout-of r))
    (test-assert "without --score: writes a PDF there" (pdf-file? out)))
  (let ((r (run "render" named-gilak "--score" "nope")))
    (test-equal "unknown score: exits with status 1" 1 (status-of r))
    (test-assert "unknown score: writes no PIECE_NAME.pdf"
      (not (file-exists? (named-path "gilak_nope.pdf"))))))

;;; ------------------------------------------------------------------
;;; A notation mistake: the reader's message exactly, status 1

(test-group "notation mistake"
  (let* ((nts (tmp-path "mistake.nts"))
         (out (tmp-path "mistake.pdf")))
    (write-text nts "(piece \"Gilak\")\n(pice \"Kotekan\")\n")
    (let ((message (guard (e ((notasi-syntax-error? e) (exception-message e)))
                     (read-piece-file nts)
                     #f))
          (r (run "render" nts)))
      (test-assert "(the reader rejects the test file)" (string? message))
      (test-equal "exits with status 1" 1 (status-of r))
      (test-equal "stderr is the reader's message and a newline"
        (and message (string-append message "\n"))
        (stderr-of r))
      (test-equal "prints nothing to stdout" "" (stdout-of r))
      (test-assert "writes no output file" (not (file-exists? out))))))

;;; ------------------------------------------------------------------
;;; Other problems: "notasi: " and the message, status 1

(define (other-problem-checks name r out . also)
  (test-equal (string-append name ": exits with status 1") 1 (status-of r))
  (test-assert (string-append name ": stderr starts with \"notasi: \"")
    (starts-with-notasi? (stderr-of r)))
  (test-equal (string-append name ": prints nothing to stdout") "" (stdout-of r))
  (test-assert (string-append name ": writes no output file")
    (not (file-exists? out)))
  (for-each
   (lambda (text)
     (test-assert (string-append name ": stderr mentions " text)
       (string-contains (stderr-of r) text)))
   also))

(test-group "other problems"
  ;; A missing PIECE.nts can't be read: not a notation mistake.
  (let ((nts (tmp-path "missing.nts"))
        (out (tmp-path "missing.pdf")))
    (other-problem-checks "missing PIECE.nts" (run "render" nts) out
                          "missing.nts"))

  (let ((out (tmp-path "x.jpg")))
    (other-problem-checks "unsupported extension (.jpg)"
                          (run "render" piece "-o" out) out))

  ;; A score the piece doesn't have: "notasi: " and the message.
  (let ((out (tmp-path "gilak_nope.pdf")))
    (other-problem-checks "unknown score" (run "render" gilak "--score" "nope")
                          out "nope"))

  (let* ((path (path-without-typst))
         (out (tmp-path "no-typst.pdf")))
    (test-assert "typst not on the PATH: (the test's PATH really has no typst)"
      (not (typst-on-path? path)))
    (other-problem-checks "typst not on the PATH"
                          (call-with-env "PATH" path
                            (lambda () (run "render" piece "-o" out)))
                          out
                          "0.15.1")))

;;; ------------------------------------------------------------------
;;; Using the command wrongly: status 2

(test-group "usage errors"
  (usage-error-checks "no arguments" (run))
  (usage-error-checks "unknown subcommand" (run "draw" piece) "draw")
  (usage-error-checks "unknown option" (run "render" piece "--colour") "--colour")
  (usage-error-checks "render with no PIECE.nts" (run "render"))
  (usage-error-checks "render with two PIECE.nts"
                      (run "render" piece (tmp-path "other.nts")))
  (usage-error-checks "-o without a value" (run "render" piece "-o"))
  (usage-error-checks "--score without a value" (run "render" piece "--score")))

;;; ------------------------------------------------------------------
;;; --help

(for-each
 (lambda (args)
   (let ((name (string-join args " "))
         (r (apply run args)))
     (test-group name
       (test-equal "exits with status 0" 0 (status-of r))
       (test-assert "stdout has the usage line"
         (string-contains (stdout-of r) usage-text))
       (test-equal "prints nothing to stderr" "" (stderr-of r)))))
 '(("--help") ("render" "--help")))

;;; ------------------------------------------------------------------
;;; --version (05, "The command line as a contract"; ADR 0048; slice
;;; feat/emacs-preview-draw).  Choices: stdout is exactly
;;; "notasi VERSION\n", VERSION being N.N.N or N.N.N-dev; --version is
;;; tested alone.  `notasi --help' names --version, and gives the
;;; default OUT with --score as PIECE_NAME.pdf (ADR 0040), not the old
;;; PIECE.NAME.pdf.

(define (version-line? text)
  "Is TEXT \"notasi VERSION\" and one newline, VERSION N.N.N[-dev]?"
  (and (string-prefix? "notasi " text)
       (string-suffix? "\n" text)
       (let* ((version (substring text 7 (- (string-length text) 1)))
              (parts (string-split version #\-))
              (numbers (string-split (car parts) #\.)))
         (and (or (null? (cdr parts))
                  (equal? (cdr parts) '("dev")))
              (= 3 (length numbers))
              (every (lambda (n)
                       (and (not (string-null? n))
                            (string-every char-numeric? n)))
                     numbers)))))

(test-group "--version"
  (let ((r (run "--version")))
    (test-equal "exits with status 0" 0 (status-of r))
    (test-assert "prints notasi VERSION and a newline"
      (version-line? (stdout-of r)))
    (test-equal "prints nothing to stderr" "" (stderr-of r))))

(test-group "--help and --version"
  (let ((r (run "--help")))
    (test-assert "--help mentions --version"
      (string-contains (stdout-of r) "--version"))
    (test-assert "--help gives the default OUT with --score as PIECE_NAME.pdf"
      (string-contains (stdout-of r) "PIECE_NAME.pdf"))
    (test-assert "--help doesn't give the old PIECE.NAME.pdf"
      (not (string-contains (stdout-of r) "PIECE.NAME.pdf")))))

;;; ------------------------------------------------------------------
;;; scripts/notasi

(test-group "scripts/notasi"
  (test-assert "is executable"
    (and (file-exists? script-path) (access? script-path X_OK)))
  ;; Run from the temporary folder, so `.' is not the project.
  (let* ((port (open-input-pipe
                (string-append "cd '" tmp-dir "' && '" script-path
                               "' render tenzer1.nts -o script.pdf 2>/dev/null")))
         (output (get-string-all port))
         (status (status:exit-val (close-pipe port))))
    (test-equal "run from another folder: exits with status 0" 0 status)
    (test-equal "run from another folder: prints OUT and a newline"
      "script.pdf\n" output)
    (test-assert "run from another folder: writes the PDF"
      (pdf-file? (tmp-path "script.pdf")))))

;;; ==================================================================
;;; Milestone feat/render-all (iteration 5; 05, "The `notasi' command",
;;; Planned (ADR 0061)): --all, --format, --ppi, --one-file, --list.
;;; --save-piece is a later milestone and isn't tested here.
;;;
;;; Choices where the spec leaves room:
;;; - The fixture three.nts is tenzer1 with three scores, written in the
;;;   order zeta, alpha, mid (not alphabetical, so "in score order" and
;;;   "in the order written" can't pass by sorting).  A copy of tenzer1
;;;   is the file with no score form.  Each group works in its own
;;;   folder, so "nothing written" is checked as the folder's names
;;;   being unchanged.
;;; - Paths are given absolute, so a printed path is the folder (or -o
;;;   DIR) as given, one "/" and the file's name.
;;; - --all: stdout is exactly one line per file, in score order.
;;; - --ppi: checked by a PNG's width: at 72 about half (within 2
;;;   pixels) of the width at 144, and no --ppi gives the width at 144.
;;; - --one-file: pages are counted as the PDF's /Type/Page objects;
;;;   no NAME_SCORE.pdf is written beside it.  Page order isn't checked.
;;; - A score Typst fails on: with --all -o DIR, a folder already
;;;   standing where one score's file goes (DIR/three_alpha.pdf/), so
;;;   Typst can't write that file.  The others are still drawn, the
;;;   status is 1, stderr starts "notasi: ", and no line of stdout names
;;;   the file that failed.
;;; - --list needs no Typst: tested with typst taken off the PATH.
;;; - A notation mistake with --list is reported as when drawing: the
;;;   reader's message and a newline on stderr, status 1.
;;; - "--all with -o naming a file": -o an existing regular file, a
;;;   path ending .pdf, and a missing path without a trailing "/".
;;; - "--format disagreeing with -o's extension" covers -o out.png
;;;   --format svg; --format png with -o out.png agrees (status 0).
;;; - Usage errors use usage-error-checks (status 2, nothing on
;;;   stdout, "notasi: " and the usage line), and also check that
;;;   nothing is written in the folder.

(use-modules (ice-9 iconv)
             (ice-9 regex))

(define three-scores
  (string-append
   "\n(score zeta (group \"Ugal\" ugal))\n"
   "(score alpha :palette set3 (group \"Ugal\" ugal))\n"
   "(score mid :title \"Middle\" (group \"Ugal\" ugal))\n"))

(define score-order '("zeta" "alpha" "mid"))

(define (entries dir)
  "The names in DIR, sorted with string<? (not the locale's order), without
. and .."
  (scandir dir (lambda (f) (not (member f '("." "..")))) string<?))

(define (make-piece-dir name kind)
  "Make the folder NAME in tmp-dir holding one piece, and return the
piece's path: three.nts (three scores) when KIND is 'three, else
tenzer1.nts (no score form)."
  (let ((dir (tmp-path name)))
    (mkdir dir)
    (let ((nts (string-append dir (if (eq? kind 'three) "/three.nts" "/tenzer1.nts"))))
      (write-text nts (string-append
                       (call-with-input-file example-path get-string-all
                         #:encoding "UTF-8")
                       (if (eq? kind 'three) three-scores "")))
      nts)))

(define (lines . paths)
  "PATHS, each followed by a newline, as one string."
  (string-concatenate (map (lambda (p) (string-append p "\n")) paths)))

(define (score-files dir piece-name ext)
  "DIR/PIECE-NAME_SCORE.EXT for each score of three.nts, in order."
  (map (lambda (s) (string-append dir "/" piece-name "_" s "." ext))
       score-order))

(define (pdf-page-count path)
  "The number of pages in the PDF file PATH, from its /Type/Page objects."
  (length (list-matches "/Type[ \n\r]*/Page([^s]|$)"
                        (bytevector->string (read-bytes path) "ISO-8859-1"))))

(define (png-width path)
  (and (png-file? path)
       (bytevector-u32-ref (read-bytes path) 16 (endianness big))))

(define (success-checks name r out-lines)
  "Status 0, stdout exactly OUT-LINES, nothing on stderr."
  (test-equal (string-append name ": exits with status 0") 0 (status-of r))
  (test-equal (string-append name ": prints one line per file, in score order")
    out-lines (stdout-of r))
  (test-equal (string-append name ": prints nothing to stderr") "" (stderr-of r)))

;;; ------------------------------------------------------------------
;;; --all

(test-group "render --all"
  (let* ((nts (make-piece-dir "all" 'three))
         (dir (dirname nts))
         (outs (score-files dir "three" "pdf"))
         (r (run "render" nts "--all")))
    (success-checks "three scores" r (apply lines outs))
    (test-assert "three scores: each score to NAME_SCORE.pdf, the first included"
      (every pdf-file? outs))
    (test-equal "three scores: writes nothing else (no NAME.pdf)"
      (sort (cons "three.nts" (map basename outs)) string<?)
      (entries dir)))
  (let* ((nts (make-piece-dir "all-none" 'none))
         (dir (dirname nts))
         (out (string-append dir "/tenzer1.pdf"))
         (r (run "render" "--all" nts)))
    (success-checks "no score form" r (lines out))
    (test-assert "no score form: the default score to NAME.pdf" (pdf-file? out))
    (test-equal "no score form: writes nothing else"
      '("tenzer1.nts" "tenzer1.pdf") (entries dir))))

(test-group "render --all -o DIR"
  (let* ((nts (make-piece-dir "all-o" 'three))
         (out-dir (tmp-path "all-o/existing")))
    (mkdir out-dir)
    (let* ((outs (score-files out-dir "three" "pdf"))
           (r (run "render" nts "--all" "-o" out-dir)))
      (success-checks "existing folder" r (apply lines outs))
      (test-assert "existing folder: the files are in DIR" (every pdf-file? outs))
      (test-equal "existing folder: nothing beside the piece"
        '("existing" "three.nts") (entries (dirname nts)))))
  (let* ((nts (make-piece-dir "all-slash" 'three))
         (out-dir (tmp-path "all-slash/existing")))
    (mkdir out-dir)
    (let* ((outs (score-files out-dir "three" "pdf"))
           (r (run "render" nts "--all" "-o" (string-append out-dir "/"))))
      (success-checks "existing folder ending in /: one / in each path"
                      r (apply lines outs))
      (test-assert "existing folder ending in /: the files are in DIR"
        (every pdf-file? outs))))
  (let* ((nts (make-piece-dir "all-new2" 'three))
         (out-dir (tmp-path "all-new2/made/deeper"))
         (outs (score-files out-dir "three" "pdf"))
         (r (run "render" nts "-o" (string-append out-dir "/") "--all")))
    (success-checks "missing folder ending in /" r (apply lines outs))
    (test-assert "missing folder ending in /: made, with missing parents"
      (and (file-exists? out-dir)
           (eq? 'directory (stat:type (stat out-dir)))))
    (test-assert "missing folder ending in /: the files are in it"
      (every pdf-file? outs))))

(test-group "render --all, a score Typst fails on"
  (let* ((nts (make-piece-dir "all-fail" 'three))
         (out-dir (tmp-path "all-fail/out"))
         (outs (score-files out-dir "three" "pdf"))
         (blocked (cadr outs)))          ; three_alpha.pdf
    (mkdir out-dir)
    (mkdir blocked)
    (let ((r (run "render" nts "--all" "-o" out-dir)))
      (test-equal "exits with status 1" 1 (status-of r))
      (test-assert "stderr starts with \"notasi: \""
        (starts-with-notasi? (stderr-of r)))
      (test-assert "the other scores are still drawn"
        (and (pdf-file? (car outs)) (pdf-file? (caddr outs))))
      (test-assert "stdout has no line for the file that failed"
        (not (member blocked (string-split (stdout-of r) #\newline)))))))

(test-group "render --all, a notation mistake"
  (let* ((dir (tmp-path "all-mistake"))
         (nts (string-append dir "/mistake.nts")))
    (mkdir dir)
    (write-text nts (string-append
                     "(piece \"Gilak\")\n(pice \"Kotekan\")\n"
                     "(score a (group \"Ugal\" ugal))\n"))
    (let ((message (guard (e ((notasi-syntax-error? e) (exception-message e)))
                     (read-piece-file nts)
                     #f))
          (r (run "render" nts "--all")))
      (test-assert "(the reader rejects the test file)" (string? message))
      (test-equal "exits with status 1" 1 (status-of r))
      (test-equal "stderr is the reader's message and a newline"
        (and message (string-append message "\n")) (stderr-of r))
      (test-equal "prints nothing to stdout" "" (stdout-of r))
      (test-equal "draws nothing" '("mistake.nts") (entries dir)))))

;;; ------------------------------------------------------------------
;;; --format

(test-group "render --format"
  (let* ((nts (make-piece-dir "format" 'three))
         (dir (dirname nts)))
    (let* ((out (string-append dir "/three.png"))
           (r (run "render" nts "--format" "png")))
      (success-checks "--format png: PIECE.png" r (lines out))
      (test-assert "--format png: a PNG" (png-file? out)))
    (let* ((out (string-append dir "/three_alpha.svg"))
           (r (run "render" "--format" "svg" "--score" "alpha" nts)))
      (success-checks "--format svg --score alpha: PIECE_NAME.svg" r (lines out))
      (test-assert "--format svg --score alpha: an SVG" (svg-file? out)))
    (let* ((out (string-append dir "/three_mid.pdf"))
           (r (run "render" nts "--score" "mid" "--format" "pdf")))
      (success-checks "--format pdf --score mid" r (lines out))
      (test-assert "--format pdf: a PDF" (pdf-file? out)))
    (let* ((out (string-append dir "/named"))
           (r (run "render" nts "-o" out "--format" "png")))
      (success-checks "-o FILE without an extension: --format adds it"
                      r (lines (string-append out ".png")))
      (test-assert "-o FILE without an extension: a PNG at FILE.png"
        (png-file? (string-append out ".png")))
      (test-assert "-o FILE without an extension: nothing at FILE"
        (not (file-exists? out))))
    (let* ((out (string-append dir "/agrees.png"))
           (r (run "render" nts "-o" out "--format" "png")))
      (success-checks "--format agreeing with -o's extension" r (lines out))
      (test-assert "--format agreeing with -o's extension: a PNG" (png-file? out))))
  (let* ((nts (make-piece-dir "format-all" 'three))
         (dir (dirname nts)))
    (let* ((outs (score-files dir "three" "svg"))
           (r (run "render" nts "--all" "--format" "svg")))
      (success-checks "--all --format svg" r (apply lines outs))
      (test-assert "--all --format svg: each an SVG" (every svg-file? outs)))
    (let* ((out-dir (string-append dir "/png/"))
           (outs (score-files (string-append dir "/png") "three" "png"))
           (r (run "render" nts "--all" "--format" "png" "-o" out-dir)))
      (success-checks "--all --format png -o DIR/" r (apply lines outs))
      (test-assert "--all --format png -o DIR/: each a PNG" (every png-file? outs)))))

;;; ------------------------------------------------------------------
;;; --ppi

(test-group "render --ppi"
  (let* ((nts (make-piece-dir "ppi" 'none))
         (dir (dirname nts))
         (at-72 (string-append dir "/at72.png"))
         (at-144 (string-append dir "/at144.png"))
         (plain (string-append dir "/plain.png")))
    (success-checks "--ppi 72 -o FILE.png" (run "render" nts "--ppi" "72" "-o" at-72)
                    (lines at-72))
    (run "render" nts "-o" at-144 "--ppi" "144")
    (run "render" nts "-o" plain)
    (test-assert "--ppi 72: about half as wide as at 144"
      (let ((a (png-width at-72)) (b (png-width at-144)))
        (and a b (<= (abs (- (* 2 a) b)) 2))))
    (test-assert "the default is 144 ppi"
      (let ((a (png-width plain)))
        (and a (eqv? a (png-width at-144)))))
    (let* ((out (string-append dir "/tenzer1.png"))
           (r (run "render" nts "--format" "png" "--ppi" "72")))
      (success-checks "--format png --ppi 72" r (lines out))
      (test-equal "--format png --ppi 72: the same width as -o FILE.png --ppi 72"
        (png-width at-72) (png-width out))))
  (let* ((nts (make-piece-dir "ppi-all" 'three))
         (dir (dirname nts))
         (outs (score-files dir "three" "png"))
         (r (run "render" nts "--all" "--format" "png" "--ppi" "72")))
    (success-checks "--all --format png --ppi 72" r (apply lines outs))
    (test-assert "--all --format png --ppi 72: each a PNG" (every png-file? outs))))

;;; ------------------------------------------------------------------
;;; --one-file

(test-group "render --all --one-file"
  (let* ((nts (make-piece-dir "one-file" 'three))
         (dir (dirname nts))
         (out (string-append dir "/three.pdf"))
         (r (run "render" nts "--all" "--one-file")))
    (success-checks "default OUT" r (lines out))
    (test-assert "default OUT: NAME.pdf beside the piece" (pdf-file? out))
    (test-equal "default OUT: one page per score"
      3 (and (pdf-file? out) (pdf-page-count out)))
    (test-equal "default OUT: writes no NAME_SCORE.pdf"
      '("three.nts" "three.pdf") (entries dir)))
  (let* ((nts (make-piece-dir "one-file-o" 'three))
         (dir (dirname nts))
         (out (string-append dir "/book.pdf"))
         (r (run "render" "--one-file" "-o" out nts "--all")))
    (success-checks "-o FILE.pdf" r (lines out))
    (test-equal "-o FILE.pdf: one page per score"
      3 (and (pdf-file? out) (pdf-page-count out))))
  (let* ((nts (make-piece-dir "one-file-none" 'none))
         (out (string-append (dirname nts) "/tenzer1.pdf"))
         (r (run "render" nts "--all" "--one-file" "--format" "pdf")))
    (success-checks "no score form, --format pdf" r (lines out))
    (test-equal "no score form: one page"
      1 (and (pdf-file? out) (pdf-page-count out)))))

;;; ------------------------------------------------------------------
;;; --list

(test-group "render --list"
  (let* ((nts (make-piece-dir "list" 'three))
         (dir (dirname nts))
         (r (run "render" nts "--list")))
    (success-checks "three scores: the names, in the order written"
                    r (apply lines score-order))
    (test-equal "three scores: draws nothing" '("three.nts") (entries dir)))
  (let* ((nts (make-piece-dir "list-none" 'none))
         (dir (dirname nts))
         (r (run "render" "--list" nts)))
    (success-checks "no score form: prints nothing" r "")
    (test-equal "no score form: draws nothing" '("tenzer1.nts") (entries dir)))
  (let* ((nts (make-piece-dir "list-no-typst" 'three))
         (path (path-without-typst))
         (r (call-with-env "PATH" path (lambda () (run "render" nts "--list")))))
    (test-assert "without Typst: (the test's PATH really has no typst)"
      (not (typst-on-path? path)))
    (success-checks "without Typst: lists all the same" r (apply lines score-order)))
  (let* ((dir (tmp-path "list-mistake"))
         (nts (string-append dir "/mistake.nts")))
    (mkdir dir)
    (write-text nts "(piece \"Gilak\")\n(pice \"Kotekan\")\n")
    (let ((message (guard (e ((notasi-syntax-error? e) (exception-message e)))
                     (read-piece-file nts)
                     #f))
          (r (run "render" nts "--list")))
      (test-equal "notation mistake: exits with status 1" 1 (status-of r))
      (test-equal "notation mistake: stderr is the reader's message (FILE:LINE: ...)"
        (and message (string-append message "\n")) (stderr-of r))
      (test-equal "notation mistake: prints nothing to stdout" "" (stdout-of r))
      (test-equal "notation mistake: draws nothing" '("mistake.nts") (entries dir)))))

;;; ------------------------------------------------------------------
;;; Usage errors of the new options: status 2, nothing written

(define usage-dir (tmp-path "usage-new"))
(mkdir usage-dir)
(define usage-piece (string-append usage-dir "/three.nts"))
(write-text usage-piece
            (string-append (call-with-input-file example-path get-string-all
                             #:encoding "UTF-8")
                           three-scores))
(define usage-file (string-append usage-dir "/existing.txt"))
(write-text usage-file "not a folder\n")
(define (usage-path name) (string-append usage-dir "/" name))

(test-group "usage errors of --all, --format, --ppi, --one-file, --list"
  (for-each
   (lambda (spec)
     (let* ((name (car spec))
            (before (entries usage-dir))
            (r (apply run "render" usage-piece (cdr spec))))
       (usage-error-checks name r)
       (test-equal (string-append name ": writes nothing")
         before (entries usage-dir))))
   `(("--all with --score" "--all" "--score" "alpha")
     ("--all with -o an existing file" "--all" "-o" ,usage-file)
     ("--all with -o FILE.pdf" "--all" "-o" ,(usage-path "out.pdf"))
     ("--all with -o a missing path without a trailing /"
      "--all" "-o" ,(usage-path "nowhere"))
     ("--one-file without --all" "--one-file")
     ("--one-file without --all, with --score" "--one-file" "--score" "alpha")
     ("--one-file with --format png" "--all" "--one-file" "--format" "png")
     ("--one-file with --format svg" "--all" "--one-file" "--format" "svg")
     ("--one-file with -o not .pdf" "--all" "--one-file" "-o" ,(usage-path "book.svg"))
     ("--format disagreeing with -o's extension"
      "-o" ,(usage-path "out.png") "--format" "svg")
     ("--format disagreeing with -o's extension (.pdf, png)"
      "-o" ,(usage-path "out.pdf") "--format" "png")
     ("--format with an unknown value" "--format" "jpg")
     ("--format without a value" "--format")
     ("--ppi without a value" "--format" "png" "--ppi")
     ("--ppi with the default format (pdf)" "--ppi" "72")
     ("--ppi with --format pdf" "--format" "pdf" "--ppi" "72")
     ("--ppi with --format svg" "--format" "svg" "--ppi" "72")
     ("--ppi with -o FILE.svg" "-o" ,(usage-path "out.svg") "--ppi" "72")
     ("--ppi with -o FILE.pdf" "-o" ,(usage-path "out.pdf") "--ppi" "72")
     ("--ppi with --all and the default format" "--all" "--ppi" "72")
     ("--ppi 0" "--format" "png" "--ppi" "0")
     ("--ppi -1" "--format" "png" "--ppi" "-1")
     ("--ppi 1.5" "--format" "png" "--ppi" "1.5")
     ("--ppi x" "--format" "png" "--ppi" "x")
     ("--list with --all" "--list" "--all")
     ("--list with --score" "--list" "--score" "alpha")
     ("--list with -o" "--list" "-o" ,(usage-path "list.pdf"))
     ("--list with --format" "--list" "--format" "pdf")
     ("--list with --ppi" "--list" "--ppi" "72")
     ("--list with --one-file" "--list" "--one-file"))))

;;; ------------------------------------------------------------------
;;; --help describes the new options

(for-each
 (lambda (args)
   (let ((r (apply run args)))
     (test-group (string-append (string-join args " ") ": the new options")
       (for-each
        (lambda (option)
          (test-assert (string-append "mentions " option)
            (string-contains (stdout-of r) option)))
        '("--all" "--one-file" "--list" "--format" "--ppi")))))
 '(("--help") ("render" "--help")))


;;; ==================================================================
;;; Milestone feat/save-piece (iteration 5; 05, "The `notasi' command",
;;; --save-piece; 02, "Saving the piece"; ADR 0058).
;;;
;;; Choices where the spec leaves room:
;;; - What is saved is checked against save-piece from (notasi export-piece),
;;;   called on the piece read from the same path as given to the
;;;   command (so the source file names match): the file's text, or
;;;   stdout for `-', must be exactly what save-piece writes.  The
;;;   shape is also checked on its own: JSON starts with "{" and ends
;;;   with "}\n"; the .scm file holds (piece (version 2) ...).
;;; - "Saving prints nothing": with a file, stdout is exactly the lines
;;;   it has without --save-piece, and stderr is empty.
;;; - With `-', stdout is the JSON alone: no path, no score name, though
;;;   the drawing is still written.
;;; - A drawing that fails: the --all trick above (a folder where one
;;;   score's file goes); the saved file is still there.
;;; - A notation mistake saves nothing (nothing is read), status 1, the
;;;   reader's message as when drawing; with `-', stdout is empty.
;;; - "The same whatever is drawn": the files saved with --score alpha,
;;;   --score mid, --all and --list are byte for byte the same.
;;; - Usage errors: `--save-piece' as the last argument (no value),
;;;   an extension other than .json or .scm (out.txt, out.JSON is not
;;;   tested), and no extension; each writes nothing.

(define save-piece-proc
  (let ((iface (false-if-exception (resolve-interface '(notasi export-piece)))))
    (and iface
         (module-variable iface 'save-piece)
         (module-ref iface 'save-piece))))

(define (expected-json nts)
  "What save-piece writes for NTS's piece to standard output, or #f
while (notasi export-piece) doesn't exist."
  (and save-piece-proc
       (let ((piece (read-piece-file nts)))
         (call-with-output-string
           (lambda (port)
             (parameterize ((current-output-port port))
               (save-piece-proc piece "-")))))))

(define (json-document? text)
  (and (string? text)
       (string-prefix? "{" text)
       (string-suffix? "}\n" text)))

(define (read-file-text path)
  (and (file-exists? path)
       (call-with-input-file path get-string-all #:encoding "UTF-8")))

(test-group "render --save-piece FILE.json"
  (let* ((nts (make-piece-dir "save-json" 'three))
         (dir (dirname nts))
         (saved (string-append dir "/saved.json"))
         (out (string-append dir "/three.pdf"))
         (r (run "render" nts "--save-piece" saved)))
    (success-checks "draws as usual, saving prints nothing" r (lines out))
    (test-assert "draws the first score" (pdf-file? out))
    (test-assert "writes FILE, a JSON document" (json-document? (read-file-text saved)))
    (test-equal "FILE holds the saved piece"
      (or (expected-json nts) 'no-save-piece) (read-file-text saved))
    (test-equal "writes nothing else"
      '("saved.json" "three.nts" "three.pdf") (entries dir)))
  (let* ((nts (make-piece-dir "save-json-first" 'none))
         (dir (dirname nts))
         (saved (string-append dir "/saved.json"))
         (out (string-append dir "/tenzer1.svg"))
         (r (run "render" "--save-piece" saved "-o" out nts)))
    (success-checks "before PIECE, with -o" r (lines out))
    (test-assert "before PIECE: draws OUT" (svg-file? out))
    (test-equal "before PIECE: FILE holds the saved piece"
      (or (expected-json nts) 'no-save-piece) (read-file-text saved))))

(test-group "render --save-piece FILE.scm"
  (let* ((nts (make-piece-dir "save-scm" 'three))
         (dir (dirname nts))
         (saved (string-append dir "/saved.scm"))
         (out (string-append dir "/three.pdf"))
         (r (run "render" nts "--save-piece" saved)))
    (success-checks "draws as usual" r (lines out))
    (test-assert "draws the first score" (pdf-file? out))
    (let ((datum (and (file-exists? saved)
                      (guard (e (#t 'unreadable))
                        (call-with-input-file saved read)))))
      (test-assert "FILE is an s-expression: (piece (version 2) ...)"
        (and (pair? datum)
             (eq? 'piece (car datum))
             (pair? (cdr datum))
             (equal? '(version 2) (cadr datum)))))))

(test-group "render --save-piece -"
  (let* ((nts (make-piece-dir "save-stdout" 'three))
         (dir (dirname nts))
         (out (string-append dir "/three.pdf"))
         (r (run "render" nts "--save-piece" "-")))
    (test-equal "exits with status 0" 0 (status-of r))
    (test-equal "prints nothing to stderr" "" (stderr-of r))
    (test-assert "stdout is one JSON document" (json-document? (stdout-of r)))
    (test-equal "stdout is the saved piece, and nothing else"
      (or (expected-json nts) 'no-save-piece) (stdout-of r))
    (test-assert "no path on stdout" (not (string-contains (stdout-of r) out)))
    (test-assert "still draws" (pdf-file? out))
    (test-equal "writes no file called -" '("three.nts" "three.pdf") (entries dir))))

(test-group "render --list --save-piece"
  (let* ((nts (make-piece-dir "save-list" 'three))
         (dir (dirname nts))
         (saved (string-append dir "/saved.json"))
         (r (run "render" nts "--list" "--save-piece" saved)))
    (success-checks "FILE: lists the names" r (apply lines score-order))
    (test-equal "FILE: holds the saved piece"
      (or (expected-json nts) 'no-save-piece) (read-file-text saved))
    (test-equal "FILE: draws nothing" '("saved.json" "three.nts") (entries dir)))
  (let* ((nts (make-piece-dir "save-list-stdout" 'three))
         (dir (dirname nts))
         (r (run "render" "--save-piece" "-" nts "--list")))
    (test-equal "-: exits with status 0" 0 (status-of r))
    (test-equal "-: prints nothing to stderr" "" (stderr-of r))
    (test-equal "-: stdout is the saved piece only, no score names"
      (or (expected-json nts) 'no-save-piece) (stdout-of r))
    (test-assert "-: stdout is one JSON document" (json-document? (stdout-of r)))
    (test-equal "-: draws nothing" '("three.nts") (entries dir)))
  (let* ((nts (make-piece-dir "save-list-no-typst" 'three))
         (dir (dirname nts))
         (saved (string-append dir "/saved.json"))
         (path (path-without-typst))
         (r (call-with-env "PATH" path
              (lambda () (run "render" nts "--list" "--save-piece" saved)))))
    (success-checks "without Typst: lists all the same" r (apply lines score-order))
    (test-assert "without Typst: saves all the same"
      (json-document? (read-file-text saved)))))

(test-group "render --all --save-piece"
  (let* ((nts (make-piece-dir "save-all" 'three))
         (dir (dirname nts))
         (saved (string-append dir "/saved.json"))
         (outs (score-files dir "three" "pdf"))
         (r (run "render" nts "--all" "--save-piece" saved)))
    (success-checks "draws every score" r (apply lines outs))
    (test-assert "each drawn" (every pdf-file? outs))
    (test-equal "saves once, the whole piece"
      (or (expected-json nts) 'no-save-piece) (read-file-text saved))
    (test-equal "writes nothing else"
      (sort (append '("saved.json" "three.nts") (map basename outs)) string<?)
      (entries dir))))

(test-group "render --save-piece: the same whatever is drawn"
  (let* ((nts (make-piece-dir "save-same" 'three))
         (dir (dirname nts))
         (saved (lambda (name) (string-append dir "/" name ".json"))))
    (run "render" nts "--score" "alpha" "--save-piece" (saved "alpha"))
    (run "render" nts "--score" "mid" "--save-piece" (saved "mid"))
    (run "render" nts "--all" "--save-piece" (saved "all"))
    (run "render" nts "--list" "--save-piece" (saved "list"))
    (test-assert "(each saved)"
      (every (lambda (n) (file-exists? (saved n))) '("alpha" "mid" "all" "list")))
    (test-assert "--score alpha, --score mid, --all and --list save the same"
      (and (same-bytes? (saved "alpha") (saved "mid"))
           (same-bytes? (saved "alpha") (saved "all"))
           (same-bytes? (saved "alpha") (saved "list"))))))

(test-group "render --save-piece, a drawing that fails"
  (let* ((nts (make-piece-dir "save-fail" 'three))
         (dir (dirname nts))
         (saved (string-append dir "/saved.json"))
         (out-dir (string-append dir "/out"))
         (outs (score-files out-dir "three" "pdf"))
         (blocked (cadr outs)))          ; three_alpha.pdf
    (mkdir out-dir)
    (mkdir blocked)
    (let ((r (run "render" nts "--all" "-o" out-dir "--save-piece" saved)))
      (test-equal "exits with status 1" 1 (status-of r))
      (test-assert "stderr starts with \"notasi: \""
        (starts-with-notasi? (stderr-of r)))
      (test-equal "the piece is still saved"
        (or (expected-json nts) 'no-save-piece) (read-file-text saved)))))

(test-group "render --save-piece, a notation mistake"
  (let* ((dir (tmp-path "save-mistake"))
         (nts (string-append dir "/mistake.nts"))
         (saved (string-append dir "/saved.json")))
    (mkdir dir)
    (write-text nts "(piece \"Gilak\")\n(pice \"Kotekan\")\n")
    (let ((message (guard (e ((notasi-syntax-error? e) (exception-message e)))
                     (read-piece-file nts)
                     #f)))
      (for-each
       (lambda (spec)
         (let ((name (car spec))
               (r (apply run "render" nts (cdr spec))))
           (test-equal (string-append name ": exits with status 1") 1 (status-of r))
           (test-equal (string-append name ": stderr is the reader's message and a newline")
             (and message (string-append message "\n")) (stderr-of r))
           (test-equal (string-append name ": prints nothing to stdout") "" (stdout-of r))
           (test-equal (string-append name ": saves and draws nothing")
             '("mistake.nts") (entries dir))))
       `(("FILE" "--save-piece" ,saved)
         ("-" "--save-piece" "-")
         ("--list, FILE" "--list" "--save-piece" ,saved))))))

(test-group "usage errors of --save-piece"
  (for-each
   (lambda (spec)
     (let* ((name (car spec))
            (before (entries usage-dir))
            (r (apply run "render" usage-piece (cdr spec))))
       (usage-error-checks name r)
       (test-equal (string-append name ": writes nothing")
         before (entries usage-dir))))
   `(("--save-piece without a value" "--save-piece")
     ("--save-piece without a value, with --list" "--list" "--save-piece")
     ("--save-piece out.txt" "--save-piece" ,(usage-path "out.txt"))
     ("--save-piece out.pdf" "--save-piece" ,(usage-path "out.pdf"))
     ("--save-piece with no extension" "--save-piece" ,(usage-path "out"))
     ("--save-piece out.txt, with --list" "--list" "--save-piece"
      ,(usage-path "out.txt")))))

(for-each
 (lambda (args)
   (let ((r (apply run args)))
     (test-assert (string-append (string-join args " ") ": mentions --save-piece")
       (string-contains (stdout-of r) "--save-piece"))))
 '(("--help") ("render" "--help")))

;;; ------------------------------------------------------------------
;;; Iteration 7, milestone feat/several-pieces (05, "Iteration 7"; ADRs
;;; 0071, 0075): notasi render on a file with several pieces.  The
;;; file's scores, for --score, --all, --list and drawing without
;;; --score, are the scores written, in file order, then the default
;;; scores of the pieces that have none, in piece order.  --save-piece
;;; FILE writes FILE with _PIECE before its extension for each piece of
;;; a file with several; --save-piece - is an error for such a file
;;; (status 1, before anything is drawn).
;;; Choices where the spec leaves room:
;;; - That the right piece is drawn is checked by drawing SVGs and
;;;   comparing them, byte for byte, with a one-piece file holding the
;;;   same piece and score (a drawing doesn't depend on the file's name
;;;   or its other pieces; checked 2026-11-30 for two one-piece files).
;;; - A single named piece without a score: its default score is named
;;;   after the piece (01, 03 step 12), so --list prints its name and
;;;   --all draws NAME_PIECE.EXT; only a single unnamed piece's
;;;   `default' is drawn to NAME.EXT and listed as nothing.
;;; - --save-piece FILE for a single named piece writes FILE, not
;;;   FILE_PIECE (ADR 0075: "a file with one piece is saved to FILE").
;;; - --save-piece - with several pieces, with --list too: status 1,
;;;   stderr one line starting "notasi: ", nothing on stdout (no score
;;;   names), nothing drawn or saved.  The message's wording is not
;;;   checked.
;;; - Each saved file holds what save-piece writes for that piece, as
;;;   read-pieces-file gives it.
;;; read-pieces-file is looked up at run time, so while it doesn't
;;; exist these tests fail and the rest of the file still runs.

(define mp-sections
  (string-append
   "(use gong-kebyar)\n"
   "(section A (part :instrument ugal a1 o2 i2 e2))\n"
   "(section B (part :instrument ugal o2 i2 e2 o2))\n"))

(define mp-pieces
  (string-append
   "(piece gambangan \"Gambangan\" A)\n"
   "(piece gambangan-4 \"Gambangan: four\" A B)\n"))

(define zeta-score "(score zeta :piece gambangan-4 (group \"Ugal\" ugal))\n")
(define alpha-score "(score alpha :piece gambangan (group \"Ugal\" :palette set3 ugal))\n")

(define (make-mp-dir name text)
  "Make the folder NAME in tmp-dir holding NAME.nts with TEXT, and
return the piece's path."
  (let ((dir (tmp-path name)))
    (mkdir dir)
    (let ((nts (string-append dir "/" name ".nts")))
      (write-text nts text)
      nts)))

;;; One-piece files, each holding one of the pieces above as it is
;;; drawn, written in the notation every version reads.
(define ref-dir (tmp-path "mp-ref"))
(mkdir ref-dir)

(define (ref-svg name text . args)
  "Draw the one-piece file NAME.nts holding TEXT to NAME.svg in ref-dir,
and return the SVG's path."
  (let ((nts (string-append ref-dir "/" name ".nts"))
        (svg (string-append ref-dir "/" name ".svg")))
    (write-text nts text)
    (apply run "render" nts "-o" svg args)
    svg))

(define ref-zeta
  (ref-svg "zeta" (string-append "(piece \"Gambangan: four\" A B)\n" mp-sections
                                 "(score zeta (group \"Ugal\" ugal))\n")))
(define ref-alpha
  (ref-svg "alpha" (string-append "(piece \"Gambangan\" A)\n" mp-sections
                                  "(score alpha (group \"Ugal\" :palette set3 ugal))\n")))
(define ref-default-1
  (ref-svg "default-1" (string-append "(piece \"Gambangan\" A)\n" mp-sections)))
(define ref-default-4
  (ref-svg "default-4" (string-append "(piece \"Gambangan: four\" A B)\n" mp-sections)))

(define read-pieces-file-proc
  (let ((v (module-variable (resolve-interface '(notasi reader)) 'read-pieces-file)))
    (and v (variable-ref v))))

(define (expected-piece-json nts n)
  "What save-piece writes for the Nth piece of NTS, or #f."
  (and save-piece-proc read-pieces-file-proc
       (let ((pieces (read-pieces-file-proc nts)))
         (and (> (length pieces) n)
              (call-with-output-string
                (lambda (port)
                  (parameterize ((current-output-port port))
                    (save-piece-proc (list-ref pieces n) "-"))))))))

(test-group "iteration 7: several pieces: the reference drawings"
  (test-assert "(each one-piece file is drawn)"
    (every svg-file? (list ref-zeta ref-alpha ref-default-1 ref-default-4)))
  (test-assert "(the four drawings differ)"
    (not (or (same-bytes? ref-zeta ref-alpha) (same-bytes? ref-default-1 ref-default-4)
             (same-bytes? ref-alpha ref-default-1)))))

(test-group "iteration 7: several pieces: render --list"
  (let* ((nts (make-mp-dir "mp-list" (string-append mp-sections mp-pieces
                                                    zeta-score alpha-score)))
         (r (run "render" nts "--list")))
    (success-checks "two pieces, each with a score: the scores in file order"
                    r (lines "zeta" "alpha"))
    (test-equal "draws nothing" '("mp-list.nts") (entries (dirname nts))))
  (let* ((nts (make-mp-dir "mp-list-mixed" (string-append mp-sections zeta-score
                                                          mp-pieces)))
         (r (run "render" nts "--list")))
    (success-checks "a piece without a score: the written ones, then its default score"
                    r (lines "zeta" "gambangan")))
  (let* ((nts (make-mp-dir "mp-list-none" (string-append mp-sections mp-pieces)))
         (r (run "render" nts "--list")))
    (success-checks "no score form: each piece's default score, in piece order"
                    r (lines "gambangan" "gambangan-4")))
  (let* ((nts (make-mp-dir "mp-list-order"
                           (string-append mp-sections
                                          "(piece gambangan-4 \"Gambangan: four\" A B)\n"
                                          "(piece gambangan \"Gambangan\" A)\n")))
         (r (run "render" nts "--list")))
    (success-checks "default scores in the order of the piece forms"
                    r (lines "gambangan-4" "gambangan")))
  (let* ((nts (make-mp-dir "mp-list-named"
                           (string-append "(piece solo \"Solo\" A)\n" mp-sections)))
         (r (run "render" nts "--list")))
    (success-checks "a single named piece without a score: its default score's name"
                    r (lines "solo")))
  (let* ((nts (make-mp-dir "mp-list-unnamed"
                           (string-append "(piece \"Solo\" A)\n" mp-sections)))
         (r (run "render" nts "--list")))
    (success-checks "a single unnamed piece without a score: prints nothing, as before"
                    r "")))

(test-group "iteration 7: several pieces: render --all"
  (let* ((nts (make-mp-dir "mp-all" (string-append mp-sections mp-pieces)))
         (dir (dirname nts))
         (outs (list (string-append dir "/mp-all_gambangan.svg")
                     (string-append dir "/mp-all_gambangan-4.svg")))
         (r (run "render" nts "--all" "--format" "svg")))
    (success-checks "no score form: NAME_PIECE.svg for each piece, in piece order"
                    r (apply lines outs))
    (test-equal "no score form: writes nothing else (no NAME.svg)"
      (sort (cons "mp-all.nts" (map basename outs)) string<?) (entries dir))
    (test-assert "no score form: gambangan's default score"
      (and (svg-file? (car outs)) (same-bytes? (car outs) ref-default-1)))
    (test-assert "no score form: gambangan-4's default score"
      (and (svg-file? (cadr outs)) (same-bytes? (cadr outs) ref-default-4))))
  (let* ((nts (make-mp-dir "mp-all-mixed" (string-append mp-sections zeta-score
                                                         mp-pieces alpha-score)))
         (dir (dirname nts))
         (outs (list (string-append dir "/mp-all-mixed_zeta.svg")
                     (string-append dir "/mp-all-mixed_alpha.svg")))
         (r (run "render" nts "--all" "--format" "svg")))
    (success-checks "two written scores: NAME_SCORE.svg, in file order"
                    r (apply lines outs))
    (test-assert "zeta: gambangan-4's score"
      (and (svg-file? (car outs)) (same-bytes? (car outs) ref-zeta)))
    (test-assert "alpha: gambangan's score"
      (and (svg-file? (cadr outs)) (same-bytes? (cadr outs) ref-alpha))))
  (let* ((nts (make-mp-dir "mp-all-default" (string-append mp-sections zeta-score
                                                           mp-pieces)))
         (dir (dirname nts))
         (outs (list (string-append dir "/mp-all-default_zeta.svg")
                     (string-append dir "/mp-all-default_gambangan.svg")))
         (r (run "render" nts "--all" "--format" "svg")))
    (success-checks "a written score, then a piece's default score"
                    r (apply lines outs))
    (test-assert "the default score: gambangan's"
      (and (svg-file? (cadr outs)) (same-bytes? (cadr outs) ref-default-1))))
  (let* ((nts (make-mp-dir "mp-all-named"
                           (string-append "(piece solo \"Gambangan\" A)\n" mp-sections)))
         (dir (dirname nts))
         (out (string-append dir "/mp-all-named_solo.svg"))
         (r (run "render" nts "--all" "--format" "svg")))
    (success-checks "a single named piece without a score: NAME_PIECE.svg"
                    r (lines out))
    (test-assert "a single named piece: its default score"
      (and (svg-file? out) (same-bytes? out ref-default-1)))))

(test-group "iteration 7: several pieces: render with and without --score"
  (let* ((nts (make-mp-dir "mp-score" (string-append mp-sections mp-pieces
                                                     zeta-score alpha-score)))
         (dir (dirname nts))
         (first (string-append dir "/mp-score.svg"))
         (alpha (string-append dir "/mp-score_alpha.svg"))
         (zeta (string-append dir "/mp-score_zeta.svg")))
    (let ((r (run "render" nts "--format" "svg")))
      (success-checks "without --score" r (lines first))
      (test-assert "without --score: the first score, to PIECE.svg"
        (and (svg-file? first) (same-bytes? first ref-zeta))))
    (let ((r (run "render" nts "--score" "alpha" "--format" "svg")))
      (success-checks "--score alpha" r (lines alpha))
      (test-assert "--score alpha: drawn with gambangan, the piece it names"
        (and (svg-file? alpha) (same-bytes? alpha ref-alpha))))
    (let ((r (run "render" nts "--score" "zeta" "--format" "svg")))
      (success-checks "--score zeta" r (lines zeta))
      (test-assert "--score zeta: drawn with gambangan-4"
        (and (svg-file? zeta) (same-bytes? zeta ref-zeta)))))
  (let* ((nts (make-mp-dir "mp-score-default" (string-append mp-sections mp-pieces
                                                             zeta-score)))
         (dir (dirname nts))
         (out (string-append dir "/mp-score-default_gambangan.svg"))
         (r (run "render" nts "--score" "gambangan" "--format" "svg")))
    (success-checks "--score PIECE: a piece's default score" r (lines out))
    (test-assert "--score gambangan: its default score"
      (and (svg-file? out) (same-bytes? out ref-default-1))))
  (let* ((nts (make-mp-dir "mp-score-none" (string-append mp-sections mp-pieces)))
         (dir (dirname nts))
         (out (string-append dir "/mp-score-none.svg"))
         (r (run "render" nts "--format" "svg")))
    (success-checks "no score form, without --score" r (lines out))
    (test-assert "no score form: the first piece's default score, to PIECE.svg"
      (and (svg-file? out) (same-bytes? out ref-default-1))))
  (let* ((nts (make-mp-dir "mp-score-o" (string-append mp-sections mp-pieces
                                                       zeta-score alpha-score)))
         (out (string-append (dirname nts) "/chosen.svg"))
         (r (run "render" nts "--score" "alpha" "-o" out)))
    (success-checks "--score alpha -o OUT, as an editor draws" r (lines out))
    (test-assert "--score alpha -o OUT: gambangan's score"
      (and (svg-file? out) (same-bytes? out ref-alpha)))))

(test-group "iteration 7: several pieces: render --save-piece FILE"
  (let* ((nts (make-mp-dir "mp-save" (string-append mp-sections mp-pieces zeta-score)))
         (dir (dirname nts))
         (saved (string-append dir "/out.json"))
         (saved-1 (string-append dir "/out_gambangan.json"))
         (saved-4 (string-append dir "/out_gambangan-4.json"))
         (r (run "render" nts "--list" "--save-piece" saved)))
    (success-checks "--list: lists, saving prints nothing" r (lines "zeta" "gambangan"))
    (test-equal "FILE_PIECE.json for each piece, and no FILE"
      '("mp-save.nts" "out_gambangan-4.json" "out_gambangan.json") (entries dir))
    (test-assert "each a JSON document"
      (and (json-document? (read-file-text saved-1))
           (json-document? (read-file-text saved-4))))
    (test-equal "out_gambangan.json: the piece gambangan"
      (or (expected-piece-json nts 0) 'no-read-pieces) (read-file-text saved-1))
    (test-equal "out_gambangan-4.json: the piece gambangan-4"
      (or (expected-piece-json nts 1) 'no-read-pieces) (read-file-text saved-4))
    (test-assert "each names its piece"
      (and (string? (read-file-text saved-1))
           (string-contains (read-file-text saved-1) "\"name\": \"gambangan\",")
           (string-contains (read-file-text saved-4) "\"name\": \"gambangan-4\","))))
  (let* ((nts (make-mp-dir "mp-save-draw" (string-append mp-sections mp-pieces zeta-score)))
         (dir (dirname nts))
         (out (string-append dir "/mp-save-draw.svg"))
         (r (run "render" nts "--format" "svg" "--save-piece"
                 (string-append dir "/saved.json"))))
    (success-checks "drawing: one line, the path drawn" r (lines out))
    (test-equal "drawing: the saved pieces beside it"
      '("mp-save-draw.nts" "mp-save-draw.svg" "saved_gambangan-4.json"
        "saved_gambangan.json")
      (entries dir)))
  (let* ((nts (make-mp-dir "mp-save-all" (string-append mp-sections mp-pieces)))
         (dir (dirname nts))
         (r (run "render" nts "--all" "--format" "svg" "--save-piece"
                 (string-append dir "/saved.json"))))
    (success-checks "--all: the paths drawn only"
                    r (lines (string-append dir "/mp-save-all_gambangan.svg")
                             (string-append dir "/mp-save-all_gambangan-4.svg")))
    (test-equal "--all: every piece saved"
      '("mp-save-all.nts" "mp-save-all_gambangan-4.svg" "mp-save-all_gambangan.svg"
        "saved_gambangan-4.json" "saved_gambangan.json")
      (entries dir)))
  (let* ((nts (make-mp-dir "mp-save-scm" (string-append mp-sections mp-pieces)))
         (dir (dirname nts))
         (r (run "render" nts "--list" "--save-piece" (string-append dir "/out.scm"))))
    (success-checks ".scm: lists" r (lines "gambangan" "gambangan-4"))
    (test-equal ".scm: FILE_PIECE.scm for each piece"
      '("mp-save-scm.nts" "out_gambangan-4.scm" "out_gambangan.scm") (entries dir))
    (let ((datum (let ((path (string-append dir "/out_gambangan-4.scm")))
                   (and (file-exists? path)
                        (guard (e (#t 'unreadable))
                          (call-with-input-file path read))))))
      (test-equal ".scm: (piece (version 2) (name gambangan-4) ...)"
        '(piece (version 2) (name gambangan-4))
        (and (list? datum) (>= (length datum) 3) (list-head datum 3)))))
  (let* ((nts (make-mp-dir "mp-save-sub" (string-append mp-sections mp-pieces)))
         (dir (dirname nts))
         (sub (string-append dir "/saved")))
    (mkdir sub)
    (run "render" nts "--list" "--save-piece" (string-append sub "/p.json"))
    (test-equal "FILE in another folder: the files there"
      '("p_gambangan-4.json" "p_gambangan.json") (entries sub)))
  (let* ((nts (make-mp-dir "mp-save-named"
                           (string-append "(piece solo \"Solo\" A)\n" mp-sections)))
         (dir (dirname nts))
         (r (run "render" nts "--list" "--save-piece" (string-append dir "/out.json"))))
    (success-checks "a single named piece: lists" r (lines "solo"))
    (test-equal "a single named piece: saved to FILE, as for one piece"
      '("mp-save-named.nts" "out.json") (entries dir))
    (test-assert "a single named piece: FILE names it"
      (let ((text (read-file-text (string-append dir "/out.json"))))
        (and text (string-contains text "\"name\": \"solo\",")))))
  (let* ((nts (make-mp-dir "mp-save-one" (string-append "(piece \"Solo\" A)\n" mp-sections)))
         (dir (dirname nts))
         (r (run "render" nts "--list" "--save-piece" (string-append dir "/out.json"))))
    (test-equal "a single unnamed piece: saved to FILE, as before"
      '("mp-save-one.nts" "out.json") (entries dir))
    (test-assert "a single unnamed piece: \"name\": null"
      (let ((text (read-file-text (string-append dir "/out.json"))))
        (and text (string-contains text "\"name\": null,"))))))

(test-group "iteration 7: several pieces: render --save-piece -"
  (for-each
   (lambda (spec)
     (let* ((name (car spec))
            (nts (make-mp-dir (cadr spec) (string-append mp-sections mp-pieces zeta-score)))
            (dir (dirname nts))
            (r (apply run "render" nts (cddr spec))))
       (test-equal (string-append name ": exits with status 1") 1 (status-of r))
       (test-assert (string-append name ": stderr starts with \"notasi: \"")
         (starts-with-notasi? (stderr-of r)))
       (test-assert (string-append name ": stderr is one line")
         (and (string-suffix? "\n" (stderr-of r))
              (= 1 (length (filter (lambda (c) (char=? c #\newline))
                                   (string->list (stderr-of r)))))))
       (test-equal (string-append name ": prints nothing to stdout") "" (stdout-of r))
       (test-equal (string-append name ": draws and saves nothing")
         (list (basename nts)) (entries dir))))
   '(("drawing" "mp-stdout" "--save-piece" "-" "--format" "svg")
     ("--all" "mp-stdout-all" "--all" "--format" "svg" "--save-piece" "-")
     ("--score" "mp-stdout-score" "--score" "zeta" "--save-piece" "-" "--format" "svg")
     ("--list" "mp-stdout-list" "--list" "--save-piece" "-")))
  (let* ((nts (make-mp-dir "mp-stdout-one" (string-append "(piece solo \"Solo\" A)\n" mp-sections)))
         (r (run "render" nts "--list" "--save-piece" "-")))
    (test-equal "a single named piece: - still prints its JSON" 0 (status-of r))
    (test-assert "a single named piece: stdout is one JSON document"
      (json-document? (stdout-of r)))))

(test-group "iteration 7: several pieces: a notation mistake"
  (let* ((nts (make-mp-dir "mp-mistake"
                           (string-append mp-sections mp-pieces
                                          "(score zeta (group \"Ugal\" ugal))\n")))
         (dir (dirname nts))
         (message (guard (e ((notasi-syntax-error? e) (exception-message e))
                            (#t #f))
                    (and read-pieces-file-proc (read-pieces-file-proc nts))
                    #f))
         (r (run "render" nts "--list")))
    (test-assert "(the reader rejects the file: a score without :piece)" (string? message))
    (test-equal "exits with status 1" 1 (status-of r))
    (test-equal "stderr is the reader's message and a newline"
      (and message (string-append message "\n")) (stderr-of r))
    (test-equal "prints nothing to stdout" "" (stdout-of r))))

(remove-tree tmp-dir)

(define runner (test-runner-current))
(test-end "command")

(remove-demo-dir)

(exit (zero? (+ (test-runner-fail-count runner)
                (test-runner-xpass-count runner))))
