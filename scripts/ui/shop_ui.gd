class_name ShopUI
extends CanvasLayer

## ShopUI.gd
## Pixel-crisp Kantin & Adventurer Shop UI for Petualang Untidar (640x360).
## Supports Buy tab (with Guild Rank tier locks) and Sell tab (sells Slime Jelly
## and spare gear/consumables while protecting Quest Items from accidental sale).
## Strictly gates all gameplay input while open.

signal shop_opened
signal shop_closed
signal item_bought(item_id: StringName, price: int)
signal item_sold(item_id: StringName, quantity: int, earned_gold: int)

const SHOP_CATALOG: Array[Dictionary] = [
	{"item_id": &"kupat_tahu", "price": 45, "min_rank": &"E", "category": &"food", "summary": "+60 HP • Buff +5 ATK (90 detik)"},
	{"item_id": &"es_kopi_susu", "price": 40, "min_rank": &"E", "category": &"food", "summary": "100% STA • +20% SPD & +50% Regen (90d)"},
	{"item_id": &"nasi_rames_untidar", "price": 75, "min_rank": &"E", "category": &"food", "summary": "100% HP • Buff +4 ATK & +4 DEF (120d)"},
	{"item_id": &"health_potion", "price": 25, "min_rank": &"E", "category": &"food", "summary": "Pulihkan 30 HP"},
	{"item_id": &"stamina_tonic", "price": 30, "min_rank": &"E", "category": &"food", "summary": "100% STA + Regen Turbo"},
	{"item_id": &"fly_wing", "price": 15, "min_rank": &"E", "category": &"food", "summary": "[RO] Teleport acak aman di Field terbuka"},
	{"item_id": &"butterfly_wing", "price": 35, "min_rank": &"E", "category": &"food", "summary": "[RO] Teleport instan pulang ke Kampus Tuguran"},
	{"item_id": &"converter_fire", "price": 45, "min_rank": &"E", "category": &"food", "summary": "[Endow] Senjata API 90d (1.5x Earth & Undead)"},
	{"item_id": &"converter_frost", "price": 45, "min_rank": &"E", "category": &"food", "summary": "[Endow] Senjata ES 90d (1.5x Fire)"},
	{"item_id": &"converter_holy", "price": 55, "min_rank": &"E", "category": &"food", "summary": "[Endow] Senjata HOLY 90d (1.35x Undead & Water)"},
	{"item_id": &"pet_food", "price": 15, "min_rank": &"E", "category": &"food", "summary": "[Pet] Makanan Pet (+15 Loyalty & animasi ♥)"},
	{"item_id": &"taming_treat", "price": 35, "min_rank": &"E", "category": &"food", "summary": "[Pet] Jinakkan monster jinak terdekat (<=120px)!"},
	{"item_id": &"egg_poring", "price": 140, "min_rank": &"E", "category": &"class", "summary": "[Telur Pet] Pink Poring — Auto-Loot 72px, +15% Drop & Koin!"},
	{"item_id": &"egg_hopper", "price": 160, "min_rank": &"E", "category": &"class", "summary": "[Telur Pet] Fluffy Hopper — Auto-Loot 68px, +12 SPD & +8% Crit!"},
	{"item_id": &"contract_vanguard", "price": 140, "min_rank": &"E", "category": &"class", "summary": "[Rekan AI] Sir Aldric (Tank Melee + Provoke, +4 DEF & +25 HP)"},
	{"item_id": &"contract_archer", "price": 160, "min_rank": &"E", "category": &"class", "summary": "[Rekan AI] Lyra (Wind Ranger DPS, +8% Crit & +8 SPD)"},
	{"item_id": &"contract_cleric", "price": 180, "min_rank": &"E", "category": &"class", "summary": "[Rekan AI] Sera (Auto-Heal <65% HP + Holy Bolt, +15% STA Regen)"},
	{"item_id": &"wooden_sword", "price": 40, "min_rank": &"E", "category": &"gear", "summary": "+5 ATK (Weapon)"},
	{"item_id": &"cloth_armor", "price": 45, "min_rank": &"E", "category": &"gear", "summary": "+2 DEF, +10 HP (Body)"},
	{"item_id": &"bandana_petualang", "price": 90, "min_rank": &"D", "category": &"gear", "summary": "+2 DEF, +10 SPD (Head)"},
	{"item_id": &"leather_armor", "price": 120, "min_rank": &"D", "category": &"gear", "summary": "+5 DEF, +25 HP (Body)"},
	{"item_id": &"iron_sword", "price": 160, "min_rank": &"C", "category": &"gear", "summary": "+12 ATK (Weapon)"},
	{"item_id": &"jimat_untidar", "price": 180, "min_rank": &"C", "category": &"gear", "summary": "+4 ATK, +25 HP (Accessory)"},
	{"item_id": &"steel_blade", "price": 240, "min_rank": &"B", "category": &"gear", "summary": "+18 ATK, +5 SPD (Weapon)"},
	{"item_id": &"knight_vest", "price": 260, "min_rank": &"B", "category": &"gear", "summary": "+8 DEF, +40 HP (Body)"},
	{"item_id": &"emblem_swordsman", "price": 80, "min_rank": &"E", "category": &"class", "summary": "[Tome Pohon +1 SP] Vanguard Arts (Ganti slot ATK / DEF)"},
	{"item_id": &"emblem_assassin", "price": 130, "min_rank": &"D", "category": &"class", "summary": "[Tome Pohon +1 SP] Nightblade Arts (Ganti slot AGI / CRT)"},
	{"item_id": &"emblem_mage", "price": 130, "min_rank": &"D", "category": &"class", "summary": "[Tome Pohon +1 SP] Pyromancer Arts (Ganti slot ATK / MAG)"},
	{"item_id": &"tome_cryomancer", "price": 130, "min_rank": &"D", "category": &"class", "summary": "[Tome Pohon +1 SP] Cryomancer Arts (Ganti slot MAG / DEF)"},
	{"item_id": &"twin_daggers", "price": 75, "min_rank": &"E", "category": &"class", "summary": "[Belati] +9 ATK, +10% Crit, +18% ASPD"},
	{"item_id": &"apprentice_staff", "price": 75, "min_rank": &"E", "category": &"class", "summary": "[Tongkat] +10 ATK, +8% Crit • Serangan Jarak Jauh"},
	{"item_id": &"hunter_shortbow", "price": 85, "min_rank": &"E", "category": &"gear", "summary": "[Busur] +11 ATK, +10% Crit, +10% ASPD • Panah & Volley [L]"},
	{"item_id": &"titan_greatsword", "price": 95, "min_rank": &"E", "category": &"gear", "summary": "[Pedang Besar] +16 ATK, +3 DEF, +25 HP • Cleave Raksasa"},
	{"item_id": &"mana_crystal_charm", "price": 110, "min_rank": &"E", "category": &"gear", "summary": "[Aksesoris] +10 Skill Power, +25 Max STA"},
	{"item_id": &"arcane_hood", "price": 115, "min_rank": &"D", "category": &"gear", "summary": "[Set Arcane] +3 DEF, +15 HP, +6 SkPwr, +15 STA (Head)"},
	{"item_id": &"arcane_robe", "price": 145, "min_rank": &"D", "category": &"gear", "summary": "[Set Arcane] +5 DEF, +25 HP, +8 SkPwr, +20 STA (Body)"},
	{"item_id": &"ranger_hood", "price": 115, "min_rank": &"D", "category": &"gear", "summary": "[Set Windrunner] +3 DEF, +15 HP, +10 SPD, +6% Crit (Head)"},
	{"item_id": &"ranger_cloak", "price": 145, "min_rank": &"D", "category": &"gear", "summary": "[Set Windrunner] +5 DEF, +25 HP, +12 SPD, +8% ASPD (Body)"},
	{"item_id": &"feather_boots_charm", "price": 120, "min_rank": &"D", "category": &"gear", "summary": "[Aksesoris] +20 SPD, +10% ASPD"},
	{"item_id": &"book_second_wind", "price": 90, "min_rank": &"E", "category": &"class", "summary": "[Buku Aktif] Second Wind (+35%+ HP & +40+ STA)"},
	{"item_id": &"book_brave_aura", "price": 95, "min_rank": &"E", "category": &"class", "summary": "[Buku Aktif] Brave Aura (Buff +6..+14 ATK 20d)"},
	{"item_id": &"book_lucky_strike", "price": 100, "min_rank": &"E", "category": &"class", "summary": "[Buku Aktif] Lucky Strike (Crit Tinggi + Koin JACKPOT)"},
	{"item_id": &"book_venom_kunai", "price": 100, "min_rank": &"E", "category": &"class", "summary": "[Buku Aktif] Venom Kunai (3x Kunai Poison DoT)"},
	{"item_id": &"book_fortune_seeker", "price": 140, "min_rank": &"D", "category": &"class", "summary": "[Buku Pasif] +12% Koin, +10% EXP & +8% Drop per Lv"},
]

