extends Control

const MAP_RECT := Rect2(Vector2(24, 92), Vector2(1350, 940))
const BASE_POS := Vector2(699, 562)
const HERO_SPEED := 175.0
const MONSTER_SPEED := 96.0
const MONSTER_RETURN_SPEED := 118.0
const MONSTER_HP_RECOVERY_PER_SECOND := 0.04
const RESCUE_SPEED := 245.0
const ENGAGE_DISTANCE := 42.0
const VISION_RADIUS := 105.0
const FOG_CELL_SIZE := 56.0
const CAMP_SAFE_RADIUS := 175.0
const NEST_SPAWN_INTERVAL := 60.0
const MAX_NESTS := 5
const DISENGAGE_TO_RESPAWN_SECONDS := 10.0
const GROUP_RESPAWN_SECONDS := 30.0
const RECOVERY_DURATION := 34.0
const RECOVERY_HP_PER_SECOND := 0.03
const MAX_LOG_LINES := 16

const AREA_DEFS := [
	{
		"id": "meadow",
		"name": "北侧林地",
		"rect": Rect2(Vector2(78, 135), Vector2(410, 245)),
		"monster_count": 4,
		"active": false,
		"attack": 5,
		"threat": 2,
		"reward": {"gold": 18, "xp": 12, "materials": 2},
	},
	{
		"id": "ruins",
		"name": "东侧废丘",
		"rect": Rect2(Vector2(960, 145), Vector2(365, 260)),
		"monster_count": 5,
		"active": true,
		"attack": 7,
		"threat": 4,
		"reward": {"gold": 32, "xp": 22, "materials": 4},
	},
	{
		"id": "marsh",
		"name": "西南沼泽",
		"rect": Rect2(Vector2(92, 760), Vector2(445, 235)),
		"monster_count": 6,
		"active": true,
		"attack": 9,
		"threat": 6,
		"reward": {"gold": 48, "xp": 35, "materials": 7},
	},
]

const HERO_DEFS := [
	{"id": "lin", "name": "林恩", "hp": 90, "mp": 42, "attack": 12, "risk_preference": 3},
	{"id": "mira", "name": "米拉", "hp": 72, "mp": 62, "attack": 10, "risk_preference": 5},
	{"id": "dorn", "name": "多恩", "hp": 118, "mp": 34, "attack": 15, "risk_preference": 7},
]

var areas: Array[Dictionary] = []
var heroes: Array[Dictionary] = []
var nests: Array[Dictionary] = []
var discovered_circles: Array[Dictionary] = []
var logs: Array[String] = []
var command_mode := ""
var selected_target_name := "未选择"
var hover_area_id := ""
var resources := {"gold": 0, "xp": 0, "materials": 0}
var nest_spawn_timer := 12.0
var next_nest_id := 1
var rescue_queue: Array[String] = []
var rescue_team := {
	"active": false,
	"state": "idle",
	"position": BASE_POS,
	"target_hero_id": "",
}
var rng := RandomNumberGenerator.new()

var explore_button: Button
var clear_area_button: Button
var destroy_nest_button: Button
var hero_status_label: Label
var area_status_label: Label
var log_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()
	_build_ui()
	_setup_areas()
	_setup_heroes()
	_reveal_at(BASE_POS, CAMP_SAFE_RADIUS)
	_add_log("原型已启动：营地在中央。选择“探索 / 肃清区域 / 剿灭巢穴”后点击地图。")


func _process(delta: float) -> void:
	_update_hover_area()
	_update_nest_spawning(delta)
	_update_heroes(delta)
	_update_monsters(delta)
	_update_combat(delta)
	_update_rescue_team(delta)
	_update_recovering_heroes(delta)
	_update_respawns(delta)
	_update_debug_labels()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if command_mode == "":
			return
		if not MAP_RECT.has_point(event.position):
			return
		if command_mode == "explore":
			_assign_explore(event.position)
			accept_event()
		elif command_mode == "clear_area":
			var area: Dictionary = _area_at_position(event.position)
			if area.is_empty() or not bool(area["discovered"]):
				_add_log("肃清区域需要先探索并发现目标区域。")
				return
			_assign_clear_area(area)
			accept_event()
		elif command_mode == "destroy_nest":
			var nest: Dictionary = _nest_at_position(event.position)
			if nest.is_empty() or not bool(nest["discovered"]):
				_add_log("剿灭巢穴需要先探索并发现巢穴出生点。")
				return
			_assign_destroy_nest(nest)
			accept_event()


func _build_ui() -> void:
	explore_button = _make_command_button("探索", Vector2(38, 32), "explore")
	clear_area_button = _make_command_button("肃清区域", Vector2(178, 32), "clear_area")
	destroy_nest_button = _make_command_button("剿灭巢穴", Vector2(338, 32), "destroy_nest")

	hero_status_label = Label.new()
	hero_status_label.position = Vector2(1400, 34)
	hero_status_label.size = Vector2(475, 285)
	hero_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_status_label.add_theme_font_size_override("font_size", 20)
	add_child(hero_status_label)

	area_status_label = Label.new()
	area_status_label.position = Vector2(1400, 335)
	area_status_label.size = Vector2(475, 305)
	area_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	area_status_label.add_theme_font_size_override("font_size", 20)
	add_child(area_status_label)

	log_label = Label.new()
	log_label.position = Vector2(1400, 655)
	log_label.size = Vector2(475, 350)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 20)
	add_child(log_label)


func _make_command_button(label: String, pos: Vector2, command: String) -> Button:
	var button := Button.new()
	button.text = label
	button.position = pos
	button.size = Vector2(130, 48)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(func() -> void: _on_command_pressed(command))
	add_child(button)
	return button


