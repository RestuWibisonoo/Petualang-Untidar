class_name WorldBase
extends Node2D

## WorldBase.gd
## Base controller for all game levels and exploration zones.
## Manages TileMapLayers, Y-Sort entity containers, spawn points, and feedback.

@export var level_name: String = "Campus Zone"
@export var bgm_track_id: StringName = &""
@export var map_bounds: Rect2 = Rect2(-330.0, -250.0, 660.0, 500.0)
@export var clamp_camera_to_bounds: bool = false

@onready var ground_layer: TileMapLayer = get_node_or_null("GroundLayer") as TileMapLayer
@onready var wall_deco_layer: TileMapLayer = get_node_or_null("WallDecorationLayer") as TileMapLayer
@onready var y_sort_entities: Node2D = get_node_or_null("YSortEntities") as Node2D
@onready var overhead_layer: TileMapLayer = get_node_or_null("OverheadLayer") as TileMapLayer
@onready var world_boundaries: StaticBody2D = get_node_or_null("WorldBoundaries") as StaticBody2D
@onready var player: Player = get_node_or_null("YSortEntities/Player") as Player
@onready var spawn_points: Node2D = get_node_or_null("SpawnPoints") as Node2D
@onready var touch_controls: TouchControls = get_node_or_null("TouchControls") as TouchControls
@onready var prompt_label: Label = get_node_or_null("HUD/PromptLabel") as Label
@onready var title_label: Label = get_node_or_null("HUD/MarginContainer/HBoxContainer/VBoxLeft/TitleLabel") as Label
@onready var zone_label: Label = get_node_or_null("HUD/ZoneLabel") as Label
@onready var state_label: Label = get_node_or_null("HUD/MarginContainer/HBoxContainer/VBoxLeft/StateLabel") as Label
@onready var speed_label: Label = get_node_or_null("HUD/MarginContainer/HBoxContainer/VBoxLeft/SpeedLabel") as Label
@onready var facing_label: Label = get_node_or_null("HUD/MarginContainer/HBoxContainer/VBoxLeft/FacingLabel") as Label
@onready var pause_indicator: Label = get_node_or_null("HUD/MarginContainer/HBoxContainer/VBoxRight/PauseIndicator") as Label
@onready var info_dialog: InfoDialogPanel = get_node_or_null("HUD/InfoDialogPanel") as InfoDialogPanel

var gameplay_hud: GameplayHUD = null
var pause_menu_ui: PauseMenuUI = null
var settings_menu_ui: SettingsMenuUI = null
var game_over_ui: GameOverUI = null
var main_menu_ui: MainMenuUI = null
var victory_ui: VictoryUI = null
var intro_cutscene_ui: IntroCutsceneUI = null
var full_map_overlay: FullMapOverlay = null
var occlusion_fader: OcclusionFader = null
var pet_companion: PetCompanion = null
var mercenary_companion: MercenaryCompanion = null
var weather_overlay: WeatherOverlay = null
var bounty_board_ui: BountyBoardUI = null
var world_25d_stage: World25DStage = null


