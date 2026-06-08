# Camp Construction Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the first playable camp-construction loop: automatic hero preparation through supply, blacksmith, and canteen services, plus basic inventory, equipment, potions, and party grouping.

**Architecture:** Keep this prototype in `scripts/Main.gd`, matching the current single-file Godot slice, and add one editable `data/camp_services.json` file for camp economy definitions. Tests remain contract-style in `tests/test_mvp_contract.py`, asserting that the data file parses and the GDScript exposes the required systems and labels.

**Tech Stack:** Godot 4 GDScript, JSON data files, Python `unittest` contract tests.

---

### Task 1: Data and Contract Tests

**Files:**
- Modify: `tests/test_mvp_contract.py`
- Create: `data/camp_services.json`
- Modify: `scripts/Main.gd`

- [ ] **Step 1: Write failing contract tests**

Add tests requiring `data/camp_services.json` and the named camp service functions:

```python
def test_camp_services_data_exists_and_parses(self):
    path = DATA_DIR / "camp_services.json"
    self.assertTrue(path.exists(), "camp_services.json should exist under data/")
    data = json.loads(path.read_text(encoding="utf-8"))
    for key in ["recipes", "potions", "equipment", "buildings"]:
        self.assertIn(key, data)
    self.assertEqual(data["potions"][0]["stack_size"], 5)
    self.assertEqual(data["recipes"][0]["duration_seconds"], 600)

def test_camp_construction_system_contract_is_present(self):
    script = MAIN_SCRIPT.read_text(encoding="utf-8")
    for function_name in [
        "_normalize_camp_services",
        "_setup_camp_state",
        "_start_camp_preparation",
        "_update_camp_preparation",
        "_update_potion_usage",
        "_find_equipment_purchase",
        "_equipment_score",
        "_build_camp_management_panel",
        "_open_party_panel",
    ]:
        self.assertIn(f"func {function_name}", script)
    for text in ["食堂", "铁匠铺", "补给站", "酒馆", "护符", "续航强度", "防御 +"]:
        self.assertIn(text, script)
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `python -m unittest tests.test_mvp_contract.WildernessCombatMvpContract.test_camp_services_data_exists_and_parses tests.test_mvp_contract.WildernessCombatMvpContract.test_camp_construction_system_contract_is_present -v`

Expected: FAIL because `camp_services.json` and the new functions do not exist.

- [ ] **Step 3: Add camp data and loader stubs**

Create `data/camp_services.json` with recipes, potions, equipment, and building defaults from the design. Add `camp_service_data`, `camp_building_state`, `building_inventory`, `parties`, and `next_party_id` variables to `scripts/Main.gd`. Add `_normalize_camp_services` and `_setup_camp_state`, and call them from `_load_game_data` / `_ready`.

- [ ] **Step 4: Run tests to verify they pass for data and stubs**

Run the same unittest command.

Expected: PASS for the new contract tests.

### Task 2: Automatic Preparation State Machine

**Files:**
- Modify: `tests/test_mvp_contract.py`
- Modify: `scripts/Main.gd`

- [ ] **Step 1: Write failing contract tests**

Add a test requiring the preparation states and timers:

```python
def test_heroes_prepare_before_orders_and_canteen_replaces_recovery(self):
    script = MAIN_SCRIPT.read_text(encoding="utf-8")
    for text in [
        '"preparing_supply"',
        '"buying_supply"',
        '"preparing_blacksmith"',
        '"buying_equipment"',
        '"preparing_canteen"',
        '"eating_paid"',
        '"eating_free"',
        '"waiting_party"',
        "_finish_camp_preparation",
        "_dispatch_prepared_hero",
    ]:
        self.assertIn(text, script)
    self.assertIn("100% / 15", script)
    self.assertIn("免费慢恢复", script)