var _active_tab: StringName = &"buy"
var _target_player: Player = null
var _font_bold: Font = null
var _font_cmp: Font = null
var _coin_tex: Texture2D = null

var _gold_label: Label = null
var _rank_label: Label = null
var _buy_tab_btn: Button = null
var _food_tab_btn: Button = null
var _class_tab_btn: Button = null
var _sell_tab_btn: Button = null
var _list_vbox: VBoxContainer = null
var _status_label: Label = null

static var instance: ShopUI = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


static func get_default() -> ShopUI:
	return instance


static func open_default(player: Player = null, initial_tab: StringName = &"buy") -> void:
	if instance and is_instance_valid(instance):
		instance.open_shop(player, initial_tab)


func _enter_tree() -> void:
	instance = self
	add_to_group(&"shop_ui")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 26
	visible = false
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_coin_tex = load("res://assets/ui/icon_coin.png") as Texture2D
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
	dimmer.color = Color(0.03, 0.04, 0.09, 0.56)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	catcher.add_child(dimmer)

	var panel := PanelContainer.new()
	panel.name = "ShopPanel"
	if theme_res:
		panel.theme = theme_res
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -236.0
	panel.offset_right = 236.0
	panel.offset_top = -134.0
	panel.offset_bottom = 134.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.08, 0.11, 0.19, 0.96)
	psb.border_color = Color(0.92, 0.76, 0.34, 0.96)
	psb.set_border_width_all(2)
	psb.content_margin_left = 10.0
	psb.content_margin_right = 10.0
	psb.content_margin_top = 8.0
	psb.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", psb)
	catcher.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 6)
	panel.add_child(root_vbox)

	# Header Row
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root_vbox.add_child(header)

	var title_lbl := Label.new()
	title_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font_bold:
		title_lbl.add_theme_font_override("font", _font_bold)
	title_lbl.add_theme_font_size_override("font_size", 8)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	title_lbl.text = "KANTIN & TOKO PETUALANG — MBAK SARI"
	header.add_child(title_lbl)

	_rank_label = Label.new()
	_rank_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_rank_label.add_theme_font_override("font", _font_bold)
	_rank_label.add_theme_font_size_override("font_size", 8)
	_rank_label.text = "Rank E"
	header.add_child(_rank_label)

	var coin_box := HBoxContainer.new()
	coin_box.add_theme_constant_override("separation", 3)
	header.add_child(coin_box)

	if _coin_tex:
		var coin_icon := TextureRect.new()
		coin_icon.texture = _coin_tex
		coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		coin_icon.custom_minimum_size = Vector2(12, 12)
		coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin_box.add_child(coin_icon)

	_gold_label = Label.new()
	_gold_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_gold_label.add_theme_font_override("font", _font_bold)
	_gold_label.add_theme_font_size_override("font_size", 8)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	_gold_label.text = "0 Koin"
	coin_box.add_child(_gold_label)

	var close_btn := Button.new()
	close_btn.name = "CloseButton"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(54, 20)
	if _font_bold:
		close_btn.add_theme_font_override("font", _font_bold)
	close_btn.add_theme_font_size_override("font_size", 8)
	close_btn.text = "Tutup"
	close_btn.pressed.connect(close_shop)
	header.add_child(close_btn)

	# Tab Row
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	root_vbox.add_child(tab_row)

	_buy_tab_btn = Button.new()
	_buy_tab_btn.name = "BuyTabButton"
	_buy_tab_btn.focus_mode = Control.FOCUS_NONE
	_buy_tab_btn.custom_minimum_size = Vector2(96, 22)
	if _font_bold:
		_buy_tab_btn.add_theme_font_override("font", _font_bold)
	_buy_tab_btn.add_theme_font_size_override("font_size", 8)
	_buy_tab_btn.text = "SEMUA BARANG"
	_buy_tab_btn.pressed.connect(func(): _switch_tab(&"buy"))
	tab_row.add_child(_buy_tab_btn)

	_food_tab_btn = Button.new()
	_food_tab_btn.name = "FoodTabButton"
	_food_tab_btn.focus_mode = Control.FOCUS_NONE
	_food_tab_btn.custom_minimum_size = Vector2(104, 22)
	if _font_bold:
		_food_tab_btn.add_theme_font_override("font", _font_bold)
	_food_tab_btn.add_theme_font_size_override("font_size", 8)
	_food_tab_btn.text = "MAKANAN & BUFF"
	_food_tab_btn.pressed.connect(func(): _switch_tab(&"food"))
	tab_row.add_child(_food_tab_btn)

	_class_tab_btn = Button.new()
	_class_tab_btn.name = "ClassTabButton"
	_class_tab_btn.focus_mode = Control.FOCUS_NONE
	_class_tab_btn.custom_minimum_size = Vector2(98, 22)
	if _font_bold:
		_class_tab_btn.add_theme_font_override("font", _font_bold)
	_class_tab_btn.add_theme_font_size_override("font_size", 8)
	_class_tab_btn.text = "BUKU & TOME"
	_class_tab_btn.pressed.connect(func(): _switch_tab(&"class"))
	tab_row.add_child(_class_tab_btn)

	_sell_tab_btn = Button.new()
	_sell_tab_btn.name = "SellTabButton"
	_sell_tab_btn.focus_mode = Control.FOCUS_NONE
	_sell_tab_btn.custom_minimum_size = Vector2(92, 22)
	if _font_bold:
		_sell_tab_btn.add_theme_font_override("font", _font_bold)
	_sell_tab_btn.add_theme_font_size_override("font_size", 8)
	_sell_tab_btn.text = "JUAL BARANG"
	_sell_tab_btn.pressed.connect(func(): _switch_tab(&"sell"))
	tab_row.add_child(_sell_tab_btn)

	# Scrollable Item List
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 4)
	scroll.add_child(_list_vbox)

	# Status Footer
	_status_label = Label.new()
	_status_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_status_label.add_theme_font_override("font", _font_cmp)
	_status_label.add_theme_font_size_override("font_size", 8)
	_status_label.add_theme_color_override("font_color", Color(0.76, 0.90, 1.0))
	_status_label.text = "Pilih barang untuk dibeli atau jual hasil buruanmu!"
	root_vbox.add_child(_status_label)


