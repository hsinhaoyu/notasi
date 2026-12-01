;;; (notasi reader) -- Read notation (.nts) into a piece.
;;; See doc/design/03-reader.md.
;;;
;;; v1 (four slices): the public interface, &notasi-syntax-error, forms,
;;; scales, stroke sets, instruments, parts and templates.  Iteration 2:
;;; `:key value' options, pitches with :alias, :display and :damped,
;;; `colotomy', `pattern' and `score' (03, "Slices (iteration 2)");
;;; iterations 3 and 5: parts with :instrument, the score options, the
;;; glossary's terms.  Iteration 7: the reserved names of `(xN ...)' and
;;; `octave' (feat/repeat-octave), `:show-duration' and member records
;;; (feat/show-duration), and `:pickup (from-end P)' (feat/pickup-from-end).
;;; No form raises `not-implemented' any more.

(define-module (notasi reader)
  #:use-module (notasi piece)
  #:use-module (notasi expand)
  #:use-module (notasi style)
  #:use-module (ice-9 exceptions)
  #:use-module (ice-9 format)
  #:use-module (ice-9 match)
  #:use-module (ice-9 regex)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-11)
  #:export (read-piece-file
            read-piece-port
            read-piece-string
            read-pieces-file
            read-pieces-port
            read-pieces-string

            &notasi-syntax-error
            notasi-syntax-error?
            notasi-syntax-error-kind
            notasi-syntax-error-file
            notasi-syntax-error-line
            notasi-syntax-error-part
            notasi-syntax-error-time
            notasi-syntax-error-uses))

;;; ------------------------------------------------------------------
;;; The condition type

