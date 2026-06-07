import re
from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]
MAIN_SCRIPT = ROOT / "scripts" / "Main.gd"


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
        self.assertIn("肃清区域", script)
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
        self.assertIn("Rect2(Vector2(24, 92), Vector2(1350, 940))", script)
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


if __name__ == "__main__":
    unittest.main()