func _ready() -> void:
	print("=================================================")
	print("   PETUALANG UNTIDAR - LEVEL: %s" % level_name)
	print("=================================================")

	if title_label:
		title_label.text = "PETUALANG UNTIDAR - %s" % level_name.to_upper()
	if zone_label:
		zone_label.text = level_name

	_handle_spawn_point()

	if player and touch_controls:
		touch_controls.set_target_player(player)

	if player and player.interaction_component:
		player.interaction_component.target_changed.connect(_on_interaction_target_changed)

	# Ensure InfoDialogPanel exists in HUD
	if not info_dialog and has_node("HUD"):
		var panel_scene: PackedScene = load("res://scenes/ui/info_dialog_panel.tscn")
		if panel_scene:
			info_dialog = panel_scene.instantiate() as InfoDialogPanel
			$HUD.add_child(info_dialog)

	# Ensure InventoryUI exists in HUD
	if not get_node_or_null("HUD/InventoryUI") and has_node("HUD"):
		var inv_scene: PackedScene = load("res://scenes/ui/inventory_ui.tscn")
		if inv_scene:
			var inv_ui := inv_scene.instantiate()
			$HUD.add_child(inv_ui)

	# Ensure DialogueUI exists in HUD
	if not get_node_or_null("HUD/DialogueUI") and has_node("HUD"):
		var dia_scene: PackedScene = load("res://scenes/ui/dialogue_ui.tscn")
		if dia_scene:
			var dia_ui := dia_scene.instantiate()
			$HUD.add_child(dia_ui)

	# Ensure QuestUI exists in HUD
	if not get_node_or_null("HUD/QuestUI") and has_node("HUD"):
		var quest_scene: PackedScene = load("res://scenes/ui/quest_ui.tscn")
		if quest_scene:
			var quest_ui := quest_scene.instantiate()
			$HUD.add_child(quest_ui)

	# Ensure ShopUI exists in HUD
	if not get_node_or_null("HUD/ShopUI") and has_node("HUD"):
		var shop_scene: PackedScene = load("res://scenes/ui/shop_ui.tscn")
		if shop_scene:
			var shop_ui := shop_scene.instantiate()
			$HUD.add_child(shop_ui)

	# Ensure CharacterCustomizerUI exists in HUD
	if not get_node_or_null("HUD/CharacterCustomizerUI") and has_node("HUD"):
		var cust_scene: PackedScene = load("res://scenes/ui/character_customizer_ui.tscn")
		if cust_scene:
			var cust_ui := cust_scene.instantiate()
			$HUD.add_child(cust_ui)

	# Ensure ForgeUI exists in HUD
	if not get_node_or_null("HUD/ForgeUI") and has_node("HUD"):
		var forge_scene: PackedScene = load("res://scenes/ui/forge_ui.tscn")
		if forge_scene:
			var forge_ui := forge_scene.instantiate()
			$HUD.add_child(forge_ui)

	# Ensure BankStorageUI exists in HUD
	if not get_node_or_null("HUD/BankStorageUI") and has_node("HUD"):
		var bank_scene: PackedScene = load("res://scenes/ui/bank_storage_ui.tscn")
		if bank_scene:
			var bank_ui := bank_scene.instantiate()
			$HUD.add_child(bank_ui)

	# Ensure FastTravelUI exists in HUD
	if not get_node_or_null("HUD/FastTravelUI") and has_node("HUD"):
		var ft_scene: PackedScene = load("res://scenes/ui/fast_travel_ui.tscn")
		if ft_scene:
			var ft_ui := ft_scene.instantiate()
			$HUD.add_child(ft_ui)

	# Ensure KafraServiceUI exists in HUD
	if not get_node_or_null("HUD/KafraServiceUI") and has_node("HUD"):
		var kafra_ui := KafraServiceUI.new()
		kafra_ui.name = "KafraServiceUI"
		$HUD.add_child(kafra_ui)

	# Ensure PetUI & FishingMiniGameUI exist in HUD (Wave 16)
	if not get_node_or_null("HUD/PetUI") and has_node("HUD"):
		var pet_ui := PetUI.new()
		pet_ui.name = "PetUI"
		$HUD.add_child(pet_ui)
	if not get_node_or_null("HUD/FishingMiniGameUI") and has_node("HUD"):
		var fish_ui := FishingMiniGameUI.new()
		fish_ui.name = "FishingMiniGameUI"
		$HUD.add_child(fish_ui)
	if not get_node_or_null("HUD/CodexUI") and has_node("HUD"):
		var codex_ui := CodexUI.new()
		codex_ui.name = "CodexUI"
		$HUD.add_child(codex_ui)
	if has_node("HUD"):
		bounty_board_ui = get_node_or_null("HUD/BountyBoardUI") as BountyBoardUI
		if not bounty_board_ui:
			bounty_board_ui = BountyBoardUI.new()
			bounty_board_ui.name = "BountyBoardUI"
			$HUD.add_child(bounty_board_ui)

	# Ensure SkillTreeUI exists in HUD
	if not get_node_or_null("HUD/SkillTreeUI") and has_node("HUD"):
		var st_scene: PackedScene = load("res://scenes/ui/skill_tree_ui.tscn")
		if st_scene:
			var st_ui := st_scene.instantiate()
			$HUD.add_child(st_ui)

	# Ensure IntroCutsceneUI exists in HUD (5-Act Cinematic Intro & Replay)
	if has_node("HUD"):
		intro_cutscene_ui = get_node_or_null("HUD/IntroCutsceneUI") as IntroCutsceneUI
		if not intro_cutscene_ui:
			var intro_scene: PackedScene = load("res://scenes/ui/intro_cutscene_ui.tscn")
			if intro_scene:
				intro_cutscene_ui = intro_scene.instantiate() as IntroCutsceneUI
				$HUD.add_child(intro_cutscene_ui)

	# Ensure FullMapOverlay exists in HUD
	if has_node("HUD"):
		full_map_overlay = get_node_or_null("HUD/FullMapOverlay") as FullMapOverlay
		if not full_map_overlay:
			full_map_overlay = FullMapOverlay.new()
			full_map_overlay.name = "FullMapOverlay"
			$HUD.add_child(full_map_overlay)

	# Ensure Phase 7 UI systems exist in HUD (GameplayHUD, PauseMenuUI, SettingsMenuUI, GameOverUI, MainMenuUI)
	_setup_phase_7_ui()

	# Register all core & expansion quests into QuestManager (idempotent for older saves!)
	var qm := QuestManager.get_instance()
	if qm:
		for q_path in [
			"res://resources/quests/quest_first_steps.tres",
			"res://resources/quests/quest_kantin_special.tres",
			"res://resources/quests/quest_wilds_hunt.tres",
			"res://resources/quests/quest_frontier_patrol.tres",
			"res://resources/quests/quest_labyrinth_trial.tres",
			"res://resources/quests/quest_dungeon_boss.tres",
			"res://resources/quests/quest_ro_plains.tres",
			"res://resources/quests/quest_ro_forest.tres",
			"res://resources/quests/quest_ro_ruins.tres",
			"res://resources/quests/quest_ro_crypt.tres",
			"res://resources/quests/quest_ro_pyramid.tres",
		]:
			if ResourceLoader.exists(q_path):
				var q_res := load(q_path) as QuestData
				if q_res and not qm.get_quest_data(q_res.quest_id):
					qm.register_quest(q_res)

	# Apply any pending save-load or cross-scene session persistence from DataManager
	var data_mgr := get_node_or_null("/root/DataManager")
	if data_mgr and data_mgr.has_method("consume_pending_state_for_world"):
		data_mgr.consume_pending_state_for_world(self)
	if data_mgr and data_mgr.has_method("apply_appearance_to_player") and player:
		data_mgr.apply_appearance_to_player(player)

	# Auto-spawn / bind Classic RO PetCompanion & MercenaryCompanion in YSortEntities
	_setup_pet_companion()
	_setup_mercenary_companion()

	# Mount Hybrid 2.5D HD-2D Live Projection Stage (RO Classic 2002 x Eastward x CrossCode)
	_setup_world_25d_stage()

	# Announce area entry for exploration & labyrinth trial quest objectives + auto-discover Fast Travel waypoints
	var eb_area := get_node_or_null("/root/EventBus")
	var area_key: String = scene_file_path.get_file().get_basename() if not scene_file_path.is_empty() else name.to_snake_case()
	if WeatherOverlay.is_outdoor_zone(StringName(area_key)):
		weather_overlay = get_node_or_null("WeatherOverlay") as WeatherOverlay
		if not weather_overlay:
			weather_overlay = WeatherOverlay.new()
			weather_overlay.name = "WeatherOverlay"
			add_child(weather_overlay)
		weather_overlay.bind_zone(StringName(area_key))
	if eb_area and eb_area.has_signal("area_entered"):
		if not area_key.is_empty():
			eb_area.area_entered.emit(StringName(area_key))
	if data_mgr and data_mgr.has_method("discover_waypoint"):
		if area_key == "dungeon_frontier":
			data_mgr.discover_waypoint(&"dungeon_frontier", true)
		elif area_key == "untidar_wilds":
			data_mgr.discover_waypoint(&"untidar_wilds", true)
		elif area_key in ["field_greenwind_plains", "field_moonshade_forest", "field_sunscorch_ruins", "ro_dungeon_payon_crypt", "ro_dungeon_pyramid_vault", "endless_tower"]:
			data_mgr.discover_waypoint(StringName(area_key), true)

	if gameplay_hud and player:
		gameplay_hud.bind_player(player, self)
		if gameplay_hud.minimap_widget:
			gameplay_hud.minimap_widget.world_bounds = map_bounds
			gameplay_hud.minimap_widget.invalidate_static_cache()
	if full_map_overlay and player:
		full_map_overlay.bind_world(self, player, map_bounds, level_name)
		if clamp_camera_to_bounds:
			var cam := player.get_node_or_null("Camera2D") as Camera2D
			if cam:
				cam.limit_left = int(map_bounds.position.x)
				cam.limit_top = int(map_bounds.position.y)
				cam.limit_right = int(map_bounds.position.x + map_bounds.size.x)
				cam.limit_bottom = int(map_bounds.position.y + map_bounds.size.y)
		var legacy_debug := get_node_or_null("HUD/MarginContainer") as Control
		if legacy_debug:
			legacy_debug.visible = false
		var font_bold: Font = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
		var font_reg: Font = load("res://assets/fonts/untidar_pixel.ttf") as Font
		if zone_label:
			# Sleek Top-Center Auto-Fading Zone Arrival Banner (never collides with LeftActionDock!)
			zone_label.anchor_left = 0.5
			zone_label.anchor_right = 0.5
			zone_label.anchor_top = 0.0
			zone_label.anchor_bottom = 0.0
			zone_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
			zone_label.grow_vertical = Control.GROW_DIRECTION_END
			zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			zone_label.offset_left = 0.0
			zone_label.offset_right = 0.0
			zone_label.offset_top = 26.0
			zone_label.offset_bottom = 42.0
			zone_label.size = Vector2.ZERO
			zone_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			zone_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if font_bold:
				zone_label.add_theme_font_override("font", font_bold)
			zone_label.add_theme_font_size_override("font_size", 8)
			zone_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.66, 1.0))
			zone_label.add_theme_color_override("font_shadow_color", Color(0.04, 0.06, 0.12, 0.95))
			zone_label.add_theme_constant_override("shadow_offset_x", 1)
			zone_label.add_theme_constant_override("shadow_offset_y", 1)
			var zone_pill := StyleBoxFlat.new()
			zone_pill.bg_color = Color(0.05, 0.08, 0.16, 0.84)
			zone_pill.border_color = Color(0.88, 0.74, 0.36, 0.82)
			zone_pill.set_border_width_all(1)
			zone_pill.content_margin_left = 10.0
			zone_pill.content_margin_right = 10.0
			zone_pill.content_margin_top = 2.0
			zone_pill.content_margin_bottom = 2.0
			zone_label.add_theme_stylebox_override("normal", zone_pill)
			var z_min := zone_label.get_combined_minimum_size()
			var z_hw := ceilf(z_min.x * 0.5)
			zone_label.offset_left = -z_hw
			zone_label.offset_right = z_hw
			zone_label.modulate.a = 0.0
			if is_inside_tree():
				var z_tw := zone_label.create_tween()
				z_tw.tween_property(zone_label, "modulate:a", 1.0, 0.25)
				z_tw.tween_interval(2.35)
				z_tw.tween_property(zone_label, "modulate:a", 0.0, 0.45)
				z_tw.tween_callback(func() -> void:
					if zone_label and is_instance_valid(zone_label):
						zone_label.visible = false
				)
		if prompt_label:
			# Top-center interaction prompt pill so the bottom-center play area remains 100% unobstructed
			prompt_label.anchor_left = 0.5
			prompt_label.anchor_right = 0.5
			prompt_label.anchor_top = 0.0
			prompt_label.anchor_bottom = 0.0
			prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
			prompt_label.grow_vertical = Control.GROW_DIRECTION_END
			prompt_label.offset_left = 0.0
			prompt_label.offset_right = 0.0
			prompt_label.offset_top = 8.0
			prompt_label.offset_bottom = 24.0
			prompt_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if font_reg:
				prompt_label.add_theme_font_override("font", font_reg)
			prompt_label.add_theme_font_size_override("font_size", 8)
			prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.38, 1.0))
			prompt_label.add_theme_color_override("font_shadow_color", Color(0.04, 0.06, 0.12, 0.95))
			prompt_label.add_theme_constant_override("shadow_offset_x", 1)
			prompt_label.add_theme_constant_override("shadow_offset_y", 1)
			var prompt_pill := StyleBoxFlat.new()
			prompt_pill.bg_color = Color(0.06, 0.09, 0.18, 0.86)
			prompt_pill.border_color = Color(0.95, 0.82, 0.35, 0.88)
			prompt_pill.set_border_width_all(1)
			prompt_pill.content_margin_left = 8.0
			prompt_pill.content_margin_right = 8.0
			prompt_pill.content_margin_top = 3.0
			prompt_pill.content_margin_bottom = 3.0
			prompt_label.add_theme_stylebox_override("normal", prompt_pill)

	# Ensure LootSpawner exists in level
	if not get_node_or_null("LootSpawner"):
		var spawner := LootSpawner.new()
		spawner.name = "LootSpawner"
		add_child(spawner)

	# Mount lightweight OcclusionFader for automatic transparency behind buildings/trees/props
	occlusion_fader = get_node_or_null("OcclusionFader") as OcclusionFader
	if not occlusion_fader:
		occlusion_fader = OcclusionFader.new()
		occlusion_fader.name = "OcclusionFader"
		add_child(occlusion_fader)
	occlusion_fader.target_player = player

	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus:
		if event_bus.has_signal("show_floating_text"):
			event_bus.show_floating_text.connect(_on_show_floating_text)
		if event_bus.has_signal("info_panel_requested"):
			event_bus.info_panel_requested.connect(_on_info_panel_requested)
		if event_bus.has_signal("info_panel_closed"):
			event_bus.info_panel_closed.connect(_on_info_panel_closed)
		if event_bus.has_signal("damage_dealt"):
			event_bus.damage_dealt.connect(_on_damage_dealt_vfx)
		if event_bus.has_signal("player_leveled_up"):
			event_bus.player_leveled_up.connect(_on_player_leveled_up_vfx)

	var game_manager := get_node_or_null("/root/GameManager")
	if game_manager and "current_state" in game_manager:
		if game_manager.current_state == 0: # GameState.BOOT
			game_manager.change_state(2) # GameState.PLAYING

	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("set_level_bgm"):
		audio_mgr.set_level_bgm(_resolve_level_bgm_id())


