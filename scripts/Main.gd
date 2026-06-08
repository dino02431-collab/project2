extends Control

const MAP_RECT := Rect2(Vector2(24, 92), Vector2(1540, 940))
const BASE_POS := Vector2(794, 562)
const HERO_SPEED := 175.0
const MONSTER_SPEED := 96.0
const MONSTER_RETURN_SPEED := 118.0
const MONSTER_HP_RECOVERY_PER_SECOND := 0.04
const RESCUE_SPEED := 245.0
const ENGAGE_DISTANCE := 42.0
const VISION_RADIUS := 105.0
const DISCOVERY_CIRCLE_MIN_DISTANCE := 44.0
const MONSTER_ALERT_BASE := 95.0
const MONSTER_ALERT_PER_THREAT := 8.0
const FOG_CELL_SIZE := 56.0
const CAMP_SAFE_RADIUS := 230.0
const NEST_SPAWN_INTERVAL := 60.0
const MAX_NESTS := 5
const WILD_MONSTER_COUNT := 22
const WILD_MONSTER_RESPAWN_SECONDS := 45.0
const KILL_REWARD_SHARE_RADIUS := 120.0
const DISENGAGE_TO_RESPAWN_SECONDS := 10.0
const GROUP_RESPAWN_SECONDS := 30.0
const RECOVERY_DURATION := 34.0
const RECOVERY_HP_PER_SECOND := 0.03
const MAX_LOG_LINES := 16
const MAP_PAN_MARGIN := 72.0
const HERO_COLLISION_RADIUS := 21.0
const MONSTER_COLLISION_RADIUS := 16.0
const DEBUG_PANEL_LEFT_X := 1068.0
const DEBUG_PANEL_TOP_Y := 34.0
const DEBUG_PANEL_AREA_Y := 335.0
const DEBUG_PANEL_COLUMN_WIDTH := 400.0
const DEBUG_PANEL_COLUMN_GAP := 28.0
const DEBUG_PANEL_HERO_HEIGHT := 285.0
const DEBUG_PANEL_AREA_HEIGHT := 700.0
const DEBUG_PANEL_LOG_HEIGHT := 1000.0

const CAMP_BUILDINGS := [
	{"name": "调度桌", "offset": Vector2(-34, -26), "size": Vector2(70, 50), "color": Color(0.28, 0.42, 0.62, 0.95)},
	{"name": "酒馆", "offset": Vector2(-166, -80), "size": Vector2(92, 58), "color": Color(0.55, 0.32, 0.18, 0.95)},
	{"name": "铁匠铺", "offset": Vector2(78, -84), "size": Vector2(102, 62), "color": Color(0.42, 0.42, 0.46, 0.95)},
	{"name": "休息室", "offset": Vector2(-154, 54), "size": Vector2(100, 58), "color": Color(0.18, 0.46, 0.42, 0.95)},
	{"name": "补给站", "offset": Vector2(72, 58), "size": Vector2(104, 56), "color": Color(0.46, 0.43, 0.19, 0.95)},
]

const MONSTER_CAMP_DEFS := [
	{
		"id": "meadow",
		"name": "北侧怪物营地",
		"rect": Rect2(Vector2(78, 128), Vector2(410, 245)),
		"monster_count": 6,
		"active": false,
		"attack": 5,
		"threat": 2,
		"reward": {"gold": 18, "xp": 12},
	},
	{
		"id": "ruins",
		"name": "东侧怪物营地",
		"rect": Rect2(Vector2(1168, 138), Vector2(350, 260)),
		"monster_count": 7,
		"active": true,
		"attack": 7,
		"threat": 4,
		"reward": {"gold": 32, "xp": 22},
	},
	{
		"id": "marsh",
		"name": "西南怪物营地",
		"rect": Rect2(Vector2(86, 762), Vector2(445, 235)),
		"monster_count": 8,
		"active": true,
		"attack": 9,
		"threat": 6,
		"reward": {"gold": 48, "xp": 35},
	},
]

const HERO_DEFS := [
	{"id": "lin", "name": "林恩", "hp": 90, "mp": 42, "attack": 12, "risk_preference": 3},
	{"id": "mira", "name": "米拉", "hp": 72, "mp": 62, "attack": 10, "risk_preference": 5},
	{"id": "dorn", "name": "多恩", "hp": 118, "mp": 34, "attack": 15, "risk_preference": 7},
]

var map_rect := MAP_RECT
var base_pos := BASE_POS
var hero_speed := HERO_SPEED
var monster_speed := MONSTER_SPEED
var monster_return_speed := MONSTER_RETURN_SPEED
var monster_hp_recovery_per_second := MONSTER_HP_RECOVERY_PER_SECOND
var rescue_speed := RESCUE_SPEED
var engage_distance := ENGAGE_DISTANCE
var vision_radius := VISION_RADIUS
var discovery_circle_min_distance := DISCOVERY_CIRCLE_MIN_DISTANCE
var monster_alert_base := MONSTER_ALERT_BASE
var monster_alert_per_threat := MONSTER_ALERT_PER_THREAT
var fog_cell_size := FOG_CELL_SIZE
var camp_safe_radius := CAMP_SAFE_RADIUS
var nest_spawn_interval := NEST_SPAWN_INTERVAL
var max_nests := MAX_NESTS
var wild_monster_count := WILD_MONSTER_COUNT
var wild_monster_respawn_seconds := WILD_MONSTER_RESPAWN_SECONDS
var kill_reward_share_radius := KILL_REWARD_SHARE_RADIUS
var disengage_to_respawn_seconds := DISENGAGE_TO_RESPAWN_SECONDS
var group_respawn_seconds := GROUP_RESPAWN_SECONDS
var recovery_duration := RECOVERY_DURATION
var recovery_hp_per_second := RECOVERY_HP_PER_SECOND
var max_log_lines := MAX_LOG_LINES
var camp_buildings: Array[Dictionary] = []
var monster_camp_defs: Array[Dictionary] = []
var hero_defs: Array[Dictionary] = []
var monster_templates := {}
var wild_spawn_data := {}
var nest_spawn_data := {}
var camp_service_data := {
	"recipes": [],
	"potions": [],
	"equipment": [],
	"buildings": {},
}
var camp_building_state := {}
var building_inventory := {
	"potions": {},
	"equipment": {},
}
var parties: Array[Dictionary] = []
var next_party_id := 1
var next_equipment_craft_index := 0

var areas: Array[Dictionary] = []
var heroes: Array[Dictionary] = []
var nests: Array[Dictionary] = []
var wild_monsters: Array[Dictionary] = []
var discovered_circles: Array[Dictionary] = []
var logs: Array[String] = []
var command_mode := ""
var command_menu_open := false
var selected_hero_id := ""
var selected_target_name := "未选择"
var pending_order := ""
var pending_target_position := BASE_POS
var pending_target_area_id := ""
var pending_target_nest_id := ""
var pending_target_name := ""
var hover_area_id := ""
var resources := {"gold": 0, "xp": 0}
var nest_spawn_timer := 12.0
var next_nest_id := 1
var map_view_offset := Vector2.ZERO
var map_pan_dragging := false
var map_pan_start_mouse := Vector2.ZERO
var map_pan_start_offset := Vector2.ZERO
var map_pan_button := 0
var rescue_queue: Array[String] = []
var rescue_team := {
	"active": false,
	"state": "idle",
	"position": BASE_POS,
	"target_hero_id": "",
}
var rng := RandomNumberGenerator.new()

var command_button: Button
var command_option_buttons: Array[Button] = []
var context_command_panel: Panel
var context_command_buttons: Array[Button] = []
var context_target_position := Vector2.ZERO
var assignment_overlay: ColorRect
var assignment_panel: Panel
var assignment_title_label: Label
var assignment_detail_label: Label
var hero_assignment_checks := {}
var hero_assignment_status_labels := {}
var assignment_syncing_party_checks := false
var assignment_confirm_button: Button
var assignment_cancel_button: Button
var camp_management_panel: Panel
var camp_status_label: Label
var party_panel: Panel
var party_checks := {}
var hero_detail_panel: Panel
var hero_detail_title_label: Label
var hero_detail_stats_label: Label
var hero_detail_inventory_label: Label
var hero_endurance_buttons: Array[Button] = []
var hero_status_label: Label
var area_status_label: Label
var log_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()
	_load_game_data()
	_build_ui()
	_setup_areas()
	_setup_wild_monsters()
	_setup_heroes()
	_setup_camp_state()
	_build_assignment_panel()
	_build_camp_management_panel()
	_center_view_on(base_pos)
	_reveal_at(base_pos, camp_safe_radius)
	_add_log("原型已启动：营地在中央。按住左键拖动空地或中键拖动可平移地图，Home 回到营地。")
	_add_log("选择“探索 / 驻守 / 肃清营地 / 剿灭巢穴”后点击地图。")


func _process(delta: float) -> void:
	_clamp_map_view_offset()
	_update_hover_area()
	_update_nest_spawning(delta)
	_update_camp_preparation(delta)
	_update_heroes(delta)
	_update_monsters(delta)
	_update_potion_usage(delta)
	_update_combat(delta)
	_update_rescue_team(delta)
	_update_recovering_heroes(delta)
	_update_camp_idle_behaviors(delta)
	_apply_unit_separation()
	_update_respawns(delta)
	_update_debug_labels()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and map_pan_dragging:
		map_view_offset = map_pan_start_offset + event.position - map_pan_start_mouse
		_clamp_map_view_offset()
		accept_event()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_HOME:
			_center_view_on(base_pos)
			accept_event()
			return

	if event is InputEventMouseButton:
		if not event.pressed:
			if map_pan_dragging and event.button_index == map_pan_button:
				map_pan_dragging = false
				map_pan_button = 0
				accept_event()
			return

		var world_position := _screen_to_world(event.position)
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_start_map_pan(event)
			accept_event()
			return

		if event.button_index == MOUSE_BUTTON_RIGHT:
			if command_mode != "":
				_cancel_command_mode()
				accept_event()
				return
			if map_rect.has_point(world_position):
				_open_context_command_menu(world_position)
				accept_event()
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if context_command_panel != null:
			context_command_panel.visible = false
		if not map_rect.has_point(world_position):
			return
		if command_mode != "":
			_handle_command_target(world_position)
			accept_event()
		else:
			var clicked_hero = _hero_at_position(world_position)
			if clicked_hero != null:
				_open_hero_detail_panel(String(clicked_hero["id"]))
				accept_event()
				return
			_start_map_pan(event)
			accept_event()


func _handle_command_target(position: Vector2) -> void:
	if command_mode == "explore":
		_assign_explore(position)
	elif command_mode == "guard":
		_assign_guard(position)
	elif command_mode == "clear_area":
		var area: Dictionary = _area_at_position(position)
		if area.is_empty() or not bool(area["discovered"]):
			_add_log("肃清怪物营地需要先探索并发现目标。")
			return
		_assign_clear_area(area)
	elif command_mode == "destroy_nest":
		var nest: Dictionary = _nest_at_position(position)
		if nest.is_empty() or not bool(nest["discovered"]):
			_add_log("剿灭巢穴需要先探索并发现巢穴出生点。")
			return
		_assign_destroy_nest(nest)


func _start_map_pan(event: InputEventMouseButton) -> void:
	map_pan_dragging = true
	map_pan_button = event.button_index
	map_pan_start_mouse = event.position
	map_pan_start_offset = map_view_offset


func _screen_to_world(screen_position: Vector2) -> Vector2:
	return screen_position - map_view_offset


func _world_to_screen(world_position: Vector2) -> Vector2:
	return world_position + map_view_offset


func _center_view_on(world_position: Vector2) -> void:
	map_view_offset = _map_interaction_view_size() * 0.5 - world_position
	_clamp_map_view_offset()


func _clamp_map_view_offset() -> void:
	var view_size := _map_interaction_view_size()
	var min_x := view_size.x - MAP_PAN_MARGIN - map_rect.end.x
	var max_x := MAP_PAN_MARGIN - map_rect.position.x
	var min_y := view_size.y - MAP_PAN_MARGIN - map_rect.end.y
	var max_y := MAP_PAN_MARGIN - map_rect.position.y

	if map_rect.size.x + MAP_PAN_MARGIN * 2.0 <= view_size.x:
		map_view_offset.x = view_size.x * 0.5 - map_rect.get_center().x
	else:
		map_view_offset.x = clampf(map_view_offset.x, min_x, max_x)

	if map_rect.size.y + MAP_PAN_MARGIN * 2.0 <= view_size.y:
		map_view_offset.y = view_size.y * 0.5 - map_rect.get_center().y
	else:
		map_view_offset.y = clampf(map_view_offset.y, min_y, max_y)


func _map_interaction_view_size() -> Vector2:
	var viewport_size := get_viewport_rect().size
	if hero_status_label != null:
		viewport_size.x = minf(viewport_size.x, hero_status_label.position.x - 20.0)
	return viewport_size


func _build_ui() -> void:
	command_button = Button.new()
	command_button.text = "指令"
	command_button.position = Vector2(38, 990)
	command_button.size = Vector2(130, 48)
	command_button.add_theme_font_size_override("font_size", 20)
	command_button.pressed.connect(_toggle_command_menu)
	add_child(command_button)

	command_option_buttons.clear()
	command_option_buttons.append(_make_command_option_button("探索", Vector2(38, 934), "explore"))
	command_option_buttons.append(_make_command_option_button("驻守", Vector2(38, 878), "guard"))
	command_option_buttons.append(_make_command_option_button("肃清", Vector2(38, 822), "clear_area"))
	command_option_buttons.append(_make_command_option_button("剿灭", Vector2(38, 766), "destroy_nest"))
	_set_command_menu_visible(false)
	_build_context_command_panel()
	_build_hero_detail_panel()

	hero_status_label = Label.new()
	hero_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_status_label.add_theme_font_size_override("font_size", 17)
	add_child(hero_status_label)

	area_status_label = Label.new()
	area_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	area_status_label.add_theme_font_size_override("font_size", 17)
	add_child(area_status_label)

	log_label = Label.new()
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 17)
	add_child(log_label)
	_layout_debug_labels()


func _layout_debug_labels() -> void:
	var left_x := DEBUG_PANEL_LEFT_X
	var right_x := left_x + DEBUG_PANEL_COLUMN_WIDTH + DEBUG_PANEL_COLUMN_GAP
	hero_status_label.position = Vector2(left_x, DEBUG_PANEL_TOP_Y)
	hero_status_label.size = Vector2(DEBUG_PANEL_COLUMN_WIDTH, DEBUG_PANEL_HERO_HEIGHT)
	area_status_label.position = Vector2(left_x, DEBUG_PANEL_AREA_Y)
	area_status_label.size = Vector2(DEBUG_PANEL_COLUMN_WIDTH, DEBUG_PANEL_AREA_HEIGHT)
	log_label.position = Vector2(right_x, DEBUG_PANEL_TOP_Y)
	log_label.size = Vector2(DEBUG_PANEL_COLUMN_WIDTH, DEBUG_PANEL_LOG_HEIGHT)


