extends Node

## DataManager.gd
## Central persistence, Save/Load, Web Base64 backup, settings storage,
## and cross-scene runtime session manager for Petualang Untidar.
## Runs in PROCESS_MODE_ALWAYS so saves/loads work cleanly from Pause/GameOver menus.

signal save_completed(save_path: String)
signal save_failed(reason: String)
signal load_completed(save_path: String)
signal load_failed(reason: String)
signal settings_changed(settings: Dictionary)
signal appearance_changed(profile: Dictionary)
signal waypoint_discovered(waypoint_id: StringName, title: String)

const SAVE_VERSION: int = 1
const DEFAULT_SAVE_PATH: String = "user://savegame.json"
const SETTINGS_SAVE_PATH: String = "user://settings.json"
const DEFAULT_START_SCENE: String = "res://scenes/world/campus_tuguran.tscn"
const DEFAULT_APPEARANCE: Dictionary = {
	"player_name": "Petualang",
	"skin_preset": 0,
	"hair_color_preset": 0,
	"outfit_color_preset": 0,
}

const WAYPOINT_REGISTRY: Array[Dictionary] = [
	{
		"id": &"campus_gate",
		"title": "Gerbang Utama & Dojo Training",
		"subtitle": "Pintu Masuk Kampus Tuguran UNTIDAR & Arena Latihan",
		"scene_path": "res://scenes/world/campus_tuguran.tscn",
		"spawn_id": &"default",
		"default_unlocked": true,
	},
	{
		"id": &"campus_rektorat",
		"title": "Rektorat — Ruang Guild & Kantin",
		"subtitle": "Prof. Untidar, Aula Guild, Cermin Gaya, Kantin & Bengkel FT",
		"scene_path": "res://scenes/world/campus_tuguran.tscn",
		"spawn_id": &"from_rektorat",
		"default_unlocked": true,
	},
	{
		"id": &"dungeon_frontier",
		"title": "Zona Gerbang Dungeon",
		"subtitle": "Pos Ekspedisi Guild, Api Unggun & Gerbang Rift Labirin",
		"scene_path": "res://scenes/world/dungeon_frontier.tscn",
		"spawn_id": &"from_campus",
		"default_unlocked": false,
	},
	{
		"id": &"untidar_wilds",
		"title": "Lembah & Hutan Tidar (Open World)",
		"subtitle": "Padang Perburuan Liar, Sungai Berjembatan & Kemah Pengembara",
		"scene_path": "res://scenes/world/untidar_wilds.tscn",
		"spawn_id": &"from_campus",
		"default_unlocked": false,
	},
]

# Registry mapping stable StringName item_id -> Resource path (.tres)
var _item_registry: Dictionary = {
	&"health_potion": "res://resources/items/health_potion.tres",
	&"stamina_tonic": "res://resources/items/stamina_tonic.tres",
	&"slime_jelly": "res://resources/items/slime_jelly.tres",
	&"wild_fang": "res://resources/items/wild_fang.tres",
	&"crystal_core": "res://resources/items/crystal_core.tres",
	&"dungeon_key": "res://resources/items/dungeon_key.tres",
	&"wooden_sword": "res://resources/equipment/wooden_sword.tres",
	&"iron_sword": "res://resources/equipment/iron_sword.tres",
	&"steel_blade": "res://resources/equipment/steel_blade.tres",
	&"crystal_tidar_blade": "res://resources/equipment/crystal_tidar_blade.tres",
	&"cloth_armor": "res://resources/equipment/cloth_armor.tres",
	&"leather_armor": "res://resources/equipment/leather_armor.tres",
	&"knight_vest": "res://resources/equipment/knight_vest.tres",
	&"bandana_petualang": "res://resources/equipment/bandana_petualang.tres",
	&"jimat_untidar": "res://resources/equipment/jimat_untidar.tres",
	&"hunter_ring": "res://resources/equipment/hunter_ring.tres",
}

# Persistent world state across scenes and saves
var _opened_chests: Dictionary = {}   # StringName -> bool
var _unlocked_doors: Dictionary = {}  # StringName -> bool
var _defeated_bosses: Dictionary = {} # StringName -> bool
var _intro_seen: bool = false
var _bestiary_kills: Dictionary = {}  # String -> int (enemy_type_id -> count)
var _character_appearance: Dictionary = DEFAULT_APPEARANCE.duplicate()
var _discovered_waypoints: Dictionary = {&"campus_gate": true, &"campus_rektorat": true}

