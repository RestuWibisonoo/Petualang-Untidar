class_name CodexUI
extends CanvasLayer

## CodexUI.gd
## Interactive Monster Bestiary, 21-Card Album & Endless Spire Profile Codex [B] (640x360).
## Tab 0: Bestiary Monster (27+ Monsters & MVPs, element/weakness, live kill counts & drops)
## Tab 1: Album Kartu (21 Monster Cards + live Permanent Codex Milestone Bonuses)
## Tab 2: Endless Spire & Profil (Best Floor, Total Clears, 6 MVP Checklist, Pets & Mercenaries)

signal codex_opened
signal codex_closed
signal tab_changed(tab_index: int)

const BESTIARY_ENTRIES: Array[Dictionary] = [
	{"id": &"slime", "name": "Slime Kampus", "lv": 1, "elem": &"water", "habitat": "Arena & Lembah", "drops": "Slime Jelly", "sheet": ""},
	{"id": &"spitter_slime", "name": "Spitter Slime", "lv": 3, "elem": &"water", "habitat": "Lembah & Dungeon", "drops": "Slime Jelly", "sheet": ""},
	{"id": &"wild_charger", "name": "Wild Boar Charger", "lv": 4, "elem": &"earth", "habitat": "Lembah Terbuka", "drops": "Wild Fang", "sheet": ""},
	{"id": &"dungeon_sentinel", "name": "Dungeon Sentinel", "lv": 7, "elem": &"neutral", "habitat": "Dungeon Lantai 2", "drops": "Crystal Core, Skill Book", "sheet": ""},
	{"id": &"boss_gorgon", "name": "Gorgon Guardian [BOSS]", "lv": 10, "elem": &"earth", "habitat": "Ruang Boss Labirin", "drops": "Crystal Core, Skill Book", "sheet": ""},
	{"id": &"meadow_poring", "name": "Meadow Blob", "lv": 2, "elem": &"water", "habitat": "Greenwind Plains", "drops": "Clover, Meadow Blob Card", "sheet": "res://assets/enemies/ro/meadow_poring.png"},
	{"id": &"fluffy_hopper", "name": "Fluffy Hopper", "lv": 3, "elem": &"earth", "habitat": "Greenwind Plains", "drops": "Clover, Fluffy Hopper Card", "sheet": "res://assets/enemies/ro/fluffy_hopper.png"},
	{"id": &"silk_larva", "name": "Silk Larva", "lv": 3, "elem": &"earth", "habitat": "Greenwind Plains", "drops": "Silk Larva Card", "sheet": "res://assets/enemies/ro/silk_larva.png"},
	{"id": &"bard_cricket", "name": "Meadow Cricket", "lv": 4, "elem": &"wind", "habitat": "Greenwind Plains", "drops": "Fly Wing, Cricket Card", "sheet": "res://assets/enemies/ro/bard_cricket.png"},
	{"id": &"king_poring_mvp", "name": "King Poring [MVP]", "lv": 8, "elem": &"water", "habitat": "Greenwind / Spire F3", "drops": "King Poring Card, Poring Egg", "sheet": "res://assets/enemies/ro/king_poring_mvp.png"},
	{"id": &"forest_shroom", "name": "Shroomling", "lv": 6, "elem": &"earth", "habitat": "Moonshade Forest", "drops": "Spore Cap, Shroomling Card", "sheet": "res://assets/enemies/ro/forest_shroom.png"},
	{"id": &"timber_wolf", "name": "Timber Wolf", "lv": 7, "elem": &"earth", "habitat": "Moonshade Forest", "drops": "Wild Fang, Timber Wolf Card", "sheet": "res://assets/enemies/ro/timber_wolf.png"},
	{"id": &"moss_treant", "name": "Moss Treant", "lv": 9, "elem": &"earth", "habitat": "Moonshade Forest", "drops": "Spore Cap, Moss Treant Card", "sheet": "res://assets/enemies/ro/moss_treant.png"},
	{"id": &"forest_grizzly", "name": "Forest Grizzly", "lv": 10, "elem": &"earth", "habitat": "Moonshade Forest", "drops": "Wild Fang, Crystal Core", "sheet": "res://assets/enemies/ro/forest_grizzly.png"},
	{"id": &"kitsune_mvp", "name": "Moonlight Fox [MVP]", "lv": 12, "elem": &"fire", "habitat": "Moonshade / Spire F6", "drops": "Kitsune Card, Wolf Egg", "sheet": "res://assets/enemies/ro/kitsune_mvp.png"},
	{"id": &"sand_strider", "name": "Sand Strider", "lv": 10, "elem": &"earth", "habitat": "Sunscorch Ruins", "drops": "Fly Wing, Ancient Bandage", "sheet": "res://assets/enemies/ro/sand_strider.png"},
	{"id": &"ember_scorpion", "name": "Ember Scorpion", "lv": 11, "elem": &"fire", "habitat": "Sunscorch Ruins", "drops": "Bandage, Scorpion Card", "sheet": "res://assets/enemies/ro/ember_scorpion.png"},
	{"id": &"ruin_mummy", "name": "Ruin Mummy", "lv": 12, "elem": &"undead", "habitat": "Sunscorch Ruins", "drops": "Bandage, Mummy Card", "sheet": "res://assets/enemies/ro/ruin_mummy.png"},
	{"id": &"sand_golem", "name": "Sand Golem", "lv": 13, "elem": &"earth", "habitat": "Sunscorch Ruins", "drops": "Crystal Core, Bandage", "sheet": "res://assets/enemies/ro/sand_golem.png"},
	{"id": &"pharaoh_mvp", "name": "Pharaoh Guardian [MVP]", "lv": 16, "elem": &"undead", "habitat": "Sunscorch / Spire F9", "drops": "Pharaoh Card, Sunblade, Scarab Egg", "sheet": "res://assets/enemies/ro/pharaoh_mvp.png"},
	{"id": &"crypt_zombie", "name": "Crypt Zombie", "lv": 9, "elem": &"undead", "habitat": "Moonshade Crypt", "drops": "Elunium, Crypt Zombie Card", "sheet": "res://assets/enemies/ro/crypt_zombie.png"},
	{"id": &"bone_archer", "name": "Bone Archer", "lv": 10, "elem": &"undead", "habitat": "Moonshade Crypt", "drops": "Oridecon, Bone Archer Card", "sheet": "res://assets/enemies/ro/bone_archer.png"},
	{"id": &"phantom_wisp", "name": "Phantom Wisp", "lv": 11, "elem": &"undead", "habitat": "Moonshade Crypt", "drops": "Elunium, Phantom Wisp Card", "sheet": "res://assets/enemies/ro/phantom_wisp.png"},
	{"id": &"ember_ninetail", "name": "Ember Nine-Tail", "lv": 13, "elem": &"fire", "habitat": "Moonshade Crypt", "drops": "Oridecon, Nine-Tail Card", "sheet": "res://assets/enemies/ro/ember_ninetail.png"},
	{"id": &"empress_kitsune_mvp", "name": "Empress Kitsune [MVP]", "lv": 15, "elem": &"fire", "habitat": "Crypt / Spire F9", "drops": "Empress Kitsune Card, Fox Egg", "sheet": "res://assets/enemies/ro/empress_kitsune_mvp.png"},
	{"id": &"tomb_hound", "name": "Tomb Hound", "lv": 14, "elem": &"undead", "habitat": "Sunscorch Pyramid", "drops": "Oridecon, Tomb Hound Card", "sheet": "res://assets/enemies/ro/tomb_hound.png"},
	{"id": &"gilded_serpent", "name": "Gilded Serpent", "lv": 15, "elem": &"earth", "habitat": "Sunscorch Pyramid", "drops": "Elunium, Bandage", "sheet": "res://assets/enemies/ro/gilded_serpent.png"},
	{"id": &"obsidian_minotaur", "name": "Obsidian Minotaur", "lv": 16, "elem": &"fire", "habitat": "Sunscorch Pyramid", "drops": "Oridecon, Minotaur Card", "sheet": "res://assets/enemies/ro/obsidian_minotaur.png"},
	{"id": &"jackal_warden", "name": "Jackal Warden", "lv": 17, "elem": &"undead", "habitat": "Sunscorch Pyramid", "drops": "Oridecon, Elunium", "sheet": "res://assets/enemies/ro/jackal_warden.png"},
	{"id": &"sovereign_osiris_mvp", "name": "Sovereign Osiris [MVP]", "lv": 20, "elem": &"undead", "habitat": "Sunscorch Pyramid", "drops": "Osiris Card, Scarab Egg", "sheet": "res://assets/enemies/ro/sovereign_osiris_mvp.png"},
	{"id": &"valkyrie_lord_mvp", "name": "Valkyrie Sovereign [MVP]", "lv": 25, "elem": &"holy", "habitat": "Endless Spire F10", "drops": "Valkyrie Card, Aether Wings", "sheet": "res://assets/enemies/ro/valkyrie_lord_mvp.png"},
]