func _make_command_option_button(label: String, pos: Vector2, command: String) -> Button:
	var button := Button.new()
	button.text = label
	button.position = pos
	button.size = Vector2(130, 48)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(func() -> void: _set_command_mode(command))
	add_child(button)
	return button


func _build_context_command_panel() -> void:
	context_command_panel = Panel.new()
	context_command_panel.size = Vector2(132, 204)
	context_command_panel.visible = false
	add_child(context_command_panel)

	context_command_buttons.clear()
	context_command_buttons.append(_make_context_command_button("探索", Vector2(8, 8), "explore"))
	context_command_buttons.append(_make_context_command_button("驻守", Vector2(8, 56), "guard"))
	context_command_buttons.append(_make_context_command_button("肃清", Vector2(8, 104), "clear_area"))
	context_command_buttons.append(_make_context_command_button("剿灭", Vector2(8, 152), "destroy_nest"))


func _make_context_command_button(label: String, pos: Vector2, command: String) -> Button:
	var button := Button.new()
	button.text = label
	button.position = pos
	button.size = Vector2(116, 40)
	button.add_theme_font_size_override("font_size", 17)
	button.set_meta("command", command)
	button.pressed.connect(func() -> void: _select_context_command(String(button.get_meta("command"))))
	context_command_panel.add_child(button)
	return button


func _build_hero_detail_panel() -> void:
	hero_detail_panel = Panel.new()
	hero_detail_panel.position = Vector2(560, 34)
	hero_detail_panel.size = Vector2(470, 386)
	hero_detail_panel.visible = false
	add_child(hero_detail_panel)

	hero_detail_title_label = Label.new()
	hero_detail_title_label.position = Vector2(18, 14)
	hero_detail_title_label.size = Vector2(360, 30)
	hero_detail_title_label.add_theme_font_size_override("font_size", 21)
	hero_detail_panel.add_child(hero_detail_title_label)

	var close_button := Button.new()
	close_button.text = "关闭"
	close_button.position = Vector2(374, 12)
	close_button.size = Vector2(76, 34)
	close_button.pressed.connect(func() -> void: hero_detail_panel.visible = false)
	hero_detail_panel.add_child(close_button)

	hero_detail_stats_label = Label.new()
	hero_detail_stats_label.position = Vector2(18, 52)
	hero_detail_stats_label.size = Vector2(432, 86)
	hero_detail_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_detail_stats_label.add_theme_font_size_override("font_size", 15)
	hero_detail_panel.add_child(hero_detail_stats_label)

	var endurance_title := Label.new()
	endurance_title.text = "续航强度"
	endurance_title.position = Vector2(18, 144)
	endurance_title.size = Vector2(120, 26)
	endurance_title.add_theme_font_size_override("font_size", 16)
	hero_detail_panel.add_child(endurance_title)

	hero_endurance_buttons.clear()
	var endurance_values := [10, 20, 30, 40, 50]
	var endurance_labels := ["10%", "20%", "30%", "40%", "50%"]
	for i in range(endurance_values.size()):
		var percent := int(endurance_values[i])
		var button := Button.new()
		button.text = String(endurance_labels[i])
		button.position = Vector2(18 + i * 86, 174)
		button.size = Vector2(76, 34)
		button.set_meta("endurance_percent", percent)
		button.pressed.connect(_set_selected_hero_endurance.bind(percent))
		hero_detail_panel.add_child(button)
		hero_endurance_buttons.append(button)

	hero_detail_inventory_label = Label.new()
	hero_detail_inventory_label.position = Vector2(18, 218)
	hero_detail_inventory_label.size = Vector2(432, 150)
	hero_detail_inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_detail_inventory_label.add_theme_font_size_override("font_size", 15)
	hero_detail_panel.add_child(hero_detail_inventory_label)


func _hero_at_position(position: Vector2) -> Variant:
	for i in range(heroes.size() - 1, -1, -1):
		var hero: Dictionary = heroes[i]
		if Vector2(hero["position"]).distance_to(position) <= HERO_COLLISION_RADIUS + 8.0:
			return hero
	return null


func _open_hero_detail_panel(hero_id: String) -> void:
	selected_hero_id = hero_id
	hero_detail_panel.visible = true
	_refresh_hero_detail_panel()


func _refresh_hero_detail_panel() -> void:
	if hero_detail_panel == null or not hero_detail_panel.visible:
		return
	var hero = _hero_by_id(selected_hero_id)
	if hero == null:
		hero_detail_panel.visible = false
		return
	hero_detail_title_label.text = "%s Lv%d" % [hero["name"], hero["level"]]
	var buff_text := "无"
	if float(hero.get("defense_buff_timer", 0.0)) > 0.0:
		buff_text = "防御 +%.0f%% %.0fs" % [float(hero["defense_buff_percent"]) * 100.0, float(hero["defense_buff_timer"])]
	hero_detail_stats_label.text = "状态：%s / %s\nHP %.0f/%.0f | MP %.0f/%.0f | 钱 %d\nATK %.0f | DEF %.0f | XP %d/%d | BUFF %s" % [
		hero["state"],
		hero["order"],
		hero["hp"],
		hero["max_hp"],
		hero["mp"],
		hero["max_mp"],
		hero["pocket_gold"],
		hero["attack"],
		hero["defense"],
		hero["xp"],
		hero["xp_to_next"],
		buff_text,
	]
	for button in hero_endurance_buttons:
		var percent := int(button.get_meta("endurance_percent"))
		button.text = "%d%%%s" % [percent, " *" if percent == int(hero["endurance_percent"]) else ""]
	hero_detail_inventory_label.text = "药水背包：%s\n装备：\n%s" % [
		_hero_potion_bag_text(hero),
		_hero_equipment_text(hero),
	]


func _set_selected_hero_endurance(percent: int) -> void:
	var hero = _hero_by_id(selected_hero_id)
	if hero == null:
		return
	percent = int(clamp(percent, 10, 50))
	hero["endurance_percent"] = percent
	_add_log("%s 将续航强度调整为 %d%%。" % [hero["name"], percent])
	_refresh_hero_detail_panel()


func _hero_potion_bag_text(hero: Dictionary) -> String:
	var parts := []
	for potion in camp_service_data["potions"]:
		var potion_id := String(potion["id"])
		var count := int(hero["potion_bag"].get(potion_id, 0))
		if count > 0:
			parts.append("%s x%d" % [potion["name"], count])
	if parts.is_empty():
		return "空"
	return "，".join(parts)


func _hero_equipment_text(hero: Dictionary) -> String:
	var lines := []
	for slot in ["weapon", "offhand", "helmet", "armor", "gloves", "belt", "pants", "trinket", "ring", "amulet"]:
		var equipment_id := String(hero["equipment"].get(slot, ""))
		lines.append("%s：%s" % [_equipment_slot_label(slot), _equipment_display_name(equipment_id)])
	return "\n".join(lines)


func _equipment_display_name(equipment_id: String) -> String:
	if equipment_id == "":
		return "空"
	var equipment := _equipment_by_id(equipment_id)
	if equipment.is_empty():
		return equipment_id
	return String(equipment["name"])


func _equipment_slot_label(slot: String) -> String:
	var labels := {
		"weapon": "武器",
		"offhand": "副手",
		"helmet": "头盔",
		"armor": "衣服",
		"gloves": "手套",
		"belt": "腰带",
		"pants": "裤子",
		"trinket": "饰品",
		"ring": "戒指",
		"amulet": "护符",
	}
	return String(labels.get(slot, slot))


func _build_assignment_panel() -> void:
	assignment_overlay = ColorRect.new()
	assignment_overlay.position = Vector2.ZERO
	assignment_overlay.size = Vector2(1920, 1080)
	assignment_overlay.color = Color(0.0, 0.0, 0.0, 0.58)
	assignment_overlay.visible = false
	assignment_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(assignment_overlay)

	assignment_panel = Panel.new()
	assignment_panel.position = Vector2(560, 250)
	assignment_panel.size = Vector2(600, 380)
	assignment_panel.visible = false
	add_child(assignment_panel)

	assignment_title_label = Label.new()
	assignment_title_label.position = Vector2(22, 18)
	assignment_title_label.size = Vector2(550, 34)
	assignment_title_label.add_theme_font_size_override("font_size", 22)
	assignment_panel.add_child(assignment_title_label)

	assignment_detail_label = Label.new()
	assignment_detail_label.position = Vector2(22, 58)
	assignment_detail_label.size = Vector2(550, 40)
	assignment_detail_label.add_theme_font_size_override("font_size", 17)
	assignment_panel.add_child(assignment_detail_label)

	hero_assignment_checks.clear()
	hero_assignment_status_labels.clear()
	for i in range(heroes.size()):
		var hero: Dictionary = heroes[i]
		var checkbox := CheckBox.new()
		checkbox.position = Vector2(28, 106 + i * 58)
		checkbox.size = Vector2(190, 42)
		checkbox.add_theme_font_size_override("font_size", 18)
		assignment_panel.add_child(checkbox)
		var hero_id := String(hero["id"])
		checkbox.toggled.connect(func(toggled_on: bool) -> void: _sync_assignment_party_checks(hero_id, toggled_on))
		hero_assignment_checks[hero_id] = checkbox

		var status_label := Label.new()
		status_label.position = Vector2(230, 112 + i * 58)
		status_label.size = Vector2(330, 38)
		status_label.add_theme_font_size_override("font_size", 16)
		assignment_panel.add_child(status_label)
		hero_assignment_status_labels[hero_id] = status_label

	assignment_confirm_button = Button.new()
	assignment_confirm_button.text = "确认"
	assignment_confirm_button.position = Vector2(340, 314)
	assignment_confirm_button.size = Vector2(82, 42)
	assignment_confirm_button.add_theme_font_size_override("font_size", 18)
	assignment_confirm_button.pressed.connect(_confirm_assignment)
	assignment_panel.add_child(assignment_confirm_button)

	assignment_cancel_button = Button.new()
	assignment_cancel_button.text = "取消"
	assignment_cancel_button.position = Vector2(442, 314)
	assignment_cancel_button.size = Vector2(82, 42)
	assignment_cancel_button.add_theme_font_size_override("font_size", 18)
	assignment_cancel_button.pressed.connect(_cancel_assignment)
	assignment_panel.add_child(assignment_cancel_button)


func _build_camp_management_panel() -> void:
	camp_management_panel = Panel.new()
	camp_management_panel.position = Vector2(188, 766)
	camp_management_panel.size = Vector2(355, 286)
	add_child(camp_management_panel)

	var title := Label.new()
	title.text = "营地建设"
	title.position = Vector2(14, 10)
	title.size = Vector2(320, 26)
	title.add_theme_font_size_override("font_size", 19)
	camp_management_panel.add_child(title)

	camp_status_label = Label.new()
	camp_status_label.position = Vector2(14, 40)
	camp_status_label.size = Vector2(327, 116)
	camp_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	camp_status_label.add_theme_font_size_override("font_size", 14)
	camp_management_panel.add_child(camp_status_label)

	var buttons := [
		{"text": "换菜单", "pos": Vector2(14, 166), "call": _cycle_recipe},
		{"text": "食堂升级", "pos": Vector2(122, 166), "call": func() -> void: _upgrade_building("canteen")},
		{"text": "换药水", "pos": Vector2(230, 166), "call": _cycle_potion},
		{"text": "造药水", "pos": Vector2(14, 212), "call": _manufacture_current_potion},
		{"text": "造装备", "pos": Vector2(122, 212), "call": _manufacture_next_equipment},
		{"text": "补给升级", "pos": Vector2(230, 212), "call": func() -> void: _upgrade_building("supply")},
		{"text": "铁匠升级", "pos": Vector2(14, 252), "call": func() -> void: _upgrade_building("blacksmith")},
		{"text": "酒馆组队", "pos": Vector2(122, 252), "call": _open_party_panel},
		{"text": "解散队伍", "pos": Vector2(230, 252), "call": _disband_all_parties},
	]
	for info in buttons:
		var button := Button.new()
		button.text = String(info["text"])
		button.position = info["pos"]
		button.size = Vector2(98, 34)
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(info["call"])
		camp_management_panel.add_child(button)
	_build_party_panel()
	_refresh_camp_status()


func _build_party_panel() -> void:
	party_panel = Panel.new()
	party_panel.position = Vector2(560, 660)
	party_panel.size = Vector2(440, 240)
	party_panel.visible = false
	add_child(party_panel)

	var title := Label.new()
	title.text = "酒馆组队"
	title.position = Vector2(18, 14)
	title.size = Vector2(380, 28)
	title.add_theme_font_size_override("font_size", 20)
	party_panel.add_child(title)

	party_checks.clear()
	for i in range(heroes.size()):
		var hero: Dictionary = heroes[i]
		var check := CheckBox.new()
		check.text = String(hero["name"])
		check.position = Vector2(22, 50 + i * 38)
		check.size = Vector2(260, 34)
		check.add_theme_font_size_override("font_size", 16)
		party_panel.add_child(check)
		party_checks[String(hero["id"])] = check

	var create_button := Button.new()
	create_button.text = "形成队伍"
	create_button.position = Vector2(290, 64)
	create_button.size = Vector2(118, 38)
	create_button.pressed.connect(_create_party_from_checks)
	party_panel.add_child(create_button)

	var close_button := Button.new()
	close_button.text = "关闭"
	close_button.position = Vector2(290, 114)
	close_button.size = Vector2(118, 38)
	close_button.pressed.connect(func() -> void: party_panel.visible = false)
	party_panel.add_child(close_button)


func _refresh_camp_status() -> void:
	if camp_status_label == null:
		return
	var recipe := _current_recipe()
	var potion := _current_potion()
	var party_text := "无"
	if not parties.is_empty():
		var labels := []
		for party in parties:
			labels.append("%s:%s" % [party["id"], ",".join(party["members"])])
		party_text = " | ".join(labels)
	var potion_stock := 0
	if not potion.is_empty():
		potion_stock = int(building_inventory["potions"].get(String(potion["id"]), 0))
	var unlocked_equipment := 0
	for equipment_id in building_inventory["equipment"].keys():
		unlocked_equipment += int(building_inventory["equipment"][equipment_id])
	camp_status_label.text = "食堂 Lv%d %s 防御 +%.0f%%\n补给站 Lv%d %s 库存 %d\n铁匠铺 Lv%d 装备库存 %d\n续航强度按英雄设置；队伍：%s" % [
		_building_level("canteen"),
		recipe.get("name", "无菜单"),
		float(recipe.get("defense_buff_percent", 0.0)) * 100.0,
		_building_level("supply"),
		potion.get("name", "无药水"),
		potion_stock,
		_building_level("blacksmith"),
		unlocked_equipment,
		party_text,
	]