func _process(_delta: float) -> void:
	if not player:
		return

	if state_label and player.state_machine:
		state_label.text = "State: %s" % String(player.state_machine.get_current_state_name()).to_upper()

	if speed_label:
		speed_label.text = "Speed: %.1f px/s" % player.velocity.length()

	if facing_label:
		facing_label.text = "Facing: %s" % String(player.get_facing_direction_name()).to_upper()

	if pause_indicator:
		var game_manager := get_node_or_null("/root/GameManager")
		if game_manager and game_manager.has_method("is_paused"):
			pause_indicator.visible = game_manager.is_paused()


func _setup_phase_7_ui() -> void:
	if not has_node("HUD"):
		return
	var hud_node := $HUD

	gameplay_hud = hud_node.get_node_or_null("GameplayHUD") as GameplayHUD
	if not gameplay_hud:
		var hud_scene: PackedScene = load("res://scenes/ui/gameplay_hud.tscn")
		if hud_scene:
			gameplay_hud = hud_scene.instantiate() as GameplayHUD
			hud_node.add_child(gameplay_hud)

	settings_menu_ui = hud_node.get_node_or_null("SettingsMenuUI") as SettingsMenuUI
	if not settings_menu_ui:
		var set_scene: PackedScene = load("res://scenes/ui/settings_menu_ui.tscn")
		if set_scene:
			settings_menu_ui = set_scene.instantiate() as SettingsMenuUI
			hud_node.add_child(settings_menu_ui)

	pause_menu_ui = hud_node.get_node_or_null("PauseMenuUI") as PauseMenuUI
	if not pause_menu_ui:
		var p_scene: PackedScene = load("res://scenes/ui/pause_menu_ui.tscn")
		if p_scene:
			pause_menu_ui = p_scene.instantiate() as PauseMenuUI
			hud_node.add_child(pause_menu_ui)
	if pause_menu_ui:
		pause_menu_ui.target_world = self
		if settings_menu_ui and not pause_menu_ui.settings_requested.is_connected(settings_menu_ui.open_menu):
			pause_menu_ui.settings_requested.connect(settings_menu_ui.open_menu)

	game_over_ui = hud_node.get_node_or_null("GameOverUI") as GameOverUI
	if not game_over_ui:
		var go_scene: PackedScene = load("res://scenes/ui/game_over_ui.tscn")
		if go_scene:
			game_over_ui = go_scene.instantiate() as GameOverUI
			hud_node.add_child(game_over_ui)

	main_menu_ui = hud_node.get_node_or_null("MainMenuUI") as MainMenuUI
	if not main_menu_ui:
		var mm_scene: PackedScene = load("res://scenes/ui/main_menu_ui.tscn")
		if mm_scene:
			main_menu_ui = mm_scene.instantiate() as MainMenuUI
			hud_node.add_child(main_menu_ui)
	if main_menu_ui:
		main_menu_ui.target_player = player
		if settings_menu_ui and not main_menu_ui.settings_requested.is_connected(settings_menu_ui.open_menu):
			main_menu_ui.settings_requested.connect(settings_menu_ui.open_menu)

	victory_ui = hud_node.get_node_or_null("VictoryUI") as VictoryUI
	if not victory_ui:
		var vic_scene: PackedScene = load("res://scenes/ui/victory_ui.tscn")
		if vic_scene:
			victory_ui = vic_scene.instantiate() as VictoryUI
			hud_node.add_child(victory_ui)