func open_shop(player: Player = null, initial_tab: StringName = &"buy") -> void:
	if InventoryUI.is_any_open() and InventoryUI.instance and is_instance_valid(InventoryUI.instance):
		InventoryUI.instance.close_ui()
	if QuestUI.is_any_open() and QuestUI.instance and is_instance_valid(QuestUI.instance):
		QuestUI.instance.close_ui()

	_target_player = player
	if not _target_player and is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			_target_player = players[0] as Player

	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)

	visible = true
	_active_tab = initial_tab if initial_tab in [&"buy", &"food", &"class", &"sell"] else &"buy"
	if _active_tab == &"food":
		_set_status("Menu Kuliner Magelang & Kopi Kampus! Makan dari Tas [I] untuk Buff tempur.", Color(1.0, 0.90, 0.56))
	else:
		_set_status("Selamat datang di Kantin! Beli makanan buff Magelang atau perlengkapan Guild.", Color(0.84, 0.94, 1.0))
	refresh_ui()
	shop_opened.emit()


func close_shop() -> void:
	if not visible:
		return
	visible = false
	if _target_player and is_instance_valid(_target_player):
		if not InventoryUI.is_any_open() and not QuestUI.is_any_open():
			var d_open: bool = DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active()
			if not d_open:
				_target_player.unlock_gameplay_input(0.14)
	shop_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close_shop()
		get_viewport().set_input_as_handled()