func _cycle_recipe() -> void:
	var unlocked := []
	for recipe in camp_service_data["recipes"]:
		if int(recipe.get("unlock_level", 1)) <= _building_level("canteen"):
			unlocked.append(recipe)
	if unlocked.is_empty():
		return
	var current_id := String(camp_building_state["canteen"].get("current_recipe_id", ""))
	var next_index := 0
	for i in range(unlocked.size()):
		if String(unlocked[i]["id"]) == current_id:
			next_index = (i + 1) % unlocked.size()
			break
	camp_building_state["canteen"]["current_recipe_id"] = unlocked[next_index]["id"]
	_refresh_camp_status()


func _cycle_potion() -> void:
	var unlocked := []
	for potion in camp_service_data["potions"]:
		if int(potion.get("unlock_level", 1)) <= _building_level("supply"):
			unlocked.append(potion)
	if unlocked.is_empty():
		return
	var current_id := String(camp_building_state["supply"].get("current_potion_id", ""))
	var next_index := 0
	for i in range(unlocked.size()):
		if String(unlocked[i]["id"]) == current_id:
			next_index = (i + 1) % unlocked.size()
			break
	camp_building_state["supply"]["current_potion_id"] = unlocked[next_index]["id"]
	_refresh_camp_status()


func _manufacture_current_potion() -> void:
	var potion := _current_potion()
	if potion.is_empty():
		return
	var amount := int(potion.get("craft_amount", 5))
	building_inventory["potions"][String(potion["id"])] = int(building_inventory["potions"].get(String(potion["id"]), 0)) + amount
	_add_log("补给站制造%s x%d。" % [potion["name"], amount])
	_refresh_camp_status()


func _manufacture_next_equipment() -> void:
	var available := []
	for equipment in camp_service_data["equipment"]:
		if int(equipment.get("unlock_level", 1)) <= _building_level("blacksmith"):
			available.append(equipment)
	if available.is_empty():
		return
	var equipment: Dictionary = available[next_equipment_craft_index % available.size()]
	next_equipment_craft_index += 1
	building_inventory["equipment"][String(equipment["id"])] = int(building_inventory["equipment"].get(String(equipment["id"]), 0)) + 1
	_add_log("铁匠铺制造%s。" % equipment["name"])
	_refresh_camp_status()


func _upgrade_building(building_id: String) -> void:
	var building: Dictionary = camp_building_state.get(building_id, {})
	if building.is_empty():
		return
	var max_level := int(building.get("max_level", 3))
	var level := int(building.get("level", 1))
	if level >= max_level:
		_add_log("%s 已是最高等级。" % building.get("name", building_id))
		return
	building["level"] = level + 1
	camp_building_state[building_id] = building
	_update_current_service_after_upgrade(building_id)
	_add_log("%s 升到 Lv%d。" % [building.get("name", building_id), building["level"]])
	_refresh_camp_status()


func _update_current_service_after_upgrade(building_id: String) -> void:
	if building_id == "canteen":
		var best_recipe := {}
		for recipe in camp_service_data["recipes"]:
			if int(recipe.get("unlock_level", 1)) <= _building_level("canteen"):
				best_recipe = recipe
		if not best_recipe.is_empty():
			camp_building_state["canteen"]["current_recipe_id"] = best_recipe["id"]
	elif building_id == "supply":
		var best_potion := {}
		for potion in camp_service_data["potions"]:
			if int(potion.get("unlock_level", 1)) <= _building_level("supply"):
				best_potion = potion
		if not best_potion.is_empty():
			camp_building_state["supply"]["current_potion_id"] = best_potion["id"]


func _open_party_panel() -> void:
	for hero in heroes:
		var check: CheckBox = party_checks[String(hero["id"])]
		check.disabled = String(hero.get("party_id", "")) != ""
		check.button_pressed = false
		check.text = "%s%s" % [hero["name"], "（已有队伍）" if String(hero.get("party_id", "")) != "" else ""]
	party_panel.visible = true


func _create_party_from_checks() -> void:
	var members: Array[String] = []
	for hero in heroes:
		var hero_id := String(hero["id"])
		var check: CheckBox = party_checks[hero_id]
		if check.button_pressed and String(hero.get("party_id", "")) == "":
			members.append(hero_id)
	if members.size() < 2:
		_add_log("酒馆组队至少需要 2 名未组队英雄。")
		return
	var party_id := "party_%d" % next_party_id
	next_party_id += 1
	for hero_id in members:
		var hero = _hero_by_id(hero_id)
		if hero != null:
			hero["party_id"] = party_id
	parties.append({"id": party_id, "members": members})
	party_panel.visible = false
	_add_log("酒馆形成队伍：%s。" % ",".join(members))
	_refresh_camp_status()


func _disband_all_parties() -> void:
	for hero in heroes:
		hero["party_id"] = ""
	parties.clear()
	_add_log("酒馆已解散所有队伍。")
	_refresh_camp_status()


func _load_game_data() -> void:
	_apply_default_game_data()
	_normalize_world_data(_load_json_file("res://data/world.json"))
	_normalize_monster_templates(_load_json_file("res://data/monsters.json"))
	_normalize_spawn_data(_load_json_file("res://data/spawns.json"))
	_normalize_camp_defs(_load_json_file("res://data/camps.json"))
	_normalize_hero_defs(_load_json_file("res://data/heroes.json"))
	_normalize_camp_services(_load_json_file("res://data/camp_services.json"))
	pending_target_position = base_pos
	rescue_team["position"] = base_pos
	nest_spawn_timer = minf(nest_spawn_timer, nest_spawn_interval)


func _apply_default_game_data() -> void:
	map_rect = MAP_RECT
	base_pos = BASE_POS
	hero_speed = HERO_SPEED
	monster_speed = MONSTER_SPEED
	monster_return_speed = MONSTER_RETURN_SPEED
	monster_hp_recovery_per_second = MONSTER_HP_RECOVERY_PER_SECOND
	rescue_speed = RESCUE_SPEED
	engage_distance = ENGAGE_DISTANCE
	vision_radius = VISION_RADIUS
	discovery_circle_min_distance = DISCOVERY_CIRCLE_MIN_DISTANCE
	monster_alert_base = MONSTER_ALERT_BASE
	monster_alert_per_threat = MONSTER_ALERT_PER_THREAT
	fog_cell_size = FOG_CELL_SIZE
	camp_safe_radius = CAMP_SAFE_RADIUS
	nest_spawn_interval = NEST_SPAWN_INTERVAL
	max_nests = MAX_NESTS
	wild_monster_count = WILD_MONSTER_COUNT
	wild_monster_respawn_seconds = WILD_MONSTER_RESPAWN_SECONDS
	kill_reward_share_radius = KILL_REWARD_SHARE_RADIUS
	disengage_to_respawn_seconds = DISENGAGE_TO_RESPAWN_SECONDS
	group_respawn_seconds = GROUP_RESPAWN_SECONDS
	recovery_duration = RECOVERY_DURATION
	recovery_hp_per_second = RECOVERY_HP_PER_SECOND
	max_log_lines = MAX_LOG_LINES
	camp_buildings.clear()
	for building in CAMP_BUILDINGS:
		camp_buildings.append(building.duplicate(true))
	monster_camp_defs.clear()
	for camp in MONSTER_CAMP_DEFS:
		monster_camp_defs.append(camp.duplicate(true))
	hero_defs.clear()
	for hero in HERO_DEFS:
		hero_defs.append(hero.duplicate(true))
	_register_default_monster_templates()
	_register_default_camp_services()
	wild_spawn_data = {
		"count": wild_monster_count,
		"respawn_seconds": wild_monster_respawn_seconds,
		"monster_template_ids": ["wild_t1", "wild_t2", "wild_t3", "wild_t4"],
		"camp_exclusion_radius": camp_safe_radius + 75.0,
	}
	nest_spawn_data = {
		"spawn_interval": nest_spawn_interval,
		"max_nests": max_nests,
		"strength_min": 1,
		"strength_max": 3,
		"max_monsters_bonus": 2,
		"monster_template_id": "nest_spawn",
		"camp_exclusion_radius": camp_safe_radius + 90.0,
		"hp_base": 42.0,
		"hp_per_strength": 34.0,
		"attack_base": 4.0,
		"attack_per_strength": 2.0,
		"threat_base": 2,
		"threat_per_strength": 2,
	}


func _register_default_camp_services() -> void:
	camp_service_data = {
		"buildings": {
			"canteen": {"name": "食堂", "level": 1, "max_level": 3, "current_recipe_id": "bento", "seats_by_level": [2, 3, 4]},
			"blacksmith": {"name": "铁匠铺", "level": 1, "max_level": 3, "service_slots_by_level": [1, 2, 3]},
			"supply": {"name": "补给站", "level": 1, "max_level": 3, "current_potion_id": "small_potion", "service_slots_by_level": [1, 2, 3]},
			"tavern": {"name": "酒馆", "level": 1, "max_level": 3},
		},
		"recipes": [
			{"id": "bento", "name": "便当", "unlock_level": 1, "price": 5, "defense_buff_percent": 0.05, "duration_seconds": 600.0, "eat_seconds": 15.0},
			{"id": "heart_bento", "name": "爱心便当", "unlock_level": 2, "price": 15, "defense_buff_percent": 0.10, "duration_seconds": 600.0, "eat_seconds": 15.0},
			{"id": "drumstick_bento", "name": "鸡腿便当", "unlock_level": 3, "price": 35, "defense_buff_percent": 0.15, "duration_seconds": 600.0, "eat_seconds": 15.0},
		],
		"potions": [
			{"id": "small_potion", "name": "小药水", "unlock_level": 1, "price": 2, "heal": 20.0, "cooldown": 15.0, "stack_size": 5, "craft_seconds": 5.0, "craft_amount": 5},
			{"id": "medium_potion", "name": "中药水", "unlock_level": 2, "price": 4, "heal": 30.0, "cooldown": 15.0, "stack_size": 5, "craft_seconds": 5.0, "craft_amount": 5},
			{"id": "large_potion", "name": "大药水", "unlock_level": 3, "price": 6, "heal": 40.0, "cooldown": 15.0, "stack_size": 5, "craft_seconds": 5.0, "craft_amount": 5},
		],
		"equipment": [],
	}
	var tiers := [
		{"id": "wood", "name": "木制", "unlock_level": 1, "price": 10, "mult": 1},
		{"id": "copper", "name": "铜制", "unlock_level": 2, "price": 20, "mult": 2},
		{"id": "iron", "name": "铁制", "unlock_level": 3, "price": 30, "mult": 3},
	]
	var slot_defs := [
		{"slot": "weapon", "name": "武器", "attack": 2, "defense": 0, "max_hp": 0},
		{"slot": "offhand", "name": "副手", "attack": 0, "defense": 2, "max_hp": 0},
		{"slot": "helmet", "name": "头盔", "attack": 0, "defense": 0, "max_hp": 6},
		{"slot": "armor", "name": "衣服", "attack": 0, "defense": 1, "max_hp": 10},
		{"slot": "gloves", "name": "手套", "attack": 1, "defense": 0, "max_hp": 0},
		{"slot": "belt", "name": "腰带", "attack": 0, "defense": 0, "max_hp": 5},
		{"slot": "pants", "name": "裤子", "attack": 0, "defense": 1, "max_hp": 6},
		{"slot": "trinket", "name": "饰品", "attack": 1, "defense": 0, "max_hp": 3},
		{"slot": "ring", "name": "戒指", "attack": 1, "defense": 0, "max_hp": 0},
		{"slot": "amulet", "name": "护符", "attack": 0, "defense": 1, "max_hp": 3},
	]
	for tier in tiers:
		for slot_def in slot_defs:
			var mult := int(tier["mult"])
			camp_service_data["equipment"].append({
				"id": "%s_%s" % [tier["id"], slot_def["slot"]],
				"name": "%s%s" % [tier["name"], slot_def["name"]],
				"tier": tier["id"],
				"unlock_level": tier["unlock_level"],
				"slot": slot_def["slot"],
				"price": tier["price"],
				"attack": int(slot_def["attack"]) * mult,
				"defense": int(slot_def["defense"]) * mult,
				"max_hp": int(slot_def["max_hp"]) * mult,
			})


func _load_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_add_log("数据文件读取失败：%s。" % path)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		_add_log("数据文件格式错误：%s。" % path)
		return {}
	return parsed


func _normalize_world_data(data: Dictionary) -> void:
	if data.is_empty():
		return
	map_rect = _data_rect(data.get("map_rect", {}), map_rect)
	base_pos = _data_vector(data.get("base_position", {}), base_pos)
	hero_speed = _positive_float(data, "hero_speed", hero_speed)
	monster_speed = _positive_float(data, "monster_speed", monster_speed)
	monster_return_speed = _positive_float(data, "monster_return_speed", monster_return_speed)
	monster_hp_recovery_per_second = _positive_float(data, "monster_hp_recovery_per_second", monster_hp_recovery_per_second)
	rescue_speed = _positive_float(data, "rescue_speed", rescue_speed)
	engage_distance = _positive_float(data, "engage_distance", engage_distance)
	vision_radius = _positive_float(data, "vision_radius", vision_radius)
	discovery_circle_min_distance = _positive_float(data, "discovery_circle_min_distance", discovery_circle_min_distance)
	monster_alert_base = _positive_float(data, "monster_alert_base", monster_alert_base)
	monster_alert_per_threat = _positive_float(data, "monster_alert_per_threat", monster_alert_per_threat)
	fog_cell_size = _positive_float(data, "fog_cell_size", fog_cell_size)
	camp_safe_radius = _positive_float(data, "camp_safe_radius", camp_safe_radius)
	kill_reward_share_radius = _positive_float(data, "kill_reward_share_radius", kill_reward_share_radius)
	disengage_to_respawn_seconds = _positive_float(data, "disengage_to_respawn_seconds", disengage_to_respawn_seconds)
	group_respawn_seconds = _positive_float(data, "group_respawn_seconds", group_respawn_seconds)
	recovery_duration = _positive_float(data, "recovery_duration", recovery_duration)
	recovery_hp_per_second = _positive_float(data, "recovery_hp_per_second", recovery_hp_per_second)
	max_log_lines = _positive_int(data, "max_log_lines", max_log_lines)
	if typeof(data.get("camp_buildings", [])) == TYPE_ARRAY:
		var normalized_buildings: Array[Dictionary] = []
		for raw_building in data["camp_buildings"]:
			if typeof(raw_building) != TYPE_DICTIONARY:
				continue
			normalized_buildings.append({
				"name": String(raw_building.get("name", "建筑")),
				"offset": _data_vector(raw_building.get("offset", {}), Vector2.ZERO),
				"size": _data_vector(raw_building.get("size", {}), Vector2(60, 40)),
				"color": _data_color(raw_building.get("color", []), Color(0.3, 0.3, 0.3, 0.95)),
			})
		if not normalized_buildings.is_empty():
			camp_buildings = normalized_buildings