func _setup_areas() -> void:
	areas.clear()
	for def in AREA_DEFS:
		var area: Dictionary = def.duplicate(true)
		area["monsters"] = []
		area["discovered"] = false
		area["reward_claimed"] = false
		area["disengage_timer"] = 0.0
		area["respawn_timer"] = 0.0
		_spawn_area_monsters(area)
		areas.append(area)


func _setup_heroes() -> void:
	heroes.clear()
	for i in range(HERO_DEFS.size()):
		var def: Dictionary = HERO_DEFS[i]
		heroes.append({
			"id": def["id"],
			"name": def["name"],
			"hp": float(def["hp"]),
			"max_hp": float(def["hp"]),
			"mp": float(def["mp"]),
			"max_mp": float(def["mp"]),
			"attack": float(def["attack"]),
			"risk_preference": int(def["risk_preference"]),
			"position": BASE_POS + Vector2(i * 46, -i * 26),
			"state": "idle",
			"order": "",
			"target_position": BASE_POS,
			"target_area_id": "",
			"target_nest_id": "",
			"target_monster": null,
			"attack_cooldown": 0.0,
			"hurt_cooldown": 0.0,
			"recovery_timer": 0.0,
			"last_reveal_position": BASE_POS,
		})


func _on_command_pressed(command: String) -> void:
	command_mode = command
	if command == "explore":
		_add_log("选择指令：探索。点击地图上的目标位置。")
	elif command == "clear_area":
		_add_log("选择指令：肃清区域。点击已探索出的区域。")
	elif command == "destroy_nest":
		_add_log("选择指令：剿灭巢穴。点击已发现的巢穴出生点。")


func _assign_explore(target_position: Vector2) -> void:
	command_mode = ""
	selected_target_name = "探索点"
	var hero = _choose_idle_hero()
	if hero == null:
		_add_log("没有可行动英雄执行探索。")
		return
	_start_hero_order(hero, "explore", target_position, "", "")
	_add_log("%s 出发探索未知区域。" % hero["name"])


func _assign_clear_area(area: Dictionary) -> void:
	command_mode = ""
	selected_target_name = area["name"]
	var hero = _choose_hero_for_area(area)
	if hero == null:
		_add_log("%s 威胁 %d：没有英雄愿意或能够前往。" % [area["name"], area["threat"]])
		return
	_start_hero_order(hero, "clear_area", Rect2(area["rect"]).get_center(), String(area["id"]), "")
	_add_log("%s 接受指令：肃清区域 %s。" % [hero["name"], area["name"]])


func _assign_destroy_nest(nest: Dictionary) -> void:
	command_mode = ""
	selected_target_name = nest["name"]
	var hero = _choose_idle_hero()
	if hero == null:
		_add_log("没有可行动英雄执行剿灭巢穴。")
		return
	_start_hero_order(hero, "destroy_nest", Vector2(nest["position"]), "", String(nest["id"]))
	_add_log("%s 接受指令：剿灭巢穴 %s。" % [hero["name"], nest["name"]])


func _start_hero_order(hero: Dictionary, order: String, target_position: Vector2, area_id: String, nest_id: String) -> void:
	hero["mp"] = maxf(0.0, float(hero["mp"]) - 6.0)
	hero["state"] = "moving"
	hero["order"] = order
	hero["target_position"] = target_position
	hero["target_area_id"] = area_id
	hero["target_nest_id"] = nest_id
	hero["target_monster"] = null
	hero["last_reveal_position"] = Vector2(hero["position"])


func _choose_idle_hero() -> Variant:
	var best_hero = null
	var best_hp := -1.0
	for hero in heroes:
		if hero["state"] != "idle":
			continue
		if hero["hp"] <= 0.0:
			continue
		if hero["mp"] < 6.0:
			continue
		if float(hero["hp"]) > best_hp:
			best_hp = float(hero["hp"])
			best_hero = hero
	return best_hero


func _choose_hero_for_area(area: Dictionary) -> Variant:
	var best_hero = null
	var best_score := 99999.0
	for hero in heroes:
		if hero["hp"] <= 0.0:
			continue
		if hero["state"] != "idle":
			continue
		if hero["risk_preference"] < area["threat"]:
			continue
		if hero["mp"] < 6.0:
			continue
		var score: float = float(hero["risk_preference"] - area["threat"]) + float(hero["max_hp"] - hero["hp"]) * 0.02
		if score < best_score:
			best_score = score
			best_hero = hero
	return best_hero


func _update_heroes(delta: float) -> void:
	for hero in heroes:
		if hero["hp"] <= 0.0:
			continue
		if hero["state"] != "moving" and hero["state"] != "fighting" and hero["state"] != "returning" and hero["state"] != "attacking_nest":
			continue

		_reveal_for_hero(hero)

		if hero["state"] == "returning":
			_move_toward(hero, BASE_POS, HERO_SPEED * delta)
			if Vector2(hero["position"]).distance_to(BASE_POS) < 10.0:
				_finish_hero_order(hero)
			continue

		var visible_monster = _nearest_visible_monster(hero)
		if visible_monster != null:
			_approach_or_fight_monster(hero, visible_monster, delta)
			continue

		if hero["order"] == "destroy_nest":
			_update_destroy_nest_order(hero, delta)
		elif hero["order"] == "clear_area":
			_update_clear_area_order(hero, delta)
		elif hero["order"] == "explore":
			_update_explore_order(hero, delta)
		else:
			hero["state"] = "returning"


