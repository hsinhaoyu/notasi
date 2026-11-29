# 0073 A piece's body is its sections, and its parts are their union

Status: accepted (2026-11-29)

Context: A gong cycle for the whole ensemble is a musical unit, and pieces are built by repeating and joining such units: A A B A. notasi has no ensemble-level unit: parts and patterns are each one instrument's line, so a piece's form is spread across all its parts, and nothing keeps them in step when it changes.

Decision: `(section NAME PART ...)` holds `part` forms, written as at the top level, all of the same length (with a colotomy, whole cycles). A piece's body, after its title and options, is its form: section names in order, joined by writing them one after another and repeated with `(xN ...)` or `(rep N ...)`; nothing else may be in it. A piece's parts are the union of its sections' parts, matched by name, and a part name has one instrument throughout. A part is silent in a section that lacks it, and a note sounding at the end of the section before is damped at the boundary. `_` at the start of a section holds the part's note from the section before. Parts are ordered as they first appear, section by section. Every part a section has is written in it. The reader builds one timed line per part over the whole piece, so scores, layout and the JSON contract don't change, and the whole piece is printed as written out.

Consequences: A piece's form is written once and every part follows it. A score can't yet tell where a section starts, or print a repeated section once; that is in the backlog. A piece with sections takes its pickup from the end, `:pickup (from-end P)`, or has none.
