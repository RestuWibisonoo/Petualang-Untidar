class_name QuestUI
extends CanvasLayer

## QuestUI.gd
## Unified UI for Quest Log: active quests, completed quests, objective tracking,
## reward preview, and reward claiming.
## Pixel-art styled, supporting keyboard ('Q' / Esc) and touchscreen.

signal opened
signal closed

var _current_tab: int = 0 # 0: Active, 1: Completed
var _selected_quest_id: StringName = &""
var _toast_tween: Tween = null
var _guild_rank_label: Label = null

static var instance: QuestUI = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.is_open()


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null

@onready var main_panel: Control = $MainPanel
@onready var close_button: Button = %CloseButton
@onready var tab_active_btn: Button = %TabActiveButton
@onready var tab_completed_btn: Button = %TabCompletedButton
@onready var quest_list_container: VBoxContainer = %QuestListContainer
@onready var quest_title_label: Label = %QuestTitleLabel
@onready var quest_giver_label: Label = %QuestGiverLabel
@onready var quest_desc_label: Label = %QuestDescLabel
@onready var objectives_container: VBoxContainer = %ObjectivesContainer
@onready var rewards_container: VBoxContainer = %RewardsContainer
@onready var claim_button: Button = %ClaimRewardButton
@onready var notification_panel: PanelContainer = %NotificationPanel
@onready var notification_label: Label = %NotificationLabel


func _ready() -> void:
	layer = 24
	if main_panel:
		main_panel.visible = false

	if notification_panel:
		notification_panel.visible = false
		notification_panel.modulate.a = 0.0

	if close_button:
		close_button.pressed.connect(close_ui)

	if tab_active_btn:
		tab_active_btn.pressed.connect(func(): _switch_tab(0))
	if tab_completed_btn:
		tab_completed_btn.pressed.connect(func(): _switch_tab(1))

	if claim_button:
		claim_button.pressed.connect(_on_claim_button_pressed)

	_setup_guild_rank_badge()
	_connect_event_bus()


func _setup_guild_rank_badge() -> void:
	if not close_button or not close_button.get_parent():
		return
	var header := close_button.get_parent()
	_guild_rank_label = Label.new()
	_guild_rank_label.name = "GuildRankHeaderLabel"
	_guild_rank_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fbold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if fbold:
		_guild_rank_label.add_theme_font_override("font", fbold)
	_guild_rank_label.add_theme_font_size_override("font_size", 8)
	_guild_rank_label.text = "Guild Rank E (0/100 GP)"
	header.add_child(_guild_rank_label)
	header.move_child(_guild_rank_label, maxi(0, close_button.get_index()))


func _refresh_guild_rank_badge() -> void:
	if not _guild_rank_label:
		return
	var stats := CharacterStats.get_default()
	var rank: StringName = stats.guild_rank if stats else &"E"
	var gp: int = stats.guild_points if stats else 0
	var next_gp: int = stats.get_next_rank_points() if stats else 100
	if rank == &"B":
		_guild_rank_label.text = "Guild Rank %s (%d GP MAX)" % [String(rank), gp]
	else:
		_guild_rank_label.text = "Guild Rank %s (%d/%d GP)" % [String(rank), gp, next_gp]
	_guild_rank_label.add_theme_color_override("font_color", CharacterStats.get_rank_color(rank))


func _unhandled_input(event: InputEvent) -> void:
	if IntroCutsceneUI.is_any_open() or KafraServiceUI.is_any_open():
		return
	if DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active():
		return
	if event.is_action_pressed("quest_log"):
		toggle_ui()
		get_viewport().set_input_as_handled()
	elif is_open() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		close_ui()
		get_viewport().set_input_as_handled()


func _connect_event_bus() -> void:
	if not is_inside_tree():
		return
	var event_bus := get_node_or_null("/root/EventBus")
	if not event_bus:
		return

	if event_bus.has_signal("quest_accepted") and not event_bus.quest_accepted.is_connected(_on_quest_accepted):
		event_bus.quest_accepted.connect(_on_quest_accepted)
	if event_bus.has_signal("quest_completed") and not event_bus.quest_completed.is_connected(_on_quest_completed):
		event_bus.quest_completed.connect(_on_quest_completed)
	if event_bus.has_signal("quest_reward_claimed") and not event_bus.quest_reward_claimed.is_connected(_on_quest_reward_claimed):
		event_bus.quest_reward_claimed.connect(_on_quest_reward_claimed)
	if event_bus.has_signal("quest_progress_updated") and not event_bus.quest_progress_updated.is_connected(_on_quest_progress_updated):
		event_bus.quest_progress_updated.connect(_on_quest_progress_updated)
	if event_bus.has_signal("guild_rank_changed") and not event_bus.guild_rank_changed.is_connected(_on_guild_rank_changed):
		event_bus.guild_rank_changed.connect(_on_guild_rank_changed)


