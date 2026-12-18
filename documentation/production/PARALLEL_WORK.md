# PARALLEL WORK (agents)

Since 2026-12-11 the vertical slice is built by several agents in parallel. A **lead** session builds the
region and integrates. Sub-agents each own one work package in their own **git worktree**. Progress is
visible in [`DASHBOARD.md`](../../DASHBOARD.md).

## 1. Who owns what

| Agent id | Package | Owns (may change) | Must not change |
|---|---|---|---|
| `lead` | VS-01c–g region, merges | `scripts/world/`, `scenes/world/`, `tools/layout/`, `shaders/`, `blender/environment/`, quests and region data, DEVELOPMENT_LOG, MASTER_TASK_LIST, RISK_REGISTER | – |
| `art` | VS-05 UI and icon art | `scripts/ui/`, `assets/ui/` (new), `blender/icons/` (new), icon fields on item/skill/support data, `documentation/art/` (new), UI_AND_MENUS.md | world scripts, class data |
| `chars` | Region characters (Meshy) | `assets/enemies/meshy/`, `assets/characters/meshy/`, `assets/environment/meshy/`, `assets/asset_registry.json`, `scripts/assets/`, `blender/meshy/`, the NPC model hook (`AreaBase.npc`, `NpcDefinition`), ASSET_STANDARDS.md | layouts, enemy balance |
| `classes` | VS-02 classes | `data/classes/`, `data/skills/`, `data/supports/`, `scripts/abilities/`, `scripts/progression/`, class models, `documentation/gameplay/classes/` | world, UI layout |

| `polish` | QA-02 launch sequence, QA-03 ground telegraphs | `scripts/ui/boot/` (new), `scenes/ui/boot*` (new), loading screen and scene-transition code, `scripts/vfx/` telegraph code, telegraph shaders in `shaders/telegraph*`, `documentation/art/TELEGRAPHS.md` (new), `documentation/production/LAUNCH.md` (new) | region layouts, class data, enemy balance |
| `ux` | QA-04 tutorial, QA-05 QoL | `scripts/ui/tutorial/` (new), `data/tutorial/` (new), HUD/inventory/stash/tooltip/map/settings UI, input map rebinding, `documentation/gameplay/TUTORIAL.md` and `QOL.md` (new) | region layouts, boot sequence, telegraphs |

An agent that must touch another owner's file keeps the change small and names it in its report.

## 2. Rules for sub-agents
- **Worktree:** work only inside your worktree; never edit, check out or reset the main checkout
  `/home/user/PassTheFear`. The one exception is the dashboard CLI (§3), which writes there by design.
- **Tools:** `.tools` is not in git. Link it once: `ln -s /home/user/PassTheFear/.tools .tools`.
  Import once before the first run: `.tools/godot --headless --path . --import`.
- **Isolated user data:** every Godot run in your worktree uses its own `user://` (saves, settings), so test
  runs of different agents never share save slots:
  `export XDG_DATA_HOME=/tmp/claude-0/s/293697413812/scratchpad/agents/<agent-id>/xdg`.
- **Tests:** run your own tests with `TEST_FILTER=<name>,<name> tools/run_tests.sh`. Before each commit, run
  the full suite `tools/run_tests.sh`. The smoke/input/loop drivers are optional for you; the lead runs
  them after the merge.
- **Commits:** commit to your worktree's branch after each milestone, with the attribution lines from the
  session. **Never push**; the lead merges and pushes. Do not commit `DASHBOARD.md` or
  `documentation/production/agents/*.json`.
- **Docs:** write your work steps and the DEVELOPMENT REPORT (same headings as DEVELOPMENT_LOG) into
  `documentation/production/agents/<agent-id>_REPORT.md` in your branch. The lead copies them into
  DEVELOPMENT_LOG and updates MASTER_TASK_LIST. Your package's own docs (style guide, class docs, asset
  standards) you write yourself.
- **Meshy credits:** stay inside your budget on the dashboard. Before every paid call, check `get_balance`:
  the balance must stay above 500 plus what the other agents may still spend. Record each spend with
  `agent_status.py credits --add N`. Use the cheap draft path first (ASSET_STANDARDS §3).
- **Quality:** the project's standards apply: original names and designs only, English in game and repo,
  GDScript warnings are errors (explicit types), tests for every system, AAA-oriented visual quality checked
  on rendered stills (`tools/preview/`, Xvfb).

- **Token economy (user rule, 2026-12-17):** the whole team stays within one to two five-hour usage limits per
  day. Read only the parts of files you need, batch tool calls, avoid re-running the full suite more than
  needed, keep reports short and factual.
- **Versioning:** only the lead bumps the version (`tools/bump_version.sh`) once per pushed batch.

## 3. Dashboard CLI
```bash
D="python3 tools/dashboard/agent_status.py"
$D status --agent art --state running --current "Rendering weapon icons"
$D task   --agent art --task VS-05b --state doing
$D log    --agent art "Icon renderer: camera, 3-point light, transparent 256 px"
$D task   --agent art --task VS-05b --state done --note "212 icons, test_item_icons"
$D credits --agent art --add 9
$D next   --agent art "Flask icons" "Currency icons"
$D status --agent art --state review --current "Branch ready to merge"
```
Update it when you start or finish a task, at least every hour of work, and when you are blocked.

## 4. Merging (lead)
1. `git merge --no-ff <agent branch>`; resolve conflicts in favour of the file's owner (§1).
2. Import, bake when models changed, then run the full suite and the smoke, input and loop drivers.
3. Copy the agent's report into DEVELOPMENT_LOG, set MASTER_TASK_LIST, set the agent to `merged` on the dashboard.
4. Commit and push `claude/bold-knuth-ehkjew`.
