# 0081 Versions are numbered by release, starting at v0.1.0

Status: accepted (2026-12-02)

Context: ADR 0023 gave each iteration a minor version (iteration N is v0.N.0). In practice iterations 2 to 7 closed as internal `-dev` tags on `dev`, `main` stayed at "Project skeleton", and users were told to install from `dev`. The tags marked iterations, not anything a user could install, and the numbers had run ahead of what was ever released.

Decision:
- notasi's first release is v0.1.0: `dev` as of the end of iteration 8, released to `main` with `/release` and tagged there, with a GitHub Release.
- Versions are numbered by release, when the user decides to release: v0.1.x for fixes, v0.2.0 for the next release with new features. Iterations keep their own numbers, which no longer match versions, and close without a tag.
- The old tags (v0.1.0 and v0.1.1 from iteration 1, v0.2.0-dev to v0.7.0-dev) are deleted.
- `notasi --version` and the Emacs package's version are the release's, `0.1.0`; between releases, `dev` keeps the last release's number.
- Users install from `main`: the README, the manual's "Getting started" and the Emacs package's configuration name `main`. The manual is still published from `dev` (ADR 0077), and says it may describe features newer than the release.

Consequences: A version a user sees is one they can install. The build order and iteration READMEs no longer record tags. The published manual can run ahead of `main`, as ADR 0077 foresaw; regular releases keep the gap small.

Supersedes: 0023 (only "Versions", and "a version tag" in the close phase)
