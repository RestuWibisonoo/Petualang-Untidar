class_name EndlessTowerWorld
extends WorldBase

## EndlessTowerWorld.gd
## Reusable 1-Scene 10-Floor Endgame Endless Spire (Ragnarok Online Classic Endless Tower).
## Manages dynamic floor progression (Floors 1..10), Boss/Double-Boss/Valkyrie Sovereign MVP floors,
## Floor Checkpoints (F1, F4, F7), Ascend Portal activation, biome tints, and Legendary first-clear rewards.

signal floor_started(floor_num: int, floor_title: String, enemy_count: int)
signal floor_cleared(floor_num: int)

const MAX_FLOORS: int = 10

const FLOOR_CONFIGS: Array[Dictionary] = [
	{
		"floor": 1, "title": "Meadow Awakening", "is_boss": false, "tint": Color(0.98, 1.0, 0.96, 1.0),
		"mobs": [
			{"id": &"meadow_cricket", "count": 3},
			{"id": &"meadow_poring", "count": 3},
		],
		"gold": 60, "reward_item": &"fly_wing", "reward_qty": 2,
	},
	{
		"floor": 2, "title": "Wildwood Ambush", "is_boss": false, "tint": Color(0.90, 0.98, 0.92, 1.0),
		"mobs": [
			{"id": &"timber_wolf", "count": 3},
			{"id": &"forest_shroom", "count": 2},
			{"id": &"moss_treant", "count": 1},
		],
		"gold": 85, "reward_item": &"stamina_tonic", "reward_qty": 1,
	},
	{
		"floor": 3, "title": "Royal Slime Court [MVP]", "is_boss": true, "tint": Color(1.0, 0.92, 0.96, 1.0),
		"mobs": [
			{"id": &"king_poring_mvp", "count": 1},
			{"id": &"meadow_poring", "count": 3},
		],
		"gold": 140, "reward_item": &"elunium_shard", "reward_qty": 1,
	},
	{
		"floor": 4, "title": "Crypt of Shadows", "is_boss": false, "tint": Color(0.84, 0.86, 1.0, 1.0),
		"mobs": [
			{"id": &"crypt_zombie", "count": 3},
			{"id": &"bone_archer", "count": 2},
			{"id": &"phantom_wisp", "count": 2},
		],
		"gold": 125, "reward_item": &"converter_holy", "reward_qty": 1,
	},
	{
		"floor": 5, "title": "Crimson Flame Hall", "is_boss": false, "tint": Color(1.0, 0.88, 0.82, 1.0),
		"mobs": [
			{"id": &"ember_ninetail", "count": 3},
			{"id": &"ember_scorpion", "count": 2},
		],
		"gold": 145, "reward_item": &"converter_frost", "reward_qty": 1,
	},
	{
		"floor": 6, "title": "Moonlit Shrine [MVP]", "is_boss": true, "tint": Color(0.86, 0.90, 1.0, 1.0),
		"mobs": [
			{"id": &"kitsune_mvp", "count": 1},
			{"id": &"ember_ninetail", "count": 2},
		],
		"gold": 200, "reward_item": &"oridecon_shard", "reward_qty": 1,
	},
	{
		"floor": 7, "title": "Sands of Eternity", "is_boss": false, "tint": Color(1.0, 0.94, 0.80, 1.0),
		"mobs": [
			{"id": &"tomb_hound", "count": 3},
			{"id": &"ruin_mummy", "count": 2},
			{"id": &"obsidian_minotaur", "count": 2},
		],
		"gold": 180, "reward_item": &"converter_fire", "reward_qty": 1,
	},
	{
		"floor": 8, "title": "Pyramid Vanguard", "is_boss": false, "tint": Color(1.0, 0.90, 0.74, 1.0),
		"mobs": [
			{"id": &"jackal_warden", "count": 2},
			{"id": &"sand_golem", "count": 2},
			{"id": &"gilded_serpent", "count": 2},
		],
		"gold": 210, "reward_item": &"elunium_shard", "reward_qty": 1,
	},
	{
		"floor": 9, "title": "Twin Sovereigns [2x MVP]", "is_boss": true, "tint": Color(0.96, 0.84, 1.0, 1.0),
		"mobs": [
			{"id": &"empress_kitsune_mvp", "count": 1},
			{"id": &"pharaoh_mvp", "count": 1},
		],
		"gold": 280, "reward_item": &"oridecon_shard", "reward_qty": 2,
	},
	{
		"floor": 10, "title": "Sanctum of the Valkyrie [FINAL MVP]", "is_boss": true, "tint": Color(1.0, 0.97, 0.88, 1.0),
		"mobs": [
			{"id": &"valkyrie_lord_mvp", "count": 1},
		],
		"gold": 350, "reward_item": &"oridecon_shard", "reward_qty": 2,
	},
]