const ALL_CARD_IDS: Array[StringName] = [
	&"card_meadow_poring", &"card_fluffy_hopper", &"card_silk_larva", &"card_bard_cricket",
	&"card_king_poring_mvp", &"card_forest_shroom", &"card_timber_wolf", &"card_moss_treant",
	&"card_kitsune_mvp", &"card_ember_scorpion", &"card_ruin_mummy", &"card_pharaoh_mvp",
	&"card_crypt_zombie", &"card_bone_archer", &"card_phantom_wisp", &"card_ember_ninetail",
	&"card_empress_kitsune_mvp", &"card_tomb_hound", &"card_obsidian_minotaur", &"card_sovereign_osiris_mvp",
	&"card_valkyrie_lord_mvp",
]

var _target_player: Player = null
var _active_tab: int = 0 # 0=Bestiary, 1=Cards, 2=Spire & Profile
var _selected_bestiary_idx: int = 0
var _font_bold: Font = null
var _font_cmp: Font = null

var _tab_buttons: Array[Button] = []
var _bestiary_box: HBoxContainer = null
var _cards_box: VBoxContainer = null
var _profile_box: VBoxContainer = null

var _bestiary_list: VBoxContainer = null
var _bestiary_icon: TextureRect = null
var _bestiary_name: Label = null
var _bestiary_meta: Label = null
var _bestiary_weak: Label = null
var _bestiary_drops: Label = null
var _bestiary_kills: Label = null