func _switch_tab(tab: StringName) -> void:
	_active_tab = tab
	refresh_ui()


func refresh_ui() -> void:
	var stats := _get_stats()
	var gold: int = stats.gold if stats else 0
	var rank: StringName = stats.guild_rank if stats else &"E"
	if _gold_label:
		_gold_label.text = "%d Koin" % gold
	if _rank_label:
		_rank_label.text = "Rank %s" % String(rank)
		_rank_label.add_theme_color_override("font_color", CharacterStats.get_rank_color(rank))

	if _buy_tab_btn:
		_buy_tab_btn.modulate = Color(1.0, 0.94, 0.65) if _active_tab == &"buy" else Color(0.75, 0.80, 0.88)
	if _food_tab_btn:
		_food_tab_btn.modulate = Color(1.0, 0.94, 0.65) if _active_tab == &"food" else Color(0.75, 0.80, 0.88)
	if _class_tab_btn:
		_class_tab_btn.modulate = Color(1.0, 0.94, 0.65) if _active_tab == &"class" else Color(0.75, 0.80, 0.88)
	if _sell_tab_btn:
		_sell_tab_btn.modulate = Color(1.0, 0.94, 0.65) if _active_tab == &"sell" else Color(0.75, 0.80, 0.88)

	if not _list_vbox:
		return
	for ch in _list_vbox.get_children():
		ch.queue_free()

	if _active_tab == &"buy":
		_populate_buy_rows(gold, rank, &"all")
	elif _active_tab == &"food":
		_populate_buy_rows(gold, rank, &"food")
	elif _active_tab == &"class":
		_populate_buy_rows(gold, rank, &"class")
	else:
		_populate_sell_rows()


