# AGENTS.md: standards contract

This repo is L0: the meta-standard plus the domain standards; it governs
what a standard is, not how code is built.

## Where the truth lives

| Concern | File |
|---|---|
| Meta-standard (what a standard is) | `STANDARDS-CORE.md` |
| Domain standards | `standards/` |
| Dependency contract | `standards.yml` |
| Mechanical conformance | `standards-audit.py` |
| Decisions | `docs/adr/` |

## Non-negotiables

STANDARDS-CORE changes require an ADR + header bump + CHANGELOG; every
registered standard passes `standards-audit.py` (red audit = release
blocker, no waivers); domain standards tighten, never loosen L1;
overrides need an ADR in the governing canon; no em-dash in Markdown;
declined standards get a tombstone ADR (STANDARDS-CORE §9).