var _cards_grid: GridContainer = null
var _cards_detail_lbl: Label = null
var _cards_milestone_lbl: Label = null
var _profile_text: Label = null

static var instance: CodexUI = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


static func get_default() -> CodexUI:
	return instance


static func open_default(player: Player = null, initial_tab: int = 0) -> void:
	if instance and is_instance_valid(instance):
		instance.open_ui(player, initial_tab)


func _enter_tree() -> void:
	instance = self
	add_to_group(&"codex_ui")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 32
	visible = false
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_build_ui()


func _build_ui() -> void:
	var theme_res := load("res://resources/ui/untidar_theme.tres") as Theme

	var catcher := Control.new()
	catcher.name = "ClickCatcher"
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(catcher)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.04, 0.09, 0.62)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	catcher.add_child(dimmer)

	var panel := PanelContainer.new()
	panel.name = "CodexPanel"
	if theme_res:
		panel.theme = theme_res
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -278.0
	panel.offset_right = 278.0
	panel.offset_top = -152.0
	panel.offset_bottom = 152.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.06, 0.09, 0.16, 0.97)
	psb.border_color = Color(0.96, 0.80, 0.36, 0.96)
	psb.set_border_width_all(2)
	psb.content_margin_left = 10.0
	psb.content_margin_right = 10.0
	psb.content_margin_top = 7.0
	psb.content_margin_bottom = 7.0
	panel.add_theme_stylebox_override("panel", psb)
	catcher.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 5)
	panel.add_child(root_vb)

	# Header + 3 Tabs
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 5)
	root_vb.add_child(hdr)

	var title := Label.new()
	title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		title.add_theme_font_override("font", _font_bold)
	title.add_theme_font_size_override("font_size", 8)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	title.text = "CODEX [B]"
	hdr.add_child(title)

	var tab_names := ["Bestiary (31)", "Album Kartu (21)", "Spire & Profil"]
	_tab_buttons.clear()
	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.name = "CodexTab_%d" % i
		tb.text = tab_names[i]
		tb.focus_mode = Control.FOCUS_NONE
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 18)
		if _font_bold:
			tb.add_theme_font_override("font", _font_bold)
		tb.add_theme_font_size_override("font_size", 8)
		var cap_i: int = i
		tb.pressed.connect(func() -> void: select_tab(cap_i))
		hdr.add_child(tb)
		_tab_buttons.append(tb)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(22, 18)
	if _font_bold:
		close_btn.add_theme_font_override("font", _font_bold)
	close_btn.add_theme_font_size_override("font_size", 8)
	close_btn.pressed.connect(close_ui)
	hdr.add_child(close_btn)

	# TAB 0: BESTIARY
	_bestiary_box = HBoxContainer.new()
	_bestiary_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bestiary_box.add_theme_constant_override("separation", 8)
	root_vb.add_child(_bestiary_box)

	var b_scroll := ScrollContainer.new()
	b_scroll.custom_minimum_size = Vector2(204, 0)
	b_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bestiary_box.add_child(b_scroll)

	_bestiary_list = VBoxContainer.new()
	_bestiary_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bestiary_list.add_theme_constant_override("separation", 3)
	b_scroll.add_child(_bestiary_list)

	var b_det := PanelContainer.new()
	b_det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_det.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sub_sb := StyleBoxFlat.new()
	sub_sb.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	sub_sb.border_color = Color(0.32, 0.44, 0.68, 0.84)
	sub_sb.set_border_width_all(1)
	sub_sb.content_margin_left = 8.0
	sub_sb.content_margin_right = 8.0
	sub_sb.content_margin_top = 6.0
	sub_sb.content_margin_bottom = 6.0
	b_det.add_theme_stylebox_override("panel", sub_sb)
	_bestiary_box.add_child(b_det)

	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override("separation", 5)
	b_det.add_child(b_vb)

	var b_top := HBoxContainer.new()
	b_top.add_theme_constant_override("separation", 8)
	b_vb.add_child(b_top)

	_bestiary_icon = TextureRect.new()
	_bestiary_icon.custom_minimum_size = Vector2(52, 52)
	_bestiary_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bestiary_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bestiary_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b_top.add_child(_bestiary_icon)

	var b_hdr_vb := VBoxContainer.new()
	b_hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_top.add_child(b_hdr_vb)

	_bestiary_name = _make_lbl(_font_bold, Color(1.0, 0.90, 0.44))
	_bestiary_meta = _make_lbl(_font_cmp, Color(0.76, 0.88, 1.0))
	_bestiary_kills = _make_lbl(_font_bold, Color(0.50, 1.0, 0.66))
	b_hdr_vb.add_child(_bestiary_name)
	b_hdr_vb.add_child(_bestiary_meta)
	b_hdr_vb.add_child(_bestiary_kills)

	_bestiary_weak = _make_lbl(_font_cmp, Color(1.0, 0.72, 0.36))
	_bestiary_drops = _make_lbl(_font_cmp, Color(0.92, 0.84, 1.0))
	b_vb.add_child(_bestiary_weak)
	b_vb.add_child(_bestiary_drops)

	# TAB 1: CARD ALBUM (21 Cards + Milestones)
	_cards_box = VBoxContainer.new()
	_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_box.add_theme_constant_override("separation", 5)
	_cards_box.visible = false
	root_vb.add_child(_cards_box)

	var c_scroll := ScrollContainer.new()
	c_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_box.add_child(c_scroll)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 7
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 4)
	_cards_grid.add_theme_constant_override("v_separation", 4)
	c_scroll.add_child(_cards_grid)

	_cards_detail_lbl = _make_lbl(_font_cmp, Color(0.96, 0.90, 0.68))
	_cards_detail_lbl.text = "Klik salah satu kartu untuk melihat bonus & lokasi drop."
	_cards_box.add_child(_cards_detail_lbl)

	_cards_milestone_lbl = _make_lbl(_font_bold, Color(0.52, 0.96, 1.0))
	_cards_box.add_child(_cards_milestone_lbl)

	# TAB 2: ENDLESS SPIRE & PROFILE
	_profile_box = VBoxContainer.new()
	_profile_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_profile_box.visible = false
	root_vb.add_child(_profile_box)

	var p_panel := PanelContainer.new()
	p_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_panel.add_theme_stylebox_override("panel", sub_sb)
	_profile_box.add_child(p_panel)

	var p_scroll := ScrollContainer.new()
	p_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p_panel.add_child(p_scroll)

	_profile_text = _make_lbl(_font_cmp, Color(0.90, 0.94, 1.0))
	_profile_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_scroll.add_child(_profile_text)


