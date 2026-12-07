class_name DialogueUI
extends CanvasLayer

## DialogueUI.gd
## Narrative dialogue box supporting multi-line text, responsive typewriter reveal,
## keyboard (E / Space / Enter / ESC), mouse click, and touchscreen controls.
## Strictly gates and consumes all gameplay input while open and prevents input
## bleed (attack/dash/re-interact) on the closing click/Space frame.

signal opened(dialogue_id: StringName)
signal closed(dialogue_id: StringName)

@export var typewriter_chars_per_second: float = 65.0

@onready var panel_container: PanelContainer = $PanelContainer
@onready var portrait_rect: TextureRect = get_node_or_null("%PortraitRect") as TextureRect
@onready var speaker_label: Label = %SpeakerLabel
@onready var content_label: Label = %ContentLabel
@onready var next_button: Button = %NextButton
@onready var close_button: Button = %CloseButton

var _current_dialogue: DialogueData = null
var _runtime_quest_to_give: QuestData = null
var _runtime_quest_to_complete: QuestData = null
var _current_line_idx: int = 0
var _target_player: Player = null
var _is_open: bool = false

# Typewriter reveal state
var _is_typing: bool = false
var _typewriter_progress: float = 0.0
var _current_line_length: int = 0
var _click_catcher: Control = null

static var instance: DialogueUI = null


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 25
	visible = false

	# Full-screen transparent input blocker behind dialogue panel so clicks anywhere
	# while dialogue is open are caught cleanly and never bleed to gameplay/HUD.
	_click_catcher = Control.new()
	_click_catcher.name = "ClickCatcher"
	_click_catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	_click_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_click_catcher)
	move_child(_click_catcher, 0)

	if next_button:
		next_button.focus_mode = Control.FOCUS_NONE
		next_button.pressed.connect(_on_next_button_pressed)
	if close_button:
		close_button.focus_mode = Control.FOCUS_NONE
		close_button.pressed.connect(close_dialogue)


func _process(delta: float) -> void:
	if not _is_open or not _is_typing or not content_label:
		return
	_typewriter_progress += typewriter_chars_per_second * delta
	var shown: int = int(_typewriter_progress)
	if shown >= _current_line_length:
		finish_typing()
	else:
		content_label.visible_characters = shown


static func get_default() -> DialogueUI:
	return instance


func is_dialogue_open() -> bool:
	return _is_open


func is_active() -> bool:
	return _is_open


func is_typing() -> bool:
	return _is_typing


func finish_typing() -> void:
	_is_typing = false
	if content_label:
		content_label.visible_characters = -1
	_update_next_button_label()


## Programmatic advance (advances line or closes cleanly — preserves direct test semantics).
func advance_dialogue() -> void:
	_on_next_pressed()


## Interactive player advance (click / Space / E / Enter):
## First completes text if currently typing; otherwise advances to next line or closes cleanly.
func handle_player_advance_input() -> void:
	if not _is_open or not _current_dialogue:
		return
	if _is_typing:
		finish_typing()
	else:
		_on_next_pressed()


func open_dialogue(
	dialogue: DialogueData,
	player: Player = null,
	override_quest_to_give: QuestData = null,
	override_quest_to_complete: QuestData = null
) -> void:
	if _is_open or not dialogue or dialogue.get_line_count() == 0:
		return

	_current_dialogue = dialogue
	_runtime_quest_to_give = override_quest_to_give if override_quest_to_give != null else dialogue.quest_to_give
	_runtime_quest_to_complete = override_quest_to_complete if override_quest_to_complete != null else dialogue.quest_to_complete
	_current_line_idx = 0
	_is_open = true
	visible = true

	# Cache and strictly lock player input + clear residual velocity & buffered combat actions!
	_target_player = player
	if not _target_player and is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			_target_player = players[0] as Player

	if _target_player:
		_target_player.lock_gameplay_input(true)

	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("change_state"):
		gm.change_state(4) # GameState.DIALOGUE

	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus and event_bus.has_signal("dialogue_started"):
		event_bus.dialogue_started.emit(dialogue.dialogue_id)

	opened.emit(dialogue.dialogue_id)
	_display_current_line()


func _display_current_line() -> void:
	if not _current_dialogue:
		return

	if speaker_label:
		speaker_label.text = _current_dialogue.speaker_name

	if portrait_rect:
		var speaker_lower: String = _current_dialogue.speaker_name.to_lower()
		var portrait_path: String = "res://assets/ui/portrait_npc_guide.png"
		if speaker_lower.contains("gorgon") or speaker_lower.contains("boss"):
			portrait_path = "res://assets/ui/portrait_boss_gorgon.png"
		elif speaker_lower.contains("petualang") or speaker_lower.contains("player"):
			portrait_path = "res://assets/ui/portrait_player.png"
		elif speaker_lower.contains("satpam") or speaker_lower.contains("budi"):
			portrait_path = "res://assets/ui/portrait_npc_satpam.png"
		elif speaker_lower.contains("kantin") or speaker_lower.contains("sari"):
			portrait_path = "res://assets/ui/portrait_npc_kantin.png"
		elif speaker_lower.contains("nadia") or speaker_lower.contains("fkip") or speaker_lower.contains("pustakawan"):
			portrait_path = "res://assets/ui/portrait_npc_student_female.png"
		elif speaker_lower.contains("dimas") or speaker_lower.contains("teknik") or speaker_lower.contains(" ft"):
			portrait_path = "res://assets/ui/portrait_npc_student_casual.png"
		elif speaker_lower.contains("raka") or speaker_lower.contains("mahasiswa") or speaker_lower.contains(" fe"):
			portrait_path = "res://assets/ui/portrait_npc_student_yellow.png"
		if ResourceLoader.exists(portrait_path):
			portrait_rect.texture = load(portrait_path) as Texture2D

	var line_text: String = _current_dialogue.get_line(_current_line_idx)
	_current_line_length = line_text.length()
	if content_label:
		content_label.text = line_text
		if typewriter_chars_per_second > 0.0 and _current_line_length > 1:
			_typewriter_progress = 1.0
			_is_typing = true
			content_label.visible_characters = 1
		else:
			_is_typing = false
			content_label.visible_characters = -1

	_update_next_button_label()