func _on_guild_rank_changed(_new_rank: StringName, _gp: int) -> void:
	_refresh_guild_rank_badge()


func is_open() -> bool:
	return main_panel != null and main_panel.visible


func open_ui() -> void:
	if InventoryUI.is_any_open() and InventoryUI.instance and is_instance_valid(InventoryUI.instance):
		InventoryUI.instance.close_ui()
	if SkillTreeUI.is_any_open() and SkillTreeUI.instance and is_instance_valid(SkillTreeUI.instance):
		SkillTreeUI.instance.close_ui()
	if main_panel:
		main_panel.visible = true
	_refresh_all()
	_set_player_input_locked(true)
	opened.emit()


func close_ui() -> void:
	var was_open: bool = is_open()
	if main_panel:
		main_panel.visible = false
	if was_open:
		_set_player_input_locked(false)
	closed.emit()


func _set_player_input_locked(locked: bool) -> void:
	if not is_inside_tree():
		return
	var players := get_tree().get_nodes_in_group(&"player")
	if players.is_empty():
		return
	var pl := players[0] as Player
	if not pl or not is_instance_valid(pl):
		return
	if locked:
		pl.lock_gameplay_input(true)
	elif not InventoryUI.is_any_open() and not SkillTreeUI.is_any_open() and not (DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active()):
		pl.unlock_gameplay_input(0.14)


func toggle_ui() -> void:
	if is_open():
		close_ui()
	else:
		open_ui()


func _switch_tab(tab_idx: int) -> void:
	_current_tab = tab_idx
	if tab_active_btn:
		tab_active_btn.disabled = (_current_tab == 0)
	if tab_completed_btn:
		tab_completed_btn.disabled = (_current_tab == 1)
	_refresh_all()


func _refresh_all() -> void:
	_refresh_guild_rank_badge()
	var qm := QuestManager.get_instance()
	if not qm:
		return

	# Clear previous quest list
	if quest_list_container:
		for child in quest_list_container.get_children():
			child.queue_free()

	var quests: Array[QuestData] = []
	if _current_tab == 0:
		quests = qm.get_active_quests()
	else:
		# Both completed and claimed
		var completed_ids: Array[StringName] = qm.get_quests_by_status(QuestRuntimeState.QuestStatus.COMPLETED)
		var claimed_ids: Array[StringName] = qm.get_quests_by_status(QuestRuntimeState.QuestStatus.REWARD_CLAIMED)
		for qid in completed_ids:
			var q := qm.get_quest_data(qid)
			if q and not quests.has(q):
				quests.append(q)
		for qid in claimed_ids:
			var q := qm.get_quest_data(qid)
			if q and not quests.has(q):
				quests.append(q)

	if quests.is_empty():
		_selected_quest_id = &""
		_display_empty_details()
		return

	var found_selected := false
	for q in quests:
		var btn := Button.new()
		var state := qm.get_quest_state(q.quest_id)
		var status_str := ""
		if state:
			if state.status == QuestRuntimeState.QuestStatus.COMPLETED:
				status_str = " [SELESAI]"
			elif state.status == QuestRuntimeState.QuestStatus.REWARD_CLAIMED:
				status_str = " [KLAIM]"
		btn.text = "%s%s" % [q.title, status_str]
		btn.custom_minimum_size = Vector2(160, 26)
		btn.add_theme_font_size_override("font_size", 8)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var q_id := q.quest_id
		btn.pressed.connect(func(): _select_quest(q_id))
		quest_list_container.add_child(btn)

		if q.quest_id == _selected_quest_id:
			found_selected = true

	if not found_selected and not quests.is_empty():
		_select_quest(quests[0].quest_id)
	else:
		_select_quest(_selected_quest_id)