const MOB_SPECS: Dictionary = {
	&"meadow_poring": {"name": "Meadow Blob", "lv": 2, "hp": 36, "atk": 9, "def": 1, "spd": 56.0, "elem": &"water", "sheet": "res://assets/enemies/ro/meadow_poring.png", "style": &"melee", "loot": "res://resources/enemies/ro_meadow_poring_loot.tres", "exp": 16, "mvp": false},
	&"meadow_cricket": {"name": "Meadow Cricket", "lv": 4, "hp": 46, "atk": 12, "def": 2, "spd": 72.0, "elem": &"wind", "sheet": "res://assets/enemies/ro/bard_cricket.png", "style": &"melee", "loot": "res://resources/enemies/ro_bard_cricket_loot.tres", "exp": 22, "mvp": false},
	&"timber_wolf": {"name": "Timber Wolf", "lv": 7, "hp": 72, "atk": 16, "def": 3, "spd": 84.0, "elem": &"earth", "sheet": "res://assets/enemies/ro/timber_wolf.png", "style": &"dash_charge", "loot": "res://resources/enemies/ro_timber_wolf_loot.tres", "exp": 34, "mvp": false, "pack": true},
	&"forest_shroom": {"name": "Shroomling", "lv": 6, "hp": 60, "atk": 14, "def": 2, "spd": 58.0, "elem": &"earth", "sheet": "res://assets/enemies/ro/forest_shroom.png", "style": &"spore_spit", "loot": "res://resources/enemies/ro_forest_shroom_loot.tres", "exp": 28, "mvp": false},
	&"moss_treant": {"name": "Moss Treant", "lv": 9, "hp": 110, "atk": 18, "def": 6, "spd": 52.0, "elem": &"earth", "sheet": "res://assets/enemies/ro/moss_treant.png", "style": &"melee", "loot": "res://resources/enemies/ro_moss_treant_loot.tres", "exp": 46, "mvp": false},
	&"king_poring_mvp": {"name": "King Poring", "lv": 8, "hp": 190, "atk": 20, "def": 5, "spd": 64.0, "elem": &"water", "sheet": "res://assets/enemies/ro/king_poring_mvp.png", "style": &"king_bounce", "loot": "res://resources/enemies/ro_king_poring_mvp_loot.tres", "exp": 110, "mvp": true},
	&"crypt_zombie": {"name": "Crypt Zombie", "lv": 10, "hp": 96, "atk": 19, "def": 4, "spd": 58.0, "elem": &"undead", "sheet": "res://assets/enemies/ro/crypt_zombie.png", "style": &"melee", "loot": "res://resources/enemies/ro_crypt_zombie_loot.tres", "exp": 44, "mvp": false},
	&"bone_archer": {"name": "Bone Archer", "lv": 11, "hp": 84, "atk": 20, "def": 3, "spd": 66.0, "elem": &"undead", "sheet": "res://assets/enemies/ro/bone_archer.png", "style": &"bone_arrow", "loot": "res://resources/enemies/ro_bone_archer_loot.tres", "exp": 48, "mvp": false},
	&"phantom_wisp": {"name": "Phantom Wisp", "lv": 12, "hp": 90, "atk": 21, "def": 4, "spd": 74.0, "elem": &"undead", "sheet": "res://assets/enemies/ro/phantom_wisp.png", "style": &"dark_bolt", "loot": "res://resources/enemies/ro_phantom_wisp_loot.tres", "exp": 52, "mvp": false},
	&"ember_ninetail": {"name": "Ember Nine-Tail", "lv": 13, "hp": 115, "atk": 22, "def": 5, "spd": 82.0, "elem": &"fire", "sheet": "res://assets/enemies/ro/ember_ninetail.png", "style": &"fox_fire", "loot": "res://resources/enemies/ro_ember_ninetail_loot.tres", "exp": 58, "mvp": false},
	&"ember_scorpion": {"name": "Ember Scorpion", "lv": 12, "hp": 105, "atk": 21, "def": 6, "spd": 74.0, "elem": &"fire", "sheet": "res://assets/enemies/ro/ember_scorpion.png", "style": &"melee", "loot": "res://resources/enemies/ro_ember_scorpion_loot.tres", "exp": 52, "mvp": false},
	&"kitsune_mvp": {"name": "Moonlight Fox", "lv": 14, "hp": 260, "atk": 25, "def": 6, "spd": 84.0, "elem": &"fire", "sheet": "res://assets/enemies/ro/kitsune_mvp.png", "style": &"fox_fire", "loot": "res://resources/enemies/ro_kitsune_mvp_loot.tres", "exp": 150, "mvp": true},
	&"tomb_hound": {"name": "Tomb Hound", "lv": 14, "hp": 115, "atk": 23, "def": 5, "spd": 88.0, "elem": &"undead", "sheet": "res://assets/enemies/ro/tomb_hound.png", "style": &"dash_charge", "loot": "res://resources/enemies/ro_tomb_hound_loot.tres", "exp": 60, "mvp": false, "pack": true},
	&"ruin_mummy": {"name": "Ruin Mummy", "lv": 14, "hp": 130, "atk": 24, "def": 6, "spd": 62.0, "elem": &"undead", "sheet": "res://assets/enemies/ro/ruin_mummy.png", "style": &"melee", "loot": "res://resources/enemies/ro_ruin_mummy_loot.tres", "exp": 62, "mvp": false},
	&"obsidian_minotaur": {"name": "Obsidian Minotaur", "lv": 16, "hp": 165, "atk": 27, "def": 8, "spd": 74.0, "elem": &"fire", "sheet": "res://assets/enemies/ro/obsidian_minotaur.png", "style": &"dash_charge", "loot": "res://resources/enemies/ro_obsidian_minotaur_loot.tres", "exp": 74, "mvp": false},
	&"jackal_warden": {"name": "Jackal Warden", "lv": 17, "hp": 155, "atk": 26, "def": 7, "spd": 78.0, "elem": &"undead", "sheet": "res://assets/enemies/ro/jackal_warden.png", "style": &"dark_bolt", "loot": "res://resources/enemies/ro_jackal_warden_loot.tres", "exp": 76, "mvp": false},
	&"sand_golem": {"name": "Sand Golem", "lv": 16, "hp": 180, "atk": 26, "def": 10, "spd": 54.0, "elem": &"earth", "sheet": "res://assets/enemies/ro/sand_golem.png", "style": &"sand_nova", "loot": "res://resources/enemies/ro_sand_golem_loot.tres", "exp": 72, "mvp": false},
	&"gilded_serpent": {"name": "Gilded Serpent", "lv": 15, "hp": 135, "atk": 24, "def": 5, "spd": 82.0, "elem": &"earth", "sheet": "res://assets/enemies/ro/gilded_serpent.png", "style": &"spore_spit", "loot": "res://resources/enemies/ro_gilded_serpent_loot.tres", "exp": 68, "mvp": false},
	&"empress_kitsune_mvp": {"name": "Empress Kitsune", "lv": 18, "hp": 320, "atk": 29, "def": 8, "spd": 86.0, "elem": &"fire", "sheet": "res://assets/enemies/ro/empress_kitsune_mvp.png", "style": &"empress_flames", "loot": "res://resources/enemies/ro_empress_kitsune_mvp_loot.tres", "exp": 185, "mvp": true},
	&"pharaoh_mvp": {"name": "Pharaoh Guardian", "lv": 18, "hp": 340, "atk": 30, "def": 9, "spd": 68.0, "elem": &"undead", "sheet": "res://assets/enemies/ro/pharaoh_mvp.png", "style": &"sand_nova", "loot": "res://resources/enemies/ro_pharaoh_mvp_loot.tres", "exp": 195, "mvp": true},
	&"valkyrie_lord_mvp": {"name": "Valkyrie Sovereign", "lv": 25, "hp": 520, "atk": 36, "def": 11, "spd": 86.0, "elem": &"holy", "sheet": "res://assets/enemies/ro/valkyrie_lord_mvp.png", "style": &"valkyrie_sovereign", "loot": "res://resources/enemies/ro_valkyrie_lord_mvp_loot.tres", "exp": 250, "mvp": true},
}