func _update_explore_order(hero: Dictionary, delta: float) -> void:
	_move_toward(hero, Vector2(hero["target_position"]), HERO_SPEED * delta)
	if Vector2(hero["position"]).distance_to(Vector2(hero["target_position"])) < 12.0:
		_add_log("%s 完成探索，返回营地。" % hero["name"])
		hero["state"] = "returning"
		hero["target_monster"] = null


func _update_clear_area_order(hero: Dictionary, delta: float) -> void:
	var area: Dictionary = _area_by_id(String(hero["target_area_id"]))
	if area.is_empty() or _alive_monster_count(area) == 0:
		hero["state"] = "returning"
		hero["target_monster"] = null
		return

	var nearest = _nearest_alive_monster_in_area(area, Vector2(hero["position"]))
	if nearest != null:
		_move_toward(hero, Vector2(nearest["position"]), HERO_SPEED * delta)
	else:
		_move_toward(hero, Rect2(area["rect"]).get_center(), HERO_SPEED * delta)


func _update_destroy_nest_order(hero: Dictionary, delta: float) -> void:
	var nest: Dictionary = _nest_by_id(String(hero["target_nest_id"]))
	if nest.is_empty() or bool(nest["destroyed"]):
		hero["state"] = "returning"
		hero["target_nest_id"] = ""
		return

	var distance: float = Vector2(hero["position"]).distance_to(Vector2(nest["position"]))
	if distance > ENGAGE_DISTANCE:
		hero["state"] = "moving"
		_move_toward(hero, Vector2(nest["position"]), HERO_SPEED * delta)
	else:
		hero["state"] = "attacking_nest"
		if float(hero["attack_cooldown"]) <= 0.0:
			_damage_nest(nest, hero)
			hero["attack_cooldown"] = 0.85


func _approach_or_fight_monster(hero: Dictionary, monster: Dictionary, delta: float) -> void:
	hero["target_monster"] = monster
	var distance: float = Vector2(hero["position"]).distance_to(Vector2(monster["position"]))
	if distance > ENGAGE_DISTANCE:
		hero["state"] = "moving"
		_move_toward(hero, Vector2(monster["position"]), HERO_SPEED * delta)
	else:
		hero["state"] = "fighting"


func _finish_hero_order(hero: Dictionary) -> void:
	hero["state"] = "idle"
	hero["order"] = ""
	hero["target_area_id"] = ""
	hero["target_nest_id"] = ""
	hero["target_monster"] = null
	_add_log("%s 返回营地，等待下一条指令。" % hero["name"])


func _update_monsters(delta: float) -> void:
	for area in areas:
		for monster in area["monsters"]:
			_update_single_monster(area, monster, delta)
	for nest in nests:
		if bool(nest["destroyed"]):
			continue
		for monster in nest["monsters"]:
			_update_single_monster(nest, monster, delta)


func _update_single_monster(owner: Dictionary, monster: Dictionary, delta: float) -> void:
	if not monster["alive"]:
		return
	var target_hero = _target_for_monster(owner, monster)
	if target_hero == null:
		_return_monster_to_spawn(monster, delta)
		_recover_disengaged_monster(monster, delta)
		return
	if Vector2(monster["position"]).distance_to(Vector2(target_hero["position"])) > ENGAGE_DISTANCE:
		monster["position"] = Vector2(monster["position"]).move_toward(Vector2(target_hero["position"]), MONSTER_SPEED * delta)


func _update_combat(delta: float) -> void:
	for hero in heroes:
		hero["attack_cooldown"] = maxf(0.0, float(hero["attack_cooldown"]) - delta)
		hero["hurt_cooldown"] = maxf(0.0, float(hero["hurt_cooldown"]) - delta)
		if hero["hp"] <= 0.0 or hero["state"] != "fighting":
			continue

		var monster = hero["target_monster"]
		if monster == null or not monster["alive"]:
			hero["state"] = "moving"
			continue
		if Vector2(hero["position"]).distance_to(Vector2(monster["position"])) > ENGAGE_DISTANCE + 8.0:
			hero["state"] = "moving"
			continue

		if hero["attack_cooldown"] <= 0.0:
			monster["hp"] -= hero["attack"]
			hero["attack_cooldown"] = 0.7
			_add_log("%s 攻击怪物，造成 %.0f 伤害。" % [hero["name"], hero["attack"]])
			if monster["hp"] <= 0.0:
				_kill_monster(monster, hero)
				continue

		if hero["hurt_cooldown"] <= 0.0:
			hero["hp"] = maxf(0.0, float(hero["hp"]) - float(monster["attack"]))
			hero["hurt_cooldown"] = 1.05
			_add_log("怪物反击 %s，造成 %.0f 伤害。" % [hero["name"], monster["attack"]])
			if hero["hp"] <= 0.0:
				_knock_out_hero(hero)


func _damage_nest(nest: Dictionary, hero: Dictionary) -> void:
	nest["hp"] = maxf(0.0, float(nest["hp"]) - float(hero["attack"]))
	_add_log("%s 攻击巢穴 %s，造成 %.0f 伤害。" % [hero["name"], nest["name"], hero["attack"]])
	if nest["hp"] <= 0.0:
		nest["destroyed"] = true
		for monster in nest["monsters"]:
			monster["alive"] = false
		hero["state"] = "returning"
		hero["target_nest_id"] = ""
		hero["target_monster"] = null
		_add_log("%s 被击破，威胁源消失。" % nest["name"])


