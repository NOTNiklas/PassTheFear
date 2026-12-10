# ADR-0003: Meshy as primary asset source, procedural Blender assets as fallback

Date: 2026-12-10 · Status: ACCEPTED

## Context
The Master Plan names Meshy Premium MCP as the primary asset tool and Blender only for special post-
processing. All current assets were generated procedurally with Blender scripts (session 1), at
placeholder quality. Meshy is verified to be connected (3 100 credits; prices in SYSTEM_DEPENDENCIES).

## Decision
- From Day 15, production assets come from Meshy, following the §45 pipeline and recorded in
  `assets/asset_registry.json` with the §46 metadata plus `credits_spent`.
- Procedural Blender assets remain as placeholders and as fallback when an asset fails review.
- Budget rule: drafts with low-cost models (meshy-6-lite / meshy-t2, 5 credits) first; refine/texture/
  rig only approved drafts; keep ≥ 500 credits in reserve for the Vertical Slice hero assets.
- Character contract: humanoid rig + 8 clips (Idle, Run, Dodge, Attack, Attack2, Cast, Hit, Death);
  Meshy animations are mapped to these names in an import step.
- Blender is used only for retargeting, clip renaming, LOD generation or fixes Meshy cannot do.

## Consequences
+ Clear quality path from placeholder to production asset without blocking gameplay work.
− Asset review and import tooling must exist before credits are spent (Day 15 prerequisite).
