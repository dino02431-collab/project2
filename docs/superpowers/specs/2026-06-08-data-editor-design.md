# Data Editor Stage Design

## Goal

The wilderness combat slice has proven its core loop. The next stage is to let design data move out of `scripts/Main.gd` constants and into editable files, so a designer can tune heroes, monsters, map regions, spawn points, nests, and global combat parameters without editing GDScript.

This stage should preserve the current playable prototype. The editor is a data tool, not a new game system.

## Recommended Direction

Build a local HTML data editor backed by JSON files.

- The editor lives at `tools/data_editor.html`.
- Data lives under `data/` as JSON files.
- Godot reads JSON at startup and falls back to built-in defaults only if files are missing or invalid.
- The editor supports import/export by reading and writing JSON text through browser file download/upload.

This is lighter than a Godot editor scene and easier to iterate than spreadsheets for spatial data. It also keeps data files versionable and easy to diff.

## Data Files

### `data/heroes.json`

Editable hero records:

- `id`
- `name`
- `hp`
- `mp`
- `attack`
- `risk_preference`
- `move_speed`
- `level`
- `xp_to_next`
- `level_up_hp`
- `level_up_attack`

The first implementation keeps the existing three heroes as initial data.

### `data/monsters.json`

Editable monster templates:

- `id`
- `name`
- `max_hp`
- `attack`
- `threat`
- `active`
- `move_speed`
- `return_speed`
- `alert_base`
- `alert_per_threat`
- `hp_recovery_per_second`
- `reward_gold`
- `reward_xp`
- `respawn_seconds`
- `color`

Existing area, wild, and nest monsters can reference these templates instead of deriving everything from threat.

### `data/world.json`

Editable global and map parameters:

- `map_rect`
- `base_position`
- `camp_safe_radius`
- `vision_radius`
- `fog_cell_size`
- `engage_distance`
- `kill_reward_share_radius`
- `disengage_to_respawn_seconds`
- `group_respawn_seconds`
- `recovery_duration`
- `recovery_hp_per_second`
- `nest_spawn_interval`
- `max_nests`
- `wild_monster_count`
- `wild_monster_respawn_seconds`
- `camp_buildings`

Scene scale and camp layout are controlled here.

### `data/camps.json`

Editable fixed monster camp regions:

- `id`
- `name`
- `rect`
- `style`
- `monster_template_id`
- `monster_count`
- `active`
- `attack_override`
- `threat_override`
- `reward_gold`
- `reward_xp`

`style` covers simple prototype visuals such as fill color, border color, and label color.

### `data/spawns.json`

Editable wild monster and nest spawn rules:

- wild spawn zones or fixed points
- allowed monster template ids
- count
- respawn seconds
- nest spawn interval
- nest max count
- nest strength min/max
- nest monster template ids
- nest hp formula or fixed hp per strength
- nest position restrictions, including camp exclusion radius

The first version can keep random spawning, but the data model should allow fixed spawn points later.

## Editor UI

The HTML editor has a simple layout:

- Left sidebar with tabs: World, Heroes, Monsters, Camps, Spawns, Nests Preview.
- Main panel with table/list editing for records.
- Right panel or modal for editing selected item details.
- Map preview canvas for world, camps, spawn points, and nest rules.

Map editing should support:

- drag camp rectangles
- drag camp/base/spawn/nest points
- edit coordinates numerically
- show map bounds, camp radius, fog scale, and discovered-style colors

The first implementation can use plain HTML, CSS, and JavaScript in a single file. No build step is required.

## Import And Export

The browser cannot safely write directly to project files without extra setup, so the first version uses explicit import/export:

- Load JSON files through file input.
- Export individual JSON files through downloads.
- Export all data as one zip is optional for later.
- Provide a visible validation summary before export.

Godot reads from `data/*.json`; after export, the user places or overwrites the JSON files in `data/`.

## Godot Loading

`scripts/Main.gd` should stop treating constants as the source of truth. It should load data in this order:

1. Built-in fallback dictionaries, matching the current prototype.
2. JSON files from `res://data/`.
3. Valid JSON values override fallback values.
4. Missing fields keep fallback values.
5. Invalid files log a clear warning and continue with fallback data.

The first implementation can keep loading in `Main.gd`, but helper functions should separate:

- file loading
- schema normalization
- game object setup

This keeps the prototype small while avoiding one giant parsing block.

## Validation Rules

The editor and Godot loader should both enforce basic validation:

- ids are non-empty and unique within each file
- referenced monster template ids exist
- counts are non-negative integers
- HP, attack, speed, radius, and timers are positive numbers
- rectangles have positive width and height
- spawn points stay inside the map
- camp and nest spawn exclusions respect camp safe radius

Invalid values should produce readable messages, not crashes.

## Testing

Add contract tests for:

- `data/*.json` files exist
- Godot project still points to the main scene
- loader functions exist
- constants are no longer the only source of hero/camp/world data
- editor file exists and contains import/export controls
- editor contains validation hooks for ids, references, numeric ranges, and map bounds

Run:

- `python -m unittest tests/test_mvp_contract.py -v`
- Godot headless startup check

## Non-Goals

- No complete game economy.
- No backpack, equipment, shop, quest board, or building upgrade editor.
- No database or online collaboration.
- No polished art editor.
- No multi-page production UI framework.
- No custom Godot editor plugin in this phase.

## Implementation Slices

### Slice 1: Data Extraction

Create `data/` JSON files from current constants and update Godot to read them with fallback defaults.

### Slice 2: HTML Editor MVP

Create a single-file HTML editor that can import, edit, validate, and export world, hero, monster, camp, and spawn JSON.

### Slice 3: Map Preview Editing

Add a canvas preview with draggable camp rectangles, base position, and spawn/nest points.

### Slice 4: Polish For Designer Use

Improve labels, validation messages, copy/paste of records, reset-to-default, and example data.

## Subagent Use

Implementation can be split across subagents after this design is approved:

- one agent extracts JSON data and Godot loading
- one agent builds the HTML editor shell and forms
- one agent adds validation and tests

The main thread should integrate and run final verification.
