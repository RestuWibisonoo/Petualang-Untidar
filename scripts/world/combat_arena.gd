class_name CombatArena
extends WorldBase

## CombatArena.gd
## Dedicated combat arena featuring initial training slimes (for Quest 1 & Phase 4/6 tests),
## atmospheric braziers, and a replayable 3-Wave Survival Trial Altar!

signal wave_trial_started
signal wave_started(wave_number: int, enemy_count: int)
signal wave_trial_completed(reward_gold: int, reward_exp: int, reward_gp: int)

const BASE_ENEMY_SCENE: PackedScene = preload("res://scenes/enemy/base_enemy.tscn")
const SLIME_LOOT: LootTable = preload("res://resources/enemies/dummy_slime_loot.tres")
const WILD_LOOT: LootTable = preload("res://resources/enemies/wild_charger_loot.tres")

const TRIAL_REWARD_GOLD: int = 120
const TRIAL_REWARD_EXP: int = 180
const TRIAL_REWARD_GP: int = 75

@onready var enemy_count_label: Label = get_node_or_null("HUD/MarginContainer/HBoxContainer/VBoxRight/EnemyCountLabel") as Label
@onready var player_hp_label: Label = get_node_or_null("HUD/MarginContainer/HBoxContainer/VBoxLeft/PlayerHPLabel") as Label

var _brazier_glows: Array[Sprite2D] = []
var _flicker_time: float = 0.0

var _trial_altar: StaticBody2D = null
var _trial_interactable: Interactable = null
var _trial_aura: Polygon2D = null
var _wave_banner: PanelContainer = null
var _wave_banner_label: Label = null

var _trial_active: bool = false
var _current_wave: int = 0
var _wave_enemies: Array[BaseEnemy] = []
var _next_wave_scheduled: bool = false


func _ready() -> void:
	level_name = "Arena Latihan Tempur Untidar"
	super._ready()
	_cache_brazier_glows()
	_setup_wave_trial_altar()
	_setup_wave_banner()

	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus and event_bus.has_signal("enemy_defeated"):
		event_bus.enemy_defeated.connect(_on_enemy_defeated)


func _cache_brazier_glows() -> void:
	var props := get_node_or_null("YSortEntities/ArenaProps")
	if not props:
		return
	for ch in props.get_children():
		var g := ch.get_node_or_null("Glow") as Sprite2D
		if g:
			_brazier_glows.append(g)


func _setup_wave_trial_altar() -> void:
	var inter_parent := get_node_or_null("YSortEntities/Interactables") as Node2D
	if not inter_parent:
		inter_parent = y_sort_entities
	if not inter_parent or inter_parent.get_node_or_null("WaveTrialAltar"):
		return

	_trial_altar = StaticBody2D.new()
	_trial_altar.name = "WaveTrialAltar"
	_trial_altar.position = Vector2(-124.0, 26.0)
	_trial_altar.y_sort_enabled = true
	_trial_altar.collision_layer = 1
	_trial_altar.collision_mask = 0

	# Subtle golden battle rune under pedestal
	_trial_aura = Polygon2D.new()
	_trial_aura.name = "TrialAura"
	_trial_aura.color = Color(1.0, 0.62, 0.20, 0.42)
	var pts := PackedVector2Array()
	for i in range(14):
		var a: float = TAU * float(i) / 14.0
		pts.append(Vector2(cos(a) * 14.0, sin(a) * 8.0 + 4.0))
	_trial_aura.polygon = pts
	_trial_altar.add_child(_trial_aura)

	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/objects/training_pedestal.png"):
		spr.texture = load("res://assets/objects/training_pedestal.png") as Texture2D
	spr.offset = Vector2(0.0, -4.0)
	spr.modulate = Color(1.0, 0.78, 0.42, 1.0)
	_trial_altar.add_child(spr)

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18.0, 12.0)
	col.shape = rect
	col.position = Vector2(0.0, 4.5 - 6.0)
	_trial_altar.add_child(col)

	_trial_interactable = Interactable.new()
	_trial_interactable.name = "Interactable"
	_trial_interactable.collision_layer = 128
	_trial_interactable.collision_mask = 0
	_trial_interactable.interaction_text = "Mulai Tantangan 3 Gelombang"
	var icol := CollisionShape2D.new()
	var icir := CircleShape2D.new()
	icir.radius = 28.0
	icol.shape = icir
	_trial_interactable.add_child(icol)
	_trial_interactable.interacted.connect(_on_trial_altar_interacted)
	_trial_altar.add_child(_trial_interactable)

	var lbl := Label.new()
	lbl.name = "TrialLabel"
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.custom_minimum_size = Vector2(96.0, 0.0)
	lbl.position = Vector2(-48.0, -28.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if fcmp:
		lbl.add_theme_font_override("font", fcmp)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.05, 0.04))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.text = "Ujian 3 Wave"
	_trial_altar.add_child(lbl)

	inter_parent.add_child(_trial_altar)