func _unhandled_input(event: InputEvent) -> void:
	if IntroCutsceneUI.is_any_open():
		return
	if info_dialog and info_dialog.is_open():
		return
	if FullMapOverlay.is_any_open():
		return
	if ShopUI.is_any_open():
		return
	if KafraServiceUI.is_any_open():
		return
	if BankStorageUI.is_any_open():
		return
	if SkillTreeUI.is_any_open():
		return
	if settings_menu_ui and settings_menu_ui.is_open():
		return
	if main_menu_ui and main_menu_ui.is_open():
		return
	if game_over_ui and game_over_ui.is_open():
		return
	if VictoryUI.is_any_open():
		return

	if event.is_action_pressed("pause"):
		var game_manager := get_node_or_null("/root/GameManager")
		if game_manager and game_manager.has_method("toggle_pause"):
			game_manager.toggle_pause()
		get_viewport().set_input_as_handled()


func _on_info_panel_requested(title: String, content: String) -> void:
	if info_dialog:
		info_dialog.open_panel(title, content)
		if prompt_label:
			prompt_label.visible = false
		if player:
			player.lock_gameplay_input(true)
			player.set_physics_process(false)


func _on_info_panel_closed() -> void:
	if player:
		player.set_physics_process(true)
		player.unlock_gameplay_input(0.14)