var current_floor: int = 1
var is_floor_cleared: bool = false
var _active_enemies: Array[RoMonster] = []
var _enemy_container: Node2D = null
var _ascend_portal: Interactable = null
var _ascend_visual: Node2D = null
var _tower_guide: Interactable = null
var _tower_banner_panel: PanelContainer = null
var _tower_banner_label: Label = null
var _canvas_mod: CanvasModulate = null


func _ready() -> void:
	bgm_track_id = &"endless_spire"
	super._ready()
	_canvas_mod = get_node_or_null("TowerModulate") as CanvasModulate
	_enemy_container = get_node_or_null("YSortEntities/TowerEnemies") as Node2D
	if not _enemy_container:
		_enemy_container = Node2D.new()
		_enemy_container.name = "TowerEnemies"
		_enemy_container.y_sort_enabled = true
		var host: Node = y_sort_entities if y_sort_entities else self
		host.add_child(_enemy_container)

	_setup_ascend_portal()
	_setup_tower_guide()
	_setup_tower_hud_banner()
	start_floor(1)


func _setup_ascend_portal() -> void:
	_ascend_portal = get_node_or_null("Interactables/TowerAscendPortal") as Interactable
	if _ascend_portal:
		if not _ascend_portal.interacted.is_connected(_on_ascend_portal_interacted):
			_ascend_portal.interacted.connect(_on_ascend_portal_interacted)
		_ascend_visual = _ascend_portal.get_node_or_null("PortalVisual") as Node2D
		_set_ascend_portal_active(false)


