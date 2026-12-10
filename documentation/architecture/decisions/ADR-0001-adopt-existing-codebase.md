# ADR-0001: Adopt the existing codebase as the foundation

Date: 2026-12-10 · Status: ACCEPTED

## Context
The repository holds a working, tested 3D ARPG prototype (52 scripts, 132 data resources, 32 GLBs,
22 unit tests, 4 runtime test drivers). The Master Plan proposes a directory structure and manager
names, but states that an existing working structure has priority (§52) and that working systems must
not be replaced without reason (§2, §82).

## Decision
1. Keep the existing folders (`scripts/<domain>`, `data/<kind>`, `assets/<group>`) and class names.
2. Map the Master Plan's managers and data resources onto existing classes (TECHNICAL_ARCHITECTURE §3–4).
3. New systems get new folders under `scripts/` and new data resources use the `*Data` suffix.
4. Existing systems are refactored in place on the day the Master Plan schedules them, with
   regression tests written *before* the refactor.

## Consequences
+ No regression risk from a big move; all tests stay valid.
+ Day blocks become "verify, align, extend" instead of "write from scratch".
− Two naming styles (`*Definition` and `*Data`) coexist; documented in `conventions/NAMING.md`.
− Some Master Plan days finish faster, others (status, reactions, modifiers) require deeper refactors.