func _handle_spawn_point() -> void:
	if not player or not spawn_points:
		return

	var target_spawn_id: StringName = &""
	var scene_mgr := get_node_or_null("/root/SceneManager")
	if scene_mgr and scene_mgr.has_method("get_and_clear_spawn_point"):
		target_spawn_id = scene_mgr.get_and_clear_spawn_point()
	if target_spawn_id == &"":
		target_spawn_id = &"default"

	var spawn_node: Marker2D = null
	for child in spawn_points.get_children():
		if child is Marker2D:
			if child.name.to_lower() == String(target_spawn_id).to_lower():
				spawn_node = child
				break

	if not spawn_node and spawn_points.get_child_count() > 0:
		spawn_node = spawn_points.get_child(0) as Marker2D

	if spawn_node:
		player.global_position = spawn_node.global_position
		print("[WorldBase] Player spawned at '%s': %s" % [spawn_node.name, spawn_node.global_position])


func _on_interaction_target_changed(target: Interactable) -> void:
	if prompt_label:
		if target:
			prompt_label.text = "[E] %s" % target.get_interaction_text()
			var min_sz := prompt_label.get_combined_minimum_size()
			var half_w := ceilf(min_sz.x * 0.5)
			prompt_label.offset_left = -half_w
			prompt_label.offset_right = half_w
			prompt_label.offset_top = 8.0
			prompt_label.offset_bottom = 8.0 + ceilf(min_sz.y)
			prompt_label.visible = true
		else:
			prompt_label.visible = false


