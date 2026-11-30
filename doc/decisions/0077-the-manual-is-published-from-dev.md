# 0077 The manual is published from `dev`

Status: accepted (2026-11-30)

Context: ADR 0014 deploys the manual to GitHub Pages on every push to `main`, so that the published manual matches the latest release. Iterations close as `-dev` tags on `dev`, without `/release`, so `main` has not changed since the project began, and the published manual is the first one. Gallery pages link to their `.nts` files; links to `main` would not resolve until a release.

Decision: CI publishes the manual to GitHub Pages on every push to `dev`. Gallery pages link to files on `dev` (`https://github.com/hsinhaoyu/notasi/blob/dev/examples/gallery/NAME.nts`).

Consequences: Readers see the manual as it is built, and the gallery's links show the same version of each piece as its drawing. The published manual can describe behaviour that is on `dev` but not yet released; a reader who installs from `main` may find features the manual describes missing, until the next release. If releases to `main` become regular, this can be revisited.

Supersedes: 0014 (only where the manual is deployed from)