func _make_lbl(fnt: Font, col: Color) -> Label:
	var l := Label.new()
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if fnt:
		l.add_theme_font_override("font", fnt)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", col)
	return l


func open_ui(player: Player = null, initial_tab: int = 0) -> void:
	if InventoryUI.is_any_open() and InventoryUI.instance:
		InventoryUI.instance.close_ui()
	if PetUI.is_any_open() and PetUI.instance:
		PetUI.instance.close_ui()
	if SkillTreeUI.is_any_open() and SkillTreeUI.instance:
		SkillTreeUI.instance.close_ui()
	if QuestUI.is_any_open() and QuestUI.instance:
		QuestUI.instance.close_ui()

	_target_player = player
	if not _target_player and is_inside_tree():
		var pls := get_tree().get_nodes_in_group(&"player")
		if not pls.is_empty():
			_target_player = pls[0] as Player
	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)

	visible = true
	select_tab(initial_tab)
	codex_opened.emit()


func close_ui() -> void:
	if not visible:
		return
	visible = false
	if _target_player and is_instance_valid(_target_player):
		if not InventoryUI.is_any_open() and not PetUI.is_any_open() and not SkillTreeUI.is_any_open():
			var d_open: bool = DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active()
			if not d_open:
				_target_player.unlock_gameplay_input(0.14)
	codex_closed.emit()


