# ADR-0004: English for code, UI and documentation

Date: 2026-12-10 · Status: ACCEPTED

## Context
The project owner decided at the start of the project (session 1) that UI, code and documentation are
English. The Master Plan is written in German and uses German names for classes, skills and items.

## Decision
Code, identifiers, UI text and documentation are English. German design names from the Master Plan
are recorded in `documentation/gameplay/GLOSSARY.md` next to their English in-game names. UI strings
are kept in one place per screen so a later localisation (DE) is possible.

## Consequences
+ Consistent with the existing codebase and the owner's earlier choice.
− Every Master Plan name needs a translation entry; the glossary is the single source.