func _normalize_hero_defs(data: Dictionary) -> void:
	if typeof(data.get("heroes", [])) != TYPE_ARRAY:
		return
	var normalized: Array[Dictionary] = []
	for raw_hero in data["heroes"]:
		if typeof(raw_hero) != TYPE_DICTIONARY or String(raw_hero.get("id", "")) == "":
			continue
		normalized.append({
			"id": String(raw_hero["id"]),
			"name": String(raw_hero.get("name", raw_hero["id"])),
			"hp": _positive_float(raw_hero, "hp", 80.0),
			"mp": _positive_float(raw_hero, "mp", 40.0),
			"attack": _positive_float(raw_hero, "attack", 10.0),
			"risk_preference": _positive_int(raw_hero, "risk_preference", 3),
			"move_speed": _positive_float(raw_hero, "move_speed", hero_speed),
			"level": _positive_int(raw_hero, "level", 1),
			"xp_to_next": _positive_int(raw_hero, "xp_to_next", 24),
			"level_up_hp": _positive_float(raw_hero, "level_up_hp", 8.0),
			"level_up_attack": _positive_float(raw_hero, "level_up_attack", 1.0),
		})
	if not normalized.is_empty():
		hero_defs = normalized


func _normalize_camp_services(data: Dictionary) -> void:
	if data.is_empty():
		return
	if typeof(data.get("buildings", {})) == TYPE_DICTIONARY:
		for key in data["buildings"].keys():
			if typeof(data["buildings"][key]) == TYPE_DICTIONARY:
				camp_service_data["buildings"][key] = data["buildings"][key].duplicate(true)
	if typeof(data.get("recipes", [])) == TYPE_ARRAY and not data["recipes"].is_empty():
		camp_service_data["recipes"] = []
		for recipe in data["recipes"]:
			if typeof(recipe) == TYPE_DICTIONARY and String(recipe.get("id", "")) != "":
				camp_service_data["recipes"].append(recipe.duplicate(true))
	if typeof(data.get("potions", [])) == TYPE_ARRAY and not data["potions"].is_empty():
		camp_service_data["potions"] = []
		for potion in data["potions"]:
			if typeof(potion) == TYPE_DICTIONARY and String(potion.get("id", "")) != "":
				camp_service_data["potions"].append(potion.duplicate(true))
	if typeof(data.get("equipment", [])) == TYPE_ARRAY and not data["equipment"].is_empty():
		camp_service_data["equipment"] = []
		for equipment in data["equipment"]:
			if typeof(equipment) == TYPE_DICTIONARY and String(equipment.get("id", "")) != "":
				camp_service_data["equipment"].append(equipment.duplicate(true))


func _normalize_monster_templates(data: Dictionary) -> void:
	if typeof(data.get("templates", [])) != TYPE_ARRAY:
		return
	for raw_template in data["templates"]:
		if typeof(raw_template) != TYPE_DICTIONARY:
			continue
		var id := String(raw_template.get("id", ""))
		if id == "":
			continue
		monster_templates[id] = _normalize_monster_template(raw_template)


func _normalize_camp_defs(data: Dictionary) -> void:
	if typeof(data.get("camps", [])) != TYPE_ARRAY:
		return
	var normalized: Array[Dictionary] = []
	for raw_camp in data["camps"]:
		if typeof(raw_camp) != TYPE_DICTIONARY or String(raw_camp.get("id", "")) == "":
			continue
		var template := _monster_template(String(raw_camp.get("monster_template_id", "")))
		var fallback_attack := float(template.get("attack", 5.0))
		var fallback_threat := int(template.get("threat", 2))
		normalized.append({
			"id": String(raw_camp["id"]),
			"name": String(raw_camp.get("name", raw_camp["id"])),
			"rect": _data_rect(raw_camp.get("rect", {}), Rect2(Vector2.ZERO, Vector2(200, 140))),
			"style": raw_camp.get("style", {}),
			"monster_template_id": String(raw_camp.get("monster_template_id", "")),
			"monster_count": _positive_int(raw_camp, "monster_count", 3),
			"active": bool(raw_camp.get("active", template.get("active", true))),
			"attack": _positive_float(raw_camp, "attack_override", fallback_attack),
			"threat": _positive_int(raw_camp, "threat_override", fallback_threat),
			"reward": {"gold": _non_negative_int(raw_camp, "reward_gold", 0), "xp": _non_negative_int(raw_camp, "reward_xp", 0)},
		})
	if not normalized.is_empty():
		monster_camp_defs = normalized


func _normalize_spawn_data(data: Dictionary) -> void:
	if data.is_empty():
		return
	if typeof(data.get("wild", {})) == TYPE_DICTIONARY:
		var wild: Dictionary = data["wild"]
		wild_monster_count = _positive_int(wild, "count", wild_monster_count)
		wild_monster_respawn_seconds = _positive_float(wild, "respawn_seconds", wild_monster_respawn_seconds)
		wild_spawn_data["count"] = wild_monster_count
		wild_spawn_data["respawn_seconds"] = wild_monster_respawn_seconds
		wild_spawn_data["camp_exclusion_radius"] = _positive_float(wild, "camp_exclusion_radius", float(wild_spawn_data["camp_exclusion_radius"]))
		if typeof(wild.get("monster_template_ids", [])) == TYPE_ARRAY and not wild["monster_template_ids"].is_empty():
			wild_spawn_data["monster_template_ids"] = wild["monster_template_ids"].duplicate(true)
	if typeof(data.get("nests", {})) == TYPE_DICTIONARY:
		var nests_data: Dictionary = data["nests"]
		nest_spawn_interval = _positive_float(nests_data, "spawn_interval", nest_spawn_interval)
		max_nests = _positive_int(nests_data, "max_nests", max_nests)
		nest_spawn_data["spawn_interval"] = nest_spawn_interval
		nest_spawn_data["max_nests"] = max_nests
		for key in ["strength_min", "strength_max", "max_monsters_bonus", "monster_template_id", "camp_exclusion_radius", "hp_base", "hp_per_strength", "attack_base", "attack_per_strength", "threat_base", "threat_per_strength"]:
			if nests_data.has(key):
				nest_spawn_data[key] = nests_data[key]


func _register_default_monster_templates() -> void:
	monster_templates.clear()
	for threat in range(1, 5):
		monster_templates["wild_t%d" % threat] = _normalize_monster_template({
			"id": "wild_t%d" % threat,
			"name": "游荡小怪 %d" % threat,
			"max_hp": 18.0 + float(threat) * 5.0,
			"attack": 3.0 + float(threat) * 1.5,
			"threat": threat,
			"active": true,
			"reward_gold": 2 + threat * 2,
			"reward_xp": 3 + threat * 2,
			"respawn_seconds": wild_monster_respawn_seconds,
		})
	monster_templates["nest_spawn"] = _normalize_monster_template({"id": "nest_spawn", "name": "巢穴怪", "threat": 4, "attack": 8.0})


func _normalize_monster_template(raw_template: Dictionary) -> Dictionary:
	var threat := _positive_int(raw_template, "threat", 1)
	return {
		"id": String(raw_template.get("id", "")),
		"name": String(raw_template.get("name", raw_template.get("id", "怪物"))),
		"max_hp": _positive_float(raw_template, "max_hp", 18.0 + float(threat) * 5.0),
		"attack": _positive_float(raw_template, "attack", 3.0 + float(threat) * 1.5),
		"threat": threat,
		"active": bool(raw_template.get("active", true)),
		"move_speed": _positive_float(raw_template, "move_speed", monster_speed),
		"return_speed": _positive_float(raw_template, "return_speed", monster_return_speed),
		"alert_base": _positive_float(raw_template, "alert_base", monster_alert_base),
		"alert_per_threat": _positive_float(raw_template, "alert_per_threat", monster_alert_per_threat),
		"hp_recovery_per_second": _positive_float(raw_template, "hp_recovery_per_second", monster_hp_recovery_per_second),
		"reward_gold": _non_negative_int(raw_template, "reward_gold", 2 + threat * 2),
		"reward_xp": _non_negative_int(raw_template, "reward_xp", 3 + threat * 2),
		"respawn_seconds": _positive_float(raw_template, "respawn_seconds", wild_monster_respawn_seconds),
		"color": _data_color(raw_template.get("color", []), Color(0.82, 0.14, 0.12, 1.0)),
	}


func _monster_template(template_id: String) -> Dictionary:
	if monster_templates.has(template_id):
		return monster_templates[template_id]
	return {}


func _data_vector(value, fallback: Vector2) -> Vector2:
	if typeof(value) == TYPE_DICTIONARY and value.has("x") and value.has("y"):
		return Vector2(float(value["x"]), float(value["y"]))
	if typeof(value) == TYPE_ARRAY and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return fallback


func _data_rect(value, fallback: Rect2) -> Rect2:
	if typeof(value) == TYPE_DICTIONARY and value.has("x") and value.has("y") and value.has("w") and value.has("h"):
		var size := Vector2(maxf(1.0, float(value["w"])), maxf(1.0, float(value["h"])))
		return Rect2(Vector2(float(value["x"]), float(value["y"])), size)
	return fallback


func _data_color(value, fallback: Color) -> Color:
	if typeof(value) == TYPE_ARRAY and value.size() >= 3:
		var alpha := 1.0
		if value.size() >= 4:
			alpha = float(value[3])
		return Color(float(value[0]), float(value[1]), float(value[2]), alpha)
	return fallback


func _positive_float(source: Dictionary, key: String, fallback: float) -> float:
	if not source.has(key):
		return fallback
	var value := float(source[key])
	if value <= 0.0:
		return fallback
	return value


func _positive_int(source: Dictionary, key: String, fallback: int) -> int:
	if not source.has(key):
		return fallback
	var value := int(source[key])
	if value <= 0:
		return fallback
	return value


func _non_negative_int(source: Dictionary, key: String, fallback: int) -> int:
	if not source.has(key):
		return fallback
	return max(0, int(source[key]))


func _setup_areas() -> void:
	areas.clear()
	for def in monster_camp_defs:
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
	for i in range(hero_defs.size()):
		var def: Dictionary = hero_defs[i]
		heroes.append({
			"id": def["id"],
			"name": def["name"],
			"hp": float(def["hp"]),
			"max_hp": float(def["hp"]),
			"mp": float(def["mp"]),
			"max_mp": float(def["mp"]),
			"attack": float(def["attack"]),
			"risk_preference": int(def["risk_preference"]),
			"level": int(def.get("level", 1)),
			"xp": 0,
			"xp_to_next": int(def.get("xp_to_next", 24)),
			"level_up_hp": float(def.get("level_up_hp", 8.0)),
			"level_up_attack": float(def.get("level_up_attack", 1.0)),
			"pocket_gold": 0,
			"defense": 0.0,
			"equipment": _empty_equipment_slots(),
			"potion_bag": {},
			"endurance_percent": 30,
			"potion_cooldown": 0.0,
			"defense_buff_percent": 0.0,
			"defense_buff_timer": 0.0,
			"collision_radius": HERO_COLLISION_RADIUS,
			"pending_group_id": "",
			"party_id": "",
			"preparation_step": "",
			"service_timer": 0.0,
			"service_total_time": 0.0,
			"pending_purchase": {},
			"prepared_order": {},
			"position": base_pos + Vector2(i * 46, -i * 26),
			"state": "idle",
			"order": "",
			"target_position": base_pos,
			"guard_position": base_pos,
			"target_area_id": "",
			"target_nest_id": "",
			"target_monster": null,
			"attack_cooldown": 0.0,
			"hurt_cooldown": 0.0,
			"recovery_timer": 0.0,
			"last_reveal_position": base_pos,
		})


func _empty_equipment_slots() -> Dictionary:
	return {
		"weapon": "",
		"offhand": "",
		"helmet": "",
		"armor": "",
		"gloves": "",
		"belt": "",
		"pants": "",
		"trinket": "",
		"ring": "",
		"amulet": "",
	}


func _setup_camp_state() -> void:
	camp_building_state = {}
	for building_id in camp_service_data["buildings"].keys():
		camp_building_state[building_id] = camp_service_data["buildings"][building_id].duplicate(true)
	building_inventory = {"potions": {}, "equipment": {}}
	for potion in camp_service_data["potions"]:
		building_inventory["potions"][String(potion["id"])] = 10 if int(potion.get("unlock_level", 1)) == 1 else 0
	for equipment in camp_service_data["equipment"]:
		building_inventory["equipment"][String(equipment["id"])] = 1 if int(equipment.get("unlock_level", 1)) == 1 else 0
	parties.clear()
	next_party_id = 1
	next_equipment_craft_index = 0


func _toggle_command_menu() -> void:
	command_menu_open = not command_menu_open
	_set_command_menu_visible(command_menu_open)


func _set_command_menu_visible(visible: bool) -> void:
	command_menu_open = visible
	for button in command_option_buttons:
		button.visible = visible


func _set_command_mode(command: String) -> void:
	command_mode = command
	_set_command_menu_visible(false)
	if context_command_panel != null:
		context_command_panel.visible = false
	_cancel_assignment()
	if command == "explore":
		_add_log("选择指令：探索。点击地图上的目标位置。")
	elif command == "guard":
		_add_log("选择指令：驻守。点击要长期驻守练级的位置。")
	elif command == "clear_area":
		_add_log("选择指令：肃清怪物营地。点击已探索出的怪物营地。")
	elif command == "destroy_nest":
		_add_log("选择指令：剿灭巢穴。点击已发现的巢穴出生点。")


func _open_context_command_menu(position: Vector2) -> void:
	context_target_position = position
	_set_command_menu_visible(false)
	_cancel_assignment()
	var commands := _available_context_commands(position)
	for button in context_command_buttons:
		button.visible = false
	for i in range(commands.size()):
		_set_context_command_button(context_command_buttons[i], commands[i], i)
	context_command_panel.size = Vector2(132, 12 + commands.size() * 48)
	var menu_pos := _world_to_screen(position) + Vector2(8, 8)
	menu_pos.x = minf(menu_pos.x, 1920.0 - context_command_panel.size.x - 8.0)
	menu_pos.y = minf(menu_pos.y, 1080.0 - context_command_panel.size.y - 8.0)
	context_command_panel.position = menu_pos
	context_command_panel.visible = true


func _available_context_commands(position: Vector2) -> Array[String]:
	var commands: Array[String] = ["explore", "guard"]
	var nest: Dictionary = _nest_at_position(position)
	if not nest.is_empty() and bool(nest["discovered"]):
		commands.append("destroy_nest")
	var area: Dictionary = _area_at_position(position)
	if not area.is_empty() and bool(area["discovered"]):
		commands.append("clear_area")
	return commands


