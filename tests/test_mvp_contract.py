import re
import json
from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]
MAIN_SCRIPT = ROOT / "scripts" / "Main.gd"
DATA_DIR = ROOT / "data"
EDITOR_FILE = ROOT / "tools" / "data_editor.html"


class WildernessCombatMvpContract(unittest.TestCase):
    def test_godot_project_points_to_main_scene(self):
        project = (ROOT / "project.godot").read_text(encoding="utf-8")
        self.assertIn('run/main_scene="res://scenes/Main.tscn"', project)
        self.assertIn("window/size/viewport_width=1920", project)
        self.assertIn("window/size/viewport_height=1080", project)

        scene = (ROOT / "scenes" / "Main.tscn").read_text(encoding="utf-8")
        self.assertIn('path="res://scripts/Main.gd"', scene)

    def test_first_slice_contains_required_play_entities(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertGreaterEqual(len(re.findall(r'"risk_preference"', script)), 3)
        self.assertGreaterEqual(len(re.findall(r'"threat"', script)), 3)
        self.assertIn("探索", script)
        self.assertIn("肃清营地", script)
        self.assertIn("剿灭巢穴", script)
        self.assertIn("主动", script)
        self.assertIn("被动", script)

    def test_core_loop_behaviors_are_present(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for behavior in [
            "_choose_hero_for_area",
            "_update_heroes",
            "_update_combat",
            "_kill_monster",
            "_grant_area_rewards",
            "_update_respawns",
            "_add_log",
        ]:
            self.assertIn(f"func {behavior}", script)

    def test_rescue_loop_contract_is_present(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("RESCUE_SPEED", script)
        self.assertIn("RECOVERY_DURATION := 34.0", script)
        self.assertIn("RECOVERY_HP_PER_SECOND := 0.03", script)
        self.assertIn("rescue_team", script)
        self.assertIn("_request_rescue", script)
        self.assertIn("_update_rescue_team", script)
        self.assertIn("_update_recovering_heroes", script)
        self.assertIn("担回", script)

    def test_monsters_return_home_and_recover_when_disengaged(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("MONSTER_RETURN_SPEED", script)
        self.assertIn("MONSTER_HP_RECOVERY_PER_SECOND", script)
        self.assertIn('"spawn_position"', script)
        self.assertIn("_target_for_monster", script)
        self.assertIn("_return_monster_to_spawn", script)
        self.assertIn("_recover_disengaged_monster", script)

    def test_exploration_fog_and_nests_are_present(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for required in [
            "FOG_CELL_SIZE",
            "VISION_RADIUS",
            "NEST_SPAWN_INTERVAL",
            "MAX_NESTS",
            "nests",
            "_reveal_at",
            "_is_position_discovered",
            "_spawn_random_nest",
            "_damage_nest",
            '"destroy_nest"',
        ]:
            self.assertIn(required, script)

    def test_hero_vision_is_tighter_for_exploration(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("VISION_RADIUS := 105.0", script)

    def test_map_is_larger_and_discovered_targets_stay_visible(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("Rect2(Vector2(24, 92), Vector2(1540, 940))", script)
        self.assertIn("func _is_discovered_area_position", script)
        self.assertIn("func _is_discovered_nest_position", script)
        self.assertIn("_is_discovered_area_position(position)", script)
        self.assertIn("_is_discovered_nest_position(position)", script)

    def test_camp_roads_and_heroes_keep_vision(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("func _is_camp_vision_position", script)
        self.assertIn("func _is_hero_vision_position", script)
        self.assertIn("_is_camp_vision_position(position)", script)
        self.assertIn("_is_hero_vision_position(position)", script)
        self.assertNotIn("discovered_circles.pop_front()", script)

    def test_group_respawn_replaces_per_monster_respawn(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("DISENGAGE_TO_RESPAWN_SECONDS", script)
        self.assertIn("GROUP_RESPAWN_SECONDS", script)
        self.assertIn("_update_area_group_respawn", script)
        self.assertIn("_update_nest_group_respawn", script)
        self.assertIn("_respawn_area_group", script)
        self.assertIn("_respawn_nest_group", script)
        self.assertNotIn('"respawn_minutes"', script)
        self.assertNotIn("_respawn_monster", script)

    def test_larger_camp_has_buildings(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("Rect2(Vector2(24, 92), Vector2(1540, 940))", script)
        self.assertIn("CAMP_SAFE_RADIUS := 230.0", script)
        self.assertIn("CAMP_BUILDINGS", script)
        for building in ["调度桌", "酒馆", "铁匠铺", "休息室", "补给站"]:
            self.assertIn(building, script)
        self.assertIn("func _draw_camp_buildings", script)

    def test_monster_camps_and_wild_monsters_exist(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("MONSTER_CAMP_DEFS", script)
        self.assertIn("怪物营地", script)
        self.assertIn("wild_monsters", script)
        self.assertIn("WILD_MONSTER_COUNT := 22", script)
        self.assertIn("WILD_MONSTER_RESPAWN_SECONDS", script)
        self.assertIn("_setup_wild_monsters", script)
        self.assertIn("_update_wild_monster_respawns", script)
        self.assertIn("_respawn_wild_monster", script)

    def test_default_monster_density_is_slightly_higher(self):
        camps = json.loads((DATA_DIR / "camps.json").read_text(encoding="utf-8"))["camps"]
        self.assertEqual([camp["monster_count"] for camp in camps], [6, 7, 8])

        spawns = json.loads((DATA_DIR / "spawns.json").read_text(encoding="utf-8"))
        self.assertEqual(spawns["nests"]["max_monsters_bonus"], 2)

    def test_kill_rewards_are_shared_to_nearby_heroes(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("KILL_REWARD_SHARE_RADIUS", script)
        self.assertIn("_grant_kill_rewards(monster, hero)", script)
        self.assertIn("func _nearby_reward_heroes", script)
        self.assertIn("reward_gold", script)
        self.assertIn("reward_xp", script)

    def test_material_rewards_are_removed(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertNotIn("materials", script)
        self.assertNotIn("材料", script)

    def test_heroes_have_level_and_pocket_gold(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        heroes = json.loads((DATA_DIR / "heroes.json").read_text(encoding="utf-8"))["heroes"]
        for hero in heroes:
            self.assertEqual(hero["level"], 1)
            self.assertIn("xp_to_next", hero)
            self.assertIn("level_up_hp", hero)
            self.assertIn("level_up_attack", hero)
        self.assertIn('"pocket_gold"', script)
        self.assertIn("func _add_hero_rewards", script)
        self.assertIn("func _try_level_up", script)

    def test_command_menu_replaces_top_buttons(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("command_button", script)
        self.assertIn("command_option_buttons", script)
        self.assertIn("func _toggle_command_menu", script)
        self.assertIn("func _set_command_mode", script)
        self.assertIn("Vector2(38, 990)", script)
        self.assertNotIn("explore_button", script)
        self.assertNotIn("clear_area_button", script)
        self.assertNotIn("destroy_nest_button", script)

    def test_command_cursor_and_assignment_panel_exist(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("func _draw_command_cursor", script)
        self.assertIn("func _draw_explore_cursor_icon", script)
        self.assertIn("func _open_assignment_panel", script)
        self.assertIn("func _confirm_assignment", script)
        self.assertIn("func _cancel_assignment", script)
        self.assertIn("hero_assignment_checks", script)

    def test_assignment_overrides_existing_hero_task(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("func _assign_order_to_selected_heroes", script)
        self.assertIn("func _can_assign_hero", script)
        self.assertIn("float(hero[\"hp\"]) > 0.0", script)
        self.assertIn("_reset_hero_for_override(hero)", script)

    def test_monster_aggro_is_smaller_and_ignores_camp(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("MONSTER_ALERT_BASE := 95.0", script)
        self.assertIn("MONSTER_ALERT_PER_THREAT := 8.0", script)
        self.assertIn("func _is_hero_inside_camp", script)
        self.assertIn("if _is_hero_inside_camp(nearby_hero):", script)
        self.assertNotIn("185.0 + float(monster[\"threat\"]) * 12.0", script)

    def test_right_click_context_commands_and_cancel(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("MOUSE_BUTTON_RIGHT", script)
        self.assertIn("func _open_context_command_menu", script)
        self.assertIn("func _select_context_command", script)
        self.assertIn("func _cancel_command_mode", script)
        self.assertIn("context_command_panel", script)
        self.assertIn("context_target_position", script)

    def test_right_click_context_filters_available_commands(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("func _available_context_commands", script)
        self.assertIn("_nest_at_position(position)", script)
        self.assertIn("_area_at_position(position)", script)
        self.assertIn('"destroy_nest"', script)
        self.assertIn('"clear_area"', script)
        self.assertIn('"guard"', script)
        self.assertIn('"explore"', script)
        self.assertIn("_set_context_command_button", script)

    def test_guard_order_holds_position_until_death(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("驻守", script)
        self.assertIn('"guard"', script)
        self.assertIn("func _update_guard_order", script)
        self.assertIn('"guard_position"', script)
        self.assertIn('hero["order"] == "guard"', script)
        self.assertIn('hero["order"] = ""', script)

    def test_reveal_circles_are_deduped_for_stationary_guards(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("DISCOVERY_CIRCLE_MIN_DISTANCE", script)
        self.assertIn("func _remember_discovered_circle", script)
        self.assertIn('if Vector2(circle["position"]).distance_to(position) < discovery_circle_min_distance:', script)
        self.assertNotIn("else:\n\t\t_reveal_at(pos, VISION_RADIUS)", script)

    def test_assignment_panel_has_dark_overlay(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("assignment_overlay: ColorRect", script)
        self.assertIn("Color(0.0, 0.0, 0.0, 0.58)", script)
        self.assertIn("assignment_overlay.visible = true", script)
        self.assertIn("assignment_overlay.visible = false", script)

    def test_large_game_map_can_be_panned(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn("map_view_offset", script)
        self.assertIn("map_pan_dragging", script)
        self.assertIn("func _screen_to_world", script)
        self.assertIn("func _world_to_screen", script)
        self.assertIn("func _center_view_on", script)
        self.assertIn("func _clamp_map_view_offset", script)
        self.assertIn("draw_set_transform(map_view_offset", script)
        self.assertIn("MOUSE_BUTTON_MIDDLE", script)
        self.assertIn("按住左键拖动空地", script)

    def test_editable_data_files_exist_and_parse(self):
        expected_files = ["world.json", "heroes.json", "monsters.json", "camps.json", "spawns.json"]
        for filename in expected_files:
            path = DATA_DIR / filename
            self.assertTrue(path.exists(), f"{filename} should exist under data/")
            with path.open("r", encoding="utf-8") as handle:
                parsed = json.load(handle)
            self.assertIsInstance(parsed, dict)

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

    def test_idle_camp_heroes_recover_then_chat_in_tavern(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for text in [
            "_update_camp_idle_behaviors(delta)",
            "func _update_camp_idle_behaviors",
            "func _should_start_idle_camp_activity",
            "func _start_idle_canteen_recovery",
            "func _start_tavern_chat",
            '"chatting_tavern"',
            "没事做，去食堂慢慢回血",
            "去酒馆聊天",
        ]:
            self.assertIn(text, script)

        idle_update = re.search(r"func _update_camp_idle_behaviors\(.*?func _", script, re.S)
        self.assertIsNotNone(idle_update)
        self.assertIn("float(hero[\"hp\"]) < float(hero[\"max_hp\"])", idle_update.group(0))
        self.assertIn("_start_idle_canteen_recovery(hero)", idle_update.group(0))
        self.assertIn("_start_tavern_chat(hero)", idle_update.group(0))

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

    def test_hero_detail_panel_shows_inventory_and_sets_endurance(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for text in [
            "hero_detail_panel",
            "hero_detail_title_label",
            "hero_detail_stats_label",
            "hero_detail_inventory_label",
            "hero_endurance_buttons",
            "selected_hero_id",
            "func _build_hero_detail_panel",
            "func _hero_at_position",
            "func _open_hero_detail_panel",
            "func _refresh_hero_detail_panel",
            "func _set_selected_hero_endurance",
            "续航强度",
            "药水背包",
            "装备",
            "10%",
            "50%",
        ]:
            self.assertIn(text, script)

        gui_input = re.search(r"func _gui_input\(.*?func _handle_command_target", script, re.S)
        self.assertIsNotNone(gui_input)
        self.assertIn("_hero_at_position(world_position)", gui_input.group(0))
        self.assertIn("_open_hero_detail_panel", gui_input.group(0))

        set_endurance = re.search(r"func _set_selected_hero_endurance\(.*?func _", script, re.S)
        self.assertIsNotNone(set_endurance)
        self.assertIn('hero["endurance_percent"] = percent', set_endurance.group(0))
        self.assertIn("_refresh_hero_detail_panel()", set_endurance.group(0))

    def test_assignment_panel_auto_checks_party_members(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for text in [
            "assignment_syncing_party_checks",
            "_sync_assignment_party_checks",
            "_set_assignment_party_checked",
            ".toggled.connect",
        ]:
            self.assertIn(text, script)

    def test_reassignment_returns_to_camp_without_teleporting(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for text in [
            '"returning_for_preparation"',
            "_return_to_camp_for_preparation",
            "_begin_camp_services",
        ]:
            self.assertIn(text, script)
        start_prep = re.search(r"func _start_camp_preparation\(.*?func _", script, re.S)
        self.assertIsNotNone(start_prep)
        self.assertNotIn('hero["position"] = _camp_slot_for_hero(hero)', start_prep.group(0))

    def test_units_have_collision_radii_and_separate_when_overlapping(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for text in [
            "HERO_COLLISION_RADIUS",
            "MONSTER_COLLISION_RADIUS",
            '"collision_radius"',
            "_apply_unit_separation",
            "_separate_actor_pair",
            "_actor_collision_radius",
        ]:
            self.assertIn(text, script)

    def test_units_show_health_bars_and_hero_service_progress(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for text in [
            "_draw_unit_health_bar",
            "_draw_hero_service_progress",
            "_hero_service_progress",
            '"service_total_time"',
            '"buying_supply"',
            '"buying_equipment"',
            '"eating_paid"',
            '"eating_free"',
            "Color(0.0, 0.0, 0.0, 0.62)",
        ]:
            self.assertIn(text, script)

    def test_monsters_use_bar_health_without_old_ring(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        draw_monsters = re.search(r"func _draw_monsters\(.*?func _draw_heroes", script, re.S)
        self.assertIsNotNone(draw_monsters)
        self.assertIn("_draw_unit_health_bar", draw_monsters.group(0))
        self.assertNotIn("draw_arc(pos, 17.0", draw_monsters.group(0))

    def test_debug_status_overlay_uses_two_columns(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for text in [
            "DEBUG_PANEL_LEFT_X",
            "DEBUG_PANEL_COLUMN_WIDTH",
            "DEBUG_PANEL_COLUMN_GAP",
            "func _layout_debug_labels",
        ]:
            self.assertIn(text, script)

        layout = re.search(r"func _layout_debug_labels\(.*?func _make_command_option_button", script, re.S)
        self.assertIsNotNone(layout)
        layout_body = layout.group(0)
        self.assertIn("var right_x := left_x + DEBUG_PANEL_COLUMN_WIDTH + DEBUG_PANEL_COLUMN_GAP", layout_body)
        self.assertIn("hero_status_label.position = Vector2(left_x, DEBUG_PANEL_TOP_Y)", layout_body)
        self.assertIn("area_status_label.position = Vector2(left_x, DEBUG_PANEL_AREA_Y)", layout_body)
        self.assertIn("log_label.position = Vector2(right_x, DEBUG_PANEL_TOP_Y)", layout_body)
        self.assertNotIn("log_label.position = Vector2(1588, 655)", script)

    def test_godot_loads_editable_json_data(self):
        script = MAIN_SCRIPT.read_text(encoding="utf-8")
        for function_name in [
            "func _load_game_data",
            "func _load_json_file",
            "func _normalize_world_data",
            "func _normalize_hero_defs",
            "func _normalize_monster_templates",
            "func _normalize_camp_defs",
            "func _normalize_spawn_data",
        ]:
            self.assertIn(function_name, script)
        self.assertIn("res://data/world.json", script)
        self.assertIn("res://data/heroes.json", script)
        self.assertIn("res://data/monsters.json", script)
        self.assertIn("res://data/camps.json", script)
        self.assertIn("res://data/spawns.json", script)
        self.assertIn("monster_templates", script)

    def test_data_editor_html_exists_with_import_export_and_validation(self):
        self.assertTrue(EDITOR_FILE.exists(), "tools/data_editor.html should exist")
        html = EDITOR_FILE.read_text(encoding="utf-8")
        for text in ["世界", "英雄", "怪物", "怪物营地", "刷新"]:
            self.assertIn(text, html)
        for text in ["导入 JSON", "导出当前页", "导出全部", "校验数据", "地图编辑说明"]:
            self.assertIn(text, html)
        for function_name in [
            "importJson",
            "exportCurrent",
            "exportAll",
            "validateData",
            "validateUniqueIds",
            "validateMonsterReferences",
            "validatePositiveNumber",
            "validateRect",
            "validatePointInMap",
            "drawMapPreview",
        ]:
            self.assertIn(function_name, html)
        self.assertIn("<canvas", html)

    def test_data_editor_supports_dragging_map_regions_and_points(self):
        html = EDITOR_FILE.read_text(encoding="utf-8")
        for text in ["拖动营地中心点", "拖动矩形移动", "拖边 / 拖角缩放", "拖动野怪点和巢穴点"]:
            self.assertIn(text, html)
        for function_name in [
            "canvasPointFromEvent",
            "canvasToMap",
            "hitTestMapObject",
            "hitTestRectHandle",
            "applyMapDrag",
            "applyRectMove",
            "applyRectResize",
            "applyPointMove",
            "syncSelectionFromHit",
        ]:
            self.assertIn(function_name, html)
        self.assertIn("draggingMapObject", html)
        self.assertIn("MIN_DRAG_RECT_SIZE", html)

    def test_data_editor_can_write_json_to_selected_data_directory(self):
        html = EDITOR_FILE.read_text(encoding="utf-8")
        for text in ["选择 data 目录", "写入 data 目录", "浏览器不支持直接写入文件", "showDirectoryPicker"]:
            self.assertIn(text, html)
        for function_name in [
            "chooseDataDirectory",
            "writeCurrentToDataDirectory",
            "writeAllToDataDirectory",
            "writeJsonFileToDirectory",
            "ensureDataDirectoryHandle",
        ]:
            self.assertIn(function_name, html)
        self.assertIn("dataDirectoryHandle", html)
        self.assertIn("createWritable", html)


if __name__ == "__main__":
    unittest.main()