func _populate_buy_rows(player_gold: int, player_rank: StringName, category_filter: StringName = &"all") -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var cur_tier: int = CharacterStats.rank_to_tier(player_rank)

	for entry in SHOP_CATALOG:
		if category_filter != &"all" and entry.get("category", &"gear") != category_filter:
			continue
		var item_id: StringName = entry["item_id"] as StringName
		var price: int = int(entry["price"])
		var min_rank: StringName = entry["min_rank"] as StringName
		var summary: String = str(entry["summary"])
		var item: ItemData = dm.resolve_item_resource(item_id) as ItemData if (dm and dm.has_method("resolve_item_resource")) else null
		if not item:
			continue

		var rank_locked: bool = cur_tier < CharacterStats.rank_to_tier(min_rank)
		var can_afford: bool = player_gold >= price

		var row_panel := _make_row_panel()
		_list_vbox.add_child(row_panel)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		row_panel.add_child(hbox)

		var icon_rect := TextureRect.new()
		icon_rect.texture = item.icon
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.custom_minimum_size = Vector2(20, 20)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(icon_rect)

		var info_vbox := VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.add_theme_constant_override("separation", 1)
		hbox.add_child(info_vbox)

		var name_lbl := Label.new()
		name_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _font_bold:
			name_lbl.add_theme_font_override("font", _font_bold)
		name_lbl.add_theme_font_size_override("font_size", 8)
		name_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.66) if rank_locked else item.get_rarity_color())
		name_lbl.text = item.item_name
		info_vbox.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _font_cmp:
			desc_lbl.add_theme_font_override("font", _font_cmp)
		desc_lbl.add_theme_font_size_override("font_size", 8)
		desc_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
		desc_lbl.text = summary
		info_vbox.add_child(desc_lbl)

		var price_lbl := Label.new()
		price_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		price_lbl.custom_minimum_size = Vector2(68, 0)
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if _font_bold:
			price_lbl.add_theme_font_override("font", _font_bold)
		price_lbl.add_theme_font_size_override("font_size", 8)
		if rank_locked:
			price_lbl.text = "Rank %s" % String(min_rank)
			price_lbl.add_theme_color_override("font_color", Color(1.0, 0.52, 0.42))
		else:
			price_lbl.text = "%d Koin" % price
			price_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30) if can_afford else Color(0.86, 0.46, 0.46))
		hbox.add_child(price_lbl)

		var buy_btn := Button.new()
		buy_btn.name = "Buy_%s" % String(item_id)
		buy_btn.focus_mode = Control.FOCUS_NONE
		buy_btn.custom_minimum_size = Vector2(54, 20)
		if _font_bold:
			buy_btn.add_theme_font_override("font", _font_bold)
		buy_btn.add_theme_font_size_override("font_size", 8)
		buy_btn.text = "Terkunci" if rank_locked else "Beli"
		buy_btn.disabled = rank_locked or not can_afford
		buy_btn.pressed.connect(func(): buy_item(item_id))
		hbox.add_child(buy_btn)