func _set_context_command_button(button: Button, command: String, visible_index: int) -> void:
	button.text = _command_label(command)
	button.position = Vector2(8, 8 + visible_index * 48)
	button.set_meta("command", command)
	button.visible = true
	button.disabled = false


func _select_context_command(command: String) -> void:
	if context_command_panel != null:
		context_command_panel.visible = false
	_set_command_mode(command)
	_handle_command_target(context_target_position)


func _cancel_command_mode() -> void:
	command_mode = ""
	if context_command_panel != null:
		context_command_panel.visible = false
	_set_command_menu_visible(false)
	_add_log("已取消当前指令。")


func _assign_explore(target_position: Vector2) -> void:
	_open_assignment_panel("explore", target_position, "", "", "探索点")


func _assign_guard(target_position: Vector2) -> void:
	_open_assignment_panel("guard", target_position, "", "", "驻守点")


func _assign_clear_area(area: Dictionary) -> void:
	_open_assignment_panel("clear_area", Rect2(area["rect"]).get_center(), String(area["id"]), "", area["name"])


func _assign_destroy_nest(nest: Dictionary) -> void:
	_open_assignment_panel("destroy_nest", Vector2(nest["position"]), "", String(nest["id"]), nest["name"])


func _start_hero_order(hero: Dictionary, order: String, target_position: Vector2, area_id: String, nest_id: String) -> void:
	hero["mp"] = maxf(0.0, float(hero["mp"]) - 6.0)
	hero["order"] = order
	hero["target_position"] = target_position
	hero["target_area_id"] = area_id
	hero["target_nest_id"] = nest_id
	hero["target_monster"] = null
	hero["guard_position"] = target_position if order == "guard" else base_pos
	hero["last_reveal_position"] = Vector2(hero["position"])
	hero["prepared_order"] = {
		"order": order,
		"target_position": target_position,
		"target_area_id": area_id,
		"target_nest_id": nest_id,
	}
	_start_camp_preparation(hero)


func _start_camp_preparation(hero: Dictionary) -> void:
	hero["service_timer"] = 0.0
	hero["service_total_time"] = 0.0
	hero["pending_purchase"] = {}
	if Vector2(hero["position"]).distance_to(_camp_slot_for_hero(hero)) > 12.0:
		hero["state"] = "returning_for_preparation"
		hero["preparation_step"] = "returning"
		_add_log("%s 先返回营地，再进行出征准备。" % hero["name"])
		return
	_begin_camp_services(hero)


func _return_to_camp_for_preparation(hero: Dictionary, delta: float) -> void:
	var slot := _camp_slot_for_hero(hero)
	_move_toward(hero, slot, hero_speed * delta)
	if Vector2(hero["position"]).distance_to(slot) <= 10.0:
		hero["position"] = slot
		_begin_camp_services(hero)


func _begin_camp_services(hero: Dictionary) -> void:
	hero["state"] = "preparing_supply"
	hero["preparation_step"] = "supply"
	_add_log("%s 开始出征准备：补给站 -> 铁匠铺 -> 食堂。" % hero["name"])


func _open_assignment_panel(order: String, target_position: Vector2, area_id: String, nest_id: String, target_name: String) -> void:
	command_mode = ""
	pending_order = order
	pending_target_position = target_position
	pending_target_area_id = area_id
	pending_target_nest_id = nest_id
	pending_target_name = target_name
	selected_target_name = target_name
	assignment_title_label.text = "指派英雄：%s" % _command_label(order)
	assignment_detail_label.text = "目标：%s | 勾选英雄后确认，已有任务会被覆盖。" % target_name
	_refresh_assignment_panel()
	assignment_overlay.visible = true
	assignment_panel.visible = true


func _refresh_assignment_panel() -> void:
	assignment_syncing_party_checks = true
	for hero in heroes:
		var hero_id := String(hero["id"])
		var checkbox: CheckBox = hero_assignment_checks[hero_id]
		var can_assign := _can_assign_hero(hero)
		checkbox.disabled = not can_assign
		checkbox.button_pressed = false
		checkbox.text = "%s Lv%d" % [hero["name"], hero["level"]]
		var status_label: Label = hero_assignment_status_labels[hero_id]
		status_label.text = "HP %.0f/%.0f | MP %.0f/%.0f | 钱 %d | %s/%s" % [
			hero["hp"], hero["max_hp"], hero["mp"], hero["max_mp"], hero["pocket_gold"], hero["state"], hero["order"]
		]
	assignment_syncing_party_checks = false


func _sync_assignment_party_checks(hero_id: String, toggled_on: bool) -> void:
	if assignment_syncing_party_checks:
		return
	var hero = _hero_by_id(hero_id)
	if hero == null:
		return
	var party_id := String(hero.get("party_id", ""))
	if party_id == "":
		return
	_set_assignment_party_checked(party_id, toggled_on)


func _set_assignment_party_checked(party_id: String, checked: bool) -> void:
	assignment_syncing_party_checks = true
	for hero in heroes:
		if String(hero.get("party_id", "")) != party_id:
			continue
		var hero_id := String(hero["id"])
		var checkbox: CheckBox = hero_assignment_checks[hero_id]
		if checkbox.disabled:
			continue
		checkbox.button_pressed = checked
	assignment_syncing_party_checks = false


func _confirm_assignment() -> void:
	_assign_order_to_selected_heroes()


func _cancel_assignment() -> void:
	if assignment_overlay != null:
		assignment_overlay.visible = false
	if assignment_panel != null:
		assignment_panel.visible = false
	pending_order = ""
	pending_target_area_id = ""
	pending_target_nest_id = ""
	pending_target_name = ""


func _assign_order_to_selected_heroes() -> void:
	var selected: Array[Dictionary] = []
	for hero in heroes:
		var hero_id := String(hero["id"])
		var checkbox: CheckBox = hero_assignment_checks[hero_id]
		if not checkbox.button_pressed:
			continue
		if not _can_assign_hero(hero):
			continue
		for assigned_hero in _assignment_group_for_hero(hero):
			if not selected.has(assigned_hero) and _can_assign_hero(assigned_hero):
				selected.append(assigned_hero)
	var assigned_count := 0
	var group_id := "order_%d" % Time.get_ticks_msec() if selected.size() > 1 else ""
	for hero in selected:
		_reset_hero_for_override(hero)
		hero["pending_group_id"] = group_id
		_start_hero_order(hero, pending_order, pending_target_position, pending_target_area_id, pending_target_nest_id)
		assigned_count += 1
	if assigned_count == 0:
		_add_log("没有勾选可指派英雄，指令未生效。")
		return
	_add_log("%s 生效：%d 名英雄前往 %s。" % [_command_label(pending_order), assigned_count, pending_target_name])
	_cancel_assignment()