func _knock_out_hero(hero: Dictionary) -> void:
	hero["hp"] = 0.0
	hero["state"] = "awaiting_rescue"
	hero["order"] = ""
	hero["target_area_id"] = ""
	hero["target_nest_id"] = ""
	hero["target_monster"] = null
	hero["attack_cooldown"] = 0.0
	hero["hurt_cooldown"] = 0.0
	hero["recovery_timer"] = 0.0
	_add_log("%s 倒下！营地救援小队准备出发。" % hero["name"])
	_request_rescue(hero)


func _request_rescue(hero: Dictionary) -> void:
	var hero_id := String(hero["id"])
	if not rescue_queue.has(hero_id):
		rescue_queue.append(hero_id)
	if not bool(rescue_team["active"]):
		_dispatch_next_rescue()


func _dispatch_next_rescue() -> void:
	if rescue_queue.is_empty():
		rescue_team["active"] = false
		rescue_team["state"] = "idle"
		rescue_team["target_hero_id"] = ""
		rescue_team["position"] = BASE_POS
		return

	var hero_id: String = rescue_queue.pop_front()
	var hero = _hero_by_id(hero_id)
	if hero == null or hero["state"] != "awaiting_rescue":
		_dispatch_next_rescue()
		return

	rescue_team["active"] = true
	rescue_team["state"] = "going_to_hero"
	rescue_team["target_hero_id"] = hero_id
	rescue_team["position"] = BASE_POS
	_add_log("无敌救援小队出发，目标：%s。" % hero["name"])


func _update_rescue_team(delta: float) -> void:
	if not bool(rescue_team["active"]):
		_dispatch_next_rescue()
		return

	var hero = _hero_by_id(String(rescue_team["target_hero_id"]))
	if hero == null:
		_dispatch_next_rescue()
		return

	if rescue_team["state"] == "going_to_hero":
		rescue_team["position"] = Vector2(rescue_team["position"]).move_toward(Vector2(hero["position"]), RESCUE_SPEED * delta)
		if Vector2(rescue_team["position"]).distance_to(Vector2(hero["position"])) < 12.0:
			rescue_team["state"] = "carrying"
			hero["state"] = "being_rescued"
			_add_log("救援小队抵达，把 %s 担回营地。" % hero["name"])
	elif rescue_team["state"] == "carrying":
		rescue_team["position"] = Vector2(rescue_team["position"]).move_toward(BASE_POS, RESCUE_SPEED * delta)
		hero["position"] = Vector2(rescue_team["position"]) + Vector2(0, 22)
		if Vector2(rescue_team["position"]).distance_to(BASE_POS) < 14.0:
			hero["position"] = _camp_slot_for_hero(hero)
			hero["state"] = "recovering"
			hero["recovery_timer"] = RECOVERY_DURATION
			hero["target_monster"] = null
			_add_log("%s 被担回营地，开始 34 秒恢复。" % hero["name"])
			_dispatch_next_rescue()


func _update_recovering_heroes(delta: float) -> void:
	for hero in heroes:
		if hero["state"] != "recovering":
			continue
		hero["recovery_timer"] = maxf(0.0, float(hero["recovery_timer"]) - delta)
		hero["hp"] = minf(float(hero["max_hp"]), float(hero["hp"]) + float(hero["max_hp"]) * RECOVERY_HP_PER_SECOND * delta)
		if hero["recovery_timer"] <= 0.0:
			hero["hp"] = float(hero["max_hp"])
			hero["state"] = "idle"
			hero["recovery_timer"] = 0.0
			_add_log("%s 恢复完成，重新可出战。" % hero["name"])


func _kill_monster(monster: Dictionary, hero: Dictionary) -> void:
	monster["alive"] = false
	hero["target_monster"] = null
	hero["state"] = "moving"
	var owner := _monster_owner(monster)
	if not owner.is_empty() and String(monster["owner_type"]) == "area" and _alive_monster_count(owner) == 0:
		_grant_area_rewards(owner)
	_add_log("%s 击杀了一个怪物。" % hero["name"])


func _grant_area_rewards(area: Dictionary) -> void:
	if area["reward_claimed"]:
		return
	area["reward_claimed"] = true
	var reward: Dictionary = area["reward"]
	resources["gold"] += int(reward["gold"])
	resources["xp"] += int(reward["xp"])
	resources["materials"] += int(reward["materials"])
	_add_log("%s 清理完成：金币 +%d，经验 +%d，材料 +%d。" % [area["name"], reward["gold"], reward["xp"], reward["materials"]])


func _update_respawns(delta: float) -> void:
	for area in areas:
		_update_area_group_respawn(area, delta)
	for nest in nests:
		if not bool(nest["destroyed"]):
			_update_nest_group_respawn(nest, delta)


func _update_area_group_respawn(area: Dictionary, delta: float) -> void:
	var alive_count := _alive_monster_count(area)
	if alive_count == int(area["monster_count"]):
		area["disengage_timer"] = 0.0
		area["respawn_timer"] = 0.0
		area["reward_claimed"] = false
		return
	if _owner_in_combat(area):
		area["disengage_timer"] = 0.0
		area["respawn_timer"] = 0.0
		return
	area["disengage_timer"] = minf(DISENGAGE_TO_RESPAWN_SECONDS, float(area["disengage_timer"]) + delta)
	if area["disengage_timer"] >= DISENGAGE_TO_RESPAWN_SECONDS:
		area["respawn_timer"] = float(area["respawn_timer"]) + delta
		if area["respawn_timer"] >= GROUP_RESPAWN_SECONDS:
			_respawn_area_group(area)