func _populate_sell_rows() -> void:
	var inv := _get_inv()
	if not inv:
		return

	var found_any: bool = false
	for slot_idx in range(inv.get_slot_count()):
		var slot_data := inv.get_slot_data(slot_idx)
		if slot_data.is_empty() or slot_data.get("is_empty", true):
			continue
		var item := slot_data.get("item_data") as ItemData
		var qty: int = int(slot_data.get("quantity", 0))
		if not item or qty <= 0 or not _is_item_sellable(item):
			continue

		found_any = true
		var row_panel := _make_row_panel()
		_list_vbox.add_child(row_panel)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		row_panel.add_child(hbox)

		var icon_rect := TextureRect.new()
		icon_rect.texture = item.icon
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.custom_minimum_size = Vector2(20, 20)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(icon_rect)

		var is_fav: bool = inv.is_slot_favorite(slot_idx)
		var name_lbl := Label.new()
		name_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _font_bold:
			name_lbl.add_theme_font_override("font", _font_bold)
		name_lbl.add_theme_font_size_override("font_size", 8)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36) if is_fav else item.get_rarity_color())
		name_lbl.text = ("%s%s  x%d" % ["★ " if is_fav else "", item.item_name, qty])
		hbox.add_child(name_lbl)

		var val_lbl := Label.new()
		val_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		val_lbl.custom_minimum_size = Vector2(62, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if _font_cmp:
			val_lbl.add_theme_font_override("font", _font_cmp)
		val_lbl.add_theme_font_size_override("font_size", 8)
		val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
		val_lbl.text = "+%d Koin" % item.sell_value
		hbox.add_child(val_lbl)

		var sell_one_btn := Button.new()
		sell_one_btn.focus_mode = Control.FOCUS_NONE
		sell_one_btn.custom_minimum_size = Vector2(54, 20)
		if _font_bold:
			sell_one_btn.add_theme_font_override("font", _font_bold)
		sell_one_btn.add_theme_font_size_override("font_size", 8)
		sell_one_btn.text = "★ Kunci" if is_fav else "Jual 1"
		sell_one_btn.disabled = is_fav
		sell_one_btn.pressed.connect(func(): sell_slot(slot_idx, 1))
		hbox.add_child(sell_one_btn)

		if qty > 1 and not is_fav:
			var sell_all_btn := Button.new()
			sell_all_btn.focus_mode = Control.FOCUS_NONE
			sell_all_btn.custom_minimum_size = Vector2(56, 20)
			if _font_bold:
				sell_all_btn.add_theme_font_override("font", _font_bold)
			sell_all_btn.add_theme_font_size_override("font_size", 8)
			sell_all_btn.text = "Semua"
			sell_all_btn.pressed.connect(func(): sell_slot(slot_idx, qty))
			hbox.add_child(sell_all_btn)

	if not found_any:
		var empty_lbl := Label.new()
		empty_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if _font_cmp:
			empty_lbl.add_theme_font_override("font", _font_cmp)
		empty_lbl.add_theme_font_size_override("font_size", 8)
		empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84))
		empty_lbl.text = "Tidak ada barang yang bisa dijual di tas (Item Quest aman terlindungi)."
		_list_vbox.add_child(empty_lbl)