func _setup_tower_guide() -> void:
	_tower_guide = get_node_or_null("Interactables/TowerGuideInteractable") as Interactable
	if _tower_guide and not _tower_guide.interacted.is_connected(_on_tower_guide_interacted):
		_tower_guide.interacted.connect(_on_tower_guide_interacted)


func _setup_tower_hud_banner() -> void:
	var hud_node := get_node_or_null("HUD")
	if not hud_node:
		return
	var layer := CanvasLayer.new()
	layer.name = "TowerBannerLayer"
	layer.layer = 16
	hud_node.add_child(layer)

	_tower_banner_panel = PanelContainer.new()
	_tower_banner_panel.name = "TowerFloorBanner"
	_tower_banner_panel.anchor_left = 0.5
	_tower_banner_panel.anchor_right = 0.5
	_tower_banner_panel.anchor_top = 0.0
	_tower_banner_panel.anchor_bottom = 0.0
	_tower_banner_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tower_banner_panel.offset_top = 4.0
	_tower_banner_panel.offset_bottom = 22.0
	_tower_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.16, 0.88)
	sb.border_color = Color(0.96, 0.80, 0.34, 0.94)
	sb.set_border_width_all(1)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	_tower_banner_panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(_tower_banner_panel)

	_tower_banner_label = Label.new()
	_tower_banner_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fbold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if fbold:
		_tower_banner_label.add_theme_font_override("font", fbold)
	_tower_banner_label.add_theme_font_size_override("font_size", 8)
	_tower_banner_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
	_tower_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tower_banner_label.text = "ENDLESS SPIRE — LANTAI 1/10"
	_tower_banner_panel.add_child(_tower_banner_label)