func toggle_ui(player: Player = null) -> void:
	if visible:
		close_ui()
	else:
		open_ui(player, _active_tab)


func select_tab(tab_idx: int) -> void:
	_active_tab = clampi(tab_idx, 0, 2)
	if _bestiary_box:
		_bestiary_box.visible = (_active_tab == 0)
	if _cards_box:
		_cards_box.visible = (_active_tab == 1)
	if _profile_box:
		_profile_box.visible = (_active_tab == 2)
	for i in range(_tab_buttons.size()):
		_tab_buttons[i].add_theme_color_override("font_color", Color(1.0, 0.90, 0.36) if i == _active_tab else Color(0.76, 0.84, 0.94))
	refresh_ui()
	tab_changed.emit(_active_tab)


func _unhandled_input(event: InputEvent) -> void:
	if IntroCutsceneUI.is_any_open() or KafraServiceUI.is_any_open() or FishingMiniGameUI.is_any_open() or BountyBoardUI.is_any_open():
		return
	if DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active():
		return
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		close_ui()
		get_viewport().set_input_as_handled()
		return
	if (InputMap.has_action("codex_menu") and event.is_action_pressed("codex_menu")) or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).physical_keycode == KEY_B):
		toggle_ui()
		get_viewport().set_input_as_handled()


func refresh_ui() -> void:
	if _active_tab == 0:
		_refresh_bestiary_tab()
	elif _active_tab == 1:
		_refresh_cards_tab()
	else:
		_refresh_profile_tab()