func _update_next_button_label() -> void:
	if not next_button or not _current_dialogue:
		return
	if _is_typing:
		next_button.text = "Lanjut [E]"
		return
	var is_last_line := (_current_line_idx >= _current_dialogue.get_line_count() - 1)
	next_button.text = "Selesai" if is_last_line else "Lanjut [E]"


func _on_next_button_pressed() -> void:
	handle_player_advance_input()


func _on_next_pressed() -> void:
	if not _is_open or not _current_dialogue:
		return

	if _current_line_idx + 1 < _current_dialogue.get_line_count():
		_current_line_idx += 1
		_display_current_line()
	else:
		close_dialogue()


func close_dialogue() -> void:
	if not _is_open:
		return

	var diag_id := _current_dialogue.dialogue_id if _current_dialogue else &""
	var quest_to_give := _runtime_quest_to_give
	var quest_to_complete := _runtime_quest_to_complete

	_is_open = false
	_is_typing = false
	if content_label:
		content_label.visible_characters = -1
	visible = false
	_current_dialogue = null
	_runtime_quest_to_give = null
	_runtime_quest_to_complete = null

	# Safely unlock player input WITH closing-frame action suppression grace
	# so the final click / Space / E cannot bleed into attack, dash, or re-interact!
	if _target_player and is_instance_valid(_target_player):
		_target_player.unlock_gameplay_input(0.14)

	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("change_state"):
		gm.change_state(2) # GameState.PLAYING

	var qm := QuestManager.get_default()
	if qm:
		if quest_to_complete and qm.is_quest_active(quest_to_complete.quest_id):
			var q_state := qm.get_quest_state(quest_to_complete.quest_id)
			if q_state and q_state.are_all_objectives_completed(quest_to_complete):
				qm.complete_quest(quest_to_complete.quest_id)

		if quest_to_give and qm.can_accept_quest(quest_to_give.quest_id):
			qm.accept_quest(quest_to_give.quest_id)

	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus and event_bus.has_signal("dialogue_ended"):
		event_bus.dialogue_ended.emit()

	closed.emit(diag_id)
	_target_player = null


func _input(event: InputEvent) -> void:
	if not _is_open:
		return

	# 1. Mouse click / screen touch while dialogue is active — strictly consumed here!
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if close_button and close_button.get_global_rect().has_point(mb.position):
					close_dialogue()
				else:
					handle_player_advance_input()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if close_button and close_button.get_global_rect().has_point(st.position):
				close_dialogue()
			else:
				handle_player_advance_input()
		get_viewport().set_input_as_handled()
		return

	# 2. Keyboard / Gamepad dialogue navigation — Space, Enter, E, ESC!
	if event is InputEventKey or event is InputEventJoypadButton:
		if event.is_echo():
			get_viewport().set_input_as_handled()
			return

		var is_space := (event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_SPACE)
		if event.is_pressed():
			if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
				close_dialogue()
				get_viewport().set_input_as_handled()
				return
			if is_space or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("dodge"):
				handle_player_advance_input()
				get_viewport().set_input_as_handled()
				return

		# Consume ALL other gameplay keys (attack, movement, skills, inventory, quest, map)
		# so zero gameplay shortcuts can fire while conversing!
		if (
			is_space
			or event.is_action("attack")
			or event.is_action("dodge")
			or event.is_action("interact")
			or event.is_action("move_up")
			or event.is_action("move_down")
			or event.is_action("move_left")
			or event.is_action("move_right")
			or event.is_action("skill_primary")
			or event.is_action("skill_secondary")
			or (InputMap.has_action("sprint") and event.is_action("sprint"))
			or (InputMap.has_action("guard") and event.is_action("guard"))
			or (InputMap.has_action("skill_ranged") and event.is_action("skill_ranged"))
			or (InputMap.has_action("skill_aoe") and event.is_action("skill_aoe"))
			or (InputMap.has_action("skill_slot_3") and event.is_action("skill_slot_3"))
			or (InputMap.has_action("skill_slot_4") and event.is_action("skill_slot_4"))
			or (InputMap.has_action("skill_tonic") and event.is_action("skill_tonic"))
			or (InputMap.has_action("skill_tree") and event.is_action("skill_tree"))
			or event.is_action("inventory")
			or event.is_action("character")
			or event.is_action("quest_log")
			or event.is_action("map")
		):
			get_viewport().set_input_as_handled()