func get_available_checkpoints() -> Array[int]:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var best: int = int(dm.best_tower_floor) if (dm and "best_tower_floor" in dm) else 0
	var out: Array[int] = [1]
	if best >= 4:
		out.append(4)
	if best >= 7:
		out.append(7)
	return out


func select_checkpoint_floor(target_floor: int) -> bool:
	var allowed := get_available_checkpoints()
	if not (target_floor in allowed):
		return false
	_heal_player_full()
	_move_player_to_south_start()
	start_floor(target_floor)
	return true


func start_floor(floor_num: int) -> void:
	var clamped: int = clampi(floor_num, 1, MAX_FLOORS)
	current_floor = clamped
	is_floor_cleared = false
	_set_ascend_portal_active(false)

	# Clear any leftover enemies from previous floor
	for en in _active_enemies:
		if is_instance_valid(en):
			en.queue_free()
	_active_enemies.clear()
	if _enemy_container:
		for ch in _enemy_container.get_children():
			ch.queue_free()

	var cfg: Dictionary = FLOOR_CONFIGS[current_floor - 1]
	if _canvas_mod:
		_canvas_mod.color = cfg.get("tint", Color.WHITE) as Color

	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("set_level_bgm"):
		var track: StringName = &"dungeon_boss" if current_floor == MAX_FLOORS else &"endless_spire"
		am.set_level_bgm(track)

	# Spawn floor mobs in balanced northern/central arc (guaranteed >= 110px away from south spawn!)
	var spawn_slots: Array[Vector2] = [
		Vector2(352.0, 152.0),
		Vector2(240.0, 168.0),
		Vector2(464.0, 168.0),
		Vector2(280.0, 232.0),
		Vector2(424.0, 232.0),
		Vector2(192.0, 216.0),
		Vector2(512.0, 216.0),
		Vector2(352.0, 240.0),
	]
	var slot_cursor: int = 0
	var mobs_list: Array = cfg.get("mobs", []) as Array
	for m_entry in mobs_list:
		var mid: StringName = m_entry["id"] as StringName
		var cnt: int = int(m_entry["count"])
		for _i in range(cnt):
			var pos: Vector2 = spawn_slots[slot_cursor % spawn_slots.size()]
			slot_cursor += 1
			var mob := _spawn_tower_mob(mid, pos)
			if mob:
				_active_enemies.append(mob)

	_update_tower_banner()
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("show_floating_text") and player:
		eb.show_floating_text.emit("LANTAI %d: %s!" % [current_floor, String(cfg["title"])], player.global_position + Vector2(0.0, -28.0), Color(1.0, 0.90, 0.42))
	floor_started.emit(current_floor, String(cfg["title"]), _active_enemies.size())


