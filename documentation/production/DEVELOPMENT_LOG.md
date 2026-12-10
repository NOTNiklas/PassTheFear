# DEVELOPMENT LOG – ASHEN COVENANT

Every working step is recorded here, newest day at the bottom. Earlier prototype history
("Dark Ascension", sessions 1–2) is summarized in `docs/PLAN.md` § Session log.

---

## Day 1 – Project analysis and technical planning (2026-12-10)

### Work steps
1. Read the full Master Plan (`ASHEN_COVENANT_MASTER_PLAN.md`, 3 922 lines).
2. Committed in-flight prototype work first so the audit starts from a clean tree
   (`fcae659`: stash + trade logic with atomic transactions and tests).
3. Checked toolchain: Godot 4.7.1, Blender 5.3.1 (bpy), Python 3.13; Meshy MCP reachable
   (premium plan, 3 100 credits, unlimited downloads) – only read-only calls used.
4. Inventoried folders, scenes (4), scripts (52, ≈ 6 400 lines), data (132 `.tres`), assets (32 GLBs:
   triangle counts, materials, bones, clips, texture sizes), tests and `project.godot`.
5. Built the script dependency map and the EventBus contract table.
6. Wrote `tests/perf_driver.gd` (selected via `PERF=1`) and measured a baseline (see audit §10).
7. Wrote PROJECT_AUDIT, TECHNICAL_ARCHITECTURE, SYSTEM_DEPENDENCIES, RISK_REGISTER, ADR-0001…0005,
   MASTER_TASK_LIST and the Day 2 plan.

### Decisions
ADR-0001 adopt existing codebase · ADR-0002 rename + class mapping (provisional, owner review) ·
ADR-0003 Meshy primary / Blender fallback · ADR-0004 English · ADR-0005 Compatibility renderer.

### DEVELOPMENT REPORT
- **Date:** 2026-12-10
- **Day block:** Day 1 – Project analysis and technical planning
- **Implemented systems:** none (analysis day); measurement tool `tests/perf_driver.gd`
- **New files:** `documentation/production/{PROJECT_AUDIT,RISK_REGISTER,MASTER_TASK_LIST,DEVELOPMENT_LOG,DAY_02_PLAN}.md`,
  `documentation/architecture/{TECHNICAL_ARCHITECTURE,SYSTEM_DEPENDENCIES}.md`,
  `documentation/architecture/decisions/{README,ADR-0001…0005}.md`, `tests/perf_driver.gd`
- **Changed files:** `tests/smoke_boot.gd` (PERF switch), `docs/PLAN.md` (pointer to new docs)
- **Successful tests:** unit 22/22 + 61 scripts compiled; smoke 0 failures; perf probe ran for 3 areas
- **Failed tests:** none
- **Fixed bugs:** none today (stash/trade test fixture fixed before the audit commit)
- **Open problems:** see RISK_REGISTER (top: R-01 scope, R-08 hard-coded statuses, R-03 physics scaling)
- **Technical risks:** 20 registered, 4 with score ≥ 16
- **Architecture changes:** none in code; target architecture documented
- **Performance:** headless 145 FPS in all areas; physics 14.1 ms in forest (37 enemies); 3 004 draw calls in throne (software GL)
- **Next day block:** Day 2 – Project foundation (`DAY_02_PLAN.md`)
- **Acceptance status:** ACCEPTED – project fully analysed, concrete plan exists, no changes to working systems