```

- [ ] **Step 2: Run test to verify it fails**

Run: `python -m unittest tests.test_mvp_contract.WildernessCombatMvpContract.test_heroes_prepare_before_orders_and_canteen_replaces_recovery -v`

Expected: FAIL because the state machine is missing.

- [ ] **Step 3: Implement preparation states**

Change `_start_hero_order` so it records pending order data and starts `_start_camp_preparation` instead of immediately moving. Add `_update_camp_preparation` to `_process`. Implement supply purchase, equipment purchase, canteen paid/free eating, and `_finish_camp_preparation`.

- [ ] **Step 4: Run the targeted test**

Run the targeted unittest command again.

Expected: PASS.

### Task 3: Potions, Equipment, Buffs, and Combat Effects

**Files:**
- Modify: `tests/test_mvp_contract.py`
- Modify: `scripts/Main.gd`

- [ ] **Step 1: Write failing contract tests**

Add a test requiring potion cooldown, defense buff, equipment stats, and hero inventory fields:

```python
def test_potions_equipment_and_defense_buff_are_applied(self):
    script = MAIN_SCRIPT.read_text(encoding="utf-8")
    for text in [
        '"potion_cooldown"',
        '"potion_bag"',
        '"equipment"',
        '"endurance_percent"',
        '"defense_buff_percent"',
        '"defense_buff_timer"',
        "_use_best_available_potion",
        "_effective_monster_damage",
        "_apply_equipment_stats",
        "攻击 * 2 + 防御 * 1.5 + 最大生命 * 0.1",
    ]:
        self.assertIn(text, script)
```

- [ ] **Step 2: Run test to verify it fails**

Run: `python -m unittest tests.test_mvp_contract.WildernessCombatMvpContract.test_potions_equipment_and_defense_buff_are_applied -v`

Expected: FAIL because combat effects are missing.

- [ ] **Step 3: Implement effects**

Add hero inventory fields, apply equipment stat deltas on purchase, decrement potion and buff timers, drink the lowest-level available potion below 30% HP, and reduce incoming monster damage by active defense buff percent.

- [ ] **Step 4: Run targeted test**

Run the targeted unittest command again.

Expected: PASS.

### Task 4: Camp UI and Party Controls

**Files:**
- Modify: `tests/test_mvp_contract.py`
- Modify: `scripts/Main.gd`

- [ ] **Step 1: Write failing contract tests**

Add a test requiring camp management controls and party data:

```python
def test_camp_management_ui_and_parties_are_present(self):
    script = MAIN_SCRIPT.read_text(encoding="utf-8")
    for text in [
        "camp_management_panel",
        "camp_status_label",
        "party_panel",
        "party_checks",
        "_refresh_camp_status",
        "_manufacture_current_potion",
        "_manufacture_next_equipment",
        "_upgrade_building",
        "_create_party_from_checks",
        "_disband_all_parties",
        '"party_id"',
    ]:
        self.assertIn(text, script)
```

- [ ] **Step 2: Run test to verify it fails**

Run: `python -m unittest tests.test_mvp_contract.WildernessCombatMvpContract.test_camp_management_ui_and_parties_are_present -v`

Expected: FAIL because camp UI and party controls are missing.

- [ ] **Step 3: Implement camp panel and party panel**

Add a compact camp panel with buttons for recipe/potion cycling, manufacturing, upgrades, and opening the party panel. Add party checkboxes for heroes, create party, and disband all parties. Make assignment expand selected party members so grouped heroes prepare and depart together.

- [ ] **Step 4: Run full contract suite**

Run: `python -m unittest tests.test_mvp_contract -v`

Expected: PASS.

## Self-Review

- Spec coverage: The plan covers automatic service order, paid/free canteen recovery, potion use, equipment purchase, finite inventory, manual manufacture, building upgrades, and basic parties.
- Scope intentionally deferred: materials, equipment resale, food ingredients, friendship, research queues, and multiple auto-selected recipes remain out of scope per design.
- Type consistency: Camp data is loaded through dictionaries and arrays, matching existing `Main.gd` JSON normalization style.