func _spawn_tower_mob(mob_id: StringName, pos: Vector2) -> RoMonster:
	if not MOB_SPECS.has(mob_id) or not _enemy_container:
		return null
	var spec: Dictionary = MOB_SPECS[mob_id] as Dictionary
	var m := RoMonster.new()
	m.name = "Tower_%s_%d" % [String(mob_id), _active_enemies.size()]
	m.enemy_id = StringName("tower_f%d_%s_%d" % [current_floor, String(mob_id), _active_enemies.size()])
	m.enemy_type_id = mob_id
	m.enemy_name = String(spec["name"])
	m.monster_level = int(spec["lv"])
	m.max_health = int(spec["hp"])
	m.base_damage = int(spec["atk"])
	m.defense = int(spec["def"])
	m.move_speed = float(spec["spd"])
	m.element_type = spec["elem"] as StringName
	m.sprite_sheet_path = String(spec["sheet"])
	m.special_attack_style = spec["style"] as StringName
	m.exp_reward = int(spec["exp"])
	m.is_aggressive = true
	m.is_pack_assist = bool(spec.get("pack", false))
	m.is_mvp_boss = bool(spec.get("mvp", false))
	m.aggro_radius = 280.0
	m.deaggro_radius = 420.0
	if m.is_mvp_boss:
		m.special_cooldown = 2.6
		m.body_collider_radius = 11.0
		m.hurtbox_radius = 15.0
		m.hitbox_radius = 18.0
	var loot_path: String = String(spec.get("loot", ""))
	if not loot_path.is_empty() and ResourceLoader.exists(loot_path):
		m.loot_table = load(loot_path) as LootTable
	m.position = pos
	_enemy_container.add_child(m)
	if m.health_component and not m.health_component.died.is_connected(_on_tower_enemy_died):
		m.health_component.died.connect(_on_tower_enemy_died)
	return m


func _on_tower_enemy_died() -> void:
	call_deferred("_check_floor_clear")


func get_remaining_enemy_count() -> int:
	var alive: int = 0
	for en in _active_enemies:
		if is_instance_valid(en) and not en.is_dead:
			alive += 1
	return alive


func _check_floor_clear() -> void:
	if is_floor_cleared:
		return
	_update_tower_banner()
	if get_remaining_enemy_count() > 0:
		return
	_on_floor_cleared()


func _on_floor_cleared() -> void:
	if is_floor_cleared:
		return
	is_floor_cleared = true
	var cfg: Dictionary = FLOOR_CONFIGS[current_floor - 1]
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var was_first_f10: bool = (current_floor == MAX_FLOORS and dm != null and int(dm.total_tower_clears) == 0)
	if dm and dm.has_method("record_tower_floor_clear"):
		dm.record_tower_floor_clear(current_floor)

	# Grant floor gold & reward items
	if player and player.character_stats:
		player.character_stats.add_gold(int(cfg.get("gold", 50)))
		if current_floor == MAX_FLOORS:
			player.character_stats.add_experience(250)
	if player and player.inventory_manager and dm and dm.has_method("resolve_item_resource"):
		var rew_id: StringName = cfg.get("reward_item", &"") as StringName
		var rew_qty: int = int(cfg.get("reward_qty", 1))
		if rew_id != &"":
			var r_it: ItemData = dm.resolve_item_resource(rew_id) as ItemData
			if r_it and player.inventory_manager.can_fit_item(r_it, rew_qty):
				player.inventory_manager.add_item(r_it, rew_qty)
		if current_floor == MAX_FLOORS:
			var elu: ItemData = dm.resolve_item_resource(&"elunium_shard") as ItemData
			if elu and player.inventory_manager.can_fit_item(elu, 2):
				player.inventory_manager.add_item(elu, 2)
			if was_first_f10:
				var wings: ItemData = dm.resolve_item_resource(&"aether_valkyrie_wings") as ItemData
				if wings and player.inventory_manager.can_fit_item(wings, 1):
					player.inventory_manager.add_item(wings, 1)

	if current_floor == MAX_FLOORS and dm and dm.has_method("unlock_achievement"):
		dm.unlock_achievement(&"spire_conqueror")

	_set_ascend_portal_active(true)
	_update_tower_banner()

	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"quest_complete" if current_floor == MAX_FLOORS else &"level_up", 0.04)
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("show_floating_text") and player:
		if current_floor == MAX_FLOORS:
			var msg: String = "★ ENDLESS SPIRE 10F DITAKLUKKAN! +Aether Valkyrie Wings!" if was_first_f10 else "★ ENDLESS SPIRE 10F DITAKLUKKAN! (+350G)"
			eb.show_floating_text.emit(msg, player.global_position + Vector2(0.0, -32.0), Color(1.0, 0.90, 0.30))
		else:
			eb.show_floating_text.emit("Lantai %d Clear! (+%dG) Portal Utara Terbuka ↑" % [current_floor, int(cfg.get("gold", 50))], player.global_position + Vector2(0.0, -28.0), Color(0.50, 1.0, 0.68))

	floor_cleared.emit(current_floor)