(define &notasi-syntax-error
  (make-exception-type '&notasi-syntax-error &error
                       '(kind file line part time uses)))

(define make-notasi-syntax-error
  (record-constructor &notasi-syntax-error))

(define notasi-syntax-error?
  (exception-predicate &notasi-syntax-error))

(define-syntax-rule (define-field-accessors (accessor field) ...)
  (begin
    (define accessor
      (exception-accessor &notasi-syntax-error
                          (record-accessor &notasi-syntax-error 'field)))
    ...))

(define-field-accessors
  (notasi-syntax-error-kind kind)
  (notasi-syntax-error-file file)
  (notasi-syntax-error-line line)
  (notasi-syntax-error-part part)
  (notasi-syntax-error-time time)
  (notasi-syntax-error-uses uses))

;;; The file being read, or #f for a string or port.  Set once per read,
;;; so error reports don't need it passed through every check.
(define current-source-file (make-parameter #f))

(define (raise-syntax-error kind line part time uses fmt args)
  "Raise a &notasi-syntax-error of KIND at LINE (1-based, or #f) in the
current source file, for PART at TIME (pulses, or #f) through the
pattern USES, with a message built from FMT and ARGS."
  (let ((file (current-source-file)))
    (raise-exception
     (make-exception
      (make-notasi-syntax-error kind file line part time uses)
      (make-exception-with-message
       (format #f "~a~@[:~a~]: ~?" (or file "<string>") line fmt args))))))

(define (syntax-error kind line fmt . args)
  "Raise a &notasi-syntax-error of KIND at LINE, not tied to a part."
  (raise-syntax-error kind line #f #f '() fmt args))

(define (mixed-number x)
  "X as a musician writes it: 3/2 is \"1 1/2\"."
  (let* ((whole (floor x))
         (rest (- x whole)))
    (string-append (number->string whole)
                   (if (zero? rest) "" (string-append " " (number->string rest))))))

;;; The piece's meter while its parts are read: (CYCLE . PICKUP), or #f
;;; without a colotomy.  Positions in messages are written with it.
(define current-meter (make-parameter #f))

(define (time->text time)
  "TIME as a position: \"cycle C, pulse P\" with a colotomy (the pickup
is cycle 0), else \"pulse P\" (TIME 0 is pulse 1), fractions as mixed
numbers: \"pulse 2 1/2\"."
  (match (current-meter)
    (#f (string-append "pulse " (mixed-number (+ time 1))))
    ((cycle . pickup)
     (let* ((t (- time pickup))
            (c (floor (/ t cycle))))
       (string-append "cycle " (number->string (+ c 1))
                      ", pulse " (mixed-number (+ (- t (* c cycle)) 1)))))))

(define (part-error kind line part time fmt . args)
  "Raise a &notasi-syntax-error of KIND about PART at TIME (pulses, or
#f).  The message names the part and, when given, the pulse."
  (raise-syntax-error kind line part time '()
                      (string-append "part `~a'~@[, ~a~]: " fmt)
                      (cons* part (and time (time->text time)) args)))

;;; ------------------------------------------------------------------
;;; Step 1: read forms

(define (read-error? e)
  ;; exception-kind returns '%exception for conditions with no kind.
  (eq? (exception-kind e) 'read-error))

(define (with-notation-read-options thunk)
  "Call THUNK with Guile's `keywords' and `r7rs-symbols' read options
off, so that `:key', `|' and `||' read as ordinary symbols, and restore
the caller's read options afterwards, also when THUNK raises."
  (let ((saved (read-options)))
    (dynamic-wind
      (lambda ()
        (read-set! keywords #f)
        (read-disable 'r7rs-symbols))
      thunk
      (lambda () (read-options saved)))))

(define (read-forms port)
  "Read every datum from PORT.  Return a list of (DATUM . LINE), with
1-based lines: a list's own line, or for an atom the line where it ends."
  (with-notation-read-options (lambda () (read-all-forms port))))

(define (read-all-forms port)
  (define (next)
    (guard (e ((read-error? e)
               (syntax-error 'read-error (1+ (port-line port))
                             "cannot read the notation (~a)"
                             (exception-message-text e))))
      (read port)))
  (let loop ((forms '()))
    (let ((datum (next)))
      (if (eof-object? datum)
          (reverse forms)
          (loop (cons (cons datum (datum-line datum port)) forms))))))

(define (call-with-source-file path proc)
  "Call PROC with a port open on PATH.  The port is named PATH exactly,
so Guile's own read errors name the file as the user wrote it, not
relative to some %load-path entry."
  (call-with-input-file path
    (lambda (port)
      (set-port-filename! port path)
      (proc port))))

(define (datum-line datum port)
  (match (and (pair? datum) (source-property datum 'line))
    ((? integer? line) (1+ line))
    (_ (1+ (port-line port)))))

(define (exception-message-text e)
  "The text of Guile's read error E, with its format arguments applied."
  (match (exception-args e)
    ((_ fmt args . _) (apply format #f fmt (or args '())))
    (_ "read error")))

;;; ------------------------------------------------------------------
;;; Step 2: dispatch

(define known-heads
  '(piece use scale strokes instrument colotomy pattern part section score))

;;; Known forms that later slices of iteration 2 build.
(define not-yet-heads '())

(define (check-form form)
  "Raise an error unless FORM, a (DATUM . LINE) pair, is a proper list
with a known head symbol."
  (match form
    (((? pair? datum) . line)
     (unless (list? datum)
       (syntax-error 'improper-form line
                     "a form contains a lone `.'; use `-' for a rest"))
     (when (eq? (car datum) 'group)
       (syntax-error 'group-outside-score line
                     "a group is written inside a score: (score NAME (group \"LABEL\" PART ...))"))
     (unless (memq (car datum) known-heads)
       (syntax-error 'unknown-form line "unknown form `~s'" (car datum))))
    ((datum . line)
     (syntax-error 'unknown-form line "~s is not a form" datum))))

;;; ------------------------------------------------------------------
;;; Step 3: the piece forms (ADR 0071): at least one, anywhere after the
;;; templates; with several, each named, and no name twice

(define (piece-form? form)
  (eq? (car (car form)) 'piece))

(define (find-piece-forms forms)
  "Return the `piece' forms of FORMS, (DATUM . LINE) each, in file order,
after parsing each one's name and title (step 4): at least one; with
several, every one named (`unnamed-piece') and no name twice
(`duplicate-definition')."
  (match (filter piece-form? forms)
    (() (syntax-error 'missing-piece #f "no (piece TITLE ...) form"))
    ((only) (parse-piece-form only) (list only))
    ((first second . _)
     (=> next)
     (let ((piece-forms (filter piece-form? forms)))
       (for-each parse-piece-form piece-forms)
       (match (find (lambda (form) (not (piece-form-name form))) piece-forms)
         (#f #t)
         (unnamed
          (syntax-error 'unnamed-piece
                        (cdr (if (eq? unnamed first) second unnamed))
                        "a file with several pieces names each one: (piece NAME \"Title\" ...)")))
       (fold (lambda (form seen)
               (let ((name (piece-form-name form)))
                 (when (memq name seen)
                   (syntax-error 'duplicate-definition (cdr form)
                                 "`~a' is already defined in this file" name))
                 (cons name seen)))
             '() piece-forms)
       piece-forms))))

;;; ------------------------------------------------------------------
;;; Step 4: options, written `:key value' (ADR 0026)

(define (key? x)
  "Is X an option key: a symbol of `:' followed by a letter?"
  (and (symbol? x)
       (let ((s (symbol->string x)))
         (and (> (string-length s) 1)
              (char=? (string-ref s 0) #\:)
              (char-alphabetic? (string-ref s 1))))))

(define (key-name key)
  (string->symbol (substring (symbol->string key) 1)))

(define (list-line datum fallback)
  "The 1-based line of DATUM if it is a list read with a position, else
FALLBACK.  Atoms carry no position."
  (match (and (pair? datum) (source-property datum 'line))
    ((? integer? line) (1+ line))
    (_ fallback)))

(define (split-options items line)
  "Split ITEMS into (OPTIONS . BODY): the leading `:key value' pairs, as
a list of (KEY . VALUE) in order, and the rest.  A key with no value is
a `bad-option' at LINE."
  (let loop ((items items) (options '()))
    (match items
      (((? key? key))
       (syntax-error 'bad-option line "option `~a' needs a value" key))
      (((? key? key) (? key? next) . _)
       (syntax-error 'bad-option line
                     "option `~a' needs a value, but `~a' follows it" key next))
      (((? key? key) value . rest)
       (loop rest (cons (cons key value) options)))
      (body (cons (reverse options) body)))))

(define (reject-keys body line)
  "Raise `option-after-body' if a key appears in BODY: options come
before the body."
  (match (find key? body)
    (#f #t)
    (key (syntax-error 'option-after-body line
                       "option `~a' comes after the music; options go first"
                       key))))

(define (check-options options spec form-word line)
  "Check OPTIONS, a list of (KEY . VALUE), against SPEC, a list of
(NAME VALID? . WHAT-IT-MUST-BE).  Return an alist from NAME to value.
BAD, when given, is called instead of `bad-option' for a wrong value."
  (reverse
   (fold (match-lambda*
           (((key . value) seen)
            (let ((name (key-name key)))
              (match (assq name spec)
                (#f (syntax-error 'unknown-option line
                                  "~a has no option `~a'" form-word key))
                ((_ valid? . what)
                 (when (assq name seen)
                   (syntax-error 'duplicate-option line
                                 "option `~a' given twice" key))
                 (unless (valid? value)
                   (syntax-error 'bad-option line "`~a' must be ~a, not ~s"
                                 key what value))
                 (acons name value seen))))))
         '() options)))

(define (positive-whole-number? x)
  (and (exact-integer? x) (positive? x)))

;;; The options a form accepts: (NAME VALID? . WHAT-IT-MUST-BE).
(define piece-info-keys
  ;; Information about the piece (01): strings, kept as written, never
  ;; printed.
  '(composer composition-year transcriber transcription-year source
    contributor contribution-year performer remarks))

(define piece-options
  `((colotomy ,(lambda (v) (and (symbol? v) (not (key? v)))) . "a colotomy's name")
    ;; A list is checked as (from-end P) by `piece-meter' (`bad-pickup').
    (pickup ,(lambda (v) (or (and (number? v) (exact? v)) (list? v)))
            . "a whole number of pulses, or (from-end P)")
    ,@(map (lambda (key) `(,key ,string? . "a string")) piece-info-keys)))

(define (information options)
  "The piece information among OPTIONS, the piece form's checked options,
as (KEY . STRING) in the order written."
  (filter (lambda (option) (memq (car option) piece-info-keys)) options))

(define part-options
  `((instrument ,(lambda (v) (and (symbol? v) (not (key? v)))) . "an instrument's name")
    (name ,(lambda (v) (and (symbol? v) (not (key? v)))) . "a name")))

(define (piece-name-symbol? x)
  (and (symbol? x) (not (key? x))))

(define (piece-form-name form)
  "The name of the `piece' FORM, a symbol before its title, or #f."
  (match form
    ((('piece (? piece-name-symbol? name) . _) . _) name)
    (_ #f)))

(define (piece-form-items form)
  "The `piece' FORM's items after its name, if any: its title, options
and body."
  (match form
    ((('piece (? piece-name-symbol?) . items) . _) items)
    ((('piece . items) . _) items)))

(define (parse-piece-form form)
  "The title and options of the `piece' form FORM, a (DATUM . LINE), as
(TITLE . OPTIONS), OPTIONS an alist.  An optional NAME may come before
the title (ADR 0071).  The items after the options are the piece's body
(ADR 0073), checked with the piece's parts."
  (match (piece-form-name form)
    ((? symbol? name)
     (when (string-index (symbol->string name) #\_)
       (syntax-error 'bad-form (cdr form)
                     "a piece's name can't contain `_': its default score is drawn to FILE_~a (ADR 0040); use `-'"
                     name)))
    (#f #t))
  (match (cons (cons 'piece (piece-form-items form)) (cdr form))
    ((('piece (? string? title) . items) . line)
     (match (split-options items line)
       ((options . body)
        (reject-keys body line)
        (cons title (check-options options piece-options "a piece" line)))))
    ((_ . line)
     (syntax-error 'bad-title line
                   "the piece needs a title string: (piece \"Title\" ...), or (piece NAME \"Title\" ...)"))))

(define (piece-body form)
  "The body of the well-formed `piece' FORM: the items after its title
and options."
  (match (piece-form-items form)
    ((_ . items)
     (cdr (split-options items (cdr form))))))

;;; ------------------------------------------------------------------
;;; Selecting forms

(define (form-head form)
  (car (car form)))

(define (forms-with-heads forms heads)
  "The forms in FORMS, a list of (DATUM . LINE), whose head is in HEADS,
in file order."
  (filter (lambda (form) (memq (form-head form) heads)) forms))

(define (location line)
  (make-source-location (current-source-file) line))

(define (check-not-implemented forms)
  "Raise `not-implemented' at the first form that a later slice builds."
  (match (forms-with-heads forms not-yet-heads)
    (() #t)
    ((((head . _) . line) . _)
     (syntax-error 'not-implemented line
                   "the `~a' form is not supported yet" head))))

;;; ------------------------------------------------------------------
;;; Item 6: the shape and options of scale, strokes, instrument and part
;;; forms

(define definition-heads
  '(scale strokes instrument colotomy pattern part section score))

(define (note-name? x)
  (and (symbol? x) (not (key? x))))

(define (check-set-shape form)
  "A `scale' or `strokes' FORM: a name, no options, then its pitches."
  (match form
    (((head (? note-name?) . items) . line)
     (match (split-options items line)
       ((() . ()) (bad-set-form head line))
       ((() . pitches) (reject-keys pitches line))
       ((options . _)
        (check-options options '()
                       (if (eq? head 'scale) "a scale" "a stroke set") line))))
    (((head . _) . line) (bad-set-form head line))))

(define (bad-set-form head line)
  (if (eq? head 'scale)
      (syntax-error 'bad-form line
                    "a scale needs a name and its pitches: (scale NAME PITCH ...)")
      (syntax-error 'bad-form line
                    "a stroke set needs a name and its strokes: (strokes NAME STROKE ...)")))

(define (split-part form)
  "The (INSTRUMENT OPTIONS . TOKENS) of a well-formed `part' FORM, written
(part :instrument INSTRUMENT :name NAME TOKEN ...) (ADR 0038)."
  (match form
    ((('part . items) . line)
     (match (split-options items line)
       ((options . tokens)
        (let ((options (check-options options part-options "a part" line)))
          (cons* (assq-ref options 'instrument) options tokens)))))))

(define (check-part-shape form)
  "A `part' FORM, at the top level or in a colotomy: options with
:instrument, then its music."
  (match form
    ((('part . items) . line)
     (match (split-options items line)
       ((options . body)
        (let ((options (check-options options part-options "a part" line)))
          (unless (assq 'instrument options)
            (match body
              (((? note-name? old) . _)
               (syntax-error 'missing-option line
                             "a part names its instrument with :instrument: write `(part :instrument ~a ...)'"
                             old))
              (_
               (syntax-error 'missing-option line
                             "a part needs :instrument: (part :instrument INSTRUMENT TOKEN ...)"))))
          (when (null? body)
            (syntax-error 'bad-form line
                          "a part needs its music: (part :instrument INSTRUMENT TOKEN ...)"))
          (reject-keys body line)))))))

(define (part-form-name form)
  "The name of the `part' FORM: its :name, else its instrument's name."
  (match (split-part form)
    ((instrument options . _) (or (assq-ref options 'name) instrument))))

(define (named-part-form? form)
  (match (split-part form)
    ((_ options . _) (and (assq 'name options) #t))))

(define (colotomy-part-forms form)
  "The parts of a well-formed `colotomy' FORM, as (DATUM . LINE) forms."
  (match form
    ((('colotomy _ _ . parts) . line)
     (map (lambda (part) (cons part (list-line part line))) parts))))

(define (check-colotomy-shape form)
  "A `colotomy' FORM: a name, a cycle length in pulses, no options, then
its parts, each a `part' form (ADR 0038)."
  (match form
    ((('colotomy (? note-name?) (? positive-whole-number?) . items) . line)
     (match (split-options items line)
       ((() . (? pair? parts))
        (reject-keys parts line)
        (fold (lambda (part earlier)
                (match part
                  ((('part . _) . _)
                   (check-part-shape part)
                   (check-part-names part earlier)
                   (cons part earlier))
                  (((_ (? note-name? instrument) . _) . pline)
                   (syntax-error 'bad-form pline
                                 "a colotomy's parts are part forms: write `(part :instrument ~a ...)'"
                                 instrument))
                  ((_ . pline) (bad-colotomy-form pline))))
              '()
              (colotomy-part-forms form)))
       ((() . ()) (bad-colotomy-form line))
       ((options . _) (check-options options '() "a colotomy" line))))
    ((_ . line) (bad-colotomy-form line))))

(define (bad-colotomy-form line)
  (syntax-error 'bad-form line
                "a colotomy needs a name, its length in pulses and its parts: (colotomy NAME LENGTH (part :instrument INSTRUMENT TOKEN ...) ...)"))

(define pattern-options
  `((instrument ,(lambda (v) (and (symbol? v) (not (key? v)))) . "an instrument's name")
    (short ,string? . "a string")
    (long ,string? . "a string")
    (annotation ,string? . "a string")))

(define (pattern-name? x)
  (and (symbol? x)
       (let ((s (symbol->string x)))
         (not (or (string-prefix? ":" s) (string-prefix? "@" s))))))

(define (split-pattern form)
  "The (NAME OPTIONS . TOKENS) of a well-formed `pattern' FORM."
  (match form
    ((('pattern name . items) . line)
     (match (split-options items line)
       ((options . tokens)
        (cons* name (check-options options pattern-options "a pattern" line)
               tokens))))))

(define (check-pattern-shape form)
  (match form
    ((('pattern (? pattern-name?) . items) . line)
     (match (split-pattern form)
       ((_ _ . ())
        (syntax-error 'bad-form line
                      "a pattern needs its music: (pattern NAME :instrument INSTRUMENT TOKEN ...)"))
       ((_ _ . tokens) (reject-keys tokens line))))
    ((_ . line)
     (syntax-error 'bad-form line
                   "a pattern needs a name (not starting with : or @) and its music: (pattern NAME :instrument INSTRUMENT TOKEN ...)"))))

(define (member-form? x)
  (match x
    ((? note-name?) #t)
    (((? note-name?) . items)
     (and (list? items)
          (match (split-member-options items)
            (#f #f)
            (_ #t))))
    (_ #f)))

(define (split-member-options items)
  "A member's options, `:label STRING' and `:show-duration VALUE', each
at most once and in any order, as an alist, or #f.  The value of
:show-duration is checked when the score is built (`bad-option')."
  (let loop ((items items) (seen '()))
    (match items
      (() (reverse seen))
      ((':label (? string? label) . rest)
       (and (not (assq 'label seen))
            (loop rest (acons 'label label seen))))
      ((':show-duration (? (negate key?) value) . rest)
       (and (not (assq 'show-duration seen))
            (loop rest (acons 'show-duration value seen))))
      (_ #f))))

(define (group-form? x)
  "Is X the shape of a group?  Its options are checked with the score's
(check 16), so a key with no value, or a key among the members, passes
here."
  (match x
    (('group (? string?) . items)
     (and (list? items)
          (match (split-options-quietly items)
            (#f #t)
            ((_ . (? pair? members))
             (every (lambda (m) (or (key? m) (member-form? m))) members))
            (_ #f))))
    (_ #f)))

(define (split-options-quietly items)
  "Like `split-options', but #f instead of an error for a key with no
value."
  (let loop ((items items) (options '()))
    (match items
      (((? key?)) #f)
      (((? key?) (? key?) . _) #f)
      (((? key? key) value . rest) (loop rest (cons (cons key value) options)))
      (body (cons (reverse options) body)))))

(define (check-score-shape form)
  "A `score' FORM: a name, options, then its groups."
  (match form
    ((('score (? note-name?) . items) . line)
     (match (split-options items line)
       ((_ . (? pair? groups))
        (reject-keys groups line)
        (for-each (lambda (group)
                    (unless (group-form? group)
                      (syntax-error 'bad-form (list-line group line)
                                    "a group is (group \"LABEL\" :key value ... PART ...), not ~s"
                                    group)))
                  groups))
       (_ (bad-score-form line))))
    ((_ . line) (bad-score-form line))))

(define (bad-score-form line)
  (syntax-error 'bad-form line
                "a score needs a name and its groups: (score NAME :key value ... (group \"LABEL\" PART ...) ...)"))

(define (check-section-shape form)
  "A `section' FORM: a name, then one or more `part' forms (ADR 0073)."
  (match form
    ((('section (? symbol? name) item ..1) . line)
     (=> bad)
     (if (and (not (key? name))
              (every (lambda (item) (and (pair? item) (eq? (car item) 'part)))
                     (cddr (car form))))
         (for-each check-part-shape (section-part-forms form))
         (bad)))
    ((_ . line)
     (syntax-error 'bad-form line
                   "a section is a name and its parts: (section NAME (part :instrument INSTRUMENT TOKEN ...) ...)"))))

(define (section-part-forms form)
  "The `part' forms of a well-formed `section' FORM, as (DATUM . LINE)."
  (match form
    ((('section _ . parts) . line)
     (map (lambda (part) (cons part (list-line part line))) parts))))

(define (check-definition-shape form)
  (match form
    ((('section . _) . _) (check-section-shape form))
    ((('colotomy . _) . _) (check-colotomy-shape form))
    ((('score . _) . _) (check-score-shape form))
    ((('pattern . _) . _) (check-pattern-shape form))
    ((((or 'scale 'strokes) . _) . _) (check-set-shape form))
    ((('instrument (? note-name?) (? note-name?) (? note-name?) ..1) . _) #t)
    ((('part . _) . _) (check-part-shape form))
    ((('instrument . _) . line)
     (syntax-error 'bad-form line
                   "an instrument needs a name, a scale or stroke set, and its notes, and takes no options: (instrument NAME SCALE NOTE ...)"))
))

;;; ------------------------------------------------------------------
;;; Item 7: duplicate definitions.  Scales and stroke sets share one set
;;; of names, since an instrument refers to either; instruments and parts
;;; each have their own.  A part's name is its :name, else its
;;; instrument's name.

(define (namespace head)
  (match head
    ((or 'scale 'strokes) 'scale)
    (other other)))

(define (definition-name form)
  (match form
    ((('part . _) . _) (part-form-name form))
    (((_ name . _) . _) name)))

(define (same-instrument-unnamed? a b)
  "Are the `part' forms A and B on one instrument, one of them without
:name?  Item 13 reports that as `parts-need-names' (ADR 0027)."
  (and (eq? (car (split-part a)) (car (split-part b)))
       (not (and (named-part-form? a) (named-part-form? b)))))

(define (check-duplicates definitions)
  "Raise on the second definition of a name in DEFINITIONS, in file
order.  Two parts on one instrument, one without :name, are left to
item 13."
  (fold (lambda (form seen)
          (let* ((head (form-head form))
                 (key (cons (namespace head) (definition-name form))))
            (match (assoc key seen)
              (#f #t)
              ((_ . earlier)
               (unless (and (eq? head 'part)
                            (same-instrument-unnamed? earlier form))
                 (syntax-error 'duplicate-definition (cdr form)
                               "`~a' is already defined in this file"
                               (definition-name form)))))
            (acons key form seen)))
        '()
        definitions))

(define (check-part-names form earlier)
  "Item 13: the `part' FORM against EARLIER, the part forms before it."
  (when (any (lambda (other) (same-instrument-unnamed? other form)) earlier)
    (syntax-error 'parts-need-names (cdr form)
                  "instrument `~a' has two parts; give them names with :name"
                  (car (split-part form)))))

;;; ------------------------------------------------------------------
;;; Item 5 (step 3): templates.  A definition is (FILE . FORM): the file
;;; it came from (#f for a string or port) and its (DATUM . LINE).

(define template-heads '(scale strokes instrument colotomy pattern use))
(define merged-heads '(scale strokes instrument colotomy pattern))

(define (definition-key form)
  (match form
    (((head name . _) . _) (cons (namespace head) name))))

(define (use-target form)
  "The template a `use' FORM names: a symbol or a string."
  (match form
    ((('use (and target (or (? symbol?) (? string?)))) . _) target)
    ((_ . line)
     (syntax-error 'bad-form line
                   "a use names one template: (use NAME) or (use \"file.nts\")"))))

(define (check-use-forms forms)
  "Item 5.1: every `use' in FORMS comes before the other forms (after
`piece'), then each names one template."
  (let loop ((forms forms) (after-other? #f))
    (match forms
      (() #t)
      ((form . rest)
       (match (form-head form)
         ('piece (loop rest after-other?))
         ('use
          (when after-other?
            (syntax-error 'use-not-first (cdr form)
                          "a use must come before the definitions, parts and scores"))
          (loop rest after-other?))
         (_ (loop rest #t))))))
  (for-each use-target (forms-with-heads forms '(use))))

(define (template-path target dir)
  "The file TARGET names, or #f if there is none.  A name is looked up
as templates/NAME.nts along %load-path; a string is relative to DIR."
  (match target
    ((? symbol?)
     (search-path %load-path
                  (string-append "templates/" (symbol->string target) ".nts")))
    ((? string?)
     ;; Inside the current directory, the path is the string itself, so
     ;; messages show `my-gamelan.nts', not `./my-gamelan.nts'.
     (let ((path (if (or (absolute-file-name? target) (string=? dir "."))
                     target
                     (in-vicinity dir target))))
       (and (file-exists? path)
            (not (file-is-directory? path))
            path)))))

(define (use-template form dir chain table)
  "Item 5.2: the definitions the template named by the `use' FORM makes
visible.  CHAIN holds the canonical paths being loaded; TABLE maps the
canonical path of each template already loaded to its definitions."
  (let* ((line (cdr form))
         (target (use-target form))
         (path (template-path target dir))
         (id (and path (canonicalize-path path))))
    (cond
     ((and id (member id chain))
      (syntax-error 'template-cycle line
                    "template ~s uses itself, through a cycle of uses" target))
     ((not path)
      (match target
        ((? symbol?)
         (syntax-error 'template-not-found line
                       "no template called `~a' (looked for templates/~a.nts)"
                       target target))
        (_ (syntax-error 'template-not-found line
                         "no template file ~s in ~a" target dir))))
     ((hash-ref table id))
     (else
      (let ((definitions (load-template path (cons id chain) table)))
        (hash-set! table id definitions)
        definitions)))))

(define (load-template path chain table)
  "Read the template at PATH and return the definitions it makes visible."
  (parameterize ((current-source-file path))
    (let ((forms (call-with-source-file path read-forms)))
      (for-each check-form forms)
      (match (find (lambda (form) (not (memq (form-head form) template-heads)))
                   forms)
        (#f #t)
        ((datum . line)
         (syntax-error 'not-in-template line
                       "a template holds only scale, strokes, instrument, colotomy, pattern and use forms, not `~a'"
                       (car datum))))
      (check-not-implemented forms)
      (file-definitions forms (dirname path) chain table))))

(define (own-keys forms)
  "The keys of the scales, stroke sets and instruments FORMS define."
  (filter-map (match-lambda
                ((((? symbol? head) (? symbol? name) . _) . _)
                 (and (memq head merged-heads)
                      (cons (namespace head) name)))
                (_ #f))
              forms))

(define (merge-templates lists keys)
  "Item 5.3: join the definitions in LISTS, one list per `use', in
order.  A definition reached twice keeps its first place; one whose key
is in KEYS (defined by the file itself) is dropped; any other name
defined twice is a `template-conflict'."
  (reverse
   (fold (lambda (definition merged)
           (let ((key (definition-key (cdr definition))))
             (cond
              ((memq definition merged) merged)
              ((member key keys) merged)
              ((find (lambda (other)
                       (equal? key (definition-key (cdr other))))
                     merged)
               => (lambda (first) (template-conflict definition first)))
              (else (cons definition merged)))))
         '()
         (concatenate lists))))

(define (template-conflict definition first)
  (match definition
    ((file . ((_ name . _) . line))
     (parameterize ((current-source-file file))
       (syntax-error 'template-conflict line
                     "`~a' is also defined in ~a; two templates used by one file can't define the same name"
                     name (or (car first) "<string>"))))))

(define (file-definitions forms dir chain table)
  "Items 5 to 7 for one file's FORMS: load its templates, check its own
definitions, and return the scales, stroke sets and instruments visible
from it, as definitions in merged order."
  (check-use-forms forms)
  (let* ((lists (map (lambda (form) (use-template form dir chain table))
                     (forms-with-heads forms '(use))))
         (merged (merge-templates lists (own-keys forms)))
         (definitions (forms-with-heads forms definition-heads)))
    (for-each check-definition-shape definitions)
    (check-duplicates definitions)
    (append merged
            (map (lambda (form) (cons (current-source-file) form))
                 (forms-with-heads forms merged-heads)))))

;;; ------------------------------------------------------------------
;;; Item 8: scales and stroke sets

(define (ascii-digit? c)
  (and (char<=? #\0 c) (char<=? c #\9)))

(define (ends-in-digit? name)
  (let ((s (symbol->string name)))
    (and (not (string-null? s))
         (ascii-digit? (string-ref s (1- (string-length s)))))))

(define (alias-list? v)
  (or (note-name? v)
      (and (pair? v) (list? v) (every note-name? v))))

;;; A pitch's options.  A wrong value is a `bad-pitch', not a
;;; `bad-option' (03, "Definitions").
(define pitch-options
  `((alias ,alias-list? . "a name or a list of names")
    (display ,string? . "a string")
    (damped ,string? . "a string")))

(define (reserved-name? name)
  "Is NAME reserved, so no pitch or stroke may take it: `rep', `@',
`text', `octave', or `x' followed by digits, which would read as a
repeat (x2)?"
  (or (memq name '(rep @ text octave))
      (let ((s (symbol->string name)))
        (and (> (string-length s) 1)
             (char=? (string-ref s 0) #\x)
             (string-every (string->char-set "0123456789") s 1)))))

(define (parse-pitch datum set-line)
  "Build a pitch record from DATUM: a name, or (NAME :key value ...).  A
bare name has no position, so it takes SET-LINE, its scale's line."
  (let ((line (list-line datum set-line)))
    (define (bad fmt . args)
      (apply syntax-error 'bad-pitch line fmt args))
    (match datum
      ((? note-name? name)
       (make-pitch name '() (symbol->string name) #f (location line)))
      (((? note-name? name) . items)
       (match (split-options items line)
         ((options . ())
          (for-each (match-lambda
                      ((key . value)
                       (match (assq (key-name key) pitch-options)
                         ((_ valid? . what)
                          (unless (valid? value)
                            (bad "`~a' must be ~a, not ~s" key what value)))
                         (#f #t))))
                    options)
          (let ((opts (check-options options pitch-options "a pitch" line)))
            (make-pitch name
                         (match (assq-ref opts 'alias)
                           (#f '())
                           ((? symbol? a) (list a))
                           (names names))
                         (or (assq-ref opts 'display) (symbol->string name))
                         (assq-ref opts 'damped)
                         (location line))))
         ((_ . (item . _))
          (bad "a pitch is NAME or (NAME :alias A :display \"TEXT\" :damped \"TEXT\"), not ~s"
               datum))))
      (_ (bad "a pitch must be a name or (NAME :key value ...), not ~s" datum)))))

(define (build-scale form)
  "Build a scale record from a `scale' or `strokes' FORM."
  (match form
    (((head name . data) . set-line)
     (let ((pitched? (eq? head 'scale)))
       (let loop ((data data) (used '()) (pitches '()))
         (match data
           (()
            (make-scale name (reverse pitches) pitched? (location set-line)))
           ((datum . rest)
            (let* ((pitch (parse-pitch datum set-line))
                   (line (source-location-line (pitch-location pitch))))
              (for-each
               (lambda (n)
                 (when (reserved-name? n)
                   (syntax-error 'reserved-name line
                                 "`~a' can't name a pitch or stroke: it is reserved"
                                 n)))
               (pitch-names pitch))
              (when pitched?
                (for-each
                 (lambda (n)
                   (when (ends-in-digit? n)
                     (syntax-error 'pitch-ends-in-digit line
                                   "scale `~a': `~a' ends in a digit, which would be read as an octave"
                                   name n)))
                 (pitch-names pitch)))
              (loop rest
                    (fold (lambda (n used)
                            (when (memq n used)
                              (syntax-error 'duplicate-pitch line
                                            "`~a' is used twice in `~a'" n name))
                            (cons n used))
                          used
                          (pitch-names pitch))
                    (cons pitch pitches))))))))))

;;; ------------------------------------------------------------------
;;; Item 9: instruments

(define (name-table scale)
  "An alist from every pitch name and alias of SCALE to its index."
  (append-map (lambda (pitch i)
                (map (lambda (n) (cons n i)) (pitch-names pitch)))
              (scale-pitches scale)
              (iota (length (scale-pitches scale)))))

(define (resolve-note name scale table instrument line)
  "The note record for NAME on INSTRUMENT, whose scale is SCALE."
  (define (canonical i)
    (pitch-name (list-ref (scale-pitches scale) i)))
  (define (unknown)
    (syntax-error 'unknown-note line
                  "instrument `~a': `~a' is not a note of `~a'"
                  instrument name (scale-name scale)))
  (if (scale-pitched? scale)
      (match (split-octave name)
        (#f (if (assq name table)
                (syntax-error 'unknown-note line
                              "instrument `~a': `~a' needs an octave number, e.g. ~a1"
                              instrument name name)
                (unknown)))
        ((pitch . octave)
         (match (assq pitch table)
           (#f (unknown))
           ((_ . i)
            (make-note (symbol-append (canonical i)
                                      (string->symbol (number->string octave)))
                       i octave)))))
      (match (assq name table)
        (#f (unknown))
        ((_ . i) (make-note (canonical i) i #f)))))

(define (pitch<? a b)
  (or (< (note-octave a) (note-octave b))
      (and (= (note-octave a) (note-octave b))
           (< (note-pitch a) (note-pitch b)))))

(define (check-note-order note earlier pitched? instrument line)
  "Check NOTE against EARLIER, the notes before it, latest first."
  (if pitched?
      (match earlier
        ((previous . _)
         (unless (pitch<? previous note)
           (syntax-error 'notes-not-ascending line
                         "instrument `~a': `~a' comes after `~a'; list notes from low to high"
                         instrument (note-name note) (note-name previous))))
        (() #t))
      (when (any (lambda (n) (= (note-pitch n) (note-pitch note))) earlier)
        (syntax-error 'duplicate-note line
                      "instrument `~a': `~a' is listed twice"
                      instrument (note-name note)))))

(define (build-instrument form scales)
  "Build an instrument record from FORM.  SCALES is an alist from name to
scale record."
  (match form
    ((('instrument name scale-name . note-names) . line)
     (let* ((scale (or (assq-ref scales scale-name)
                       (syntax-error 'undefined-scale line
                                     "instrument `~a': no scale or stroke set called `~a'"
                                     name scale-name)))
            (table (name-table scale))
            (notes (fold (lambda (note-name earlier)
                           (let ((note (resolve-note note-name scale table
                                                     name line)))
                             (check-note-order note earlier
                                               (scale-pitched? scale) name line)
                             (cons note earlier)))
                         '()
                         note-names)))
       (make-instrument name scale (list->vector (reverse notes))
                        (location line))))))

;;; ------------------------------------------------------------------
;;; Item 10: parts

(define* (call-with-expansion thunk line name #:key (offset 0))
  "Call THUNK, which expands the music of part NAME at LINE, turning an
&expansion-error into a &notasi-syntax-error.  OFFSET is added to the
error's time: the pulses the music is moved by in the piece."
  (guard (e ((expansion-error? e)
             (let ((time (and=> (expansion-error-time e)
                                (lambda (t) (+ t offset)))))
               (raise-syntax-error
                (expansion-error-kind e)
                (or (expansion-error-line e) line) name
                time (expansion-error-uses e)
                (string-append "part `~a'~@[, ~a~]: ~a")
                (list name (and time (time->text time))
                      (exception-message e))))))
    (thunk)))

;;; The pickup taken from the end, P, while a piece's parts are read, or
;;; #f (03, step 9).
(define current-from-end (make-parameter #f))

(define (take-pickup-from-end p length events spans texts lead line name)
  "A part written as LENGTH pulses of whole cycles, with its pickup of P
pulses taken from its end (03, step 9): its EVENTS in the last P pulses
copied to the front, one still sounding there cut to start at the
pickup's start, and every event, pattern span and free text moved P
pulses later.  Spans and texts aren't copied.  LEAD is the length of a
leading `_' in the written music, which holds the note the pickup ends
with; with none there, it is `hold-without-note' for the part NAME at
LINE.  Return (values EVENTS SPANS TEXTS)."
  (let* ((from (- length p))
         (copies (filter-map
                  (lambda (e)
                    (let ((start (event-start e))
                          (end (+ (event-start e) (event-duration e))))
                      (and (> end from)
                           (let ((cut (max start from))
                                 ;; The note sounding at the end goes on
                                 ;; through the leading `_'.
                                 (held (if (= end length) lead 0)))
                             (make-event (- cut from) (+ (- end cut) held)
                                         (event-notes e))))))
                  events))
         (later (lambda (t) (+ t p))))
    (when (and (positive? lead)
               (not (any (lambda (e)
                           (= (+ (event-start e) (event-duration e)) length))
                         events)))
      (part-error 'hold-without-note line name p
                  "a part cannot start with `_' (hold) when its music ends in silence: the pickup has no note to hold"))
    (values
     (append copies
             (map (lambda (e)
                    (make-event (later (event-start e)) (event-duration e)
                                (event-notes e)))
                  events))
     (map (lambda (s)
            (make-pattern-span (pattern-span-pattern s) (pattern-span-short s)
                               (pattern-span-long s)
                               (pattern-span-annotation s)
                               (later (pattern-span-start s))
                               (later (pattern-span-end s))
                               (pattern-span-depth s)))
          spans)
     (map (lambda (t)
            (make-free-text (later (free-text-start t)) (free-text-length t)
                            (free-text-text t)))
          texts))))

(define current-patterns (make-parameter '()))

(define (build-part form instruments check-name)
  "Build a part record from FORM.  INSTRUMENTS is an alist from name to
instrument record; CHECK-NAME checks the part's name against the parts
before it, after its instrument and before its tokens.  Return
(PART . STEPS), STEPS being its written length."
  (match form
    ((('part . _) . line)
     (let* ((split (split-part form))
            (instrument-name (car split))
            (name (or (assq-ref (cadr split) 'name) instrument-name))
            (tokens (cddr split))
            (instrument
            (or (assq-ref instruments instrument-name)
                (part-error 'undefined-instrument line name #f
                            "no instrument called `~a'" instrument-name))))
       (check-name)
       (part-from-tokens name instrument tokens line)))))

(define (part-from-tokens name instrument tokens line)
  "Expand TOKENS, the music of the part NAME on INSTRUMENT written at
LINE, in the piece's meter, taking the pickup from the end when the
piece does.  Return (PART . STEPS), STEPS being its written length."
  ;; With a pickup taken from the end, a leading `_' holds the note the
  ;; pickup ends with (03, step 9).
  (define lead-hold? (and=> (current-from-end) positive?))
  (call-with-values
      (lambda ()
        (call-with-expansion
         (lambda ()
           (match (current-meter)
             (#f (expand-part tokens instrument
                              #:patterns (current-patterns)))
             ((cycle . pickup)
              ;; With (from-end P), `||' is checked against the
              ;; written cycles, before the pickup is taken.
              (expand-part tokens instrument
                           #:cycle cycle
                           #:pickup (if (current-from-end) 0 pickup)
                           #:patterns (current-patterns)
                           #:lead-hold? lead-hold?))))
         line name #:offset (or (current-from-end) 0)))
    (lambda* (events written spans texts #:optional (lead 0))
      (let-values (((events spans texts)
                    (match (current-from-end)
                      (#f (values events spans texts))
                      (p (take-pickup-from-end p written events
                                               spans texts lead
                                               line name)))))
        (cons (make-part name instrument events 'written spans texts
                         (location line))
              written)))))

;;; ------------------------------------------------------------------
;;; Sections and the piece's body (ADR 0073; 03, "Step 9, sections")

(define (body-repeat-count head)
  "The N of a repeat in the body headed HEAD: `rep' (N follows), `xN'
(its digits), else #f."
  (match head
    ('rep 'rep)
    ((? symbol?)
     (let ((s (symbol->string head)))
       (and (> (string-length s) 1)
            (char=? (string-ref s 0) #\x)
            (string-every (string->char-set "0123456789") s 1)
            (string->number (substring s 1)))))
    (_ #f)))

(define (body-section-uses body sections line)
  "The section names BODY plays, in order, its repeats written out.
SECTIONS is an alist from a section's name to its form; LINE is the
piece's."
  (append-map
   (lambda (token)
     (match token
       ((? symbol? name)
        (if (assq name sections)
            (list name)
            (syntax-error 'undefined-section line
                          "there is no section called `~a'" name)))
       (((= body-repeat-count (? identity count)) . items)
        (let ((list-at (list-line token line)))
          (match (cons count items)
            (((? exact-integer? n) . (? pair? body))
             (=> bad)
             (if (and (positive? n) (list? body))
                 (concatenate (make-list n (body-section-uses body sections line)))
                 (bad)))
            (('rep (? exact-integer? n) . body)
             (=> bad)
             (if (and (positive? n) (pair? body) (list? body))
                 (concatenate (make-list n (body-section-uses body sections line)))
                 (bad)))
            (_ (syntax-error 'bad-rep list-at
                             "a repeat in the body is (xN SECTION ...) or (rep N SECTION ...), N a whole number above zero: ~s"
                             token)))))
       (_ (syntax-error 'bad-body line
                        "the piece's body holds only section names, (xN ...) and (rep N ...), not ~s"
                        token))))
   body))

(define (sectioned-parts uses sections instruments)
  "Build the piece's parts from USES, the section names its body plays in
order (03, \"Step 9, sections\").  Each section is checked at its first
use: its parts' names and instruments, and their lengths, measured where
the section is used.  Then each part, in order of first appearance, is
one line: its music in each section that has it, and a rest as long as
the section in each that doesn't.  Return a list of (PART . LENGTH)."
  ;; A piece with a body has no written pickup: none, or one taken from
  ;; the end after the music is built, so sections are measured from 0.
  (define (measure tokens instrument offset line name)
    (call-with-expansion
     (lambda ()
       (match (current-meter)
         (#f (expand-section-part tokens instrument #:offset offset
                                  #:patterns (current-patterns)))
         ((cycle . _)
          (expand-section-part tokens instrument #:offset offset
                               #:cycle cycle #:pickup 0
                               #:patterns (current-patterns)))))
     line name #:offset (or (current-from-end) 0)))
  ;; Walk the uses: LENGTHS maps a section to its length; PARTS maps a
  ;; part's name to (INSTRUMENT SECTION . FIRST-FORM), in order of
  ;; first appearance (reversed).
  (let loop ((todo uses) (offset 0) (lengths '()) (parts '()))
    (match todo
      (()
       (let ((total (fold + 0 (map (lambda (name) (assq-ref lengths name))
                                   uses))))
         (map (match-lambda
                ((name instrument _ . first-form)
                 (let ((tokens
                        (append-map
                         (lambda (section)
                           (match (find (lambda (form)
                                          (eq? (part-form-name form) name))
                                        (section-part-forms
                                         (assq-ref sections section)))
                             (#f (rest-tokens (assq-ref lengths section)))
                             (form (list (make-segment (cddr (split-part form))
                                                       (cdr form))))))
                         uses)))
                   (match (part-from-tokens name instrument tokens
                                            (cdr first-form))
                     ((part . _) (cons part total))))))
              (reverse parts))))
      ((section . rest)
       (match (assq section lengths)
         ((_ . length) (loop rest (+ offset length) lengths parts))
         (#f
          (let check ((forms (section-part-forms (assq-ref sections section)))
                      (done '()) (parts parts) (first #f))
            (match forms
              (()
               (let ((length (cadr first)))
                 (check-section-cycles section length (car first) (cddr first))
                 (loop rest (+ offset length) (acons section length lengths)
                       parts)))
              ((form . more)
               (check-part-names form done)
               (match (split-part form)
                 ((written-instrument _ . tokens)
                  (let* ((line (cdr form))
                         (name (part-form-name form))
                         (instrument
                          (or (assq-ref instruments written-instrument)
                              (part-error 'undefined-instrument line name #f
                                          "no instrument called `~a'"
                                          written-instrument)))
                         (parts
                          (match (assq name parts)
                            (#f (acons name (cons* instrument section form)
                                       parts))
                            ((_ other other-section . _)
                             (unless (eq? other instrument)
                               (part-error 'part-on-two-instruments line name #f
                                           "is on `~a' in section `~a', but on `~a' in section `~a'; a part keeps one instrument"
                                           (instrument-name instrument) section
                                           (instrument-name other) other-section))
                             parts)))
                         (length (measure tokens instrument offset line name)))
                    (match first
                      (#f #t)
                      ((first-name first-length . _)
                       (unless (= length first-length)
                         (part-error 'unequal-length line name #f
                                     "lasts ~a pulses, but part `~a' lasts ~a; every part of section `~a' must have the same length"
                                     length first-name first-length section))))
                    (check more (cons form done) parts
                           (or first (cons* name length line)))))))))))))))

(define (check-piece-body body section-forms options from-end? part-forms
                          line)
  "Checks 13 for a piece with BODY: its pickup is (from-end P) or none
(`pickup-needs-from-end'), its body plays only sections
(`bad-body', `undefined-section', `bad-rep'), and it has no parts at
the top level (`part-outside-section').  Return the section names the
body plays, in order, or #f for a piece with no body."
  (and (pair? body)
       (let ((pickup (assq-ref options 'pickup)))
         (when (and pickup (not from-end?))
           (syntax-error 'pickup-needs-from-end line
                         "a piece with sections takes its pickup from the end: write :pickup (from-end ~a), and write the sections as whole cycles"
                         pickup))
         (let ((uses (body-section-uses
                      body
                      (map (lambda (form) (cons (cadr (car form)) form))
                           section-forms)
                      line)))
           (match part-forms
             (() uses)
             ((form . _)
              (part-error 'part-outside-section (cdr form)
                          (part-form-name form) #f
                          "a piece with sections takes its parts from them; put this part in a section")))))))

(define (rest-tokens length)
  "A rest of LENGTH pulses, as part tokens: `-:LENGTH', or none."
  (if (zero? length)
      '()
      (list (string->symbol (string-append "-:" (number->string length))))))

(define (check-section-cycles section length first-name line)
  "With a colotomy, a section is whole cycles (03, step 10), checked at
its first part, at LINE."
  (match (current-meter)
    (#f #t)
    ((cycle . _)
     (unless (integer? (/ length cycle))
       (part-error 'incomplete-cycle line first-name #f
                   "section `~a' lasts ~a pulses, which is not a whole number of ~a-pulse cycles"
                   section length cycle)))))

;;; ------------------------------------------------------------------
;;; Item 11: patterns, checked where they are defined

(define (build-pattern form instruments patterns)
  "Build (PATTERN . TOKENS) from FORM, checking its body against its
instrument.  PATTERNS is an alist of every pattern, from name to
(PATTERN . TOKENS), for the instruments of the patterns it uses."
  (match (split-pattern form)
    ((name options . tokens)
     (let* ((line (cdr form))
            (instrument-name
             (or (assq-ref options 'instrument)
                 (syntax-error 'missing-option line
                               "pattern `~a' needs :instrument, the instrument it is written for"
                               name)))
            (instrument
             (or (assq-ref instruments instrument-name)
                 (syntax-error 'undefined-instrument line
                               "pattern `~a': no instrument called `~a'"
                               name instrument-name)))
            (short (or (assq-ref options 'short) (symbol->string name))))
       (guard (e ((expansion-error? e)
                  (raise-syntax-error
                   (expansion-error-kind e)
                   (or (expansion-error-line e) line) #f
                   (expansion-error-time e) (expansion-error-uses e)
                   "pattern `~a'~@[, at ~a~]: ~a"
                   (list name
                         (and (expansion-error-time e)
                              (mixed-number (expansion-error-time e)))
                         (exception-message e)))))
         (check-pattern tokens instrument #:patterns patterns))
       (cons (make-pattern name instrument short
                           (or (assq-ref options 'long) short)
                           (assq-ref options 'annotation)
                           (location line))
             tokens)))))

(define (pattern-shadows definitions instruments)
  "For checking patterns where they are defined: an alist from each
pattern's name to (PATTERN . TOKENS), for those whose instrument is
known, so a pattern used inside another can be checked for its
instrument and measured."
  (filter-map (match-lambda
                ((file . form)
                 (match (split-pattern form)
                   ((name options . tokens)
                    (let ((instrument (assq-ref instruments
                                                (assq-ref options 'instrument))))
                      (and instrument
                           (cons name
                                 (cons (make-pattern name instrument "" "" #f
                                                     (make-source-location
                                                      file (cdr form)))
                                       tokens))))))))
              definitions))

;;; ------------------------------------------------------------------
;;; Item 10: colotomies

(define (repeat-events events length times)
  "EVENTS, LENGTH pulses of music, played TIMES times in a row."
  (append-map (lambda (i)
                (map (lambda (e)
                       (make-event (+ (event-start e) (* i length))
                                   (event-duration e) (event-notes e)))
                     events))
              (iota times)))

(define (build-colotomy form instruments)
  "Build a colotomy record from FORM, each part written out over one
cycle.  INSTRUMENTS is an alist from name to instrument record."
  (match form
    ((('colotomy name cycle . parts) . line)
     (make-colotomy
      name cycle 'kempli
      (map (lambda (part-form)
             (match (split-part part-form)
               ((instrument-name options . tokens)
              (let* ((part-name (or (assq-ref options 'name) instrument-name))
                     (instrument
                     (or (assq-ref instruments instrument-name)
                         (part-error 'undefined-instrument line part-name #f
                                     "no instrument called `~a'"
                                     instrument-name))))
                (match (call-with-expansion
                        (lambda () (expand-tokens tokens instrument))
                        line part-name)
                  ((events . length)
                   (unless (and (positive? length)
                                (integer? (/ cycle length)))
                     (part-error 'colotomy-part-length line part-name #f
                                 "lasts ~a pulses, which doesn't divide colotomy `~a''s cycle of ~a"
                                 length name cycle))
                   (make-part part-name instrument
                              (repeat-events events length (/ cycle length))
                              'colotomy '() '() (location line))))))))
           (colotomy-part-forms form))
      (location line)))))

(define (piece-meter title+options colotomies line)
  "Item 12: the piece's colotomy and pickup, as (COLOTOMY PICKUP
FROM-END?), COLOTOMY #f without one, FROM-END? true when the pickup is
taken from the end of the music, `(from-end P)' (03, step 9)."
  (let* ((options (cdr title+options))
         (name (assq-ref options 'colotomy))
         (pickup (assq-ref options 'pickup))
         (colotomy (and name
                        (or (assq-ref colotomies name)
                            (syntax-error 'undefined-colotomy line
                                          "no colotomy called `~a'" name)))))
    (when (and pickup (not colotomy))
      (syntax-error 'no-colotomy line
                    ":pickup counts pulses before a gong cycle, but the piece has no :colotomy"))
    (define (in-cycle? p)
      (and (exact-integer? p) (<= 0 p (colotomy-length colotomy))))
    (match pickup
      (#f (list colotomy 0 #f))
      (('from-end (? in-cycle? p)) (list colotomy p #t))
      ((? list?)
       (syntax-error 'bad-pickup line
                     ":pickup (from-end P) needs P, a whole number of pulses from 0 to ~a (one cycle), not ~s"
                     (colotomy-length colotomy) pickup))
      ((? in-cycle?) (list colotomy pickup #f))
      (_ (syntax-error 'bad-pickup line
                       ":pickup must be a whole number of pulses from 0 to ~a (one cycle), not ~a"
                       (colotomy-length colotomy) pickup)))))

;;; ------------------------------------------------------------------
;;; Item 11: parts have equal length

(define (check-whole-cycles parts length colotomy pickup)
  "With a colotomy, the piece is its pickup plus whole cycles."
  (when (and colotomy (pair? parts)
             (not (integer? (/ (- length pickup)
                               (colotomy-length colotomy)))))
    (let ((first (car parts)))
      (if (zero? pickup)
          (part-error 'incomplete-cycle
                      (source-location-line (part-location first))
                      (part-name first) #f
                      "the piece lasts ~a pulses, which is not a whole number of ~a-pulse cycles"
                      length (colotomy-length colotomy))
          (part-error 'incomplete-cycle
                      (source-location-line (part-location first))
                      (part-name first) #f
                      "the piece lasts ~a pulses, which is not the pickup of ~a plus whole ~a-pulse cycles"
                      length pickup (colotomy-length colotomy))))))

(define (check-equal-lengths parts+lengths)
  "PARTS+STEPS is a list of (PART . STEPS) in file order.  Return the
piece length: the common step count, or 0 with no parts."
  (match parts+lengths
    (() 0)
    (((first . length) . others)
     (for-each
      (match-lambda
        ((part . written)
         (unless (= written length)
           (part-error 'unequal-length
                       (source-location-line (part-location part))
                       (part-name part) #f
                       "lasts ~a pulses, but part `~a' lasts ~a; every part must have the same length"
                       written (part-name first) length))))
      others)
     length)))

;;; ------------------------------------------------------------------
;;; Item 15 (step 11): generated parts

;;; The kempli a piece gets when it defines none.  Its timekeeper is in
;;; the music but never printed.
(define built-in-kempli
  (make-instrument
   'kempli
   (make-scale 'kempli-strokes (list (make-pitch 'K '() "K" #f #f)) #f #f)
   (vector (make-note 'K 0 #f))
   #f))

(define (clip-events events from length)
  "EVENTS shifted to start at FROM, cut to the piece's [0, LENGTH)."
  (filter-map (lambda (e)
                (let ((start (max 0 (+ from (event-start e))))
                      (end (min length (+ from (event-start e)
                                          (event-duration e)))))
                  (and (< start end)
                       (make-event start (- end start) (event-notes e)))))
              events))

(define (lay-colotomy-part part cycle pickup length)
  "PART, one cycle long, laid over the piece so every cycle ends on the
cycle's last pulse: from PICKUP - CYCLE, cycle after cycle."
  (let loop ((from (- pickup cycle)) (events '()))
    (if (>= from length)
        (make-part (part-name part) (part-instrument part) events
                   'colotomy '() '() (part-location part))
        (loop (+ from cycle)
              (append events (clip-events (part-events part) from length))))))

(define (timekeeper instruments length colotomy)
  "The part `kempli': one stroke per pulse, each a pulse long, the last
cut at the piece's end, on the piece's kempli or a built-in one."
  (make-part 'kempli
             (or (assq-ref instruments 'kempli) built-in-kempli)
             (map (lambda (t) (make-event t (min 1 (- length t)) '(0)))
                  (iota (ceiling length)))
             'timekeeper '() '()
             (and colotomy (colotomy-location colotomy))))

(define (generated-parts instruments colotomy pickup length)
  (append
   (if colotomy
       (map (lambda (part)
              (lay-colotomy-part part (colotomy-length colotomy) pickup length))
            (colotomy-parts colotomy))
       '())
   (list (timekeeper instruments length colotomy))))

(define (check-generated-names written generated)
  "A written part can't take a generated part's name."
  (for-each (lambda (part)
              (when (memq (part-name part) (map part-name generated))
                (part-error 'duplicate-definition
                            (source-location-line (part-location part))
                            (part-name part) #f
                            "is a part notasi makes for you (the timekeeper or a colotomy's part); give yours another name, or leave it out")))
            written))

;;; ------------------------------------------------------------------
;;; Item 16 (step 12): scores (ADRs 0031, 0033, 0034)

(define (colour? x)
  (and (string? x)
       (= (string-length x) 7)
       (char=? (string-ref x 0) #\#)
       (string-every char-set:hex-digit x 1)))

(define (palette? v)
  (or (and (symbol? v) (memq v (palette-names)) #t)
      (and (pair? v) (list? v) (every colour? v))))

(define (colors? v)
  (and (list? v)
       (every (match-lambda
                (((? note-name?) (? colour?)) #t)
                (_ #f))
              v)))

(define (length-string? v)
  (and (string? v)
       (regexp-match? (string-match "^[0-9]+(\\.[0-9]+)?(em|pt|mm|cm|in)$" v))))

(define (yes-no? v) (memq v '(yes no)))

(define style-options
  `((show-duration ,yes-no? . "yes or no")
    (note-label ,(lambda (v) (memq v '(none pitch-name pitch-display-name key-number)))
                . "none, pitch-name, pitch-display-name or key-number")
    (note-label-octave ,yes-no? . "yes or no")
    (scheme ,(lambda (v) (eq? v 'by-pitch)) . "a colour scheme: by-pitch")
    (palette ,palette? . "a palette name or a list of \"#rrggbb\" colours")
    (colors ,colors? . "a list of (PITCH \"#rrggbb\")")
    (rows ,(lambda (v) (memq v '(notes parts compact))) . "notes, parts or compact")
    (fill ,(lambda (v) (memq v '(colour none))) . "colour or none")
    (holds ,(lambda (v) (memq v '(none dash))) . "none or dash")
    (labels ,(lambda (v) (memq v '(long short first-long))) . "long, short or first-long")
    (background ,(lambda (v) (memq v '(grid vertical horizontal empty)))
                . "grid, vertical, horizontal or empty")
    (keys ,(lambda (v)
             (match v
               ((or 'used 'all) #t)
               (((or (? note-name?) (? positive-whole-number?))
                 (or (? note-name?) (? positive-whole-number?)))
                #t)
               (_ #f)))
          . "used, all or (LOW HIGH)")
    (row-label-octave ,yes-no? . "yes or no")
    (key-numbers ,yes-no? . "yes or no")
    (row-labels ,(lambda (v) (memq v '(none pitch-name pitch-display-name)))
                . "none, pitch-name or pitch-display-name")
    (display ,(lambda (v)
                (and (list? v)
                     (every (match-lambda
                              (((? note-name?) (? string?)) #t)
                              (_ #f))
                            v)))
             . "a list of (STROKE \"TEXT\")")))

(define score-only-options
  `((piece ,piece-name-symbol? . "a piece's name")
    (title ,string? . "a string")
    (subtitle ,string? . "a string")
    (caption ,string? . "a string")
    (cycle-numbers ,yes-no? . "yes or no")
    (pulse-numbers ,yes-no? . "yes or no")
    (numbering ,(lambda (v) (memq v '(gong-last gong-first))) . "gong-last or gong-first")
    (cycle-label ,string? . "a string")
    (pulse-label ,string? . "a string")
    (font-size ,length-string? . "a length such as \"8pt\"")
    (system-length ,positive-whole-number? . "a whole number of pulses")
    (cell-width ,length-string? . "a length such as \"2em\"")
    (cell-height ,length-string? . "a length such as \"2em\"")
    ;; Positions are checked against the piece by `position->time'.
    (from ,(const #t) . "a position")
    (to ,(const #t) . "a position")
    (breaks ,list? . "a list of positions")))

(define (part-marker-shape? v)
  "Is V a list of (PART :key value ...) entries, PART a part's name?  The
keys and values are checked with the group's members (ADR 0056)."
  (and (list? v)
       (every (match-lambda
                (((? symbol? part) . (? list?)) (not (key? part)))
                (_ #f))
              v)))

(define group-only-options
  `((subtitle ,string? . "a string")
    (short ,string? . "a string")
    (part-marker ,part-marker-shape? . "a list of (PART :key value ...)")
    ;; The annotation row (ADR 0057; 01, "The annotation row").
    (annotation-part ,(lambda (v) (and (symbol? v) (not (key? v)))) . "a part's name")
    (annotation-position ,(lambda (v) (memq v '(above below))) . "above or below")
    (annotation-align ,(lambda (v) (memq v '(left center right))) . "left, center or right")
    (annotation-level ,(lambda (v) (and (exact-integer? v) (>= v 0))) . "a whole number from 0")
    (annotation-text ,(lambda (v) (memq v '(short long annotation))) . "short, long or annotation")
    (annotation-label ,string? . "a string")))

(define annotation-options
  '(annotation-position annotation-align annotation-level annotation-text
    annotation-label))

(define (check-annotation-part own line)
  "An annotation row's other options need :annotation-part (03)."
  (when (and (not (assq 'annotation-part own))
             (any (lambda (name) (assq name own)) annotation-options))
    (syntax-error 'missing-option line
                  "the :annotation-… options describe an annotation row; name the part it shows with :annotation-part")))

(define (group-annotation-setting own members line)
  "A group's annotation row, or #f without :annotation-part, whose part
must be a member of the group (invariant 11); its other options take
their defaults (01)."
  (match (assq-ref own 'annotation-part)
    (#f #f)
    (name
     (let ((member (find (lambda (m) (eq? (part-name (member-part m)) name)) members)))
       (unless member
         (part-error 'bad-option line name #f
                     ":annotation-part: `~a' is not a part of this group" name))
       (make-annotation-row
        (member-part member)
        (or (assq-ref own 'annotation-position) 'below)
        (or (assq-ref own 'annotation-align) 'left)
        (or (assq-ref own 'annotation-level) 0)
        (or (assq-ref own 'annotation-text) 'annotation)
        (match (assq-ref own 'annotation-label)
          ((or #f "") #f)
          (label label)))))))

;;; The keys of a :part-marker entry (ADR 0056; 01, "Telling parts
;;; apart").
(define marker-options
  `((symbol ,(lambda (v) (memq v '(none dot ring cross)))
            . "none, dot, ring or cross")
    (symbol-size ,(lambda (v) (and (real? v) (> v 0) (<= v 1)))
                 . "a number greater than 0 and at most 1")
    (symbol-color ,colour? . "a colour \"#rrggbb\"")
    (border ,colour? . "a colour \"#rrggbb\"")
    (border-width ,length-string? . "a length such as \"1pt\"")))

(define (marker-entry-values name items line)
  "The keys and values of the :part-marker entry for NAME, ITEMS being
its `:key value' list, as an alist, checked against `marker-options': a
mistake is a bad-option at LINE, naming the part (03)."
  (define (bad fmt . args)
    (apply part-error 'bad-option line name #f fmt args))
  (let loop ((items items) (seen '()))
    (match items
      (() seen)
      (((? key? key) value . rest)
       (let ((option (key-name key)))
         (match (assq option marker-options)
           (#f (bad ":part-marker has no key `~a'" key))
           ((_ valid? . what)
            (when (assq option seen)
              (bad ":part-marker: `~a' given twice" key))
            (when (key? value)
              (bad ":part-marker: `~a' needs a value" key))
            (unless (valid? value)
              (bad ":part-marker: `~a' must be ~a, not ~s" key what value))
            (loop rest (acons option value seen))))))
      (((? key? key))
       (bad ":part-marker: `~a' needs a value" key))
      ((item . _)
       (bad ":part-marker: ~s is not a :key" item)))))

(define (check-part-marker-values own line)
  "Check the keys and values of a group's :part-marker entries, with the
group's other options, before its members are read (03)."
  (for-each (match-lambda
              ((name . items) (marker-entry-values name items line)))
            (or (assq-ref own 'part-marker) '())))

(define (group-part-marker-setting own members line)
  "A group's :part-marker as (PART . MARKER) pairs, in the order written:
each entry names a member of the group, once (invariant 11); its values
are checked already.  A missing :symbol is none, other missing keys #f."
  (define (bad name fmt . args)
    (apply part-error 'bad-option line name #f fmt args))
  (let loop ((entries (or (assq-ref own 'part-marker) '())) (done '()) (out '()))
    (match entries
      (() (reverse out))
      (((name . items) . rest)
       (let ((member (find (lambda (m) (eq? (part-name (member-part m)) name)) members)))
         (unless member
           (bad name ":part-marker: `~a' is not a part of this group" name))
         (when (memq name done)
           (bad name ":part-marker: `~a' is marked twice" name))
         (let ((values (marker-entry-values name items line)))
           (loop rest (cons name done)
                 (cons (cons (member-part member)
                             (make-marker (or (assq-ref values 'symbol) 'none)
                                          (assq-ref values 'symbol-size)
                                          (assq-ref values 'symbol-color)
                                          (assq-ref values 'border)
                                          (assq-ref values 'border-width)))
                       out))))))))

(define (score-settings options line)
  (for-each (match-lambda
              ((key . _)
               (when (and (assq (key-name key) group-only-options)
                          (not (assq (key-name key) score-only-options)))
                 (syntax-error 'option-wrong-level line
                               "`~a' is set on a group, not on the score" key))))
            options)
  (check-options options (append score-only-options style-options)
                 "a score" line))

(define (group-settings options line)
  (for-each (match-lambda
              ((key . _)
               (when (and (assq (key-name key) score-only-options)
                          (not (assq (key-name key) group-only-options)))
                 (syntax-error 'option-wrong-level line
                               "`~a' is set on the score, not on a group" key))))
            options)
  (let ((own (check-options options (append group-only-options style-options)
                            "a group" line)))
    (check-part-marker-values own line)
    (check-annotation-part own line)
    own))

(define (setting name own score default)
  "A group's effective setting NAME: its own, else the score's, else
DEFAULT (ADR 0033)."
  (cond ((assq name own) => cdr)
        ((assq name score) => cdr)
        (else default)))

(define (key-on instrument key line)
  "The note of INSTRUMENT that KEY names: a key number, or a note's name
or alias with its octave, as in a part; `bad-option' at LINE if none."
  (let* ((notes (instrument-notes instrument))
         (scale (instrument-scale instrument))
         (found
          (match key
            ((? positive-whole-number? n)
             (and (<= n (vector-length notes)) (vector-ref notes (- n 1))))
            ((? symbol?)
             (match (split-octave key)
               (#f #f)
               ((pitch . octave)
                (let ((i (list-index (lambda (d) (memq pitch (pitch-names d)))
                                     (scale-pitches scale))))
                  (and i
                       (find (lambda (n) (and (= (note-pitch n) i)
                                              (eqv? (note-octave n) octave)))
                             (vector->list notes)))))))
            (_ #f))))
    (or found
        (syntax-error 'bad-option line
                      ":keys: `~a' is not a key of instrument `~a'"
                      key (instrument-name instrument)))))

(define (note-position instrument note)
  (list-index (lambda (n) (eq? (note-name n) (note-name note)))
              (vector->list (instrument-notes instrument))))

(define (group-keys-setting own score-opts rows pitched? instrument line
                            score-line)
  "A group's `keys': used, all, or (LOW . HIGH) note records (04, slice
3).  Written on a stroke, parts or compact group, :keys is an error, and
a range is an error on strokes; inherited, it is ignored there."
  (let ((written (assq-ref own 'keys))
        (inherited (assq-ref score-opts 'keys)))
    (when written
      (cond ((memq rows '(parts compact))
             (syntax-error 'bad-option line
                           ":keys chooses the rows of keys; a group with :rows ~a has none"
                           rows))
            ((and (pair? written) (not pitched?))
             (syntax-error 'bad-option line
                           ":keys (LOW HIGH) names keys, and strokes have no range: write used or all"))))
    (let ((value (or written inherited 'used))
          (value-line (if written line score-line)))
      (cond ((memq rows '(parts compact)) 'used)
            ((pair? value)
             (if pitched?
                 (match value
                   ((low high)
                    (let ((lo (key-on instrument low value-line))
                          (hi (key-on instrument high value-line)))
                      (when (> (note-position instrument lo)
                               (note-position instrument hi))
                        (syntax-error 'bad-option value-line
                                      ":keys: `~a' is above `~a'; write the lower key first"
                                      low high))
                      (cons lo hi))))
                 'used))
            (else value)))))

(define (group-key-numbers-setting own score-opts key-rows? line)
  "Key numbers are for pitched keys on notes rows: written elsewhere,
`yes' is an error; inherited, it is ignored."
  (when (and (eq? (assq-ref own 'key-numbers) 'yes) (not key-rows?))
    (syntax-error 'bad-option line
                  ":key-numbers shows the keys of a pitched instrument, on :rows notes"))
  (and key-rows?
       (eq? (setting 'key-numbers own score-opts 'no) 'yes)))

(define (group-display-setting own score-opts instruments line)
  "A group's own :display, else the score's, as (STROKE . STRING) pairs.
A group's own strokes must be strokes of its instruments."
  (let ((strokes (append-map (lambda (i)
                               (if (scale-pitched? (instrument-scale i))
                                   '()
                                   (map note-name
                                        (vector->list (instrument-notes i)))))
                             instruments)))
    (match (assq 'display own)
      ((_ . pairs)
       (for-each (match-lambda
                   ((stroke _)
                    (unless (memq stroke strokes)
                      (syntax-error 'bad-option line
                                    ":display: `~a' is not a stroke of this group"
                                    stroke))))
                 pairs)
       (map (match-lambda ((stroke text) (cons stroke text))) pairs))
      (#f
       (filter-map (match-lambda
                     ((stroke text) (and (memq stroke strokes)
                                         (cons stroke text))))
                   (or (assq-ref score-opts 'display) '()))))))

(define (make-score-group label subtitle members own score-opts location
                          score-line)
  (let* ((colors (setting 'colors own score-opts '()))
         (rows (setting 'rows own score-opts 'notes))
         (line (source-location-line location))
         (instruments (delete-duplicates
                       (map (compose part-instrument member-part) members) eq?))
         (pitched? (any (compose scale-pitched? instrument-scale) instruments))
         (key-rows? (and pitched? (eq? rows 'notes))))
    (make-group label (or (assq-ref own 'short) label) subtitle
                (setting 'labels own score-opts 'first-long)
                rows
                members
                (setting 'note-label own score-opts 'none)
                (not (eq? (setting 'note-label-octave own score-opts 'yes) 'no))
                (setting 'fill own score-opts 'colour)
                (setting 'holds own score-opts 'none)
                (group-annotation-setting own members line)
                (group-keys-setting own score-opts rows pitched?
                                    (car instruments) line score-line)
                (not (eq? (setting 'row-label-octave own score-opts 'yes) 'no))
                (group-key-numbers-setting own score-opts key-rows? line)
                (setting 'row-labels own score-opts 'pitch-display-name)
                (group-display-setting own score-opts instruments line)
                (group-part-marker-setting own members line)
                (setting 'scheme own score-opts 'by-pitch)
                (setting 'palette own score-opts 'pastel1)
                (map (match-lambda ((pitch colour) (cons pitch colour)))
                     colors)
                (setting 'background own score-opts 'grid)
                location)))

(define (printable-parts parts)
  "PARTS a score may print: all but a timekeeper on the built-in kempli."
  (remove (lambda (part) (eq? (part-instrument part) built-in-kempli))
          parts))

(define (check-group-instruments members line)
  "ADRs 0011 and 0034: one pitched instrument, or only stroke
instruments."
  (match (map member-part members)
    (() #t)
    ((first . others)
     (let ((pitched? (lambda (part)
                       (scale-pitched? (instrument-scale (part-instrument part))))))
       (for-each
        (lambda (part)
           (cond
            ((not (eq? (pitched? part) (pitched? first)))
             (part-error 'pitched-with-strokes line (part-name part) #f
                         "a group holds pitched instruments or gongs and drums, not both; put `~a' in a group of its own"
                         (part-name part)))
            ((and (pitched? part)
                  (not (eq? (part-instrument part) (part-instrument first))))
             (part-error 'mixed-pitched-group line (part-name part) #f
                         "a group can hold one pitched instrument, but this one has `~a' and `~a'; put them in separate groups"
                         (instrument-name (part-instrument first))
                         (instrument-name (part-instrument part))))))
        others)))))

(define (check-group-names group line)
  "A group drawn without boxes needs a note label (invariant 7, ADR 0054):
with :fill none and :note-label none, nothing would be drawn."
  (when (and (eq? (group-fill group) 'none)
             (eq? (group-note-label group) 'none))
    (syntax-error 'needs-note-label line
                  "group `~a' draws no boxes (:fill none), so its notes need a label: give it a :note-label, such as pitch-display-name"
                  (group-label group))))

(define (part-cells group member)
  "Where the notes of MEMBER's part sit in GROUP: (START END POINT? KEY)
for each note, KEY being (INSTRUMENT . INDEX) and END the written end.
On `notes' rows, each note of an event; on compact rows (ADRs 0055,
0060), each event, a chord counting as its lowest key.  A note drawn
one column wide (`show-duration?' #f, ADR 0074) is a POINT? at its
start: every start lies on the score's columns, so its one column
meets only the notes sounding at its start."
  (let ((instrument (part-instrument (member-part member)))
        (point? (not (member-show-duration? member))))
    (append-map
     (lambda (e)
       (let ((start (event-start e))
             (end (+ (event-start e) (event-duration e))))
         (map (lambda (index) (list start end point? (cons instrument index)))
              (match (group-rows group)
                ('compact (list (apply min (event-notes e))))
                (_ (event-notes e))))))
     (part-events (member-part member)))))

(define (cells-overlap? a b)
  "Do the drawn cells A and B, (START END POINT? KEY), share a column?"
  (match (list a b)
    (((s1 e1 #f _) (s2 e2 #f _)) (< (max s1 s2) (min e1 e2)))
    (((s1 _ #t _) (s2 e2 #f _)) (and (<= s2 s1) (< s1 e2)))
    (((s1 e1 #f _) (s2 _ #t _)) (and (<= s1 s2) (< s2 e1)))
    (((s1 _ #t _) (s2 _ #t _)) (= s1 s2))))

(define (same-key? a b)
  (match (list a b)
    (((i1 . n1) (i2 . n2)) (and (eq? i1 i2) (= n1 n2)))))

(define (check-collisions group line)
  "No two notes on one key may share a cell, as drawn, on `notes' and
compact rows, unless they are a unison (the same key, start and written
length), which is drawn once (ADRs 0060, 0074).  The earliest shared time is reported, against
the later of the two parts."
  (unless (eq? (group-rows group) 'parts)
    (let loop ((members (group-members group)) (earlier '()) (found #f))
      (match members
        (()
         (match found
           (#f #t)
           ((time . part)
            (part-error 'notes-collide line (part-name part) time
                        "two parts play this key at once without striking it together; give them groups of their own"))))
        ((member . rest)
         (let* ((part (member-part member))
                (cells (part-cells group member))
                (times (append-map
                        (lambda (a)
                          (filter-map
                           (lambda (b)
                             (match (list a b)
                               (((s1 e1 _ k1) (s2 e2 _ k2))
                                (and (same-key? k1 k2)
                                     (cells-overlap? a b)
                                     ;; A unison: the same key, start
                                     ;; and written length (ADR 0060).
                                     (not (and (= s1 s2) (= e1 e2)))
                                     (max s1 s2)))))
                           earlier))
                        cells))
                (found (if (null? times)
                           found
                           (let ((t (apply min times)))
                             (if (or (not found) (< t (car found)))
                                 (cons t part)
                                 found)))))
           (loop rest (append cells earlier) found)))))))

(define (position->time pos colotomy pickup length numbering line)
  "The time at which the pulse POS starts, as the score prints it: with a
colotomy (CYCLE PULSE), the column under cycle CYCLE marked PULSE in
NUMBERING, the pickup being cycle 0; without one, a pulse number from
1."
  (define (bad)
    (syntax-error 'bad-position line
                  (if colotomy
                      "~s is not a position in this piece: write (CYCLE PULSE), a pulse from 1 to ~a"
                      "~s is not a position in this piece: write a pulse number from 1 to ~a")
                  pos
                  (if colotomy (colotomy-length colotomy) length)))
  (let ((time
         (match (cons colotomy pos)
           ((#f . (? positive-whole-number? n)) (- n 1))
           (((? colotomy? c) (? exact-integer? cycle) (? positive-whole-number? p))
            (let ((n (colotomy-length c)))
              (unless (and (<= p n) (>= cycle 0)) (bad))
              (let ((q (if (eq? numbering 'gong-first)
                           (if (= p 1) n (- p 1))
                           p)))
                (+ pickup (* (- cycle 1) n) (- q 1)))))
           (_ (bad)))))
    (if (and (>= time 0) (< time length))
        time
        (bad))))

(define (score-range opts colotomy pickup length line)
  "The score's FROM, TO and BREAKS, as times: TO is the end of its pulse;
breaks outside the range are dropped."
  (let* ((numbering (or (assq-ref opts 'numbering) 'gong-last))
         (time (lambda (pos)
                 (position->time pos colotomy pickup length numbering line)))
         (from (match (assq 'from opts) (#f 0) ((_ . pos) (time pos))))
         (to (match (assq 'to opts) (#f length) ((_ . pos) (+ (time pos) 1))))
         (breaks (map time (or (assq-ref opts 'breaks) '()))))
    (unless (or (< from to)
                (not (or (assq 'from opts) (assq 'to opts))))
      (syntax-error 'bad-range line
                    "the excerpt must start before it ends: :from comes after :to"))
    (list from to
          (sort (delete-duplicates
                 (filter (lambda (b) (< from b to)) breaks))
                <))))

(define (check-score-display opts groups line)
  "Every stroke in a score's :display is a stroke of one of its groups."
  (for-each
   (match-lambda
     ((stroke _)
      (unless (any (lambda (group)
                     (any (lambda (part)
                            (let ((i (part-instrument part)))
                              (and (not (scale-pitched? (instrument-scale i)))
                                   (memq stroke (map note-name
                                                     (vector->list (instrument-notes i)))))))
                          (group-parts group)))
                   groups)
        (syntax-error 'bad-option line
                      ":display: `~a' is not a stroke of any group of this score"
                      stroke))))
   (or (assq-ref opts 'display) '())))

(define (check-keys group line from to)
  "With a :keys range, every note the group's parts play in [FROM, TO)
must be among the keys shown: `outside-keys' at the earliest."
  (match (group-keys group)
    ((low . high)
     (let* ((part0 (car (group-parts group)))
            (instrument (part-instrument part0))
            (lo (note-position instrument low))
            (hi (note-position instrument high))
            (outside
             (append-map
              (lambda (part)
                (filter-map
                 (lambda (e)
                   (and (< (event-start e) to)
                        (> (+ (event-start e) (event-duration e)) from)
                        (let ((bad (find (lambda (i) (not (<= lo i hi)))
                                         (event-notes e))))
                          (and bad (list (event-start e) part bad)))))
                 (part-events part)))
              (group-parts group))))
       (unless (null? outside)
         (match (car (sort outside (lambda (a b) (< (car a) (car b)))))
           ((time part index)
            (part-error 'outside-keys line (part-name part) time
                        "`~a' is outside the keys shown, `~a' to `~a' (:keys)"
                        (note-name (vector-ref (instrument-notes instrument) index))
                        (note-name low) (note-name high)))))))
    (_ #t)))

(define (build-score form parts title length colotomy pickup)
  "Build a score record from FORM.  PARTS are the parts a score may
print."
  (match form
    ((('score name . items) . line)
     (when (string-index (symbol->string name) #\_)
       (syntax-error 'bad-form line
                     "a score's name can't contain `_': a file drawn from score `~a' would be named PIECE_~a (ADR 0040); use `-'"
                     name name))
     (match (split-options items line)
       ((options . groups)
        (let* ((opts (score-settings options line))
               (range (score-range opts colotomy pickup length line))
               (used '())
               (built
                (map (lambda (group)
                       (let ((gline (list-line group line)))
                         (match group
                           (('group label . gitems)
                            (match (split-options gitems gline)
                              ((goptions . member-forms)
                               (reject-keys member-forms gline)
                               (let* ((own (group-settings goptions gline))
                                      (members
                                       (map (lambda (member)
                                              (let* ((name (if (pair? member)
                                                               (car member)
                                                               member))
                                                     (member-opts (if (pair? member)
                                                                      (split-member-options
                                                                       (cdr member))
                                                                      '()))
                                                     (label (or (assq-ref member-opts 'label)
                                                                (symbol->string name)))
                                                     (part (or (find (lambda (p)
                                                                       (eq? (part-name p) name))
                                                                     parts)
                                                               (part-error 'undefined-part gline name #f
                                                                           "no part with this name"))))
                                                (when (memq name used)
                                                  (part-error 'part-in-two-groups gline name #f
                                                              "is already in a group of this score; a part can be in only one"))
                                                (set! used (cons name used))
                                                (make-member
                                                 part label
                                                 (member-show-duration
                                                  member-opts own opts part gline))))
                                            member-forms)))
                                 (check-group-instruments members gline)
                                 (let ((group (make-score-group
                                               label (assq-ref own 'subtitle)
                                               members own opts
                                               (location gline) line)))
                                   (check-group-names group gline)
                                   (cons group gline)))))))))
                     groups)))
          (check-score-display opts (map car built) line)
          (for-each (match-lambda
                      ((group . gline)
                       (check-collisions group gline)))
                    built)
          (for-each (match-lambda
                      ((group . gline)
                       (check-keys group gline (car range) (cadr range))))
                    built)
          (make-score name (or (assq-ref opts 'title) title)
                      (assq-ref opts 'subtitle) (assq-ref opts 'caption)
                      (car range) (cadr range)
                      (assq-ref opts 'system-length) (caddr range)
                      (match (assq-ref opts 'cycle-numbers)
                        (#f (and colotomy #t))
                        (v (eq? v 'yes)))
                      (not (eq? (assq-ref opts 'pulse-numbers) 'no))
                      (or (assq-ref opts 'numbering) 'gong-last)
                      (or (assq-ref opts 'background) 'grid)
                      (header-label opts 'cycle-label "Cycle")
                      (header-label opts 'pulse-label "Pulse")
                      (assq-ref opts 'font-size)
                      (or (assq-ref opts 'cell-width) "2em")
                      (or (assq-ref opts 'cell-height) "2em")
                      (map car built) (location line))))))))

(define (header-label opts key default)
  "A header row's label (ADR 0039): as written, DEFAULT when not, #f for
\"\"."
  (match (assq-ref opts key)
    (#f default)
    ("" #f)
    (label label)))

(define (default-show-duration part)
  "Whether PART's notes are drawn as long as they sound when nothing
says otherwise: yes for a pitched part, no for strokes (ADR 0074)."
  (scale-pitched? (instrument-scale (part-instrument part))))

(define (member-show-duration member-opts own score-opts part line)
  "A member's effective :show-duration (03, step 12): its own, else its
group's, else its score's, else PART's default.  A member's value
other than yes or no is a `bad-option' at the group's LINE."
  (match (setting 'show-duration member-opts
                  (if (assq 'show-duration own) own score-opts)
                  'default)
    ('default (default-show-duration part))
    ('yes #t)
    ('no #f)
    (value (syntax-error 'bad-option line
                         "`:show-duration' must be yes or no, not ~s" value))))

(define (default-score name parts title length colotomy)
  "A piece with no score gets this one, NAME: every part in its own group."
  (make-score name title #f #f 0 length #f '() (and colotomy #t) #t
              'gong-last 'grid "Cycle" "Pulse" #f "2em" "2em"
              (map (lambda (part)
                     (let ((name (symbol->string (part-name part))))
                       (make-group name name #f 'first-long 'notes
                                   (list (make-member part name
                                                      (default-show-duration part)))
                                   'none #t 'colour 'none #f
                                   'used #t #f 'pitch-display-name '() '()
                                   'by-pitch 'pastel1 '() 'grid #f)))
                   parts)
              #f))

;;; ------------------------------------------------------------------
;;; Entry points

(define (score-form-piece form)
  "The :piece a `score' FORM names, as written, or #f."
  (match form
    ((('score _ . items) . line)
     (assq-ref (map (match-lambda ((key . value) (cons (key-name key) value)))
                    (car (split-options items line)))
               'piece))))

(define (check-score-pieces score-forms piece-forms)
  "After check 7, in file order: each score's :piece names a piece of the
file (`undefined-piece'); with several pieces, every score has one
(`missing-option'); and no default score, named after its piece, takes
a written score's name (`duplicate-definition', at the piece).  Return
an alist from each `score' form to the name of the piece it prints."
  (let* ((names (map piece-form-name piece-forms))
         (several? (pair? (cdr piece-forms)))
         (score-pieces
          (map (lambda (form)
                 (let ((line (cdr form)))
                   (cons form
                         (match (score-form-piece form)
                           (#f (if several?
                                   (syntax-error 'missing-option line
                                                 "score `~a' needs :piece, the piece it prints: this file has several pieces"
                                                 (cadr (car form)))
                                   (car names)))
                           ((? piece-name-symbol? name)
                            (unless (memq name names)
                              (syntax-error 'undefined-piece line
                                            "there is no piece called `~a'" name))
                            name)
                           (value (syntax-error 'bad-option line
                                                "`:piece' must be a piece's name, not ~s"
                                                value))))))
               score-forms))
         (score-names (map (lambda (form) (cadr (car form))) score-forms)))
    (for-each (lambda (form)
                (let ((name (piece-form-name form)))
                  (when (and name
                             (not (find (lambda (entry) (eq? (cdr entry) name)) score-pieces))
                             (memq name score-names))
                    (syntax-error 'duplicate-definition (cdr form)
                                  "piece `~a' has no score, so its default score is named `~a', but a score is already called that"
                                  name name))))
              piece-forms)
    score-pieces))

(define (read-pieces forms dir chain)
  "Check FORMS, a list of (DATUM . LINE), and build the file's pieces, in
the order of their `piece' forms (ADR 0071).  DIR is where `(use
\"file.nts\")' looks; CHAIN holds the canonical path of the piece file,
if any.  The checks run in the order given in 03-reader.md, so a file
with several problems always reports the same one."
  (define (named records name-of)
    (map (lambda (record) (cons (name-of record) record)) records))
  (define (build-each build definitions)
    ;; Each definition is built in the context of its own file, so its
    ;; locations and errors name that file.
    (map (match-lambda
           ((file . form)
            (parameterize ((current-source-file file))
              (build form))))
         definitions))
  (define (with-heads heads definitions)
    (filter (lambda (definition) (memq (form-head (cdr definition)) heads))
            definitions))
  (for-each check-form forms)
  (let* ((piece-forms (find-piece-forms forms))
         (several? (pair? (cdr piece-forms)))
         (_ (check-not-implemented forms))
         (definitions (file-definitions forms dir chain (make-hash-table)))
         (scales (build-each build-scale
                             (with-heads '(scale strokes) definitions)))
         (instruments (build-each
                       (lambda (form)
                         (build-instrument form (named scales scale-name)))
                       (with-heads '(instrument) definitions)))
         (colotomies (build-each
                      (lambda (form)
                        (build-colotomy form (named instruments
                                                    instrument-name)))
                      (with-heads '(colotomy) definitions)))
         (pattern-definitions (with-heads '(pattern) definitions))
         (patterns+tokens
          (let ((shadows (pattern-shadows pattern-definitions
                                          (named instruments
                                                 instrument-name))))
            (build-each
             (lambda (form)
               (build-pattern form (named instruments instrument-name)
                              shadows))
             pattern-definitions)))
         (part-forms (forms-with-heads forms '(part)))
         (_ (when several?
              (match part-forms
                (() #t)
                ((form . _)
                 (part-error 'part-outside-section (cdr form)
                             (part-form-name form) #f
                             "a file with several pieces takes their parts from sections; put this part in a section")))))
         (score-pieces (check-score-pieces (forms-with-heads forms '(score))
                                           piece-forms)))
    (map (lambda (piece-form)
           (build-one-piece piece-form
                            (filter-map (match-lambda
                                          ((form . name)
                                           (and (eq? name (piece-form-name piece-form))
                                                form)))
                                        score-pieces)
                            (if several? '() part-forms)
                            (forms-with-heads forms '(section))
                            scales instruments colotomies patterns+tokens))
         piece-forms)))

(define (build-one-piece piece-form score-forms part-forms section-forms
                         scales instruments colotomies patterns+tokens)
  "Checks 12 to 16 for the piece of PIECE-FORM, with the definitions
built once for the file: its colotomy and pickup, its body or top-level
PART-FORMS, lengths, generated parts, then SCORE-FORMS, the scores
that print it, or its default score."
  (define (named records name-of)
    (map (lambda (record) (cons (name-of record) record)) records))
  (let* ((piece (parse-piece-form piece-form))
         (name (piece-form-name piece-form))
         (meter (piece-meter piece (named colotomies colotomy-name)
                             (cdr piece-form)))
         (colotomy (car meter))
         (pickup (cadr meter))
         (from-end? (caddr meter))
         (body (piece-body piece-form))
         (uses (check-piece-body body section-forms
                                 (cdr piece) from-end? part-forms
                                 (cdr piece-form)))
         (parts+lengths
          (parameterize ((current-meter
                          (and colotomy
                               (cons (colotomy-length colotomy) pickup)))
                         (current-from-end (and from-end? pickup))
                         (current-patterns
                          (map (lambda (entry)
                                 (cons (pattern-name (car entry)) entry))
                               patterns+tokens)))
            (if uses
                (sectioned-parts uses
                                 (map (lambda (form) (cons (cadr (car form)) form))
                                      section-forms)
                                 (named instruments instrument-name))
                (let loop ((todo part-forms) (done '()) (built '()))
                  (match todo
                    (() (reverse built))
                    ((form . rest)
                     (let ((part+length
                            (build-part form (named instruments instrument-name)
                                        (lambda () (check-part-names form done)))))
                       (loop rest (cons form done)
                             (cons part+length built)))))))))
         ;; With (from-end P), the parts are written as whole cycles
         ;; and the piece is P pulses longer.
         (written-length (check-equal-lengths parts+lengths))
         (written (map car parts+lengths))
         (_ (check-whole-cycles written written-length colotomy
                                (if from-end? 0 pickup)))
         (length (if from-end? (+ written-length pickup) written-length))
         (generated (generated-parts (named instruments instrument-name)
                                     colotomy pickup length))
         (_ (check-generated-names written generated))
         (parts (append written generated)))
    (make-piece (car piece) length pickup
                (if colotomy (list (cons 0 colotomy)) '())
                scales instruments (map car patterns+tokens)
                parts
                (let ((printable (printable-parts parts)))
                  (if (null? score-forms)
                      (list (default-score (or name 'default) printable
                                           (car piece) length colotomy))
                      ;; With the meter set, so that errors found in a
                      ;; score give cycle and pulse, like the others.
                      (parameterize ((current-meter
                                      (and colotomy
                                           (cons (colotomy-length colotomy)
                                                 pickup))))
                        (map (lambda (form)
                               (build-score form printable (car piece)
                                            length colotomy pickup))
                             score-forms))))
                (information (cdr piece))
                name)))

(define (read-port port dir chain)
  (read-pieces (read-forms port) dir chain))

(define (only-piece pieces)
  "The one piece of PIECES, a file's; `several-pieces' if it has more."
  (match pieces
    ((piece) piece)
    (_ (syntax-error 'several-pieces #f
                     "this file has ~a pieces; read it with read-pieces-file"
                     (length pieces)))))

(define* (read-pieces-port port #:key directory)
  "Read the pieces in PORT, as a list in the order their `piece' forms
are written (ADR 0071).  Raise a &notasi-syntax-error on any error.
DIRECTORY is where `(use \"file.nts\")' looks; it defaults to the
current directory."
  (read-port port (or directory (getcwd)) '()))

(define* (read-pieces-string str #:key directory)
  "Read the pieces in the string STR.  See `read-pieces-port'."
  (call-with-input-string str
    (lambda (port) (read-pieces-port port #:directory directory))))

(define (read-pieces-file path)
  "Read the pieces in the file at PATH.  Errors report PATH as their
file."
  (parameterize ((current-source-file path))
    (call-with-source-file path
      (lambda (port)
        (read-port port (dirname path) (list (canonicalize-path path)))))))

(define* (read-piece-port port #:key directory)
  "Read the one piece in PORT.  Raise a &notasi-syntax-error on any
error, `several-pieces' for a file with more than one.  DIRECTORY is
where `(use \"file.nts\")' looks; it defaults to the current directory."
  (only-piece (read-pieces-port port #:directory directory)))

(define* (read-piece-string str #:key directory)
  "Read the one piece in the string STR.  See `read-piece-port'."
  (only-piece (read-pieces-string str #:directory directory)))

(define (read-piece-file path)
  "Read the one piece in the file at PATH.  Errors report PATH as their
file."
  (parameterize ((current-source-file path))
    (only-piece (read-pieces-file path))))