func _update_nest_group_respawn(nest: Dictionary, delta: float) -> void:
	var alive_count := _alive_monster_count(nest)
	if alive_count == int(nest["max_monsters"]):
		nest["disengage_timer"] = 0.0
		nest["respawn_timer"] = 0.0
		return
	if _owner_in_combat(nest):
		nest["disengage_timer"] = 0.0
		nest["respawn_timer"] = 0.0
		return
	nest["disengage_timer"] = minf(DISENGAGE_TO_RESPAWN_SECONDS, float(nest["disengage_timer"]) + delta)
	if nest["disengage_timer"] >= DISENGAGE_TO_RESPAWN_SECONDS:
		nest["respawn_timer"] = float(nest["respawn_timer"]) + delta
		if nest["respawn_timer"] >= GROUP_RESPAWN_SECONDS:
			_respawn_nest_group(nest)


func _respawn_area_group(area: Dictionary) -> void:
	for monster in area["monsters"]:
		monster["alive"] = true
		monster["hp"] = float(monster["max_hp"])
		monster["position"] = Vector2(monster["spawn_position"])
	area["disengage_timer"] = 0.0
	area["respawn_timer"] = 0.0
	area["reward_claimed"] = false
	_add_log("%s 脱战后整片区域怪物复活至满。" % area["name"])


func _respawn_nest_group(nest: Dictionary) -> void:
	for monster in nest["monsters"]:
		monster["alive"] = true
		monster["hp"] = float(monster["max_hp"])
		monster["position"] = Vector2(monster["spawn_position"])
	nest["disengage_timer"] = 0.0
	nest["respawn_timer"] = 0.0
	_add_log("%s 脱战后补满巢穴怪物。" % nest["name"])


func _spawn_area_monsters(area: Dictionary) -> void:
	area["monsters"].clear()
	var rect: Rect2 = area["rect"]
	for i in range(int(area["monster_count"])):
		var col := i % 3
		var row := i / 3
		var offset := Vector2(86 + col * 98, 76 + row * 76)
		var pos := rect.position + Vector2(fmod(offset.x, rect.size.x - 52.0), fmod(offset.y, rect.size.y - 44.0))
		area["monsters"].append(_make_monster("area", String(area["id"]), pos, float(area["attack"]), int(area["threat"]), bool(area["active"])))


func _make_monster(owner_type: String, owner_id: String, pos: Vector2, attack: float, threat: int, active: bool) -> Dictionary:
	var max_hp := 18.0 + float(threat) * 5.0
	return {
		"owner_type": owner_type,
		"owner_id": owner_id,
		"hp": max_hp,
		"max_hp": max_hp,
		"attack": attack,
		"threat": threat,
		"active": active,
		"alive": true,
		"position": pos,
		"spawn_position": pos,
	}


func _update_nest_spawning(delta: float) -> void:
	nest_spawn_timer -= delta
	if nest_spawn_timer > 0.0:
		return
	nest_spawn_timer += NEST_SPAWN_INTERVAL
	if _active_nest_count() >= MAX_NESTS:
		return
	_spawn_random_nest()


func _spawn_random_nest() -> void:
	var pos := _random_nest_position()
	var strength := rng.randi_range(1, 3)
	var nest := {
		"id": "nest_%d" % next_nest_id,
		"name": "怪物巢穴%d" % next_nest_id,
		"position": pos,
		"strength": strength,
		"hp": 42.0 + float(strength) * 34.0,
		"max_hp": 42.0 + float(strength) * 34.0,
		"attack": 4.0 + float(strength) * 2.0,
		"threat": 2 + strength * 2,
		"max_monsters": strength + 1,
		"monsters": [],
		"discovered": false,
		"destroyed": false,
		"disengage_timer": 0.0,
		"respawn_timer": 0.0,
	}
	next_nest_id += 1
	_spawn_nest_monsters(nest)
	nests.append(nest)
	_add_log("%s 在迷雾中出现，强度 %d。" % [nest["name"], strength])


func _spawn_nest_monsters(nest: Dictionary) -> void:
	nest["monsters"].clear()
	for i in range(int(nest["max_monsters"])):
		var angle := TAU * float(i) / maxf(1.0, float(nest["max_monsters"]))
		var pos := Vector2(nest["position"]) + Vector2(cos(angle), sin(angle)) * (48.0 + float(i % 2) * 18.0)
		nest["monsters"].append(_make_monster("nest", String(nest["id"]), pos, float(nest["attack"]), int(nest["threat"]), true))


func _random_nest_position() -> Vector2:
	for attempt in range(40):
		var pos := Vector2(
			rng.randf_range(MAP_RECT.position.x + 80.0, MAP_RECT.end.x - 80.0),
			rng.randf_range(MAP_RECT.position.y + 80.0, MAP_RECT.end.y - 80.0)
		)
		if pos.distance_to(BASE_POS) > CAMP_SAFE_RADIUS + 90.0:
			return pos
	return MAP_RECT.position + MAP_RECT.size * 0.72


func _active_nest_count() -> int:
	var count := 0
	for nest in nests:
		if not bool(nest["destroyed"]):
			count += 1
	return count


func _move_toward(actor: Dictionary, target: Vector2, distance: float) -> void:
	actor["position"] = Vector2(actor["position"]).move_toward(target, distance)


func _nearest_visible_monster(hero: Dictionary) -> Variant:
	var best = null
	var best_distance := INF
	for monster in _all_alive_monsters():
		var distance: float = Vector2(hero["position"]).distance_to(Vector2(monster["position"]))
		if distance > VISION_RADIUS:
			continue
		if distance < best_distance:
			best_distance = distance
			best = monster
	return best