# Pending state payloads applied when the next WorldBase enters the tree
var _pending_load_data: Dictionary = {}
var _pending_session_data: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	var eb := get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("enemy_defeated_at") and not eb.enemy_defeated_at.is_connected(_on_enemy_defeated_for_bestiary):
		eb.enemy_defeated_at.connect(_on_enemy_defeated_for_bestiary)
	print("[DataManager] Initialized (Save Schema v%d)." % SAVE_VERSION)


func _on_enemy_defeated_for_bestiary(
	enemy_id: StringName,
	_pos: Vector2,
	_exp_reward: int,
	_loot_table: LootTable,
	enemy_instance_id: int
) -> void:
	var key_id: StringName = enemy_id
	if enemy_instance_id != 0 and is_instance_id_valid(enemy_instance_id):
		var obj: Object = instance_from_id(enemy_instance_id)
		if obj is BaseEnemy:
			key_id = (obj as BaseEnemy).get_quest_target_id()
	record_enemy_kill(key_id)


# --- Item Resource Registry ---

func register_item_resource(item_id: StringName, resource_path: String) -> void:
	if item_id == &"" or resource_path.is_empty():
		return
	_item_registry[item_id] = resource_path


func resolve_item_resource(item_id: StringName) -> ItemData:
	if item_id == &"":
		return null
	var path: String = str(_item_registry.get(item_id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	return res as ItemData


# --- Persistent World Flags ---

func mark_chest_opened(chest_id: StringName) -> void:
	if chest_id != &"":
		_opened_chests[chest_id] = true


func is_chest_opened(chest_id: StringName) -> bool:
	return _opened_chests.has(chest_id) and bool(_opened_chests[chest_id])


func mark_door_unlocked(door_id: StringName) -> void:
	if door_id != &"":
		_unlocked_doors[door_id] = true


func is_door_unlocked(door_id: StringName) -> bool:
	return _unlocked_doors.has(door_id) and bool(_unlocked_doors[door_id])


func mark_boss_defeated(boss_id: StringName) -> void:
	if boss_id != &"":
		_defeated_bosses[boss_id] = true


func is_boss_defeated(boss_id: StringName) -> bool:
	return _defeated_bosses.has(boss_id) and bool(_defeated_bosses[boss_id])


func mark_intro_seen(seen: bool = true) -> void:
	_intro_seen = seen


func is_intro_seen() -> bool:
	return _intro_seen


func record_enemy_kill(enemy_type_id: StringName) -> void:
	if enemy_type_id == &"":
		return
	var k: String = String(enemy_type_id)
	_bestiary_kills[k] = int(_bestiary_kills.get(k, 0)) + 1


func get_enemy_kill_count(enemy_type_id: StringName) -> int:
	return int(_bestiary_kills.get(String(enemy_type_id), 0))


func get_all_bestiary_kills() -> Dictionary:
	return _bestiary_kills.duplicate()


# --- Character Appearance Profile (Persistent & Backwards-Compatible) ---

func get_character_appearance() -> Dictionary:
	return _character_appearance.duplicate()


func set_character_appearance(profile: Dictionary, apply_live: bool = true) -> void:
	var pname: String = str(profile.get("player_name", "Petualang")).strip_edges()
	if pname.is_empty():
		pname = "Petualang"
	if pname.length() > 14:
		pname = pname.substr(0, 14)
	_character_appearance = {
		"player_name": pname,
		"skin_preset": clampi(int(profile.get("skin_preset", 0)), 0, ModularVisuals.SKIN_PRESETS.size() - 1),
		"hair_color_preset": clampi(int(profile.get("hair_color_preset", 0)), 0, ModularVisuals.HAIR_PRESETS.size() - 1),
		"outfit_color_preset": clampi(int(profile.get("outfit_color_preset", 0)), 0, ModularVisuals.OUTFIT_PRESETS.size() - 1),
	}
	if apply_live and is_inside_tree():
		for p in get_tree().get_nodes_in_group(&"player"):
			if p is Player:
				apply_appearance_to_player(p as Player)
	appearance_changed.emit(_character_appearance.duplicate())


func reset_character_appearance(apply_live: bool = true) -> void:
	set_character_appearance(DEFAULT_APPEARANCE, apply_live)


func apply_appearance_to_player(player: Player) -> void:
	if not player or not is_instance_valid(player):
		return
	var vis := player.modular_visuals if player.modular_visuals else (player.get_node_or_null("ModularVisuals") as ModularVisuals)
	if vis and vis.has_method("apply_appearance_profile"):
		vis.apply_appearance_profile(_character_appearance)


# --- Fast Travel Waypoints (Persistent & Backwards-Compatible) ---

func get_waypoint_info(wp_id: StringName) -> Dictionary:
	for wp in WAYPOINT_REGISTRY:
		if wp["id"] == wp_id:
			return wp
	return {}


func is_waypoint_discovered(wp_id: StringName) -> bool:
	return _discovered_waypoints.has(wp_id) and bool(_discovered_waypoints[wp_id])


func get_discovered_waypoints() -> Array[StringName]:
	var out: Array[StringName] = []
	for wp in WAYPOINT_REGISTRY:
		var wid: StringName = wp["id"] as StringName
		if is_waypoint_discovered(wid):
			out.append(wid)
	return out


func discover_waypoint(wp_id: StringName, notify_toast: bool = true) -> bool:
	var info := get_waypoint_info(wp_id)
	if info.is_empty():
		return false
	if is_waypoint_discovered(wp_id):
		return false
	_discovered_waypoints[wp_id] = true
	var wp_title: String = String(info["title"])
	waypoint_discovered.emit(wp_id, wp_title)
	if notify_toast and is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		var players := get_tree().get_nodes_in_group(&"player")
		if eb and eb.has_signal("show_floating_text") and not players.is_empty() and players[0] is Node2D:
			var ppos: Vector2 = (players[0] as Node2D).global_position
			eb.show_floating_text.emit("Waypoint Baru Terbuka: %s!" % wp_title, ppos + Vector2(0.0, -28.0), Color(0.46, 0.96, 1.0))
	return true


func _reset_default_waypoints() -> void:
	_discovered_waypoints.clear()
	for wp in WAYPOINT_REGISTRY:
		if bool(wp.get("default_unlocked", false)):
			_discovered_waypoints[wp["id"] as StringName] = true


func grant_new_game_starter_pack(player: Player) -> void:
	if not player or not is_instance_valid(player):
		return
	if player.character_stats:
		player.character_stats.add_gold(30)
	if player.inventory_manager:
		var potion: ItemData = resolve_item_resource(&"health_potion")
		if potion:
			player.inventory_manager.add_item(potion, 2)


func reset_world_flags() -> void:
	_opened_chests.clear()
	_unlocked_doors.clear()
	_defeated_bosses.clear()
	_intro_seen = false
	_bestiary_kills.clear()
	_reset_default_waypoints()


func export_world_state() -> Dictionary:
	var chests: Array[String] = []
	for k in _opened_chests.keys():
		if bool(_opened_chests[k]):
			chests.append(String(k))
	chests.sort()

	var doors: Array[String] = []
	for k in _unlocked_doors.keys():
		if bool(_unlocked_doors[k]):
			doors.append(String(k))
	doors.sort()

	var bosses: Array[String] = []
	for k in _defeated_bosses.keys():
		if bool(_defeated_bosses[k]):
			bosses.append(String(k))
	bosses.sort()

	var wps: Array[String] = []
	for wid in get_discovered_waypoints():
		wps.append(String(wid))

	return {
		"opened_chests": chests,
		"unlocked_doors": doors,
		"defeated_bosses": bosses,
		"intro_seen": _intro_seen,
		"bestiary_kills": _bestiary_kills.duplicate(),
		"appearance": _character_appearance.duplicate(),
		"discovered_waypoints": wps,
	}


func import_world_state(world_state: Dictionary) -> void:
	reset_world_flags()
	var chests: Variant = world_state.get("opened_chests", [])
	if chests is Array:
		for cid in chests:
			mark_chest_opened(StringName(str(cid)))

	var doors: Variant = world_state.get("unlocked_doors", [])
	if doors is Array:
		for did in doors:
			mark_door_unlocked(StringName(str(did)))

	var bosses: Variant = world_state.get("defeated_bosses", [])
	if bosses is Array:
		for bid in bosses:
			mark_boss_defeated(StringName(str(bid)))

	# Older saves without intro_seen default to true so resumed saves never replay intro
	_intro_seen = bool(world_state.get("intro_seen", true))

	var bk: Variant = world_state.get("bestiary_kills", {})
	if bk is Dictionary:
		for ek in (bk as Dictionary).keys():
			var cnt: int = int((bk as Dictionary)[ek])
			if cnt > 0:
				_bestiary_kills[str(ek)] = cnt

	var app: Variant = world_state.get("appearance", null)
	if app is Dictionary and not (app as Dictionary).is_empty():
		set_character_appearance(app as Dictionary, false)
	else:
		_character_appearance = DEFAULT_APPEARANCE.duplicate()

	_reset_default_waypoints()
	var wps_raw: Variant = world_state.get("discovered_waypoints", [])
	if wps_raw is Array:
		for wid in wps_raw:
			var sn := StringName(str(wid))
			if not get_waypoint_info(sn).is_empty():
				_discovered_waypoints[sn] = true


# --- Save Data Collection & Application ---

func collect_save_data(world: WorldBase = null) -> Dictionary:
	var target_world: WorldBase = world
	if not target_world and is_inside_tree():
		target_world = get_tree().current_scene as WorldBase

	var player: Player = target_world.player if target_world else null
	if not player and is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			player = players[0] as Player

	var scene_path: String = DEFAULT_START_SCENE
	if target_world and not target_world.scene_file_path.is_empty():
		scene_path = target_world.scene_file_path

	var player_dict: Dictionary = {
		"position": [114.0, 276.0],
		"facing": [0.0, 1.0],
		"current_health": 100,
		"current_stamina": 100.0
	}
	var stats_dict: Dictionary = {}
	var inv_dict: Dictionary = {}
	var equip_dict: Dictionary = {}
	var quest_dict: Dictionary = {}

	if player:
		player_dict["position"] = [player.global_position.x, player.global_position.y]
		player_dict["facing"] = [player.last_movement_direction.x, player.last_movement_direction.y]
		if player.health_component:
			player_dict["current_health"] = player.health_component.current_health
		elif player.character_stats:
			player_dict["current_health"] = player.character_stats.current_health
		if "current_stamina" in player:
			player_dict["current_stamina"] = float(player.current_stamina)

		if player.character_stats:
			stats_dict = player.character_stats.export_save_data()
		if player.inventory_manager:
			inv_dict = player.inventory_manager.export_save_data()
		if player.equipment_manager:
			equip_dict = player.equipment_manager.export_save_data()
		if player.quest_manager:
			quest_dict = player.quest_manager.export_save_data()
		else:
			var qm := QuestManager.get_instance()
			if qm:
				quest_dict = qm.export_save_data()

	var audio_dict: Dictionary = {}
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("get_audio_settings"):
		audio_dict = audio_mgr.get_audio_settings()

	return {
		"version": SAVE_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"scene_path": scene_path,
		"player": player_dict,
		"stats": stats_dict,
		"inventory": inv_dict,
		"equipment": equip_dict,
		"quests": quest_dict,
		"world_state": export_world_state(),
		"audio": audio_dict
	}


func apply_save_data(data: Dictionary, world: WorldBase, restore_position: bool = true) -> bool:
	if not validate_save_payload(data):
		return false
	if not world or not world.player:
		return false

	var player: Player = world.player

	# 1. Restore persistent world flags first
	var ws: Variant = data.get("world_state", {})
	if ws is Dictionary:
		import_world_state(ws)

	# 2. Restore CharacterStats (level, EXP, allocated points)
	var stats_data: Variant = data.get("stats", {})
	if player.character_stats and stats_data is Dictionary and not stats_data.is_empty():
		player.character_stats.import_save_data(stats_data)

	# 3. Restore Equipment (recalculates equipment bonuses & modular visuals)
	var equip_data: Variant = data.get("equipment", {})
	if player.equipment_manager and equip_data is Dictionary:
		player.equipment_manager.import_save_data(equip_data, Callable(self, "resolve_item_resource"))
	apply_appearance_to_player(player)

	# 4. Restore Inventory slots
	var inv_data: Variant = data.get("inventory", {})
	if player.inventory_manager and inv_data is Dictionary and not inv_data.is_empty():
		player.inventory_manager.import_save_data(inv_data, Callable(self, "resolve_item_resource"))

	# 5. Restore Quest states
	var quest_data: Variant = data.get("quests", {})
	var qm: QuestManager = player.quest_manager if player.quest_manager else QuestManager.get_instance()
	if qm and quest_data is Dictionary and not quest_data.is_empty():
		qm.import_save_data(quest_data)

	# 6. Restore Player HP, Stamina, Facing, and Position (after stats/equipment recalculate max_health!)
	var p_data: Variant = data.get("player", {})
	if p_data is Dictionary:
		if restore_position:
			var pos_arr: Variant = p_data.get("position", null)
			if pos_arr is Array and pos_arr.size() >= 2:
				player.global_position = Vector2(float(pos_arr[0]), float(pos_arr[1]))

		var face_arr: Variant = p_data.get("facing", null)
		if face_arr is Array and face_arr.size() >= 2:
			var face_vec := Vector2(float(face_arr[0]), float(face_arr[1]))
			if face_vec.length_squared() > 0.001:
				player.last_movement_direction = face_vec.normalized()

		if player.character_stats:
			player.character_stats.sync_with_player(player)

		var saved_hp: int = int(p_data.get("current_health", player.health_component.max_health if player.health_component else 100))
		if player.health_component:
			var clamped_hp: int = clampi(saved_hp, 1, player.health_component.max_health)
			player.health_component.current_health = clamped_hp
			player.health_component.health_changed.emit(clamped_hp, player.health_component.max_health)
			if player.character_stats:
				player.character_stats.set_health_from_component(clamped_hp, player.health_component.max_health)

		if "current_stamina" in player and "max_stamina" in player:
			var saved_sta: float = clampf(float(p_data.get("current_stamina", player.max_stamina)), 0.0, float(player.max_stamina))
			player.current_stamina = saved_sta
			var eb := get_node_or_null("/root/EventBus")
			if eb and eb.has_signal("player_stamina_changed"):
				eb.player_stamina_changed.emit(player.current_stamina, float(player.max_stamina))

		player.is_dead = false
		player.is_input_locked = false

	# 7. Restore Audio settings if present
	var audio_data: Variant = data.get("audio", {})
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("apply_audio_settings") and audio_data is Dictionary and not audio_data.is_empty():
		audio_mgr.apply_audio_settings(audio_data)

	# 8. Sync world interactable visual states (chests, dungeon doors)
	_sync_world_nodes_from_flags(world)
	return true


func _sync_world_nodes_from_flags(world: Node) -> void:
	if not world:
		return
	for child in world.get_children():
		if child is TreasureChest:
			var chest := child as TreasureChest
			if is_chest_opened(chest.chest_id) and not chest.is_opened:
				chest.is_opened = true
				if chest.interactable:
					chest.interactable.is_interactable = false
				chest._update_visuals()
		elif child is DungeonDoor:
			var d_door := child as DungeonDoor
			if is_door_unlocked(d_door.get_persistence_id()) and d_door.is_locked:
				d_door.is_locked = false
				d_door._update_prompt_text()
		if child.get_child_count() > 0:
			_sync_world_nodes_from_flags(child)


# --- Envelope, Checksum & Schema Validation ---

func _compute_payload_checksum(payload: Dictionary) -> String:
	# Normalize via JSON roundtrip so int/float representation is canonical across save and parse
	var normalized: Variant = JSON.parse_string(JSON.stringify(payload, "", true))
	var canonical_json: String = JSON.stringify(normalized, "", true)
	return canonical_json.sha256_text()


func wrap_with_checksum(payload: Dictionary) -> Dictionary:
	return {
		"payload": payload,
		"checksum": _compute_payload_checksum(payload)
	}


func unwrap_and_verify_envelope(envelope: Variant) -> Dictionary:
	if not (envelope is Dictionary):
		return {}
	var env_dict := envelope as Dictionary
	if not env_dict.has("payload") or not env_dict.has("checksum"):
		return {}
	var payload: Variant = env_dict["payload"]
	var stored_checksum: String = str(env_dict["checksum"])
	if not (payload is Dictionary) or stored_checksum.is_empty():
		return {}

	var computed: String = _compute_payload_checksum(payload as Dictionary)
	if computed != stored_checksum:
		return {}

	if not validate_save_payload(payload as Dictionary):
		return {}

	return payload as Dictionary


func validate_save_payload(payload: Dictionary) -> bool:
	if payload.is_empty():
		return false
	var ver: int = int(payload.get("version", -1))
	if ver <= 0 or ver > SAVE_VERSION:
		return false
	var scene_path: String = str(payload.get("scene_path", ""))
	if scene_path.is_empty():
		return false
	if not (payload.get("player", null) is Dictionary):
		return false
	return true


# --- File Persistence (user://savegame.json) ---

func save_game(world: WorldBase = null, save_path: String = DEFAULT_SAVE_PATH) -> bool:
	var payload: Dictionary = collect_save_data(world)
	var envelope: Dictionary = wrap_with_checksum(payload)
	var json_str: String = JSON.stringify(envelope, "  ", true)

	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if not file:
		var err_msg := "Failed to open save path '%s' for writing." % save_path
		push_error("[DataManager] %s" % err_msg)
		save_failed.emit(err_msg)
		return false

	file.store_string(json_str)
	file.flush()
	file.close()

	save_completed.emit(save_path)
	return true


func has_save_file(save_path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(save_path)


func get_save_summary(save_path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {"exists": false}
	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		return {"exists": false}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {"exists": false}
	var raw_dict: Dictionary = parsed as Dictionary
	var data: Dictionary = raw_dict["payload"] as Dictionary if (raw_dict.has("payload") and raw_dict["payload"] is Dictionary) else raw_dict
	var stats_dict: Dictionary = data.get("stats", {}) if data.get("stats") is Dictionary else {}
	var scene_path: String = str(data.get("scene_path", ""))
	var zone_map: Dictionary = {
		"campus_tuguran": "Kampus Tuguran",
		"main": "Kampus Tuguran",
		"gku_interior": "GKU Suparsono",
		"rektorat_guild_interior": "Rektorat — Ruang Guild",
		"perpus_interior": "Perpustakaan UNTIDAR",
		"training_arena": "Arena Training",
		"combat_arena": "Arena Tempur",
		"dungeon_frontier": "Zona Gerbang Dungeon",
		"untidar_wilds": "Lembah Tidar (Open World)",
		"dungeon_floor_1": "Dungeon Lantai 1",
		"dungeon_floor_2": "Dungeon Lantai 2",
		"dungeon_room": "Ruang Boss Gorgon",
		"outdoor_test": "Kampus Outdoor",
		"building_test": "Gedung GKB",
	}
	var base: String = scene_path.get_file().get_basename().to_lower()
	var zone_name: String = str(zone_map.get(base, "Kampus Tuguran"))
	return {
		"exists": true,
		"level": int(stats_dict.get("level", 1)),
		"guild_rank": str(stats_dict.get("guild_rank", "E")),
		"gold": int(stats_dict.get("gold", 0)),
		"zone_name": zone_name,
		"scene_path": scene_path,
	}


func delete_save_file(save_path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(save_path):
		return true
	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	return err == OK


func read_save_file(save_path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(save_path):
		load_failed.emit("save_file_not_found")
		return {}

	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		load_failed.emit("save_file_unreadable")
		return {}

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if parsed == null:
		load_failed.emit("invalid_json")
		return {}

	var verified_payload: Dictionary = unwrap_and_verify_envelope(parsed)
	if verified_payload.is_empty():
		load_failed.emit("checksum_or_schema_mismatch")
		return {}

	return verified_payload


func load_game_into_world(world: WorldBase, save_path: String = DEFAULT_SAVE_PATH) -> bool:
	var payload: Dictionary = read_save_file(save_path)
	if payload.is_empty():
		return false
	var applied: bool = apply_save_data(payload, world, true)
	if applied:
		load_completed.emit(save_path)
	else:
		load_failed.emit("apply_failed")
	return applied


func load_and_transition(save_path: String = DEFAULT_SAVE_PATH, with_fade: bool = true, duration: float = 0.25) -> bool:
	var payload: Dictionary = read_save_file(save_path)
	if payload.is_empty():
		return false

	var target_scene: String = str(payload.get("scene_path", DEFAULT_START_SCENE))
	var scene_mgr := get_node_or_null("/root/SceneManager")
	if not scene_mgr or not scene_mgr.has_method("validate_scene_path"):
		load_failed.emit("scene_manager_unavailable")
		return false

	if scene_mgr.validate_scene_path(target_scene) == null:
		target_scene = DEFAULT_START_SCENE
		if scene_mgr.validate_scene_path(target_scene) == null:
			load_failed.emit("invalid_target_scene")
			return false

	_pending_load_data = payload
	_pending_session_data.clear()

	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("change_state"):
		gm.change_state(2) # GameState.PLAYING

	var on_failed := func(reason: String) -> void:
		_pending_load_data.clear()
		load_failed.emit(reason)

	var ok: bool = scene_mgr.change_scene_to_file(target_scene, with_fade, duration, Callable(), on_failed)
	if ok:
		load_completed.emit(save_path)
	else:
		_pending_load_data.clear()
	return ok


# --- Web Browser Base64 Backup / Restore ---

func export_save_base64(world: WorldBase = null) -> String:
	var payload: Dictionary = collect_save_data(world)
	var envelope: Dictionary = wrap_with_checksum(payload)
	var json_bytes: PackedByteArray = JSON.stringify(envelope, "", true).to_utf8_buffer()
	return Marshalls.raw_to_base64(json_bytes)


func decode_save_base64(base64_text: String) -> Dictionary:
	var trimmed: String = base64_text.strip_edges()
	if trimmed.is_empty():
		return {}

	var raw_bytes: PackedByteArray = Marshalls.base64_to_raw(trimmed)
	if raw_bytes.is_empty():
		return {}

	var json_str: String = raw_bytes.get_string_from_utf8()
	if json_str.is_empty():
		return {}

	var parsed: Variant = JSON.parse_string(json_str)
	if parsed == null:
		return {}

	return unwrap_and_verify_envelope(parsed)


func import_save_base64(base64_text: String, world: WorldBase = null, persist_to_file: bool = true, save_path: String = DEFAULT_SAVE_PATH) -> bool:
	var verified_payload: Dictionary = decode_save_base64(base64_text)
	if verified_payload.is_empty():
		load_failed.emit("invalid_base64_backup")
		return false

	if persist_to_file:
		var envelope: Dictionary = wrap_with_checksum(verified_payload)
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(envelope, "  ", true))
			file.flush()
			file.close()

	if world:
		var applied: bool = apply_save_data(verified_payload, world, true)
		if applied:
			load_completed.emit("base64_import")
		return applied

	load_completed.emit("base64_import")
	return true


# --- Cross-Scene Runtime Session Persistence ---

func capture_session_state(world: WorldBase) -> void:
	if not world or not world.player:
		return
	_pending_session_data = collect_save_data(world)


func has_pending_load() -> bool:
	return not _pending_load_data.is_empty()


func has_pending_session() -> bool:
	return not _pending_session_data.is_empty()


func consume_pending_state_for_world(world: WorldBase) -> bool:
	if not world or not world.player:
		return false

	if not _pending_load_data.is_empty():
		var load_copy: Dictionary = _pending_load_data.duplicate(true)
		_pending_load_data.clear()
		_pending_session_data.clear()
		return apply_save_data(load_copy, world, true)

	if not _pending_session_data.is_empty():
		var session_copy: Dictionary = _pending_session_data.duplicate(true)
		_pending_session_data.clear()
		# Cross-scene door transition: keep target SpawnPoint position!
		return apply_save_data(session_copy, world, false)

	# Even without a pending load/session, apply world flags (opened chests/doors)
	_sync_world_nodes_from_flags(world)
	return false


func clear_pending_states() -> void:
	_pending_load_data.clear()
	_pending_session_data.clear()


func start_new_game_session() -> void:
	clear_pending_states()
	reset_world_flags()


# --- Settings Persistence (user://settings.json) ---

func save_settings(settings_path: String = SETTINGS_SAVE_PATH) -> bool:
	var audio_mgr := get_node_or_null("/root/AudioManager")
	var data: Dictionary = {
		"master": 1.0,
		"bgm": 1.0,
		"sfx": 1.0
	}
	if audio_mgr and audio_mgr.has_method("get_audio_settings"):
		data = audio_mgr.get_audio_settings()

	var file := FileAccess.open(settings_path, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data, "  ", true))
	file.flush()
	file.close()
	settings_changed.emit(data)
	return true


func load_settings(settings_path: String = SETTINGS_SAVE_PATH) -> Dictionary:
	var defaults: Dictionary = {"master": 1.0, "bgm": 1.0, "sfx": 1.0}
	if not FileAccess.file_exists(settings_path):
		return defaults

	var file := FileAccess.open(settings_path, FileAccess.READ)
	if not file:
		return defaults
	var raw: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return defaults

	var result: Dictionary = {
		"master": clampf(float(parsed.get("master", 1.0)), 0.0, 1.0),
		"bgm": clampf(float(parsed.get("bgm", 1.0)), 0.0, 1.0),
		"sfx": clampf(float(parsed.get("sfx", 1.0)), 0.0, 1.0)
	}
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("apply_audio_settings"):
		audio_mgr.apply_audio_settings(result)
	return result