func ascend_to_next_floor() -> void:
	if not is_floor_cleared:
		return
	# Recover +30% HP & Stamina between floors!
	if player and player.character_stats:
		player.heal(maxi(15, int(round(float(player.character_stats.max_health) * 0.30))))
		player.current_stamina = minf(player.max_stamina, player.current_stamina + player.max_stamina * 0.30)
	_move_player_to_south_start()
	if current_floor < MAX_FLOORS:
		start_floor(current_floor + 1)
	else:
		start_floor(1)


func _on_ascend_portal_interacted(_interactor: Node2D) -> void:
	ascend_to_next_floor()


func _on_tower_guide_interacted(_interactor: Node2D) -> void:
	_heal_player_full()
	var cps := get_available_checkpoints()
	var next_cp: int = 1
	if cps.size() > 1:
		var idx: int = cps.find(current_floor)
		next_cp = cps[(idx + 1) % cps.size()]
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if cps.size() > 1 and next_cp != current_floor:
		select_checkpoint_floor(next_cp)
		if eb and eb.has_signal("show_floating_text") and player:
			eb.show_floating_text.emit("Tower Guide: 100% HP/STA & Lompat ke Checkpoint F%d!" % next_cp, player.global_position + Vector2(0.0, -28.0), Color(0.56, 0.96, 1.0))
	elif eb and eb.has_signal("show_floating_text") and player:
		eb.show_floating_text.emit("Tower Guide: 100% HP/STA Pulih! Capai F4/F7 untuk buka Checkpoint.", player.global_position + Vector2(0.0, -28.0), Color(0.56, 0.96, 1.0))


func _heal_player_full() -> void:
	if player and player.character_stats:
		player.heal(player.character_stats.max_health)
		player.current_stamina = player.max_stamina


func _move_player_to_south_start() -> void:
	if player:
		player.global_position = Vector2(352.0, 424.0)


func _set_ascend_portal_active(active: bool) -> void:
	if not _ascend_portal:
		return
	_ascend_portal.is_interactable = active
	_ascend_portal.set_deferred("monitoring", active)
	_ascend_portal.set_deferred("monitorable", active)
	_ascend_portal.interaction_text = "★ Ulangi dari Lantai 1 [E]" if current_floor >= MAX_FLOORS else ("↑ Naik ke Lantai %d [E]" % (current_floor + 1))
	if _ascend_visual:
		_ascend_visual.visible = active


func _update_tower_banner() -> void:
	if not _tower_banner_label:
		return
	var cfg: Dictionary = FLOOR_CONFIGS[clampi(current_floor - 1, 0, FLOOR_CONFIGS.size() - 1)]
	var rem: int = get_remaining_enemy_count()
	if is_floor_cleared:
		_tower_banner_label.text = "ENDLESS SPIRE — F%d/10 (%s) • CLEAR! ↑ Portal Utara" % [current_floor, String(cfg["title"])]
		_tower_banner_label.add_theme_color_override("font_color", Color(0.46, 1.0, 0.64))
	else:
		_tower_banner_label.text = "ENDLESS SPIRE — F%d/10: %s  |  Sisa Musuh: %d" % [current_floor, String(cfg["title"]), rem]
		_tower_banner_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40) if bool(cfg.get("is_boss", false)) else Color(0.88, 0.94, 1.0))
