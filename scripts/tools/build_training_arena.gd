extends SceneTree

## build_training_arena.gd
## Builds resources/tilesets/training_arena_tileset.tres and scenes/world/training_arena.tscn
## Clean, spacious 40x26 tile (640x416 px) Combat Training Dojo with:
## - Inner tatami sparring ring + spacing grid markers
## - 4 strategic dojo pillars for spacing/dash/knockback testing
## - Static auto-reset TrainingDummy (west) & telegraphed SparringEnemy spawn (east)
## - 3 interactive training control pedestals (Heal/Reset, Respawn, Mode)
## - South Exit Door back to Kampus Tuguran UNTIDAR

const TILESET_PNG := "res://assets/tilesets/training_arena_tileset.png"
const TILESET_RES := "res://resources/tilesets/training_arena_tileset.tres"
const OUT_SCENE := "res://scenes/world/training_arena.tscn"
const PLAYER_SCENE := "res://scenes/player/player.tscn"
const DOOR_SCENE := "res://scenes/objects/door.tscn"
const TOUCH_SCENE := "res://scenes/ui/touch_controls.tscn"

const MAP_W := 40
const MAP_H := 26
const TILE_SZ := 16


func _init() -> void:
	var ts := _build_tileset()
	_build_arena_scene(ts)
	quit(0)


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE_SZ, TILE_SZ)
	var src := TileSetAtlasSource.new()
	src.texture = load(TILESET_PNG) as Texture2D
	src.texture_region_size = Vector2i(TILE_SZ, TILE_SZ)
	for col in range(8):
		src.create_tile(Vector2i(col, 0))
	ts.add_source(src, 0)
	ResourceSaver.save(ts, TILESET_RES)
	print("[TrainingBuilder] Saved tileset -> %s" % TILESET_RES)
	return load(TILESET_RES) as TileSet


func _add_pillar(parent: Node, owner_root: Node, node_name: String, pos: Vector2) -> void:
	# training_pillar.png: 28x48, solid_y_bot=44 (bot_from_center=+20). orig_off=-18 -> solid_base=+2 -> shift=+8
	var shift: float = 8.0
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = Vector2(pos.x, pos.y - shift)
	body.y_sort_enabled = true
	body.collision_layer = 1
	body.collision_mask = 0

	parent.add_child(body)
	body.owner = owner_root

	var sp := Sprite2D.new()
	sp.name = "Sprite2D"
	sp.texture = load("res://assets/objects/training_pillar.png") as Texture2D
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.offset = Vector2(0, -18.0 + shift)
	body.add_child(sp)
	sp.owner = owner_root

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(22, 14)
	col.shape = sh
	col.position = Vector2(0, 4.5 - 7.0)
	body.add_child(col)
	col.owner = owner_root


func _add_pedestal(parent: Node, owner_root: Node, node_name: String, pos: Vector2, label_txt: String, prompt_txt: String, tint: Color) -> void:
	# training_pedestal.png: 24x28, solid_y_bot=25 (bot_from_center=+11). orig_off=-10 -> solid_base=+1 -> shift=+9
	var shift: float = 9.0
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = Vector2(pos.x, pos.y - shift)
	body.y_sort_enabled = true
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	body.owner = owner_root

	var sp := Sprite2D.new()
	sp.name = "Sprite2D"
	sp.texture = load("res://assets/objects/training_pedestal.png") as Texture2D
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.offset = Vector2(0, -10.0 + shift)
	sp.modulate = tint
	body.add_child(sp)
	sp.owner = owner_root

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(18, 12)
	col.shape = sh
	col.position = Vector2(0, 4.5 - 6.0)
	body.add_child(col)
	col.owner = owner_root

	var inter := Interactable.new()
	inter.name = "Interactable"
	inter.collision_layer = 128
	inter.collision_mask = 0
	inter.interaction_text = prompt_txt
	body.add_child(inter)
	inter.owner = owner_root

	var icol := CollisionShape2D.new()
	var icir := CircleShape2D.new()
	icir.radius = 28.0
	icol.shape = icir
	icol.position = Vector2(0, shift)
	inter.add_child(icol)
	icol.owner = owner_root

	var lbl := Label.new()
	lbl.name = "TagLabel"
	lbl.text = label_txt
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-46, 6.0 + shift)
	lbl.custom_minimum_size = Vector2(92, 0)
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if font_cmp:
		lbl.add_theme_font_override("font", font_cmp)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", tint.lightened(0.25))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.12, 1.0))
	lbl.add_theme_constant_override("outline_size", 2)
	body.add_child(lbl)
	lbl.owner = owner_root