func _nearest_alive_monster_in_area(area: Dictionary, from_position: Vector2) -> Variant:
	var best = null
	var best_distance := INF
	for monster in area["monsters"]:
		if not monster["alive"]:
			continue
		var distance: float = from_position.distance_to(Vector2(monster["position"]))
		if distance < best_distance:
			best_distance = distance
			best = monster
	return best


func _all_alive_monsters() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for area in areas:
		for monster in area["monsters"]:
			if monster["alive"]:
				result.append(monster)
	for nest in nests:
		if bool(nest["destroyed"]):
			continue
		for monster in nest["monsters"]:
			if monster["alive"]:
				result.append(monster)
	return result


func _nearest_living_hero(from_position: Vector2) -> Variant:
	var best = null
	var best_distance := INF
	for hero in heroes:
		if hero["hp"] <= 0.0:
			continue
		if hero["state"] == "recovering" or hero["state"] == "awaiting_rescue" or hero["state"] == "being_rescued":
			continue
		var distance: float = from_position.distance_to(Vector2(hero["position"]))
		if distance < best_distance:
			best_distance = distance
			best = hero
	return best


func _target_for_monster(owner: Dictionary, monster: Dictionary) -> Variant:
	var nearby_hero = _nearest_living_hero(Vector2(monster["position"]))
	if nearby_hero == null:
		return null

	var distance: float = Vector2(monster["position"]).distance_to(Vector2(nearby_hero["position"]))
	if distance <= ENGAGE_DISTANCE:
		return nearby_hero

	var hero_in_owner := false
	if String(monster["owner_type"]) == "area":
		hero_in_owner = Rect2(owner["rect"]).has_point(Vector2(nearby_hero["position"]))
	else:
		hero_in_owner = Vector2(owner["position"]).distance_to(Vector2(nearby_hero["position"])) < VISION_RADIUS + 55.0

	var alert_distance := 185.0 + float(monster["threat"]) * 12.0
	if bool(monster["active"]) and (hero_in_owner or distance < alert_distance):
		return nearby_hero

	return null


func _return_monster_to_spawn(monster: Dictionary, delta: float) -> void:
	monster["position"] = Vector2(monster["position"]).move_toward(Vector2(monster["spawn_position"]), MONSTER_RETURN_SPEED * delta)


func _recover_disengaged_monster(monster: Dictionary, delta: float) -> void:
	if float(monster["hp"]) >= float(monster["max_hp"]):
		return
	monster["hp"] = minf(float(monster["max_hp"]), float(monster["hp"]) + float(monster["max_hp"]) * MONSTER_HP_RECOVERY_PER_SECOND * delta)


func _owner_in_combat(owner: Dictionary) -> bool:
	for monster in owner["monsters"]:
		if not monster["alive"]:
			continue
		if _target_for_monster(owner, monster) != null:
			return true
	for hero in heroes:
		var target = hero["target_monster"]
		if target == null:
			continue
		if not target["alive"]:
			continue
		if _monster_belongs_to_owner(target, owner):
			return true
	return false


func _monster_belongs_to_owner(monster: Dictionary, owner: Dictionary) -> bool:
	if String(monster["owner_type"]) == "area":
		return owner.has("rect") and String(owner["id"]) == String(monster["owner_id"])
	return owner.has("max_monsters") and String(owner["id"]) == String(monster["owner_id"])


func _monster_owner(monster: Dictionary) -> Dictionary:
	if String(monster["owner_type"]) == "area":
		return _area_by_id(String(monster["owner_id"]))
	return _nest_by_id(String(monster["owner_id"]))


func _hero_by_id(hero_id: String) -> Variant:
	for hero in heroes:
		if hero["id"] == hero_id:
			return hero
	return null


func _camp_slot_for_hero(hero: Dictionary) -> Vector2:
	for i in range(heroes.size()):
		if heroes[i]["id"] == hero["id"]:
			return BASE_POS + Vector2(i * 46, -i * 26)
	return BASE_POS


func _alive_monster_count(owner: Dictionary) -> int:
	var count := 0
	for monster in owner["monsters"]:
		if monster["alive"]:
			count += 1
	return count


func _dead_monster_count(owner: Dictionary) -> int:
	var count := 0
	for monster in owner["monsters"]:
		if not monster["alive"]:
			count += 1
	return count


func _area_by_id(area_id: String) -> Dictionary:
	for area in areas:
		if area["id"] == area_id:
			return area
	return {}


func _nest_by_id(nest_id: String) -> Dictionary:
	for nest in nests:
		if nest["id"] == nest_id and not bool(nest["destroyed"]):
			return nest
	return {}


func _area_at_position(position: Vector2) -> Dictionary:
	for area in areas:
		if area["rect"].has_point(position):
			return area
	return {}


func _nest_at_position(position: Vector2) -> Dictionary:
	for nest in nests:
		if bool(nest["destroyed"]):
			continue
		if Vector2(nest["position"]).distance_to(position) < 34.0:
			return nest
	return {}


func _update_hover_area() -> void:
	var area: Dictionary = _area_at_position(get_local_mouse_position())
	hover_area_id = ""
	if not area.is_empty():
		hover_area_id = area["id"]


func _reveal_for_hero(hero: Dictionary) -> void:
	var pos := Vector2(hero["position"])
	if pos.distance_to(Vector2(hero["last_reveal_position"])) > 48.0:
		_reveal_at(pos, VISION_RADIUS)
		hero["last_reveal_position"] = pos
	else:
		_reveal_at(pos, VISION_RADIUS)


