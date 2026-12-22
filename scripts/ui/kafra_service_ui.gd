class_name KafraServiceUI
extends CanvasLayer

## KafraServiceUI.gd
## Classic Ragnarok Online Kafra Corporation Service Modal (640x360 pixel-crisp).
## Services:
## 1. Full HP & Stamina Recovery + Auto-Save (Free)
## 2. Storage Bank (20-Slot BankStorageUI)
## 3. Warp Service (FastTravelUI)
## 4. Field Supplies Shop (ShopUI: Fly Wing, Butterfly Wing, Potions)
## 5. Field Expedition Quest (Accept / Claim zone quest directly!)

signal opened
signal closed

static var instance: KafraServiceUI = null

var _target_player: Player = null
var _outpost_name: String = "Kafra Service Outpost"
var _outpost_quest_id: StringName = &""

var _font_bold: Font = null
var _font_cmp: Font = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _quest_btn: Button = null
var _status_label: Label = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


static func get_default() -> KafraServiceUI:
	return instance


func _enter_tree() -> void:
	instance = self
	add_to_group(&"kafra_ui")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 30
	visible = false
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.10, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(286.0, 248.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.22, 0.98)
	sb.border_color = Color(0.42, 0.78, 1.0, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	_title_label = Label.new()
	_title_label.text = "KAFRA SERVICE"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_title_label.add_theme_font_override("font", _font_bold)
	_title_label.add_theme_font_size_override("font_size", 10)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.40))
	vb.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "\"Selamat datang! Layanan Kafra siap membantu petualanganmu!\""
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_subtitle_label.add_theme_font_override("font", _font_cmp)
	_subtitle_label.add_theme_font_size_override("font_size", 8)
	_subtitle_label.add_theme_color_override("font_color", Color(0.78, 0.90, 1.0))
	vb.add_child(_subtitle_label)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0.0, 1.0)
	div.color = Color(0.42, 0.74, 1.0, 0.55)
	vb.add_child(div)

	var btn_heal := _make_service_btn("1. Pulihkan HP & Stamina Penuh + Save (Gratis)", Color(0.46, 0.94, 0.62))
	btn_heal.pressed.connect(_on_heal_pressed)
	vb.add_child(btn_heal)

	var btn_bank := _make_service_btn("2. Buka Storage Bank (20 Slot)", Color(0.56, 0.86, 1.0))
	btn_bank.pressed.connect(_on_bank_pressed)
	vb.add_child(btn_bank)

	var btn_warp := _make_service_btn("3. Warp Service (Fast Travel)", Color(0.78, 0.66, 1.0))
	btn_warp.pressed.connect(_on_warp_pressed)
	vb.add_child(btn_warp)

	var btn_shop := _make_service_btn("4. Beli Bekal Field (Fly/Butterfly Wing & Potion)", Color(1.0, 0.86, 0.42))
	btn_shop.pressed.connect(_on_shop_pressed)
	vb.add_child(btn_shop)

	_quest_btn = _make_service_btn("5. Misi Ekspedisi Field", Color(1.0, 0.74, 0.34))
	_quest_btn.pressed.connect(_on_quest_pressed)
	_quest_btn.visible = false
	vb.add_child(_quest_btn)

	var btn_bounty := _make_service_btn("6. Papan Bounty (Hunting Board)", Color(1.0, 0.88, 0.34))
	btn_bounty.name = "KafraBountyButton"
	btn_bounty.pressed.connect(_on_bounty_pressed)
	vb.add_child(btn_bounty)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_status_label.add_theme_font_override("font", _font_cmp)
	_status_label.add_theme_font_size_override("font_size", 8)
	_status_label.add_theme_color_override("font_color", Color(0.56, 1.0, 0.68))
	vb.add_child(_status_label)

	var btn_close := _make_service_btn("Tutup [ESC]", Color(0.84, 0.52, 0.52))
	btn_close.pressed.connect(close_ui)
	vb.add_child(btn_close)


func _make_service_btn(txt: String, accent: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0.0, 21.0)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		b.add_theme_font_override("font", _font_cmp)
	b.add_theme_font_size_override("font_size", 8)
	b.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.14, 0.28, 0.96)
	sb.border_color = accent
	sb.set_border_width_all(1)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.16, 0.24, 0.44, 1.0)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("focus", sb_h)
	return b