func _setup_wave_banner() -> void:
	var hud_node := get_node_or_null("HUD")
	if not hud_node:
		return
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_wave_banner = PanelContainer.new()
	_wave_banner.name = "WaveTrialBanner"
	_wave_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner.anchor_left = 0.5
	_wave_banner.anchor_right = 0.5
	_wave_banner.anchor_top = 0.0
	_wave_banner.anchor_bottom = 0.0
	_wave_banner.offset_left = -96.0
	_wave_banner.offset_right = 96.0
	_wave_banner.offset_top = 28.0
	_wave_banner.offset_bottom = 46.0
	_wave_banner.visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.07, 0.05, 0.90)
	sb.border_color = Color(1.0, 0.68, 0.24, 0.96)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	_wave_banner.add_theme_stylebox_override("panel", sb)

	_wave_banner_label = Label.new()
	_wave_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		_wave_banner_label.add_theme_font_override("font", font_bold)
	_wave_banner_label.add_theme_font_size_override("font_size", 8)
	_wave_banner_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	_wave_banner.add_child(_wave_banner_label)
	hud_node.add_child(_wave_banner)


func _on_trial_altar_interacted(_actor: Node) -> void:
	start_wave_trial()


func is_wave_trial_active() -> bool:
	return _trial_active


func get_current_wave() -> int:
	return _current_wave


func start_wave_trial() -> bool:
	if _trial_active:
		return false
	_trial_active = true
	_current_wave = 0
	_next_wave_scheduled = false
	_wave_enemies.clear()
	if _trial_interactable:
		_trial_interactable.is_interactable = false
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"boss_slam", 0.08)
	wave_trial_started.emit()
	_spawn_wave(1)
	return true


func _spawn_wave(wave_num: int) -> void:
	_current_wave = wave_num
	_next_wave_scheduled = false
	_wave_enemies.clear()

	var host: Node2D = y_sort_entities if y_sort_entities else self
	var specs: Array[Dictionary] = []
	match wave_num:
		1:
			specs = [
				{"kind": &"slime", "pos": Vector2(-78.0, -34.0)},
				{"kind": &"slime", "pos": Vector2(78.0, -34.0)},
			]
		2:
			specs = [
				{"kind": &"slime", "pos": Vector2(-84.0, -24.0)},
				{"kind": &"slime", "pos": Vector2(84.0, -24.0)},
				{"kind": &"spitter", "pos": Vector2(0.0, -76.0)},
			]
		_:
			specs = [
				{"kind": &"charger", "pos": Vector2(0.0, -74.0)},
				{"kind": &"spitter", "pos": Vector2(-88.0, -54.0)},
				{"kind": &"spitter", "pos": Vector2(88.0, -54.0)},
			]

	for i in range(specs.size()):
		var sp: Dictionary = specs[i]
		var kind: StringName = sp["kind"] as StringName
		var spawn_pos: Vector2 = sp["pos"] as Vector2
		var e: BaseEnemy = null
		if kind == &"spitter":
			var node := CharacterBody2D.new()
			node.set_script(load("res://scripts/enemy/spitter_slime.gd"))
			node.name = "TrialSpitter_W%d_%d" % [wave_num, i]
			node.position = spawn_pos
			node.set("enemy_id", StringName("trial_spitter_w%d_%d" % [wave_num, i]))
			node.set("enemy_type_id", &"spitter_slime")
			node.set("loot_table", SLIME_LOOT)
			node.set("patrol_enabled", false)
			node.set("aggro_radius", 260.0)
			node.set("deaggro_radius", 340.0)
			host.add_child(node)
			e = node as BaseEnemy
		elif kind == &"charger":
			var node := CharacterBody2D.new()
			node.set_script(load("res://scripts/enemy/wild_charger.gd"))
			node.name = "TrialCharger_W%d_%d" % [wave_num, i]
			node.position = spawn_pos
			node.set("enemy_id", StringName("trial_charger_w%d_%d" % [wave_num, i]))
			node.set("enemy_type_id", &"wild_charger")
			node.set("loot_table", WILD_LOOT)
			node.set("aggro_radius", 260.0)
			node.set("deaggro_radius", 340.0)
			host.add_child(node)
			e = node as BaseEnemy
		else:
			var inst := BASE_ENEMY_SCENE.instantiate() as BaseEnemy
			inst.name = "TrialSlime_W%d_%d" % [wave_num, i]
			inst.position = spawn_pos
			inst.enemy_id = StringName("trial_slime_w%d_%d" % [wave_num, i])
			inst.enemy_type_id = &"dummy_slime"
			inst.enemy_name = "Slime Ujian"
			inst.loot_table = SLIME_LOOT
			inst.patrol_enabled = false
			inst.aggro_radius = 260.0
			inst.deaggro_radius = 340.0
			host.add_child(inst)
			e = inst

		if e:
			_wave_enemies.append(e)
			if not e.defeated.is_connected(_on_trial_enemy_defeated):
				e.defeated.connect(_on_trial_enemy_defeated)

	_refresh_wave_banner()
	var eb := get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("show_floating_text") and player and is_instance_valid(player):
		eb.show_floating_text.emit("GELOMBANG %d / 3 DIMULAI!" % wave_num, player.global_position + Vector2(0.0, -28.0), Color(1.0, 0.84, 0.30))
	wave_started.emit(wave_num, _wave_enemies.size())