func buy_item(item_id: StringName) -> bool:
	var entry: Dictionary = {}
	for e in SHOP_CATALOG:
		if e["item_id"] == item_id:
			entry = e
			break
	if entry.is_empty():
		return false

	var stats := _get_stats()
	var inv := _get_inv()
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if not stats or not inv or not dm or not dm.has_method("resolve_item_resource"):
		return false

	var min_rank: StringName = entry["min_rank"] as StringName
	if stats.get_guild_rank_tier() < CharacterStats.rank_to_tier(min_rank):
		_set_status("Membutuhkan Guild Rank %s untuk membeli item ini!" % String(min_rank), Color(1.0, 0.45, 0.40))
		return false

	var price: int = int(entry["price"])
	if stats.gold < price:
		_set_status("Koin tidak cukup! Butuh %d Koin." % price, Color(1.0, 0.45, 0.40))
		return false

	var item: ItemData = dm.resolve_item_resource(item_id) as ItemData
	if not item:
		return false

	var batch: Array[Dictionary] = [{"item": item, "quantity": 1}]
	if not inv.can_add_items_batch(batch):
		_set_status("Tas penuh! Kosongkan slot inventaris terlebih dahulu.", Color(1.0, 0.45, 0.40))
		return false

	if not stats.spend_gold(price):
		return false
	if not inv.add_items_atomic(batch):
		stats.add_gold(price)
		return false

	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"item_pickup", 0.04)

	_set_status("Berhasil membeli %s (-%d Koin)!" % [item.item_name, price], Color(0.42, 1.0, 0.62))
	item_bought.emit(item_id, price)
	refresh_ui()
	return true


func sell_slot(slot_index: int, quantity: int = 1) -> bool:
	var stats := _get_stats()
	var inv := _get_inv()
	if not stats or not inv or not inv.is_valid_slot(slot_index):
		return false

	if inv.is_slot_favorite(slot_index):
		_set_status("Item terkunci ★! Buka kunci di Tas [I] dulu sebelum menjual.", Color(1.0, 0.80, 0.34))
		return false

	var slot_data := inv.get_slot_data(slot_index)
	if slot_data.is_empty() or slot_data.get("is_empty", true):
		return false
	var item := slot_data.get("item_data") as ItemData
	var available: int = int(slot_data.get("quantity", 0))
	if not item or available <= 0 or not _is_item_sellable(item):
		return false

	var sell_qty: int = clampi(quantity, 1, available)
	if not inv.remove_item_from_slot(slot_index, sell_qty):
		return false

	var earned: int = item.sell_value * sell_qty
	stats.add_gold(earned)

	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"equip_item", 0.05)

	_set_status("Terjual %dx %s (+%d Koin)!" % [sell_qty, item.item_name, earned], Color(1.0, 0.88, 0.32))
	item_sold.emit(item.item_id, sell_qty, earned)
	refresh_ui()
	return true


func _is_item_sellable(item: ItemData) -> bool:
	if not item or item.sell_value <= 0:
		return false
	if item.item_type == ItemData.ItemType.QUEST_ITEM:
		return false
	if item.item_id == &"dungeon_key":
		return false
	return true


func _make_row_panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.16, 0.26, 0.90)
	sb.border_color = Color(0.30, 0.40, 0.60, 0.85)
	sb.set_border_width_all(1)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	p.add_theme_stylebox_override("panel", sb)
	return p


func _set_status(msg: String, col: Color) -> void:
	if _status_label:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", col)


func _get_inv() -> InventoryManager:
	if _target_player and _target_player.inventory_manager:
		return _target_player.inventory_manager
	return InventoryManager.get_default()


func _get_stats() -> CharacterStats:
	if _target_player and _target_player.character_stats:
		return _target_player.character_stats
	return CharacterStats.get_default()