func open_service(player: Player, outpost_name: String = "Kafra Service", quest_id: StringName = &"") -> void:
	_target_player = player
	_outpost_name = outpost_name
	_outpost_quest_id = quest_id
	visible = true
	if _title_label:
		_title_label.text = outpost_name.to_upper()
	if _status_label:
		_status_label.text = ""
	_refresh_quest_button()
	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)
	_play_sfx(&"ui_click")
	opened.emit()


func close_ui() -> void:
	var was_open: bool = visible
	visible = false
	if was_open and _target_player and is_instance_valid(_target_player):
		_target_player.unlock_gameplay_input(0.12)
	if was_open:
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close_ui()
		get_viewport().set_input_as_handled()


func _refresh_quest_button() -> void:
	if not _quest_btn:
		return
	if _outpost_quest_id == &"":
		_quest_btn.visible = false
		return
	var qm := QuestManager.get_instance()
	if not qm:
		_quest_btn.visible = false
		return
	var qd := qm.get_quest_data(_outpost_quest_id)
	if not qd:
		_quest_btn.visible = false
		return
	_quest_btn.visible = true
	var qst := qm.get_quest_state(_outpost_quest_id)
	var status: int = int(qst.status) if qst else int(QuestRuntimeState.QuestStatus.NOT_STARTED)
	if status == int(QuestRuntimeState.QuestStatus.REWARD_CLAIMED):
		_quest_btn.text = "5. ✓ %s (Selesai)" % qd.title
		_quest_btn.disabled = true
	elif status == int(QuestRuntimeState.QuestStatus.COMPLETED):
		_quest_btn.text = "5. ★ Klaim Hadiah: %s!" % qd.title
		_quest_btn.disabled = false
	elif status == int(QuestRuntimeState.QuestStatus.ACTIVE):
		_quest_btn.text = "5. [Aktif] %s (Lihat di [Q])" % qd.title
		_quest_btn.disabled = true
	else:
		_quest_btn.text = "5. Ambil Misi: %s" % qd.title
		_quest_btn.disabled = false


func _on_heal_pressed() -> void:
	if _target_player and is_instance_valid(_target_player):
		if _target_player.health_component:
			_target_player.heal(_target_player.health_component.max_health)
		_target_player.current_stamina = _target_player.max_stamina
		var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		if eb and eb.has_signal("player_stamina_changed"):
			eb.player_stamina_changed.emit(_target_player.current_stamina, _target_player.max_stamina)
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("save_game") and is_inside_tree():
		var w := get_tree().current_scene as WorldBase
		if w:
			dm.save_game(w)
	_play_sfx(&"potion_heal")
	if _status_label:
		_status_label.text = "HP & Stamina pulih 100% + progres tersimpan!"


func _on_bank_pressed() -> void:
	var pl := _target_player
	close_ui()
	BankStorageUI.open_default(pl)


func _on_bounty_pressed() -> void:
	var pl := _target_player
	close_ui()
	BountyBoardUI.open_default(pl)


func _on_warp_pressed() -> void:
	var pl := _target_player
	close_ui()
	FastTravelUI.open_default(pl)


func _on_shop_pressed() -> void:
	var pl := _target_player
	close_ui()
	ShopUI.open_default(pl, &"food")


func _on_quest_pressed() -> void:
	if _outpost_quest_id == &"":
		return
	var qm := QuestManager.get_instance()
	if not qm:
		return
	var qst := qm.get_quest_state(_outpost_quest_id)
	var status: int = int(qst.status) if qst else int(QuestRuntimeState.QuestStatus.NOT_STARTED)
	if status == int(QuestRuntimeState.QuestStatus.COMPLETED):
		if qm.claim_quest_reward(_outpost_quest_id):
			_play_sfx(&"quest_complete")
			if _status_label:
				_status_label.text = "Hadiah misi berhasil diklaim!"
	elif status == int(QuestRuntimeState.QuestStatus.NOT_STARTED):
		if qm.accept_quest(_outpost_quest_id):
			_play_sfx(&"ui_click")
			if _status_label:
				_status_label.text = "Misi diterima! Cek progres di Jurnal [Q]."
	_refresh_quest_button()


func _play_sfx(sfx_id: StringName) -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(sfx_id, 0.04)