func _on_show_floating_text(text: String, world_pos: Vector2, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.top_level = true
	label.z_index = 20
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(80, 0)
	var jitter_x: float = roundf(randf_range(-7.0, 7.0))
	label.global_position = (world_pos + Vector2(-40.0 + jitter_x, -12.0)).round()
	var font_bold: Font = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if font_bold:
		label.add_theme_font_override("font", font_bold)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_font_size_override("font_size", 8)
	add_child(label)

	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 22.0, 0.72).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.45).set_delay(0.27)
	tween.tween_callback(label.queue_free)


func _resolve_level_bgm_id() -> StringName:
	if bgm_track_id != &"":
		return bgm_track_id
	var key := (level_name + " " + scene_file_path).to_lower()
	if key.contains("dungeon") or key.contains("labirin"):
		return &"dungeon_boss"
	if key.contains("arena") or key.contains("tempur") or key.contains("training") or key.contains("latihan"):
		return &"combat_arena"
	return &"campus"


func _on_damage_dealt_vfx(target: Node2D, _amount: int, is_critical: bool) -> void:
	if not target or not is_instance_valid(target) or not is_inside_tree():
		return
	var fx_pos: Vector2 = target.global_position + Vector2(0, -6)
	var spark_scale := Vector2(1.6, 1.6) if is_critical else Vector2(1.2, 1.2)
	var spark_tint := Color(1.0, 0.88, 0.32, 1.0) if is_critical else Color(1.0, 0.98, 0.92, 1.0)
	_spawn_4frame_vfx("res://assets/effects/hit_spark.png", fx_pos, 0.24 if is_critical else 0.20, spark_scale, spark_tint)
	_spawn_pixel_spark_burst(fx_pos, 7 if is_critical else 4, spark_tint)