func _refresh_bestiary_tab() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if not _bestiary_list:
		return
	for ch in _bestiary_list.get_children():
		ch.queue_free()

	for i in range(BESTIARY_ENTRIES.size()):
		var e: Dictionary = BESTIARY_ENTRIES[i]
		var kills: int = dm.get_bestiary_kill_count(e["id"] as StringName) if (dm and dm.has_method("get_bestiary_kill_count")) else 0
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 18)
		if _font_cmp:
			btn.add_theme_font_override("font", _font_cmp)
		btn.add_theme_font_size_override("font_size", 8)
		btn.text = "Lv.%d %s (%d)" % [int(e["lv"]), String(e["name"]), kills]
		btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36) if i == _selected_bestiary_idx else (Color(0.84, 0.94, 1.0) if kills > 0 else Color(0.56, 0.62, 0.72)))
		var cap_i: int = i
		btn.pressed.connect(func() -> void:
			_selected_bestiary_idx = cap_i
			_refresh_bestiary_detail()
		)
		_bestiary_list.add_child(btn)

	_refresh_bestiary_detail()


func _refresh_bestiary_detail() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var e: Dictionary = BESTIARY_ENTRIES[clampi(_selected_bestiary_idx, 0, BESTIARY_ENTRIES.size() - 1)]
	var kills: int = dm.get_bestiary_kill_count(e["id"] as StringName) if (dm and dm.has_method("get_bestiary_kill_count")) else 0
	var elem: StringName = e["elem"] as StringName

	if _bestiary_icon:
		var spath: String = String(e.get("sheet", ""))
		if not spath.is_empty() and ResourceLoader.exists(spath):
			var tex := load(spath) as Texture2D
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			var fw: int = int(tex.get_width() / 4) if tex else 32
			var fh: int = int(tex.get_height()) if tex else 32
			atlas.region = Rect2(0, 0, fw, fh)
			_bestiary_icon.texture = atlas
		else:
			_bestiary_icon.texture = null

	if _bestiary_name:
		_bestiary_name.text = "Lv.%d %s" % [int(e["lv"]), String(e["name"])]
	if _bestiary_meta:
		_bestiary_meta.text = "Elemen: %s • Habitat: %s" % [String(elem).to_upper(), String(e["habitat"])]
	if _bestiary_kills:
		_bestiary_kills.text = "Total Dikalahkan: %d kali" % kills
	if _bestiary_weak:
		var weak_str: String = "Netral"
		match elem:
			&"earth": weak_str = "Lemah API (1.5x — Fire Converter / Flame Cleave!)"
			&"undead": weak_str = "Lemah API (1.5x) & HOLY (1.35x — Holy Scroll / Sera!)"
			&"fire": weak_str = "Lemah ES / AIR (1.5x — Frost Converter / Frost Lance!)"
			&"water": weak_str = "Lemah ANGIN / HOLY (1.35x — Sword Wave / Lyra!)"
			&"holy": weak_str = "Boss Suci! Gunakan Parry [F], Crit & Mercenary!"
		_bestiary_weak.text = "Kelemahan: %s" % weak_str
	if _bestiary_drops:
		_bestiary_drops.text = "Drop Utama & Kartu: %s" % String(e["drops"])