func _build_arena_scene(ts: TileSet) -> void:
	var root := Node2D.new()
	root.name = "TrainingArena"
	root.set_script(load("res://scripts/world/training_arena.gd"))
	root.set("level_name", "Arena Training Combat")
	root.set("bgm_track_id", &"combat_arena")
	root.set("map_bounds", Rect2(0.0, 0.0, float(MAP_W * TILE_SZ), float(MAP_H * TILE_SZ)))

	# 1. GroundLayer
	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(ground)
	ground.owner = root

	for y in range(MAP_H):
		for x in range(MAP_W):
			if y == 0:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(7, 0))
			elif y == MAP_H - 1 and (x == 19 or x == 20):
				# Carved doorway breach in south stone wall for interior exit
				ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
			elif y == 1 or y == MAP_H - 1 or x == 0 or x == MAP_W - 1:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(6, 0))
			elif x >= 8 and x <= 31 and y >= 7 and y <= 20:
				# Inner dojo sparring ring!
				if x == 8 or x == 31 or y == 7 or y == 20:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(4, 0))
				elif (x == 19 or x == 20) and (y == 13 or y == 14):
					ground.set_cell(Vector2i(x, y), 0, Vector2i(5, 0))
				else:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 0))
			elif x % 4 == 0 and y % 4 == 0:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(2, 0))
			else:
				var var_t := Vector2i(1, 0) if ((x + y) % 3 == 0) else Vector2i(0, 0)
				ground.set_cell(Vector2i(x, y), 0, var_t)

	# 2. YSortEntities
	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	# Player
	var pl_scene: PackedScene = load(PLAYER_SCENE)
	var player := pl_scene.instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(320.0, 292.0)
	y_sort.add_child(player)
	player.owner = root

	# Static Training Dummy (West side of inner ring!)
	var dummy := CharacterBody2D.new()
	dummy.name = "TrainingDummy"
	dummy.set_script(load("res://scripts/enemy/training_dummy.gd"))
	dummy.position = Vector2(208.0, 224.0)
	y_sort.add_child(dummy)
	dummy.owner = root

	# 4 Strategic Dojo Pillars (corner anchors outside inner sparring ring for spacing/dash cover!)
	var props := Node2D.new()
	props.name = "ArenaProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	_add_pillar(props, root, "PillarNW", Vector2(96.0, 112.0))
	_add_pillar(props, root, "PillarNE", Vector2(544.0, 112.0))
	_add_pillar(props, root, "PillarSW", Vector2(96.0, 336.0))
	_add_pillar(props, root, "PillarSE", Vector2(544.0, 336.0))

	# 3 Practical Interactive Training Control Pedestals (North gallery!)
	var interactables := Node2D.new()
	interactables.name = "Interactables"
	interactables.y_sort_enabled = true
	y_sort.add_child(interactables)
	interactables.owner = root

	_add_pedestal(interactables, root, "PedestalHeal", Vector2(252.0, 82.0), "RESET [F1]", "Reset HP, Stamina & Dummy [F1]", Color(0.55, 1.0, 0.72))
	_add_pedestal(interactables, root, "PedestalRespawn", Vector2(336.0, 82.0), "RESPAWN [F2]", "Respawn Sparring Bot [F2]", Color(1.0, 0.86, 0.45))
	_add_pedestal(interactables, root, "PedestalMode", Vector2(420.0, 82.0), "MODE [F3]", "Ganti Mode AI Latihan [F3]", Color(0.84, 0.68, 1.0))

	# South Exit Portal back to Kampus Tuguran UNTIDAR (Interior Exit Wall Breach)
	var door_scene: PackedScene = load(DOOR_SCENE)
	var exit_door := door_scene.instantiate() as Node2D
	exit_door.name = "ArenaExitDoor"
	exit_door.position = Vector2(320.0, 400.0)
	exit_door.set("target_scene_path", "res://scenes/world/campus_tuguran.tscn")
	exit_door.set("target_spawn_id", &"from_training")
	exit_door.set("door_label", "Kembali ke Kampus Tuguran")
	exit_door.set("hide_visual_sprite", false)
	exit_door.set("is_interior_exit", true)
	interactables.add_child(exit_door)
	exit_door.owner = root

	# 3. WorldBoundaries (solid perimeter walls)
	var bounds := StaticBody2D.new()
	bounds.name = "WorldBoundaries"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	root.add_child(bounds)
	bounds.owner = root

	var map_w_px: float = float(MAP_W * TILE_SZ)
	var map_h_px: float = float(MAP_H * TILE_SZ)
	var walls := [
		["Top", Vector2(map_w_px * 0.5, 16.0), Vector2(map_w_px, 32.0)],
		["Bottom", Vector2(map_w_px * 0.5, map_h_px - 8.0), Vector2(map_w_px, 16.0)],
		["Left", Vector2(8.0, map_h_px * 0.5), Vector2(16.0, map_h_px)],
		["Right", Vector2(map_w_px - 8.0, map_h_px * 0.5), Vector2(16.0, map_h_px)],
	]
	for spec in walls:
		var c := CollisionShape2D.new()
		c.name = spec[0]
		c.position = spec[1]
		var s := RectangleShape2D.new()
		s.size = spec[2]
		c.shape = s
		bounds.add_child(c)
		c.owner = root

	# 4. SpawnPoints
	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	root.add_child(spawns)
	spawns.owner = root

	for sp_spec in [["default", Vector2(320.0, 296.0)], ["from_campus", Vector2(320.0, 354.0)]]:
		var m := Marker2D.new()
		m.name = sp_spec[0]
		m.position = sp_spec[1]
		spawns.add_child(m)
		m.owner = root

	# 5. HUD CanvasLayer (WorldBase attaches GameplayHUD, DialogueUI, PauseMenuUI, etc.)
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	root.add_child(hud)
	hud.owner = root

	var zone_lbl := Label.new()
	zone_lbl.name = "ZoneLabel"
	zone_lbl.text = "Arena Training Combat"
	hud.add_child(zone_lbl)
	zone_lbl.owner = root

	var prompt_lbl := Label.new()
	prompt_lbl.name = "PromptLabel"
	prompt_lbl.visible = false
	hud.add_child(prompt_lbl)
	prompt_lbl.owner = root

	var touch_scene: PackedScene = load(TOUCH_SCENE)
	var touch := touch_scene.instantiate()
	touch.name = "TouchControls"
	root.add_child(touch)
	touch.owner = root

	# Camera limits cleanly framing the 640x416 Dojo
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.limit_left = 0
		cam.limit_top = 0
		cam.limit_right = int(map_w_px)
		cam.limit_bottom = int(map_h_px)

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, OUT_SCENE)
	root.free()
	print("[TrainingBuilder] Saved %s -> err=%d" % [OUT_SCENE, err])
