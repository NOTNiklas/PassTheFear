# ADR-0005: Keep the GL Compatibility renderer

Date: 2026-12-10 · Status: ACCEPTED

## Context
The owner works with the Godot Web Editor. The Compatibility renderer is the only renderer supported
by Godot's web platform. It lacks some Forward+ features (SDFGI, volumetric fog, many lights per mesh).

## Decision
Keep `gl_compatibility` for editor and export. Visual quality targets are reached with baked/
fake techniques (emissive materials, vertex-coloured fog cards, light cookies, limited dynamic lights
with distance fade). Shaders must compile on GLES3/WebGL2.

## Consequences
+ The project runs in the web editor and can export to web.
− Lighting budget per area (≈ 8 dynamic omni lights visible) must be respected; documented in the
  performance budget.