func _on_player_leveled_up_vfx(_new_level: int, _stat_points: int) -> void:
	if not player or not is_instance_valid(player) or not is_inside_tree():
		return
	var pos: Vector2 = player.global_position
	_spawn_4frame_vfx("res://assets/effects/level_up_sparkle.png", pos + Vector2(0, -10), 0.55, Vector2(1.5, 1.5))

	# Iconic Ragnarok Online Golden Level-Up Light Pillar + Pixel Angel Halo Ring!
	var fx := Node2D.new()
	fx.name = "RoLevelUpPillarVFX"
	fx.global_position = pos
	fx.z_index = 16
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = add_mat

	var outer_pillar := ColorRect.new()
	outer_pillar.position = Vector2(-14.0, -110.0)
	outer_pillar.size = Vector2(28.0, 118.0)
	outer_pillar.color = Color(1.0, 0.86, 0.28, 0.44)
	outer_pillar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(outer_pillar)

	var inner_pillar := ColorRect.new()
	inner_pillar.position = Vector2(-6.0, -120.0)
	inner_pillar.size = Vector2(12.0, 128.0)
	inner_pillar.color = Color(1.0, 0.98, 0.72, 0.72)
	inner_pillar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(inner_pillar)

	var halo := Line2D.new()
	var hpts := PackedVector2Array()
	for i in range(20):
		var a: float = TAU * float(i) / 20.0
		hpts.append(Vector2(cos(a) * 16.0, sin(a) * 7.0 - 24.0))
	halo.points = hpts
	halo.closed = true
	halo.width = 2.2
	halo.default_color = Color(1.0, 0.94, 0.44, 0.96)
	fx.add_child(halo)
	add_child(fx)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(1.25, 1.05), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(halo, "position:y", -18.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, 0.48).set_delay(0.35)
	tw.chain().tween_callback(fx.queue_free)

	var eb := get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit("★ LEVEL UP! ★", pos + Vector2(0.0, -34.0), Color(1.0, 0.92, 0.28))


func _spawn_4frame_vfx(tex_path: String, world_pos: Vector2, duration: float, fx_scale: Vector2, tint: Color = Color.WHITE) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var tex := load(tex_path) as Texture2D
	if not tex:
		return
	var fx := Sprite2D.new()
	fx.texture = tex
	fx.hframes = 4
	fx.frame = 0
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.global_position = world_pos
	fx.scale = fx_scale
	fx.modulate = tint
	fx.z_index = 12
	add_child(fx)

	var tw := fx.create_tween()
	tw.tween_property(fx, "frame", 3, duration * 0.75)
	tw.parallel().tween_property(fx, "modulate:a", 0.0, duration)
	tw.tween_callback(fx.queue_free)