func _reveal_at(position: Vector2, radius: float = VISION_RADIUS) -> void:
	discovered_circles.append({"position": position, "radius": radius})
	for area in areas:
		if _circle_intersects_rect(position, radius, Rect2(area["rect"])):
			if not bool(area["discovered"]):
				_add_log("发现区域：%s。" % area["name"])
			area["discovered"] = true
	for nest in nests:
		if bool(nest["destroyed"]):
			continue
		if Vector2(nest["position"]).distance_to(position) < radius + 28.0:
			if not bool(nest["discovered"]):
				_add_log("发现巢穴：%s。" % nest["name"])
			nest["discovered"] = true


func _is_position_discovered(position: Vector2) -> bool:
	if _is_camp_vision_position(position):
		return true
	if _is_hero_vision_position(position):
		return true
	if _is_discovered_area_position(position):
		return true
	if _is_discovered_nest_position(position):
		return true
	for circle in discovered_circles:
		if Vector2(circle["position"]).distance_to(position) <= float(circle["radius"]):
			return true
	return false


func _is_camp_vision_position(position: Vector2) -> bool:
	return BASE_POS.distance_to(position) <= CAMP_SAFE_RADIUS


func _is_hero_vision_position(position: Vector2) -> bool:
	for hero in heroes:
		if float(hero["hp"]) <= 0.0:
			continue
		if hero["state"] == "awaiting_rescue" or hero["state"] == "being_rescued":
			continue
		if Vector2(hero["position"]).distance_to(position) <= VISION_RADIUS:
			return true
	return false


func _is_discovered_area_position(position: Vector2) -> bool:
	for area in areas:
		if bool(area["discovered"]) and Rect2(area["rect"]).has_point(position):
			return true
	return false


func _is_discovered_nest_position(position: Vector2) -> bool:
	for nest in nests:
		if bool(nest["destroyed"]) or not bool(nest["discovered"]):
			continue
		if Vector2(nest["position"]).distance_to(position) < 70.0:
			return true
	return false


func _circle_intersects_rect(center: Vector2, radius: float, rect: Rect2) -> bool:
	var nearest := Vector2(clampf(center.x, rect.position.x, rect.end.x), clampf(center.y, rect.position.y, rect.end.y))
	return nearest.distance_to(center) <= radius


func _update_debug_labels() -> void:
	var mode_text := "无"
	if command_mode == "explore":
		mode_text = "探索"
	elif command_mode == "clear_area":
		mode_text = "肃清区域"
	elif command_mode == "destroy_nest":
		mode_text = "剿灭巢穴"

	var hero_lines := ["英雄状态 | 当前指令选择：%s | 目标：%s" % [mode_text, selected_target_name]]
	for hero in heroes:
		var recovery_text := ""
		if hero["state"] == "recovering":
			recovery_text = " | 复活 %.1fs" % hero["recovery_timer"]
		hero_lines.append("%s | HP %.0f/%.0f | MP %.0f/%.0f | ATK %.0f | 胆量 %d | %s/%s%s" % [
			hero["name"], hero["hp"], hero["max_hp"], hero["mp"], hero["max_mp"], hero["attack"], hero["risk_preference"], hero["state"], hero["order"], recovery_text
		])
	hero_status_label.text = "\n".join(hero_lines)

	var rescue_text := "救援队：待命"
	if rescue_team["active"]:
		var rescued_hero = _hero_by_id(String(rescue_team["target_hero_id"]))
		var hero_name := "未知"
		if rescued_hero != null:
			hero_name = rescued_hero["name"]
		rescue_text = "救援队：%s -> %s" % [rescue_team["state"], hero_name]
	elif not rescue_queue.is_empty():
		rescue_text = "救援队：排队 %d 人" % rescue_queue.size()

	var area_lines := [
		"资源：金币 %d / 经验 %d / 材料 %d" % [resources["gold"], resources["xp"], resources["materials"]],
		rescue_text,
		"巢穴：%d/%d | 下次 %.1fs" % [_active_nest_count(), MAX_NESTS, nest_spawn_timer],
		"",
		"区域与巢穴",
	]
	for area in areas:
		var found := "已发现" if area["discovered"] else "迷雾"
		var temperament := "主动" if area["active"] else "被动"
		var respawn_text := _respawn_status_text(area)
		area_lines.append("%s | %s | %s | 威胁 %d | 怪物 %d/%d%s" % [
			area["name"], found, temperament, area["threat"], _alive_monster_count(area), area["monster_count"], respawn_text
		])
	for nest in nests:
		if bool(nest["destroyed"]):
			continue
		var found_nest := "已发现" if nest["discovered"] else "迷雾"
		var nest_respawn_text := _respawn_status_text(nest)
		area_lines.append("%s | %s | 主动 | 强度 %d | HP %.0f/%.0f | 怪物 %d/%d%s" % [
			nest["name"], found_nest, nest["strength"], nest["hp"], nest["max_hp"], _alive_monster_count(nest), nest["max_monsters"], nest_respawn_text
		])
	area_status_label.text = "\n".join(area_lines)
	log_label.text = "战斗日志\n" + "\n".join(logs)


func _respawn_status_text(owner: Dictionary) -> String:
	if _dead_monster_count(owner) == 0:
		return ""
	if float(owner["disengage_timer"]) < DISENGAGE_TO_RESPAWN_SECONDS:
		return " | 脱战 %.1fs" % (DISENGAGE_TO_RESPAWN_SECONDS - float(owner["disengage_timer"]))
	return " | 复活 %.1fs" % (GROUP_RESPAWN_SECONDS - float(owner["respawn_timer"]))


func _add_log(message: String) -> void:
	logs.push_front(message)
	if logs.size() > MAX_LOG_LINES:
		logs.pop_back()