func _select_quest(quest_id: StringName) -> void:
	_selected_quest_id = quest_id
	var qm := QuestManager.get_instance()
	if not qm:
		return

	var q := qm.get_quest_data(quest_id)
	var state := qm.get_quest_state(quest_id)
	if not q or not state:
		_display_empty_details()
		return

	if quest_title_label:
		quest_title_label.text = q.title
	if quest_giver_label:
		var giver_display: String = "Misterius"
		match q.quest_giver_id:
			&"npc_guide": giver_display = "Prof. Untidar (Rektorat)"
			&"npc_guild_scout": giver_display = "Kael (Pengintai Guild)"
			_:
				if q.quest_giver_id != &"":
					giver_display = String(q.quest_giver_id)
		quest_giver_label.text = "Pemberi: %s" % giver_display
	if quest_desc_label:
		quest_desc_label.text = q.description

	# Objectives
	if objectives_container:
		for child in objectives_container.get_children():
			child.queue_free()

		for obj in q.objectives:
			var cur_amt: int = qm.get_objective_progress(quest_id, obj.objective_id)
			var req_amt: int = obj.required_amount
			var is_done: bool = cur_amt >= req_amt
			var mark: String = "[✓]" if is_done else "[ ]"

			var lbl := Label.new()
			lbl.text = "%s %s (%d/%d)" % [mark, obj.description, cur_amt, req_amt]
			lbl.add_theme_font_size_override("font_size", 8)
			if is_done:
				lbl.add_theme_color_override("font_color", Color(0.4, 0.9, 0.4))
			else:
				lbl.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
			objectives_container.add_child(lbl)

	# Rewards
	if rewards_container:
		for child in rewards_container.get_children():
			child.queue_free()

		if q.reward_exp > 0:
			var exp_lbl := Label.new()
			exp_lbl.text = "+ %d EXP" % q.reward_exp
			exp_lbl.add_theme_font_size_override("font_size", 8)
			exp_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
			rewards_container.add_child(exp_lbl)

		if q.reward_gold > 0:
			var gold_lbl := Label.new()
			gold_lbl.text = "+ %d Koin" % q.reward_gold
			gold_lbl.add_theme_font_size_override("font_size", 8)
			gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
			rewards_container.add_child(gold_lbl)

		if q.reward_guild_points > 0:
			var gp_lbl := Label.new()
			var rank_note: String = " (-> Rank %s)" % String(q.min_rank_after_claim) if q.min_rank_after_claim != &"" else ""
			gp_lbl.text = "+ %d Guild Points%s" % [q.reward_guild_points, rank_note]
			gp_lbl.add_theme_font_size_override("font_size", 8)
			gp_lbl.add_theme_color_override("font_color", Color(0.54, 0.94, 0.72))
			rewards_container.add_child(gp_lbl)

		for item_rew in q.reward_items:
			if item_rew is Dictionary:
				var rew_item: ItemData = item_rew.get("item", null) as ItemData
				var rew_qty: int = int(item_rew.get("quantity", 1))
				if rew_item:
					var item_lbl := Label.new()
					item_lbl.text = "+ %dx %s" % [rew_qty, rew_item.item_name]
					item_lbl.add_theme_font_size_override("font_size", 8)
					item_lbl.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
					rewards_container.add_child(item_lbl)

	# Claim button
	if claim_button:
		if state.status == QuestRuntimeState.QuestStatus.COMPLETED:
			claim_button.visible = true
			claim_button.disabled = false
			claim_button.text = "Klaim Hadiah"
		elif state.status == QuestRuntimeState.QuestStatus.REWARD_CLAIMED:
			claim_button.visible = true
			claim_button.disabled = true
			claim_button.text = "Hadiah Sudah Diklaim"
		else:
			claim_button.visible = false


func _display_empty_details() -> void:
	if quest_title_label:
		quest_title_label.text = "Pilih Quest"
	if quest_giver_label:
		quest_giver_label.text = ""
	if quest_desc_label:
		quest_desc_label.text = "Tidak ada quest yang dipilih."
	if objectives_container:
		for child in objectives_container.get_children():
			child.queue_free()
	if rewards_container:
		for child in rewards_container.get_children():
			child.queue_free()
	if claim_button:
		claim_button.visible = false


func _on_claim_button_pressed() -> void:
	if _selected_quest_id == &"":
		return

	var qm := QuestManager.get_instance()
	if not qm:
		return

	var success: bool = qm.claim_reward(_selected_quest_id)
	if success:
		var q := qm.get_quest_data(_selected_quest_id)
		var q_title := q.title if q else String(_selected_quest_id)
		show_notification("Hadiah Diklaim: %s" % q_title)
		_refresh_all()
	else:
		show_notification("Gagal mengklaim! Periksa ruang penyimpanan tas.")


func show_notification(message: String) -> void:
	if not notification_panel or not notification_label:
		return

	notification_label.text = message
	notification_panel.visible = true

	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()

	notification_panel.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(notification_panel, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(notification_panel, "modulate:a", 0.0, 0.4)
	_toast_tween.tween_callback(func(): notification_panel.visible = false)


func _on_quest_accepted(quest_id: StringName) -> void:
	var qm := QuestManager.get_instance()
	var title: String = String(quest_id)
	if qm:
		var q := qm.get_quest_data(quest_id)
		if q:
			title = q.title
	show_notification("Quest Baru Diterima: %s" % title)
	if is_open():
		_refresh_all()


func _on_quest_completed(quest_id: StringName) -> void:
	var qm := QuestManager.get_instance()
	var title: String = String(quest_id)
	if qm:
		var q := qm.get_quest_data(quest_id)
		if q:
			title = q.title
	show_notification("Quest Selesai: %s!" % title)
	if is_open():
		_refresh_all()


func _on_quest_reward_claimed(quest_id: StringName) -> void:
	if is_open():
		_refresh_all()


func _on_quest_progress_updated(quest_id: StringName, _cur: int, _req: int) -> void:
	if is_open() and _selected_quest_id == quest_id:
		_select_quest(_selected_quest_id)
