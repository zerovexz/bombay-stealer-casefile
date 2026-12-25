# Revision history

This file tracks notable revisions to the Bombay Stealer analysis repository.

## v1.2.0 - 2026-12-25

- Renamed the repository to `bombay-stealer-casefile`.
- Updated the README title, citation metadata, and repository links for the new name.
- No change to the underlying analysis.

## v1.1.0 - 2026-12-25

- Reworked the README and moved the repository into its archival layout.
- Moved the cleanup script to `cleanup/Invoke-BombayStealerCleanup.ps1` and the redacted image to `media/panel-dashboard-redacted.png`.
- Added the revision link, MIT licence, and `CITATION.cff` metadata.

## v1.0.0 - 2026-12-25

- Final pass over the Bombay Stealer case notes.
- Documented staging under `%LOCALAPPDATA%\WindowsRecovery` and the HKCU Run value `WindowsRecovery`.

## v0.2.0 - 2026-12-25

- Added a defensive removal script, curated indicators and detection notes, and a redacted dashboard screenshot.
- Credited both contributors.

## v0.1.0 - 2026-12-25

- Published the full Ghidra reverse engineering walkthrough in `README.md`.
- Covered PE entry, worker routines, runtime XOR decoding, and persistence helpers.

## Initial notes

- First triage notes for the builder-generated sample, string construction, and persistence behaviour.