func _draw() -> void:
	draw_rect(MAP_RECT, Color(0.10, 0.13, 0.11), true)
	draw_rect(MAP_RECT, Color(0.36, 0.42, 0.35), false, 2.0)

	for circle in discovered_circles:
		draw_circle(circle["position"], circle["radius"], Color(0.18, 0.24, 0.18, 0.10))

	_draw_areas()
	_draw_nests()
	_draw_monsters()
	_draw_heroes()
	_draw_camp()
	if rescue_team["active"]:
		_draw_rescue_team()
	_draw_fog()


func _draw_camp() -> void:
	draw_circle(BASE_POS, CAMP_SAFE_RADIUS, Color(0.12, 0.24, 0.34, 0.10))
	draw_circle(BASE_POS, 46.0, Color(0.14, 0.29, 0.47, 0.90))
	draw_string(ThemeDB.fallback_font, BASE_POS + Vector2(-42, 70), "营地", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)


func _draw_areas() -> void:
	for area in areas:
		if not bool(area["discovered"]):
			continue
		var rect: Rect2 = area["rect"]
		var fill := Color(0.35, 0.62, 0.32, 0.30)
		if area["active"]:
			fill = Color(0.58, 0.34, 0.22, 0.32)
		if selected_target_name == area["name"]:
			fill = Color(0.92, 0.72, 0.2, 0.38)
		draw_rect(rect, fill, true)
		var border := Color(0.65, 0.82, 0.58)
		if command_mode == "clear_area" and hover_area_id == area["id"]:
			border = Color(1.0, 0.88, 0.32)
		draw_rect(rect, border, false, 3.0)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(18, 36), "%s  威胁%d" % [area["name"], area["threat"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(18, 68), "怪物 %d/%d" % [_alive_monster_count(area), area["monster_count"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.9, 0.95, 0.88))


func _draw_nests() -> void:
	for nest in nests:
		if bool(nest["destroyed"]) or not bool(nest["discovered"]):
			continue
		var pos := Vector2(nest["position"])
		var points := PackedVector2Array([pos + Vector2(0, -26), pos + Vector2(28, 0), pos + Vector2(0, 26), pos + Vector2(-28, 0)])
		draw_colored_polygon(points, Color(0.62, 0.1, 0.48, 0.72))
		draw_polyline(points + PackedVector2Array([points[0]]), Color(1.0, 0.6, 0.95), 3.0)
		draw_arc(pos, 34.0, 0.0, TAU * (float(nest["hp"]) / float(nest["max_hp"])), 28, Color(1.0, 0.78, 0.2), 4.0)
		draw_string(ThemeDB.fallback_font, pos + Vector2(-42, -40), "巢穴%d" % nest["strength"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


func _draw_monsters() -> void:
	for monster in _all_alive_monsters():
		var pos := Vector2(monster["position"])
		if not _is_position_discovered(pos):
			continue
		var color := Color(0.82, 0.14, 0.12) if monster["active"] else Color(0.55, 0.31, 0.16)
		draw_circle(pos, 13.0, color)
		draw_arc(pos, 17.0, 0.0, TAU * (float(monster["hp"]) / float(monster["max_hp"])), 18, Color(1.0, 0.85, 0.48), 3.0)


func _draw_heroes() -> void:
	for hero in heroes:
		var pos: Vector2 = hero["position"]
		if hero["target_monster"] != null and hero["target_monster"]["alive"]:
			draw_line(pos, hero["target_monster"]["position"], Color(0.4, 0.75, 1.0, 0.35), 2.0)
		var hero_color := Color(0.1, 0.45, 0.92)
		if hero["hp"] <= 0.0:
			hero_color = Color(0.2, 0.23, 0.28)
		draw_circle(pos, 18.0, hero_color)
		draw_circle(pos + Vector2(0, -6), 7.0, Color(0.72, 0.88, 1.0))
		if hero["state"] == "recovering":
			draw_arc(pos, 24.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - float(hero["recovery_timer"]) / RECOVERY_DURATION), 24, Color(0.45, 1.0, 0.72), 4.0)
		draw_string(ThemeDB.fallback_font, pos + Vector2(-26, -27), hero["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


func _draw_rescue_team() -> void:
	var pos := Vector2(rescue_team["position"])
	var carrier_color := Color(0.68, 1.0, 1.0)
	var stretcher_color := Color(1.0, 0.98, 0.62)
	draw_line(pos + Vector2(-24, 14), pos + Vector2(24, 14), stretcher_color, 5.0)
	draw_circle(pos + Vector2(-25, 0), 11.0, carrier_color)
	draw_circle(pos + Vector2(25, 0), 11.0, carrier_color)
	draw_circle(pos + Vector2(-12, 28), 8.0, carrier_color)
	draw_circle(pos + Vector2(12, 28), 8.0, carrier_color)
	draw_string(ThemeDB.fallback_font, pos + Vector2(-34, -22), "救援队", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.78, 1.0, 1.0))


func _draw_fog() -> void:
	var x := MAP_RECT.position.x
	while x < MAP_RECT.end.x:
		var y := MAP_RECT.position.y
		while y < MAP_RECT.end.y:
			var cell := Rect2(Vector2(x, y), Vector2(FOG_CELL_SIZE, FOG_CELL_SIZE))
			if not _is_position_discovered(cell.get_center()):
				draw_rect(cell, Color(0.02, 0.025, 0.025, 0.86), true)
			else:
				draw_rect(cell, Color(0.0, 0.0, 0.0, 0.10), false, 1.0)
			y += FOG_CELL_SIZE
		x += FOG_CELL_SIZE
