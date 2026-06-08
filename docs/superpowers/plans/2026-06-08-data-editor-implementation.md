# Data Editor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move prototype tuning data into editable JSON files and add a local HTML editor for designers.

**Architecture:** Keep the playable Godot prototype intact, but introduce `data/*.json` as the editable source. `scripts/Main.gd` keeps fallback defaults, loads JSON at startup, normalizes values, and uses runtime variables instead of direct constants for editable parameters. A standalone `tools/data_editor.html` edits and validates those JSON files offline.

**Tech Stack:** Godot 4 GDScript, JSON files under `res://data/`, plain HTML/CSS/JavaScript editor, Python unittest contract tests.

---

### Task 1: Contract Tests

**Files:**
- Modify: `tests/test_mvp_contract.py`

- [ ] Add tests that require `data/world.json`, `data/heroes.json`, `data/monsters.json`, `data/camps.json`, and `data/spawns.json`.
- [ ] Add tests that require loader functions in `scripts/Main.gd`: `_load_game_data`, `_load_json_file`, `_normalize_world_data`, `_normalize_hero_defs`, `_normalize_monster_templates`, `_normalize_camp_defs`, and `_normalize_spawn_data`.
- [ ] Add tests that require `tools/data_editor.html` to contain import/export controls, validation functions, and a map canvas.
- [ ] Run the new tests and verify they fail before implementation.

### Task 2: Data Files

**Files:**
- Create: `data/world.json`
- Create: `data/heroes.json`
- Create: `data/monsters.json`
- Create: `data/camps.json`
- Create: `data/spawns.json`

- [ ] Copy current prototype values into JSON.
- [ ] Use simple schemas matching the design document.
- [ ] Keep ids stable and readable.
- [ ] Run JSON parsing checks through the Python tests.

### Task 3: Godot JSON Loading

**Files:**
- Modify: `scripts/Main.gd`

- [ ] Add runtime variables initialized from current constants.
- [ ] Load `res://data/*.json` during `_ready` before setup.
- [ ] Normalize missing or invalid fields back to fallback defaults.
- [ ] Use monster templates for wild, camp, and nest monster creation where practical.
- [ ] Replace direct runtime uses of editable constants with runtime variables.
- [ ] Keep the prototype playable if JSON files are missing.

### Task 4: HTML Editor

**Files:**
- Create: `tools/data_editor.html`

- [ ] Build a single-file editor with tabs for World, Heroes, Monsters, Camps, and Spawns.
- [ ] Add import, export current, export all, and validate controls.
- [ ] Provide form or JSON editing for all data sections.
- [ ] Add a map preview canvas for world/camp/spawn data.
- [ ] Add validation functions for ids, references, positive numbers, rectangles, and map bounds.

### Task 5: Documentation And Verification

**Files:**
- Modify: `CURRENT.md`

- [ ] Document the new JSON data flow and editor location.
- [ ] Run `python -m unittest tests/test_mvp_contract.py -v`.
- [ ] Run Godot headless startup.
- [ ] Check `git status --short`.