func _spawn_pixel_spark_burst(world_pos: Vector2, count: int, tint: Color) -> void:
	for i in range(count):
		var dot := ColorRect.new()
		dot.size = Vector2(2, 2)
		dot.color = tint if (i % 2 == 0) else Color.WHITE
		dot.top_level = true
		dot.z_index = 13
		dot.global_position = world_pos.round()
		add_child(dot)
		var angle: float = (TAU / float(count)) * float(i) + randf_range(-0.35, 0.35)
		var dist: float = randf_range(10.0, 22.0)
		var dest: Vector2 = (world_pos + Vector2(cos(angle), sin(angle)) * dist).round()
		var tw := dot.create_tween()
		tw.tween_property(dot, "global_position", dest, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(dot, "modulate:a", 0.0, 0.18)
		tw.tween_callback(dot.queue_free)


func _setup_pet_companion() -> void:
	if not player or not player.pet_manager:
		return
	var pm := player.pet_manager
	if not pm.active_pet_changed.is_connected(_on_active_pet_changed):
		pm.active_pet_changed.connect(_on_active_pet_changed)
	if not pm.pet_nickname_changed.is_connected(_on_pet_meta_changed):
		pm.pet_nickname_changed.connect(_on_pet_meta_changed)
	if not pm.pet_loyalty_changed.is_connected(_on_pet_loyalty_meta_changed):
		pm.pet_loyalty_changed.connect(_on_pet_loyalty_meta_changed)
	_sync_pet_companion_entity(pm.get_active_pet_id())


func _on_active_pet_changed(new_pet_id: StringName) -> void:
	_sync_pet_companion_entity(new_pet_id)


func _on_pet_meta_changed(_pid: StringName, _nick: String) -> void:
	if pet_companion and is_instance_valid(pet_companion):
		pet_companion._refresh_appearance()


func _on_pet_loyalty_meta_changed(_pid: StringName, _lv: int, _tier: String) -> void:
	if pet_companion and is_instance_valid(pet_companion):
		pet_companion._refresh_appearance()


func _sync_pet_companion_entity(active_pet_id: StringName) -> void:
	if active_pet_id == &"":
		if pet_companion and is_instance_valid(pet_companion):
			pet_companion.queue_free()
			pet_companion = null
		return
	if not player or not is_instance_valid(player):
		return
	var host: Node = y_sort_entities if y_sort_entities else self
	if not pet_companion or not is_instance_valid(pet_companion):
		pet_companion = PetCompanion.new()
		host.add_child(pet_companion)
		pet_companion.bind_to_player(player, active_pet_id)
	else:
		pet_companion.set_pet_type(active_pet_id)


func _setup_mercenary_companion() -> void:
	if not player or not player.mercenary_manager:
		return
	var mm := player.mercenary_manager
	if not mm.active_mercenary_changed.is_connected(_on_active_mercenary_changed):
		mm.active_mercenary_changed.connect(_on_active_mercenary_changed)
	_sync_mercenary_companion_entity(mm.get_active_mercenary_id())


func _on_active_mercenary_changed(new_merc_id: StringName) -> void:
	_sync_mercenary_companion_entity(new_merc_id)


func _sync_mercenary_companion_entity(active_merc_id: StringName) -> void:
	if active_merc_id == &"":
		if mercenary_companion and is_instance_valid(mercenary_companion):
			mercenary_companion.queue_free()
			mercenary_companion = null
		return
	if not player or not is_instance_valid(player):
		return
	var host: Node = y_sort_entities if y_sort_entities else self
	if not mercenary_companion or not is_instance_valid(mercenary_companion):
		mercenary_companion = MercenaryCompanion.new()
		host.add_child(mercenary_companion)
		mercenary_companion.bind_to_player(player, active_merc_id)
	else:
		mercenary_companion.set_mercenary_type(active_merc_id)


func _setup_world_25d_stage() -> void:
	# Hide legacy 2D debug header labels unconditionally for clean editorial presentation
	var legacy_debug := get_node_or_null("HUD/MarginContainer") as Control
	if legacy_debug:
		legacy_debug.visible = false
	if zone_label:
		zone_label.visible = false
	if world_25d_stage and is_instance_valid(world_25d_stage):
		return
	world_25d_stage = World25DStage.new()
	world_25d_stage.name = "World25DStage"
	add_child(world_25d_stage)
	world_25d_stage.bind_world(self)