func _refresh_cards_tab() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if not _cards_grid:
		return
	for ch in _cards_grid.get_children():
		ch.queue_free()

	var disc_count: int = 0
	for cid in ALL_CARD_IDS:
		var found: bool = dm != null and dm.has_method("is_card_discovered") and dm.is_card_discovered(cid)
		if found:
			disc_count += 1
		var card_res: ItemData = dm.resolve_item_resource(cid) as ItemData if (dm and dm.has_method("resolve_item_resource")) else null
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(68, 42)
		btn.clip_text = true
		if _font_cmp:
			btn.add_theme_font_override("font", _font_cmp)
		btn.add_theme_font_size_override("font_size", 8)
		btn.text = (card_res.item_name.replace(" Card", "") if card_res else String(cid)) if found else "???"
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.14, 0.12, 0.24, 0.96) if found else Color(0.05, 0.06, 0.10, 0.85)
		sb.border_color = (card_res.get_rarity_color() if (found and card_res) else Color(0.24, 0.28, 0.38, 0.72))
		sb.set_border_width_all(1)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_color_override("font_color", (card_res.get_rarity_color() if (found and card_res) else Color(0.42, 0.46, 0.54)))
		var cap_card: ItemData = card_res
		var cap_found: bool = found
		btn.pressed.connect(func() -> void:
			if _cards_detail_lbl:
				if cap_found and cap_card:
					_cards_detail_lbl.text = "★ %s [%s]: %s" % [cap_card.item_name, cap_card.get_card_slot_name(), cap_card.description]
				else:
					_cards_detail_lbl.text = "Kartu Belum Ditemukan (???) — Buru monster & MVP di Field / Dungeon / Endless Spire!"
		)
		_cards_grid.add_child(btn)

	if _cards_milestone_lbl:
		var m_parts: Array[String] = []
		m_parts.append("[3:+15HP]" if disc_count >= 3 else "3:+15HP")
		m_parts.append("[6:+4ATK]" if disc_count >= 6 else "6:+4ATK")
		m_parts.append("[10:+4DEF]" if disc_count >= 10 else "10:+4DEF")
		m_parts.append("[15:+6%Crit/+10SkPwr]" if disc_count >= 15 else "15:+6%Crit/+10SkPwr")
		m_parts.append("[20:+15%G/+10%Drop]" if disc_count >= 20 else "20:+15%G/+10%Drop")
		_cards_milestone_lbl.text = "Album Kartu: %d/21 • Milestone Permanen: %s" % [disc_count, " ".join(m_parts)]


func _refresh_profile_tab() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var pm := PetManager.get_default()
	var mm := MercenaryManager.get_default()
	var best_f: int = int(dm.best_tower_floor) if (dm and "best_tower_floor" in dm) else 0
	var clears: int = int(dm.total_tower_clears) if (dm and "total_tower_clears" in dm) else 0
	var card_n: int = dm.get_discovered_card_count() if (dm and dm.has_method("get_discovered_card_count")) else 0
	var pet_n: int = pm.get_owned_pets().size() if pm else 0
	var merc_n: int = mm.get_owned_mercenaries().size() if mm else 0
	var ach_n: int = dm.get_unlocked_achievement_count() if (dm and dm.has_method("get_unlocked_achievement_count")) else 0
	var ach_tot: int = dm.ACHIEVEMENTS.size() if dm else 17

	var mvp_lines: Array[String] = []
	for pair in [
		[&"king_poring_mvp", "King Poring (Greenwind / Spire F3)"],
		[&"kitsune_mvp", "Moonlight Fox (Moonshade / Spire F6)"],
		[&"pharaoh_mvp", "Pharaoh Guardian (Sunscorch / Spire F9)"],
		[&"empress_kitsune_mvp", "Empress Kitsune (Crypt / Spire F9)"],
		[&"sovereign_osiris_mvp", "Sovereign Osiris (Pyramid Endgame)"],
		[&"valkyrie_lord_mvp", "Valkyrie Sovereign (Endless Spire F10)"],
	]:
		var k: int = dm.get_bestiary_kill_count(pair[0] as StringName) if (dm and dm.has_method("get_bestiary_kill_count")) else 0
		mvp_lines.append("  %s %s (%d×)" % ["★" if k > 0 else "◇", String(pair[1]), k])

	if _profile_text:
		_profile_text.text = (
			"=== ENDLESS SPIRE (10-FLOOR TOWER) ===\n"
			+ "Rekor Lantai Tertinggi: Lantai %d / 10   •   Total Clear 10F: %d kali\n" % [best_f, clears]
			+ "Checkpoint Terbuka: F1%s%s\n\n" % [" • F4" if best_f >= 4 else "", " • F7" if best_f >= 7 else ""]
			+ "=== KOLEKSI PETUALANG ===\n"
			+ "Album Kartu: %d / 21   •   Pet Companion: %d / 5   •   Rekan AI: %d / 3   •   Achievement: %d / %d\n\n" % [card_n, pet_n, merc_n, ach_n, ach_tot]
			+ "=== DAFTAR 6 FIELD & TOWER MVP ===\n"
			+ "\n".join(mvp_lines)
		)