func _assignment_group_for_hero(hero: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var party_id := String(hero.get("party_id", ""))
	if party_id == "":
		result.append(hero)
		return result
	for ally in heroes:
		if String(ally.get("party_id", "")) == party_id:
			result.append(ally)
	return result


func _can_assign_hero(hero: Dictionary) -> bool:
	return float(hero["hp"]) > 0.0 and hero["state"] != "awaiting_rescue" and hero["state"] != "being_rescued"


func _reset_hero_for_override(hero: Dictionary) -> void:
	hero["state"] = "idle"
	hero["order"] = ""
	hero["target_area_id"] = ""
	hero["target_nest_id"] = ""
	hero["target_monster"] = null
	hero["guard_position"] = base_pos
	hero["attack_cooldown"] = 0.0
	hero["hurt_cooldown"] = 0.0
	hero["recovery_timer"] = 0.0
	hero["service_timer"] = 0.0
	hero["pending_purchase"] = {}
	hero["prepared_order"] = {}
	hero["pending_group_id"] = ""
	hero["service_total_time"] = 0.0


func _command_label(order: String) -> String:
	if order == "explore":
		return "探索"
	if order == "guard":
		return "驻守"
	if order == "clear_area":
		return "肃清"
	if order == "destroy_nest":
		return "剿灭"
	return "指令"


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


func _update_camp_preparation(delta: float) -> void:
	for hero in heroes:
		match String(hero["state"]):
			"returning_for_preparation":
				_return_to_camp_for_preparation(hero, delta)
			"preparing_supply":
				_try_prepare_supply(hero)
			"buying_supply":
				_update_supply_purchase(hero, delta)
			"preparing_blacksmith":
				_try_prepare_blacksmith(hero)
			"buying_equipment":
				_update_equipment_purchase(hero, delta)
			"preparing_canteen":
				_try_prepare_canteen(hero)
			"eating_paid":
				_update_paid_canteen(hero, delta)
			"eating_free":
				_update_free_canteen(hero, delta)
			"waiting_party":
				_try_dispatch_waiting_party(hero)


func _update_camp_idle_behaviors(delta: float) -> void:
	for hero in heroes:
		if not _should_start_idle_camp_activity(hero):
			continue
		if float(hero["hp"]) < float(hero["max_hp"]):
			_start_idle_canteen_recovery(hero)
		elif hero["state"] == "idle":
			_start_tavern_chat(hero)


func _should_start_idle_camp_activity(hero: Dictionary) -> bool:
	if float(hero["hp"]) <= 0.0:
		return false
	if String(hero.get("order", "")) != "":
		return false
	var state := String(hero["state"])
	if state != "idle" and state != "chatting_tavern":
		return false
	return _is_hero_inside_camp(hero)


func _start_idle_canteen_recovery(hero: Dictionary) -> void:
	hero["service_timer"] = maxf(1.0, (float(hero["max_hp"]) - float(hero["hp"])) / (float(hero["max_hp"]) * recovery_hp_per_second))
	hero["service_total_time"] = float(hero["service_timer"])
	hero["pending_purchase"] = {}
	hero["state"] = "eating_free"
	_add_log("%s 没事做，去食堂慢慢回血。" % hero["name"])


func _start_tavern_chat(hero: Dictionary) -> void:
	hero["service_timer"] = 0.0
	hero["service_total_time"] = 0.0
	hero["pending_purchase"] = {}
	hero["state"] = "chatting_tavern"
	_add_log("%s 状态良好，去酒馆聊天。" % hero["name"])


func _try_prepare_supply(hero: Dictionary) -> void:
	var potion := _current_potion()
	if potion.is_empty() or int(hero["pocket_gold"]) < int(potion["price"]):
		hero["state"] = "preparing_blacksmith"
		return
	var target_count := _target_potion_count(hero, potion)
	var current_count := int(hero["potion_bag"].get(String(potion["id"]), 0))
	var stock := int(building_inventory["potions"].get(String(potion["id"]), 0))
	if current_count >= target_count or stock <= 0:
		hero["state"] = "preparing_blacksmith"
		return
	var affordable := int(floor(float(hero["pocket_gold"]) / float(potion["price"])))
	var amount: int = min(int(potion.get("stack_size", 5)), target_count - current_count, stock, affordable)
	if amount <= 0:
		hero["state"] = "preparing_blacksmith"
		return
	hero["pending_purchase"] = {"type": "potion", "id": potion["id"], "amount": amount}
	hero["service_timer"] = 5.0
	hero["service_total_time"] = 5.0
	hero["state"] = "buying_supply"
	_add_log("%s 在补给站购买 %s x%d。" % [hero["name"], potion["name"], amount])


func _update_supply_purchase(hero: Dictionary, delta: float) -> void:
	hero["service_timer"] = maxf(0.0, float(hero["service_timer"]) - delta)
	if float(hero["service_timer"]) > 0.0:
		return
	var purchase: Dictionary = hero["pending_purchase"]
	var potion := _potion_by_id(String(purchase.get("id", "")))
	var amount := int(purchase.get("amount", 0))
	if not potion.is_empty() and amount > 0:
		var price := int(potion["price"]) * amount
		hero["pocket_gold"] = max(0, int(hero["pocket_gold"]) - price)
		building_inventory["potions"][String(potion["id"])] = max(0, int(building_inventory["potions"].get(String(potion["id"]), 0)) - amount)
		hero["potion_bag"][String(potion["id"])] = int(hero["potion_bag"].get(String(potion["id"]), 0)) + amount
	hero["pending_purchase"] = {}
	hero["service_total_time"] = 0.0
	hero["state"] = "preparing_supply"


func _try_prepare_blacksmith(hero: Dictionary) -> void:
	var equipment := _find_equipment_purchase(hero)
	if equipment.is_empty():
		hero["state"] = "preparing_canteen"
		return
	hero["pending_purchase"] = {"type": "equipment", "id": equipment["id"]}
	hero["service_timer"] = 5.0
	hero["service_total_time"] = 5.0
	hero["state"] = "buying_equipment"
	_add_log("%s 在铁匠铺购买 %s。" % [hero["name"], equipment["name"]])


func _update_equipment_purchase(hero: Dictionary, delta: float) -> void:
	hero["service_timer"] = maxf(0.0, float(hero["service_timer"]) - delta)
	if float(hero["service_timer"]) > 0.0:
		return
	var equipment := _equipment_by_id(String(hero["pending_purchase"].get("id", "")))
	if not equipment.is_empty():
		hero["pocket_gold"] = max(0, int(hero["pocket_gold"]) - int(equipment["price"]))
		building_inventory["equipment"][String(equipment["id"])] = max(0, int(building_inventory["equipment"].get(String(equipment["id"]), 0)) - 1)
		_apply_equipment_stats(hero, equipment)
	hero["pending_purchase"] = {}
	hero["service_total_time"] = 0.0
	hero["state"] = "preparing_blacksmith"


func _try_prepare_canteen(hero: Dictionary) -> void:
	var recipe := _current_recipe()
	if not recipe.is_empty() and int(hero["pocket_gold"]) >= int(recipe["price"]):
		hero["pocket_gold"] = max(0, int(hero["pocket_gold"]) - int(recipe["price"]))
		hero["pending_purchase"] = {"type": "recipe", "id": recipe["id"]}
		hero["service_timer"] = float(recipe.get("eat_seconds", 15.0))
		hero["service_total_time"] = float(recipe.get("eat_seconds", 15.0))
		hero["state"] = "eating_paid"
		_add_log("%s 在食堂吃%s，15 秒满血并获得防御 +%.0f%%。" % [hero["name"], recipe["name"], float(recipe["defense_buff_percent"]) * 100.0])
		return
	if float(hero["hp"]) < float(hero["max_hp"]):
		hero["service_timer"] = maxf(1.0, (float(hero["max_hp"]) - float(hero["hp"])) / (float(hero["max_hp"]) * recovery_hp_per_second))
		hero["service_total_time"] = float(hero["service_timer"])
		hero["state"] = "eating_free"
		_add_log("%s 没钱吃饭，在食堂免费慢恢复。" % hero["name"])
		return
	_finish_camp_preparation(hero)


func _update_paid_canteen(hero: Dictionary, delta: float) -> void:
	hero["service_timer"] = maxf(0.0, float(hero["service_timer"]) - delta)
	# 付费食堂恢复速度：100% / 15 秒。
	hero["hp"] = minf(float(hero["max_hp"]), float(hero["hp"]) + float(hero["max_hp"]) / 15.0 * delta)
	if float(hero["service_timer"]) > 0.0:
		return
	var recipe := _recipe_by_id(String(hero["pending_purchase"].get("id", "")))
	if not recipe.is_empty():
		hero["hp"] = float(hero["max_hp"])
		hero["defense_buff_percent"] = float(recipe["defense_buff_percent"])
		hero["defense_buff_timer"] = float(recipe["duration_seconds"])
	hero["pending_purchase"] = {}
	hero["service_total_time"] = 0.0
	_finish_camp_preparation(hero)


func _update_free_canteen(hero: Dictionary, delta: float) -> void:
	hero["service_timer"] = maxf(0.0, float(hero["service_timer"]) - delta)
	hero["hp"] = minf(float(hero["max_hp"]), float(hero["hp"]) + float(hero["max_hp"]) * recovery_hp_per_second * delta)
	if float(hero["hp"]) < float(hero["max_hp"]) and float(hero["service_timer"]) > 0.0:
		return
	hero["hp"] = float(hero["max_hp"])
	_finish_camp_preparation(hero)


func _finish_camp_preparation(hero: Dictionary) -> void:
	if String(hero.get("order", "")) == "":
		_start_tavern_chat(hero)
		return
	var group_id := String(hero.get("pending_group_id", ""))
	if group_id != "":
		hero["state"] = "waiting_party"
		_try_dispatch_waiting_party(hero)
		return
	_dispatch_prepared_hero(hero)


func _try_dispatch_waiting_party(hero: Dictionary) -> void:
	var group_id := String(hero.get("pending_group_id", ""))
	if group_id == "":
		_dispatch_prepared_hero(hero)
		return
	var group: Array[Dictionary] = []
	for ally in heroes:
		if String(ally.get("pending_group_id", "")) == group_id:
			group.append(ally)
			if ally["state"] != "waiting_party":
				return
	for ally in group:
		_dispatch_prepared_hero(ally)
		ally["pending_group_id"] = ""
	_add_log("队伍准备完成，%d 名英雄一起出发。" % group.size())


func _dispatch_prepared_hero(hero: Dictionary) -> void:
	var prepared: Dictionary = hero.get("prepared_order", {})
	if prepared.is_empty():
		hero["state"] = "idle"
		return
	hero["order"] = String(prepared["order"])
	hero["target_position"] = Vector2(prepared["target_position"])
	hero["target_area_id"] = String(prepared["target_area_id"])
	hero["target_nest_id"] = String(prepared["target_nest_id"])
	hero["target_monster"] = null
	hero["guard_position"] = Vector2(prepared["target_position"]) if hero["order"] == "guard" else base_pos
	hero["state"] = "moving"
	hero["last_reveal_position"] = Vector2(hero["position"])


func _current_recipe() -> Dictionary:
	var canteen: Dictionary = camp_building_state.get("canteen", {})
	var recipe_id := String(canteen.get("current_recipe_id", "bento"))
	return _recipe_by_id(recipe_id)


func _current_potion() -> Dictionary:
	var supply: Dictionary = camp_building_state.get("supply", {})
	var potion_id := String(supply.get("current_potion_id", "small_potion"))
	return _potion_by_id(potion_id)


func _recipe_by_id(recipe_id: String) -> Dictionary:
	var canteen_level := _building_level("canteen")
	for recipe in camp_service_data["recipes"]:
		if String(recipe["id"]) == recipe_id and int(recipe.get("unlock_level", 1)) <= canteen_level:
			return recipe
	return {}


func _potion_by_id(potion_id: String) -> Dictionary:
	var supply_level := _building_level("supply")
	for potion in camp_service_data["potions"]:
		if String(potion["id"]) == potion_id and int(potion.get("unlock_level", 1)) <= supply_level:
			return potion
	return {}


func _equipment_by_id(equipment_id: String) -> Dictionary:
	var blacksmith_level := _building_level("blacksmith")
	for equipment in camp_service_data["equipment"]:
		if String(equipment["id"]) == equipment_id and int(equipment.get("unlock_level", 1)) <= blacksmith_level:
			return equipment
	return {}


func _building_level(building_id: String) -> int:
	return int(camp_building_state.get(building_id, {}).get("level", 1))


func _target_potion_count(hero: Dictionary, potion: Dictionary) -> int:
	var target_slots := int(clamp(float(hero.get("endurance_percent", 30)) / 10.0, 1.0, 5.0))
	return target_slots * int(potion.get("stack_size", 5))


func _find_equipment_purchase(hero: Dictionary) -> Dictionary:
	var best := {}
	var best_score := -INF
	for equipment in camp_service_data["equipment"]:
		if int(equipment.get("unlock_level", 1)) > _building_level("blacksmith"):
			continue
		var equipment_id := String(equipment["id"])
		if int(building_inventory["equipment"].get(equipment_id, 0)) <= 0:
			continue
		if int(hero["pocket_gold"]) < int(equipment["price"]):
			continue
		var slot := String(equipment["slot"])
		var current_id := String(hero["equipment"].get(slot, ""))
		var current_score := _equipment_score(_equipment_by_id(current_id)) if current_id != "" else -1.0
		var candidate_score := _equipment_score(equipment)
		if current_id == "" or candidate_score > current_score:
			if current_id == "" or candidate_score > best_score:
				best = equipment
				best_score = candidate_score
	return best


func _equipment_score(equipment: Dictionary) -> float:
	if equipment.is_empty():
		return 0.0
	# 装备评分：攻击 * 2 + 防御 * 1.5 + 最大生命 * 0.1
	return float(equipment.get("attack", 0)) * 2.0 + float(equipment.get("defense", 0)) * 1.5 + float(equipment.get("max_hp", 0)) * 0.1


func _apply_equipment_stats(hero: Dictionary, equipment: Dictionary) -> void:
	var slot := String(equipment["slot"])
	var current_id := String(hero["equipment"].get(slot, ""))
	if current_id != "":
		var current := _equipment_by_id(current_id)
		hero["attack"] = float(hero["attack"]) - float(current.get("attack", 0))
		hero["defense"] = float(hero["defense"]) - float(current.get("defense", 0))
		hero["max_hp"] = maxf(1.0, float(hero["max_hp"]) - float(current.get("max_hp", 0)))
		hero["hp"] = minf(float(hero["hp"]), float(hero["max_hp"]))
	hero["equipment"][slot] = String(equipment["id"])
	hero["attack"] = float(hero["attack"]) + float(equipment.get("attack", 0))
	hero["defense"] = float(hero["defense"]) + float(equipment.get("defense", 0))
	hero["max_hp"] = float(hero["max_hp"]) + float(equipment.get("max_hp", 0))
	hero["hp"] = minf(float(hero["max_hp"]), float(hero["hp"]) + float(equipment.get("max_hp", 0)))


func _update_potion_usage(delta: float) -> void:
	for hero in heroes:
		hero["potion_cooldown"] = maxf(0.0, float(hero["potion_cooldown"]) - delta)
		hero["defense_buff_timer"] = maxf(0.0, float(hero["defense_buff_timer"]) - delta)
		if float(hero["defense_buff_timer"]) <= 0.0:
			hero["defense_buff_percent"] = 0.0
		if float(hero["hp"]) <= 0.0 or float(hero["hp"]) >= float(hero["max_hp"]) * 0.30:
			continue
		if float(hero["potion_cooldown"]) > 0.0:
			continue
		_use_best_available_potion(hero)


func _use_best_available_potion(hero: Dictionary) -> void:
	for potion in camp_service_data["potions"]:
		var potion_id := String(potion["id"])
		var count := int(hero["potion_bag"].get(potion_id, 0))
		if count <= 0:
			continue
		hero["potion_bag"][potion_id] = count - 1
		hero["hp"] = minf(float(hero["max_hp"]), float(hero["hp"]) + float(potion["heal"]))
		hero["potion_cooldown"] = float(potion["cooldown"])
		_add_log("%s 使用%s，恢复 %.0f HP。" % [hero["name"], potion["name"], potion["heal"]])
		return


func _effective_monster_damage(hero: Dictionary, monster: Dictionary) -> float:
	var raw_damage := maxf(1.0, float(monster["attack"]) - float(hero.get("defense", 0)))
	return maxf(1.0, raw_damage * (1.0 - float(hero.get("defense_buff_percent", 0.0))))


func _update_heroes(delta: float) -> void:
	for hero in heroes:
		if hero["hp"] <= 0.0:
			continue
		if hero["state"] != "moving" and hero["state"] != "fighting" and hero["state"] != "returning" and hero["state"] != "attacking_nest" and hero["state"] != "guarding":
			continue

		_reveal_for_hero(hero)

		if hero["state"] == "returning":
			_move_toward(hero, base_pos, hero_speed * delta)
			if Vector2(hero["position"]).distance_to(base_pos) < 10.0:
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
		elif hero["order"] == "guard":
			_update_guard_order(hero, delta)
		elif hero["order"] == "explore":
			_update_explore_order(hero, delta)
		else:
			hero["state"] = "returning"


func _update_explore_order(hero: Dictionary, delta: float) -> void:
	_move_toward(hero, Vector2(hero["target_position"]), hero_speed * delta)
	if Vector2(hero["position"]).distance_to(Vector2(hero["target_position"])) < 12.0:
		_add_log("%s 完成探索，返回营地。" % hero["name"])
		hero["state"] = "returning"
		hero["target_monster"] = null


func _update_guard_order(hero: Dictionary, delta: float) -> void:
	var guard_position := Vector2(hero["guard_position"])
	if Vector2(hero["position"]).distance_to(guard_position) > 12.0:
		hero["state"] = "moving"
		_move_toward(hero, guard_position, hero_speed * delta)
	else:
		hero["state"] = "guarding"
		hero["target_monster"] = null


func _update_clear_area_order(hero: Dictionary, delta: float) -> void:
	var area: Dictionary = _area_by_id(String(hero["target_area_id"]))
	if area.is_empty() or _alive_monster_count(area) == 0:
		hero["state"] = "returning"
		hero["target_monster"] = null
		return

	var nearest = _nearest_alive_monster_in_area(area, Vector2(hero["position"]))
	if nearest != null:
		_move_toward(hero, Vector2(nearest["position"]), hero_speed * delta)
	else:
		_move_toward(hero, Rect2(area["rect"]).get_center(), hero_speed * delta)


func _update_destroy_nest_order(hero: Dictionary, delta: float) -> void:
	var nest: Dictionary = _nest_by_id(String(hero["target_nest_id"]))
	if nest.is_empty() or bool(nest["destroyed"]):
		hero["state"] = "returning"
		hero["target_nest_id"] = ""
		return

	var distance: float = Vector2(hero["position"]).distance_to(Vector2(nest["position"]))
	if distance > engage_distance:
		hero["state"] = "moving"
		_move_toward(hero, Vector2(nest["position"]), hero_speed * delta)
	else:
		hero["state"] = "attacking_nest"
		if float(hero["attack_cooldown"]) <= 0.0:
			_damage_nest(nest, hero)
			hero["attack_cooldown"] = 0.85


func _approach_or_fight_monster(hero: Dictionary, monster: Dictionary, delta: float) -> void:
	hero["target_monster"] = monster
	var distance: float = Vector2(hero["position"]).distance_to(Vector2(monster["position"]))
	if distance > engage_distance:
		hero["state"] = "moving"
		_move_toward(hero, Vector2(monster["position"]), hero_speed * delta)
	else:
		hero["state"] = "fighting"


func _finish_hero_order(hero: Dictionary) -> void:
	hero["state"] = "idle"
	hero["order"] = ""
	hero["target_area_id"] = ""
	hero["target_nest_id"] = ""
	hero["target_monster"] = null
	hero["guard_position"] = base_pos
	_add_log("%s 返回营地，等待下一条指令。" % hero["name"])


func _update_monsters(delta: float) -> void:
	for area in areas:
		for monster in area["monsters"]:
			_update_single_monster(area, monster, delta)
	for monster in wild_monsters:
		_update_single_monster({}, monster, delta)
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
	if Vector2(monster["position"]).distance_to(Vector2(target_hero["position"])) > engage_distance:
		monster["position"] = Vector2(monster["position"]).move_toward(Vector2(target_hero["position"]), float(monster.get("move_speed", monster_speed)) * delta)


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
		if Vector2(hero["position"]).distance_to(Vector2(monster["position"])) > engage_distance + 8.0:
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
			var damage := _effective_monster_damage(hero, monster)
			hero["hp"] = maxf(0.0, float(hero["hp"]) - damage)
			hero["hurt_cooldown"] = 1.05
			_add_log("怪物反击 %s，造成 %.0f 伤害。" % [hero["name"], damage])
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
	hero["guard_position"] = base_pos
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
		rescue_team["position"] = base_pos
		return

	var hero_id: String = rescue_queue.pop_front()
	var hero = _hero_by_id(hero_id)
	if hero == null or hero["state"] != "awaiting_rescue":
		_dispatch_next_rescue()
		return

	rescue_team["active"] = true
	rescue_team["state"] = "going_to_hero"
	rescue_team["target_hero_id"] = hero_id
	rescue_team["position"] = base_pos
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
		rescue_team["position"] = Vector2(rescue_team["position"]).move_toward(Vector2(hero["position"]), rescue_speed * delta)
		if Vector2(rescue_team["position"]).distance_to(Vector2(hero["position"])) < 12.0:
			rescue_team["state"] = "carrying"
			hero["state"] = "being_rescued"
			_add_log("救援小队抵达，把 %s 担回营地。" % hero["name"])
	elif rescue_team["state"] == "carrying":
		rescue_team["position"] = Vector2(rescue_team["position"]).move_toward(base_pos, rescue_speed * delta)
		hero["position"] = Vector2(rescue_team["position"]) + Vector2(0, 22)
		if Vector2(rescue_team["position"]).distance_to(base_pos) < 14.0:
			hero["position"] = _camp_slot_for_hero(hero)
			hero["state"] = "preparing_canteen"
			hero["recovery_timer"] = 0.0
			hero["target_monster"] = null
			_add_log("%s 被担回营地，送去食堂恢复。" % hero["name"])
			_dispatch_next_rescue()


func _update_recovering_heroes(delta: float) -> void:
	for hero in heroes:
		if hero["state"] != "recovering":
			continue
		hero["recovery_timer"] = maxf(0.0, float(hero["recovery_timer"]) - delta)
		hero["hp"] = minf(float(hero["max_hp"]), float(hero["hp"]) + float(hero["max_hp"]) * recovery_hp_per_second * delta)
		if hero["recovery_timer"] <= 0.0:
			hero["hp"] = float(hero["max_hp"])
			hero["state"] = "idle"
			hero["recovery_timer"] = 0.0
			_add_log("%s 恢复完成，重新可出战。" % hero["name"])


func _kill_monster(monster: Dictionary, hero: Dictionary) -> void:
	monster["alive"] = false
	monster["respawn_timer"] = float(monster.get("respawn_seconds", wild_monster_respawn_seconds)) if String(monster["owner_type"]) == "wild" else 0.0
	hero["target_monster"] = null
	hero["state"] = "moving"
	_grant_kill_rewards(monster, hero)
	var owner := _monster_owner(monster)
	if not owner.is_empty() and String(monster["owner_type"]) == "area" and _alive_monster_count(owner) == 0:
		_grant_area_rewards(owner)
	_add_log("%s 击杀了一个怪物。" % hero["name"])


func _grant_area_rewards(area: Dictionary) -> void:
	if area["reward_claimed"]:
		return
	area["reward_claimed"] = true
	var reward: Dictionary = area["reward"]
	var receivers := _nearby_reward_heroes(Rect2(area["rect"]).get_center(), {})
	for reward_hero in receivers:
		_add_hero_rewards(reward_hero, int(reward["gold"]), int(reward["xp"]))
	_add_log("%s 清理完成：附近英雄获得金币 +%d，经验 +%d。" % [area["name"], reward["gold"], reward["xp"]])


func _grant_kill_rewards(monster: Dictionary, killer: Dictionary) -> void:
	var reward_gold := int(monster["reward_gold"])
	var reward_xp := int(monster["reward_xp"])
	var receivers := _nearby_reward_heroes(Vector2(monster["position"]), killer)
	for hero in receivers:
		_add_hero_rewards(hero, reward_gold, reward_xp)
	var names := []
	for hero in receivers:
		names.append(hero["name"])
	_add_log("击杀奖励共享：%s 获得金币 +%d，经验 +%d。" % [", ".join(names), reward_gold, reward_xp])


func _add_hero_rewards(hero: Dictionary, reward_gold: int, reward_xp: int) -> void:
	hero["pocket_gold"] = int(hero["pocket_gold"]) + reward_gold
	hero["xp"] = int(hero["xp"]) + reward_xp
	resources["gold"] += reward_gold
	resources["xp"] += reward_xp
	_try_level_up(hero)


func _try_level_up(hero: Dictionary) -> void:
	while int(hero["xp"]) >= int(hero["xp_to_next"]):
		hero["xp"] = int(hero["xp"]) - int(hero["xp_to_next"])
		hero["level"] = int(hero["level"]) + 1
		hero["xp_to_next"] = int(round(float(hero["xp_to_next"]) * 1.35 + 8.0))
		var hp_gain := float(hero.get("level_up_hp", 8.0))
		hero["max_hp"] = float(hero["max_hp"]) + hp_gain
		hero["hp"] = minf(float(hero["max_hp"]), float(hero["hp"]) + hp_gain)
		hero["attack"] = float(hero["attack"]) + float(hero.get("level_up_attack", 1.0))
		_add_log("%s 升到 Lv%d。" % [hero["name"], hero["level"]])


func _nearby_reward_heroes(position: Vector2, killer: Dictionary) -> Array[Dictionary]:
	var receivers: Array[Dictionary] = []
	for hero in heroes:
		if float(hero["hp"]) <= 0.0:
			continue
		if hero["state"] == "recovering" or hero["state"] == "awaiting_rescue" or hero["state"] == "being_rescued":
			continue
		if Vector2(hero["position"]).distance_to(position) <= kill_reward_share_radius:
			receivers.append(hero)
	if receivers.is_empty() and not killer.is_empty():
		receivers.append(killer)
	return receivers


func _update_respawns(delta: float) -> void:
	for area in areas:
		_update_area_group_respawn(area, delta)
	_update_wild_monster_respawns(delta)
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
	area["disengage_timer"] = minf(disengage_to_respawn_seconds, float(area["disengage_timer"]) + delta)
	if area["disengage_timer"] >= disengage_to_respawn_seconds:
		area["respawn_timer"] = float(area["respawn_timer"]) + delta
		if area["respawn_timer"] >= group_respawn_seconds:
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
	nest["disengage_timer"] = minf(disengage_to_respawn_seconds, float(nest["disengage_timer"]) + delta)
	if nest["disengage_timer"] >= disengage_to_respawn_seconds:
		nest["respawn_timer"] = float(nest["respawn_timer"]) + delta
		if nest["respawn_timer"] >= group_respawn_seconds:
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


func _setup_wild_monsters() -> void:
	wild_monsters.clear()
	var template_ids: Array = wild_spawn_data.get("monster_template_ids", ["wild_t1", "wild_t2", "wild_t3", "wild_t4"])
	if template_ids.is_empty():
		template_ids = ["wild_t1", "wild_t2", "wild_t3", "wild_t4"]
	for i in range(int(wild_spawn_data.get("count", wild_monster_count))):
		var template_id := String(template_ids[i % template_ids.size()])
		var template := _monster_template(template_id)
		var threat := int(template.get("threat", 1 + i % 4))
		var pos := _random_wild_monster_position()
		var monster := _make_monster("wild", "wild_%d" % i, pos, float(template.get("attack", 3.0 + float(threat) * 1.5)), threat, bool(template.get("active", true)), template_id)
		monster["respawn_seconds"] = float(template.get("respawn_seconds", wild_spawn_data.get("respawn_seconds", wild_monster_respawn_seconds)))
		wild_monsters.append(monster)


func _update_wild_monster_respawns(delta: float) -> void:
	for monster in wild_monsters:
		if bool(monster["alive"]):
			continue
		monster["respawn_timer"] = maxf(0.0, float(monster["respawn_timer"]) - delta)
		if float(monster["respawn_timer"]) <= 0.0:
			_respawn_wild_monster(monster)


func _respawn_wild_monster(monster: Dictionary) -> void:
	var pos := _random_wild_monster_position()
	monster["alive"] = true
	monster["hp"] = float(monster["max_hp"])
	monster["position"] = pos
	monster["spawn_position"] = pos
	monster["respawn_timer"] = 0.0
	_add_log("一只野怪在地图上重新出现。")


func _spawn_area_monsters(area: Dictionary) -> void:
	area["monsters"].clear()
	var rect: Rect2 = area["rect"]
	for i in range(int(area["monster_count"])):
		var col := i % 3
		var row := i / 3
		var offset := Vector2(86 + col * 98, 76 + row * 76)
		var pos := rect.position + Vector2(fmod(offset.x, rect.size.x - 52.0), fmod(offset.y, rect.size.y - 44.0))
		area["monsters"].append(_make_monster("area", String(area["id"]), pos, float(area["attack"]), int(area["threat"]), bool(area["active"]), String(area.get("monster_template_id", ""))))


func _make_monster(owner_type: String, owner_id: String, pos: Vector2, attack: float, threat: int, active: bool, template_id: String = "") -> Dictionary:
	var template := _monster_template(template_id)
	var max_hp := float(template.get("max_hp", 18.0 + float(threat) * 5.0))
	return {
		"owner_type": owner_type,
		"owner_id": owner_id,
		"template_id": template_id,
		"name": String(template.get("name", "怪物")),
		"hp": max_hp,
		"max_hp": max_hp,
		"attack": attack,
		"threat": threat,
		"active": active,
		"move_speed": float(template.get("move_speed", monster_speed)),
		"return_speed": float(template.get("return_speed", monster_return_speed)),
		"alert_base": float(template.get("alert_base", monster_alert_base)),
		"alert_per_threat": float(template.get("alert_per_threat", monster_alert_per_threat)),
		"hp_recovery_per_second": float(template.get("hp_recovery_per_second", monster_hp_recovery_per_second)),
		"color": template.get("color", Color(0.82, 0.14, 0.12, 1.0)),
		"alive": true,
		"position": pos,
		"spawn_position": pos,
		"respawn_timer": 0.0,
		"respawn_seconds": float(template.get("respawn_seconds", wild_monster_respawn_seconds)),
		"reward_gold": int(template.get("reward_gold", 2 + threat * 2)),
		"reward_xp": int(template.get("reward_xp", 3 + threat * 2)),
		"collision_radius": MONSTER_COLLISION_RADIUS,
	}


func _update_nest_spawning(delta: float) -> void:
	nest_spawn_timer -= delta
	if nest_spawn_timer > 0.0:
		return
	nest_spawn_timer += nest_spawn_interval
	if _active_nest_count() >= max_nests:
		return
	_spawn_random_nest()


func _spawn_random_nest() -> void:
	var pos := _random_nest_position()
	var strength := rng.randi_range(int(nest_spawn_data.get("strength_min", 1)), int(nest_spawn_data.get("strength_max", 3)))
	var hp := float(nest_spawn_data.get("hp_base", 42.0)) + float(strength) * float(nest_spawn_data.get("hp_per_strength", 34.0))
	var nest := {
		"id": "nest_%d" % next_nest_id,
		"name": "怪物巢穴%d" % next_nest_id,
		"position": pos,
		"strength": strength,
		"hp": hp,
		"max_hp": hp,
		"attack": float(nest_spawn_data.get("attack_base", 4.0)) + float(strength) * float(nest_spawn_data.get("attack_per_strength", 2.0)),
		"threat": int(nest_spawn_data.get("threat_base", 2)) + strength * int(nest_spawn_data.get("threat_per_strength", 2)),
		"max_monsters": strength + int(nest_spawn_data.get("max_monsters_bonus", 2)),
		"monster_template_id": String(nest_spawn_data.get("monster_template_id", "nest_spawn")),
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
		nest["monsters"].append(_make_monster("nest", String(nest["id"]), pos, float(nest["attack"]), int(nest["threat"]), true, String(nest.get("monster_template_id", "nest_spawn"))))


func _random_nest_position() -> Vector2:
	for attempt in range(40):
		var pos := Vector2(
			rng.randf_range(map_rect.position.x + 80.0, map_rect.end.x - 80.0),
			rng.randf_range(map_rect.position.y + 80.0, map_rect.end.y - 80.0)
		)
		if pos.distance_to(base_pos) > float(nest_spawn_data.get("camp_exclusion_radius", camp_safe_radius + 90.0)):
			return pos
	return map_rect.position + map_rect.size * 0.72


func _random_wild_monster_position() -> Vector2:
	for attempt in range(80):
		var pos := Vector2(
			rng.randf_range(map_rect.position.x + 70.0, map_rect.end.x - 70.0),
			rng.randf_range(map_rect.position.y + 70.0, map_rect.end.y - 70.0)
		)
		if _is_valid_wild_monster_position(pos):
			return pos
	return map_rect.position + map_rect.size * 0.35


func _is_valid_wild_monster_position(pos: Vector2) -> bool:
	if pos.distance_to(base_pos) <= float(wild_spawn_data.get("camp_exclusion_radius", camp_safe_radius + 75.0)):
		return false
	for area in areas:
		if Rect2(area["rect"]).grow(45.0).has_point(pos):
			return false
	for nest in nests:
		if bool(nest["destroyed"]):
			continue
		if Vector2(nest["position"]).distance_to(pos) < 85.0:
			return false
	return true


func _active_nest_count() -> int:
	var count := 0
	for nest in nests:
		if not bool(nest["destroyed"]):
			count += 1
	return count


func _move_toward(actor: Dictionary, target: Vector2, distance: float) -> void:
	actor["position"] = Vector2(actor["position"]).move_toward(target, distance)


func _apply_unit_separation() -> void:
	var actors: Array[Dictionary] = []
	for hero in heroes:
		if float(hero["hp"]) <= 0.0:
			continue
		if hero["state"] == "awaiting_rescue" or hero["state"] == "being_rescued":
			continue
		actors.append(hero)
	for monster in _all_alive_monsters():
		actors.append(monster)
	for pass_index in range(2):
		for i in range(actors.size()):
			for j in range(i + 1, actors.size()):
				_separate_actor_pair(actors[i], actors[j])


func _separate_actor_pair(actor_a: Dictionary, actor_b: Dictionary) -> void:
	var pos_a := Vector2(actor_a["position"])
	var pos_b := Vector2(actor_b["position"])
	var offset := pos_a - pos_b
	var distance := offset.length()
	var min_distance := _actor_collision_radius(actor_a) + _actor_collision_radius(actor_b)
	if distance >= min_distance:
		return
	var direction := Vector2.RIGHT
	if distance > 0.001:
		direction = offset / distance
	var push := (min_distance - distance) * 0.5
	actor_a["position"] = _clamp_unit_position(pos_a + direction * push)
	actor_b["position"] = _clamp_unit_position(pos_b - direction * push)


func _actor_collision_radius(actor: Dictionary) -> float:
	return float(actor.get("collision_radius", HERO_COLLISION_RADIUS))


func _clamp_unit_position(position: Vector2) -> Vector2:
	return Vector2(
		clampf(position.x, map_rect.position.x, map_rect.end.x),
		clampf(position.y, map_rect.position.y, map_rect.end.y)
	)


func _nearest_visible_monster(hero: Dictionary) -> Variant:
	var best = null
	var best_distance := INF
	for monster in _all_alive_monsters():
		var distance: float = Vector2(hero["position"]).distance_to(Vector2(monster["position"]))
		if distance > vision_radius:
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
	for monster in wild_monsters:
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
	if _is_hero_inside_camp(nearby_hero):
		return null

	var distance: float = Vector2(monster["position"]).distance_to(Vector2(nearby_hero["position"]))
	if distance <= engage_distance:
		return nearby_hero

	var hero_in_owner := false
	if String(monster["owner_type"]) == "area":
		hero_in_owner = Rect2(owner["rect"]).has_point(Vector2(nearby_hero["position"]))
	elif String(monster["owner_type"]) == "nest":
		hero_in_owner = Vector2(owner["position"]).distance_to(Vector2(nearby_hero["position"])) < vision_radius + 55.0
	else:
		hero_in_owner = distance < vision_radius + 35.0

	var alert_distance := float(monster.get("alert_base", monster_alert_base)) + float(monster["threat"]) * float(monster.get("alert_per_threat", monster_alert_per_threat))
	if bool(monster["active"]) and (hero_in_owner or distance < alert_distance):
		return nearby_hero

	return null


func _is_hero_inside_camp(hero: Dictionary) -> bool:
	return Vector2(hero["position"]).distance_to(base_pos) <= camp_safe_radius


func _return_monster_to_spawn(monster: Dictionary, delta: float) -> void:
	monster["position"] = Vector2(monster["position"]).move_toward(Vector2(monster["spawn_position"]), float(monster.get("return_speed", monster_return_speed)) * delta)


func _recover_disengaged_monster(monster: Dictionary, delta: float) -> void:
	if float(monster["hp"]) >= float(monster["max_hp"]):
		return
	monster["hp"] = minf(float(monster["max_hp"]), float(monster["hp"]) + float(monster["max_hp"]) * float(monster.get("hp_recovery_per_second", monster_hp_recovery_per_second)) * delta)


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
	if String(monster["owner_type"]) == "wild":
		return false
	return owner.has("max_monsters") and String(owner["id"]) == String(monster["owner_id"])


func _monster_owner(monster: Dictionary) -> Dictionary:
	if String(monster["owner_type"]) == "area":
		return _area_by_id(String(monster["owner_id"]))
	if String(monster["owner_type"]) == "wild":
		return {}
	return _nest_by_id(String(monster["owner_id"]))


func _hero_by_id(hero_id: String) -> Variant:
	for hero in heroes:
		if hero["id"] == hero_id:
			return hero
	return null


func _camp_slot_for_hero(hero: Dictionary) -> Vector2:
	for i in range(heroes.size()):
		if heroes[i]["id"] == hero["id"]:
			return base_pos + Vector2(i * 46, -i * 26)
	return base_pos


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


func _alive_wild_monster_count() -> int:
	var count := 0
	for monster in wild_monsters:
		if bool(monster["alive"]):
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
	var area: Dictionary = _area_at_position(_screen_to_world(get_local_mouse_position()))
	hover_area_id = ""
	if not area.is_empty():
		hover_area_id = area["id"]


func _reveal_for_hero(hero: Dictionary) -> void:
	var pos := Vector2(hero["position"])
	if pos.distance_to(Vector2(hero["last_reveal_position"])) > discovery_circle_min_distance:
		_reveal_at(pos, vision_radius)
		hero["last_reveal_position"] = pos
	else:
		_discover_targets_at(pos, vision_radius)


func _reveal_at(position: Vector2, radius: float = -1.0) -> void:
	if radius < 0.0:
		radius = vision_radius
	_remember_discovered_circle(position, radius)
	_discover_targets_at(position, radius)


func _remember_discovered_circle(position: Vector2, radius: float) -> void:
	for circle in discovered_circles:
		if Vector2(circle["position"]).distance_to(position) < discovery_circle_min_distance:
			return
	discovered_circles.append({"position": position, "radius": radius})


func _discover_targets_at(position: Vector2, radius: float) -> void:
	for area in areas:
		if _circle_intersects_rect(position, radius, Rect2(area["rect"])):
			if not bool(area["discovered"]):
				_add_log("发现怪物营地：%s。" % area["name"])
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
	return base_pos.distance_to(position) <= camp_safe_radius


func _is_hero_vision_position(position: Vector2) -> bool:
	for hero in heroes:
		if float(hero["hp"]) <= 0.0:
			continue
		if hero["state"] == "awaiting_rescue" or hero["state"] == "being_rescued":
			continue
		if Vector2(hero["position"]).distance_to(position) <= vision_radius:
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
	_refresh_camp_status()
	_refresh_hero_detail_panel()
	var mode_text := "无"
	if command_mode == "explore":
		mode_text = "探索"
	elif command_mode == "guard":
		mode_text = "驻守"
	elif command_mode == "clear_area":
		mode_text = "肃清营地"
	elif command_mode == "destroy_nest":
		mode_text = "剿灭巢穴"

	var hero_lines := ["英雄状态 | 当前指令选择：%s | 目标：%s" % [mode_text, selected_target_name]]
	for hero in heroes:
		var recovery_text := ""
		if hero["state"] == "recovering":
			recovery_text = " | 复活 %.1fs" % hero["recovery_timer"]
		hero_lines.append("%s Lv%d | HP %.0f/%.0f | MP %.0f/%.0f | ATK %.0f | 胆量 %d | XP %d/%d | 钱 %d | %s/%s%s" % [
			hero["name"], hero["level"], hero["hp"], hero["max_hp"], hero["mp"], hero["max_mp"], hero["attack"], hero["risk_preference"], hero["xp"], hero["xp_to_next"], hero["pocket_gold"], hero["state"], hero["order"], recovery_text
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
		"资源汇总：金币 %d / 经验 %d" % [resources["gold"], resources["xp"]],
		rescue_text,
		"野怪：%d/%d | 单独刷新 %.0fs" % [_alive_wild_monster_count(), wild_monster_count, wild_monster_respawn_seconds],
		"巢穴：%d/%d | 下次 %.1fs" % [_active_nest_count(), max_nests, nest_spawn_timer],
		"",
		"怪物营地与巢穴",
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
	if float(owner["disengage_timer"]) < disengage_to_respawn_seconds:
		return " | 脱战 %.1fs" % (disengage_to_respawn_seconds - float(owner["disengage_timer"]))
	return " | 复活 %.1fs" % (group_respawn_seconds - float(owner["respawn_timer"]))


func _add_log(message: String) -> void:
	logs.push_front(message)
	if logs.size() > max_log_lines:
		logs.pop_back()


func _draw() -> void:
	draw_set_transform(map_view_offset, 0.0, Vector2.ONE)
	draw_rect(map_rect, Color(0.10, 0.13, 0.11), true)
	draw_rect(map_rect, Color(0.36, 0.42, 0.35), false, 2.0)

	for circle in discovered_circles:
		draw_circle(circle["position"], circle["radius"], Color(0.18, 0.24, 0.18, 0.10))

	_draw_areas()
	_draw_nests()
	_draw_monsters()
	_draw_camp()
	_draw_heroes()
	if rescue_team["active"]:
		_draw_rescue_team()
	_draw_fog()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_command_cursor()


func _draw_camp() -> void:
	draw_circle(base_pos, camp_safe_radius, Color(0.12, 0.24, 0.34, 0.10))
	draw_circle(base_pos, 66.0, Color(0.14, 0.29, 0.47, 0.90))
	_draw_camp_buildings()
	draw_string(ThemeDB.fallback_font, base_pos + Vector2(-42, 96), "营地", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)


func _draw_camp_buildings() -> void:
	for building in camp_buildings:
		var rect := Rect2(base_pos + Vector2(building["offset"]), Vector2(building["size"]))
		draw_rect(rect, Color(building["color"]), true)
		draw_rect(rect, Color(0.82, 0.9, 0.86, 0.85), false, 2.0)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 31), building["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)


func _draw_areas() -> void:
	for area in areas:
		if not bool(area["discovered"]):
			continue
		var rect: Rect2 = area["rect"]
		var style: Dictionary = area.get("style", {})
		var fill := _data_color(style.get("fill", []), Color(0.35, 0.62, 0.32, 0.30))
		if area["active"]:
			fill = _data_color(style.get("fill", []), Color(0.58, 0.34, 0.22, 0.32))
		if selected_target_name == area["name"]:
			fill = Color(0.92, 0.72, 0.2, 0.38)
		draw_rect(rect, fill, true)
		var border := _data_color(style.get("border", []), Color(0.65, 0.82, 0.58))
		if command_mode == "clear_area" and hover_area_id == area["id"]:
			border = Color(1.0, 0.88, 0.32)
		draw_rect(rect, border, false, 3.0)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(18, 36), "%s  威胁%d" % [area["name"], area["threat"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(18, 68), "营地怪物 %d/%d" % [_alive_monster_count(area), area["monster_count"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.9, 0.95, 0.88))


func _draw_nests() -> void:
	for nest in nests:
		if bool(nest["destroyed"]) or not bool(nest["discovered"]):
			continue
		var pos := Vector2(nest["position"])
		var points := PackedVector2Array([pos + Vector2(0, -26), pos + Vector2(28, 0), pos + Vector2(0, 26), pos + Vector2(-28, 0)])
		draw_colored_polygon(points, Color(0.62, 0.1, 0.48, 0.72))
		draw_polyline(points + PackedVector2Array([points[0]]), Color(1.0, 0.6, 0.95), 3.0)
		draw_arc(pos, 34.0, 0.0, TAU * (float(nest["hp"]) / float(nest["max_hp"])), 28, Color(1.0, 0.78, 0.2), 4.0)
		_draw_unit_health_bar(pos + Vector2(0, -58), 70.0, float(nest["hp"]), float(nest["max_hp"]), Color(0.95, 0.22, 0.62))
		draw_string(ThemeDB.fallback_font, pos + Vector2(-42, -40), "巢穴%d" % nest["strength"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


func _draw_monsters() -> void:
	for monster in _all_alive_monsters():
		var pos := Vector2(monster["position"])
		if not _is_position_discovered(pos):
			continue
		var color := Color(monster.get("color", Color(0.82, 0.14, 0.12)))
		if not bool(monster["active"]):
			color = Color(monster.get("color", Color(0.55, 0.31, 0.16)))
		if String(monster["owner_type"]) == "wild":
			color = Color(monster.get("color", Color(0.78, 0.48, 0.16)))
		draw_circle(pos, 13.0, color)
		_draw_unit_health_bar(pos + Vector2(0, -27), 34.0, float(monster["hp"]), float(monster["max_hp"]), Color(0.92, 0.25, 0.18))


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
		_draw_hero_service_progress(hero, pos)
		if hero["state"] == "recovering":
			draw_arc(pos, 24.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - float(hero["recovery_timer"]) / recovery_duration), 24, Color(0.45, 1.0, 0.72), 4.0)
		_draw_unit_health_bar(pos + Vector2(0, -42), 46.0, float(hero["hp"]), float(hero["max_hp"]), Color(0.36, 0.95, 0.48))
		draw_string(ThemeDB.fallback_font, pos + Vector2(-26, -27), hero["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


func _draw_unit_health_bar(center: Vector2, width: float, hp: float, max_hp: float, fill_color: Color) -> void:
	if max_hp <= 0.0:
		return
	var height := 6.0
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	var outer := Rect2(center - Vector2(width * 0.5, height * 0.5), Vector2(width, height))
	var inner := Rect2(outer.position + Vector2(1, 1), Vector2(maxf(0.0, (width - 2.0) * ratio), height - 2.0))
	draw_rect(outer, Color(0.02, 0.025, 0.025, 0.86), true)
	draw_rect(inner, fill_color, true)
	draw_rect(outer, Color(0.92, 0.96, 0.9, 0.72), false, 1.0)


func _draw_hero_service_progress(hero: Dictionary, pos: Vector2) -> void:
	var progress := _hero_service_progress(hero)
	if progress <= 0.0:
		return
	var points := PackedVector2Array()
	points.append(pos)
	var steps := 28
	var end_angle := -PI * 0.5 + TAU * progress
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var angle := lerpf(-PI * 0.5, end_angle, t)
		points.append(pos + Vector2(cos(angle), sin(angle)) * 19.0)
	draw_colored_polygon(points, Color(0.0, 0.0, 0.0, 0.62))


func _hero_service_progress(hero: Dictionary) -> float:
	var state := String(hero["state"])
	if state != "buying_supply" and state != "buying_equipment" and state != "eating_paid" and state != "eating_free":
		return 0.0
	var total := float(hero.get("service_total_time", 0.0))
	if total <= 0.0:
		return 0.0
	return clampf(1.0 - float(hero.get("service_timer", 0.0)) / total, 0.0, 1.0)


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


func _draw_command_cursor() -> void:
	if command_mode == "" or assignment_panel.visible:
		return
	var pos := get_local_mouse_position() + Vector2(22, 22)
	if command_mode == "explore":
		_draw_explore_cursor_icon(pos)
	elif command_mode == "guard":
		_draw_guard_cursor_icon(pos)
	elif command_mode == "clear_area":
		_draw_clear_cursor_icon(pos)
	elif command_mode == "destroy_nest":
		_draw_destroy_cursor_icon(pos)


func _draw_explore_cursor_icon(pos: Vector2) -> void:
	draw_circle(pos, 16.0, Color(0.18, 0.46, 0.95, 0.72))
	draw_arc(pos, 19.0, 0.0, TAU, 28, Color(0.74, 0.9, 1.0), 2.0)
	draw_line(pos + Vector2(-22, 0), pos + Vector2(22, 0), Color.WHITE, 2.0)
	draw_line(pos + Vector2(0, -22), pos + Vector2(0, 22), Color.WHITE, 2.0)
	draw_string(ThemeDB.fallback_font, pos + Vector2(28, 6), "探索", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _draw_guard_cursor_icon(pos: Vector2) -> void:
	var points := PackedVector2Array([pos + Vector2(0, -23), pos + Vector2(22, -10), pos + Vector2(16, 22), pos + Vector2(0, 30), pos + Vector2(-16, 22), pos + Vector2(-22, -10)])
	draw_colored_polygon(points, Color(0.18, 0.38, 0.78, 0.78))
	draw_polyline(points + PackedVector2Array([points[0]]), Color(0.74, 0.9, 1.0), 2.0)
	draw_circle(pos, 7.0, Color(1.0, 1.0, 1.0, 0.92))
	draw_string(ThemeDB.fallback_font, pos + Vector2(28, 6), "驻守", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _draw_clear_cursor_icon(pos: Vector2) -> void:
	var points := PackedVector2Array([pos + Vector2(0, -22), pos + Vector2(19, -10), pos + Vector2(13, 18), pos + Vector2(0, 27), pos + Vector2(-13, 18), pos + Vector2(-19, -10)])
	draw_colored_polygon(points, Color(0.25, 0.62, 0.38, 0.78))
	draw_polyline(points + PackedVector2Array([points[0]]), Color(0.82, 1.0, 0.84), 2.0)
	draw_string(ThemeDB.fallback_font, pos + Vector2(28, 6), "肃清", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _draw_destroy_cursor_icon(pos: Vector2) -> void:
	var points := PackedVector2Array([pos + Vector2(0, -24), pos + Vector2(22, 18), pos + Vector2(-22, 18)])
	draw_colored_polygon(points, Color(0.9, 0.24, 0.18, 0.78))
	draw_polyline(points + PackedVector2Array([points[0]]), Color(1.0, 0.82, 0.72), 2.0)
	draw_line(pos + Vector2(0, -24), pos + Vector2(0, 25), Color.WHITE, 2.0)
	draw_string(ThemeDB.fallback_font, pos + Vector2(28, 6), "剿灭", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _draw_fog() -> void:
	var x := map_rect.position.x
	while x < map_rect.end.x:
		var y := map_rect.position.y
		while y < map_rect.end.y:
			var cell := Rect2(Vector2(x, y), Vector2(fog_cell_size, fog_cell_size))
			if not _is_position_discovered(cell.get_center()):
				draw_rect(cell, Color(0.02, 0.025, 0.025, 0.86), true)
			else:
				draw_rect(cell, Color(0.0, 0.0, 0.0, 0.10), false, 1.0)
			y += fog_cell_size
		x += fog_cell_size