func _on_trial_enemy_defeated(_enemy_id: StringName, _pos: Vector2) -> void:
	if not _trial_active:
		return
	var alive: int = _count_living_wave_enemies()
	_refresh_wave_banner()
	if alive <= 0 and not _next_wave_scheduled:
		if _current_wave < 3:
			_next_wave_scheduled = true
			if _wave_banner_label:
				_wave_banner_label.text = "GELOMBANG %d SELESAI! Siap..." % _current_wave
			if is_inside_tree():
				var tw := create_tween()
				tw.tween_interval(1.1)
				tw.tween_callback(func() -> void:
					if _trial_active and is_inside_tree():
						_spawn_wave(_current_wave + 1)
				)
		else:
			_complete_wave_trial()


func _count_living_wave_enemies() -> int:
	var alive: int = 0
	for e in _wave_enemies:
		if e and is_instance_valid(e) and not e.is_dead:
			alive += 1
	return alive


func _refresh_wave_banner() -> void:
	if not _wave_banner or not _wave_banner_label:
		return
	_wave_banner.visible = _trial_active
	if _trial_active:
		_wave_banner_label.text = "UJIAN WAVE %d/3  •  Sisa Musuh: %d" % [_current_wave, _count_living_wave_enemies()]


func _complete_wave_trial() -> void:
	_trial_active = false
	_next_wave_scheduled = false
	_wave_enemies.clear()
	if _wave_banner:
		_wave_banner.visible = false
	if _trial_interactable:
		_trial_interactable.is_interactable = true
		_trial_interactable.interaction_text = "Ulangi Tantangan 3 Gelombang"

	var stats: CharacterStats = player.character_stats if (player and player.character_stats) else CharacterStats.get_default()
	if stats:
		stats.add_gold(TRIAL_REWARD_GOLD)
		stats.add_experience(TRIAL_REWARD_EXP)
		stats.add_guild_points(TRIAL_REWARD_GP, true)

	# Grant Skill Book: Vampiric Edge on first clear (if not yet learned or owned)
	var dm := get_node_or_null("/root/DataManager")
	var inv: InventoryManager = player.inventory_manager if (player and player.inventory_manager) else InventoryManager.get_default()
	var csm: ClassSkillManager = player.class_skill_manager if (player and player.class_skill_manager) else ClassSkillManager.get_default()
	var got_book: bool = false
	if dm and dm.has_method("resolve_item_resource") and inv:
		var already_has: bool = inv.has_item(&"book_vampiric_edge") or (csm != null and csm.is_skill_learned(&"vampiric_edge"))
		if not already_has:
			var book_res: ItemData = dm.resolve_item_resource(&"book_vampiric_edge")
			if book_res and inv.add_item(book_res, 1) > 0:
				got_book = true

	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"level_up", 0.04)
	var eb := get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("show_floating_text") and player and is_instance_valid(player):
		var bonus_book_txt: String = " + Grimoire: Vampiric Edge!" if got_book else ""
		eb.show_floating_text.emit(
			"UJIAN 3 WAVE TUNTAS! +%d Koin +%d EXP +%d GP%s" % [TRIAL_REWARD_GOLD, TRIAL_REWARD_EXP, TRIAL_REWARD_GP, bonus_book_txt],
			player.global_position + Vector2(0.0, -30.0),
			Color(1.0, 0.90, 0.34)
		)
	wave_trial_completed.emit(TRIAL_REWARD_GOLD, TRIAL_REWARD_EXP, TRIAL_REWARD_GP)


func _process(delta: float) -> void:
	super._process(delta)
	_update_combat_hud()
	_flicker_time += delta * 5.2
	for i in range(_brazier_glows.size()):
		var g := _brazier_glows[i]
		if g and is_instance_valid(g):
			var wave: float = sin(_flicker_time + float(i) * 1.4) * 0.08
			g.scale = Vector2(1.42 + wave, 1.42 + wave)
			g.modulate.a = 0.48 + wave * 0.8
	if _trial_aura and is_instance_valid(_trial_aura):
		var pulse: float = 1.0 + sin(_flicker_time * 0.85) * 0.08
		_trial_aura.scale = Vector2(pulse, pulse)
		_trial_aura.visible = not _trial_active


func _update_combat_hud() -> void:
	if player and player.health_component and player_hp_label:
		player_hp_label.text = "Player HP: %d / %d" % [player.health_component.current_health, player.health_component.max_health]

	if enemy_count_label and is_inside_tree():
		var enemies := get_tree().get_nodes_in_group(&"enemy")
		var living_count: int = 0
		for e in enemies:
			if e is BaseEnemy and not (e as BaseEnemy).is_dead:
				living_count += 1
		enemy_count_label.text = "Musuh Aktif: %d" % living_count


func _on_enemy_defeated(enemy_id: StringName) -> void:
	print("[CombatArena] Musuh dikalahkan: %s" % enemy_id)
	_update_combat_hud()
